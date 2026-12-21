-- Java：用 nvim-jdtls 启动 jdtls（为了 DAP 集成）
-- nvim-jdtls 会在 nvim-dap 可用时自动注册 java 调试适配器
-- 需要 java-debug：Arch 用 yay -S java-debug（/usr/share/java-debug），或 Mason 的 java-debug-adapter
return {
  "mfussenegger/nvim-jdtls",
  ft = "java",
  dependencies = { "mfussenegger/nvim-dap" },
  config = function()
    local jdtls = require("jdtls")
    local capabilities = require("cmp_nvim_lsp").default_capabilities()
    -- 与其它 LSP 一致：高亮交给 Treesitter
    capabilities.textDocument.semanticTokens = nil

    local function jdtls_command()
      local path = vim.fn.exepath("jdtls")
      if path ~= "" then
        return path
      end
      local candidates = {
        vim.fn.stdpath("data") .. "/mason/bin/jdtls",
        vim.fn.expand("~/.local/bin/jdtls"),
        "/usr/bin/jdtls",
      }
      for _, candidate in ipairs(candidates) do
        if vim.fn.executable(candidate) == 1 then
          return candidate
        end
      end
      return nil
    end

    local jdtls_bin = jdtls_command()
    if not jdtls_bin then
      vim.notify(
        "未找到 jdtls，Java LSP/调试无法启动。请安装 jdtls（Arch: sudo pacman -S jdtls 或 yay -S jdtls）。",
        vim.log.levels.WARN
      )
      return
    end

    -- java-debug bundle：兼容 Mason 和 Arch AUR（/usr/share/java-debug）
    local function java_debug_bundles()
      local patterns = {
        "/usr/share/java-debug/com.microsoft.java.debug.plugin*.jar",
        "/usr/local/share/java-debug/com.microsoft.java.debug.plugin*.jar",
        "/usr/lib/java-debug/com.microsoft.java.debug.plugin*.jar",
        "/opt/java-debug/com.microsoft.java.debug.plugin*.jar",
        vim.fn.stdpath("data")
          .. "/mason/packages/java-debug-adapter/extension/server/com.microsoft.java.debug.plugin-*.jar",
      }
      for _, pattern in ipairs(patterns) do
        local found = vim.fn.glob(pattern, false, true)
        if #found > 0 then
          return found
        end
      end
      return {}
    end

    local bundles = java_debug_bundles()
    if #bundles == 0 then
      vim.notify(
        "未找到 java-debug bundle（Mason 的 java-debug-adapter 或 /usr/share/java-debug）。Java 调试不可用。",
        vim.log.levels.WARN
      )
    end

    local function root_for(bufnr)
      local name = vim.api.nvim_buf_get_name(bufnr)
      return require("jdtls.setup").find_root({
        ".git",
        "mvnw",
        "gradlew",
        "pom.xml",
        "build.gradle",
        "build.gradle.kts",
        "settings.gradle",
        "settings.gradle.kts",
        ".idea",
        ".classpath",
        ".project",
      }, name) or vim.fn.getcwd()
    end

    local function on_attach(client, bufnr)
      if client.server_capabilities.completionProvider then
        vim.bo[bufnr].omnifunc = "v:lua.vim.lsp.omnifunc"
      end

      require("config.keymaps").lsp_on_attach(client, bufnr)

      if client.server_capabilities.documentHighlightProvider then
        local group = vim.api.nvim_create_augroup("DLuffyJavaHighlight" .. bufnr, { clear = true })
        vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
          group = group,
          buffer = bufnr,
          callback = vim.lsp.buf.document_highlight,
        })
        vim.api.nvim_create_autocmd("CursorMoved", {
          group = group,
          buffer = bufnr,
          callback = vim.lsp.buf.clear_references,
        })
      end
    end

    local function start(bufnr)
      if not vim.api.nvim_buf_is_valid(bufnr) or vim.bo[bufnr].filetype ~= "java" then
        return
      end
      jdtls.start_or_attach({
        cmd = { jdtls_bin },
        root_dir = root_for(bufnr),
        capabilities = capabilities,
        init_options = { bundles = bundles },
        on_attach = on_attach,
      }, nil, { bufnr = bufnr })
    end

    -- nvim-jdtls 自动发现的配置有时 projectName 为空，java-debug 会取
    -- arguments[1] 越界。这里显式提供一个带 projectName 的启动配置。
    local function current_java_class()
      local path = vim.api.nvim_buf_get_name(0)
      if path == "" then
        return nil
      end
      local package = ""
      local has_main = false
      for _, line in ipairs(vim.fn.readfile(path)) do
        local p = line:match("^%s*package%s+([%w_%.]+)")
        if p then
          package = p
        end
        if line:match("static%s+void%s+main%s*%(") then
          has_main = true
        end
      end
      if not has_main then
        return nil
      end
      local class = vim.fn.fnamemodify(path, ":t:r")
      return package ~= "" and (package .. "." .. class) or class
    end

    local function current_project_name(bufnr)
      local name = vim.api.nvim_buf_get_name(bufnr)
      local build = require("jdtls.setup").find_root({
        "build.gradle",
        "build.gradle.kts",
        "pom.xml",
      }, name)
      if build then
        return vim.fn.fnamemodify(build, ":t")
      end
      return ""
    end

    local dap = require("dap")
    dap.configurations.java = {
      {
        type = "java",
        request = "launch",
        name = "Launch current Java file",
        mainClass = function()
          return current_java_class() or vim.fn.input("Main class: ")
        end,
        projectName = function()
          return current_project_name(vim.api.nvim_get_current_buf())
        end,
        cwd = function()
          return root_for(vim.api.nvim_get_current_buf())
        end,
      },
    }

    -- 每个 Java buffer 都按自己的项目根启动/复用 jdtls；
    -- 只在 config 里调用一次会导致切项目后第二个项目没有 LSP。
    local java_group = vim.api.nvim_create_augroup("DLuffyJavaLSP", { clear = true })
    vim.api.nvim_create_autocmd("FileType", {
      group = java_group,
      pattern = "java",
      callback = function(args)
        start(args.buf)
      end,
    })

    start(vim.api.nvim_get_current_buf())
  end,
}
