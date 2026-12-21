--- 所有快捷键统一放在这里，lua/plugins 下不再保留任何 keymap
--- 由 init.lua 在 lazy.nvim 加载插件声明之后调用 M.setup()
local M = {}

local function map(mode, lhs, rhs, desc)
  vim.keymap.set(mode, lhs, rhs, { desc = desc, silent = true })
end

-- Lua 一键调试：启动独立的 headless debuggee，再让当前实例 attach
-- 不能在当前实例 luafile：断点会把当前实例冻住，F10/F11 就无法响应
local function lua_debug()
  local lua_file = vim.api.nvim_buf_get_name(0)
  if lua_file == "" or vim.fn.filereadable(lua_file) == 0 then
    vim.notify("当前 buffer 不是已保存的 Lua 文件", vim.log.levels.WARN)
    return
  end

  local osv_dir = vim.fn.stdpath("data") .. "/lazy/one-small-step-for-vimkind"
  if vim.fn.isdirectory(osv_dir) == 0 then
    vim.notify("未找到 one-small-step-for-vimkind：" .. osv_dir, vim.log.levels.ERROR)
    return
  end

  -- debuggee：先起 OSV 8086 并阻塞等待客户端，attach 后再执行目标文件
  local script = vim.fn.stdpath("cache") .. "/osv_debuggee.lua"
  vim.fn.writefile({
    "require('osv').launch({ port = 8086, blocking = true })",
    "dofile(" .. string.format("%q", lua_file) .. ")",
  }, script)

  local job = vim.fn.jobstart({
    vim.v.progpath,
    "--headless",
    "-u",
    "NONE",
    "--cmd",
    "set runtimepath+=" .. osv_dir,
    "-l",
    script,
  })
  if job <= 0 then
    vim.notify("Lua debuggee 启动失败", vim.log.levels.ERROR)
    return
  end

  local dap = require("dap")
  dap.listeners.before.event_terminated["lua_debuggee"] = function()
    pcall(vim.fn.jobstop, job)
    dap.listeners.before.event_terminated["lua_debuggee"] = nil
  end

  vim.defer_fn(function()
    dap.continue()
  end, 1500)
end

local function dap_continue()
  if vim.bo.filetype == "lua" then
    lua_debug()
    return
  end
  require("dap").continue()
end

-- 手动格式化：Java 走 jdtls，其余走 formatter.nvim
local function format_current()
  local buf = vim.api.nvim_get_current_buf()
  if vim.bo[buf].filetype == "java" then
    local clients = vim.lsp.get_clients({ bufnr = buf, name = "jdtls" })
    if #clients > 0 then
      vim.lsp.buf.format({
        bufnr = buf,
        async = false,
        timeout_ms = 2000,
        filter = function(client)
          return client.name == "jdtls"
        end,
      })
      return
    end
  end
  vim.cmd("Format")
end

---------------------------------------------------------------------------
-- 全局快捷键
---------------------------------------------------------------------------
function M.setup()
  -- 搜索（全部走 _G.DLuffyTelescope，与首页按钮同源）
  map("n", "<leader>t", function() _G.DLuffyTelescope.find_files() end, "查找文件（含隐藏文件）")
  map("n", "<leader>g", function() _G.DLuffyTelescope.live_grep() end, "全局搜索（含隐藏文件）")
  map("n", "<leader>s", function() _G.DLuffyTelescope.smart_open() end, "智能打开最近文件")
  map("n", "<leader>b", function() require("telescope.builtin").buffers() end, "查找缓冲区")
  map("n", "<leader>h", function() require("telescope.builtin").help_tags() end, "查找帮助文档")
  map("n", "<leader>r", function() require("telescope.builtin").resume() end, "恢复上次搜索")
  -- 改成 <leader>dt，避免与 LSP 的 <leader>de 形成前缀等待
  map("n", "<leader>dt", "<cmd>TodoTelescope<CR>", "查找 TODO")

  -- 文件树与大纲
  map("n", "<leader>e", "<cmd>NvimTreeToggle<CR>", "切换文件树")
  map("n", "<leader>a", "<cmd>AerialToggle!<CR>", "切换代码大纲")

  -- Minimap（mini.map）
  map("n", "<leader>mm", function() require("mini.map").toggle() end, "切换 minimap")
  map("n", "<leader>mf", function() require("mini.map").toggle_focus() end, "聚焦 minimap")
  map("n", "<leader>ms", function() require("mini.map").toggle_side() end, "切换 minimap 侧边")
  map("n", "<leader>mr", function() require("mini.map").refresh() end, "刷新 minimap")

  -- 关闭当前缓冲区（与 cokeline 标签上的 × 行为一致）
  map("n", "<leader>q", function()
    local buffer = require("cokeline.buffers").get_current()
    if buffer then
      buffer:delete()
    else
      vim.cmd("bdelete")
    end
  end, "关闭当前缓冲区")

  -- 手动格式化当前文件（Java 用 jdtls，其余用 formatter.nvim；保存时也会自动执行）
  map("n", "<leader>cf", format_current, "手动格式化当前文件")

  -- Trans.nvim 翻译
  map({ "n", "x" }, "mm", "<cmd>Translate<CR>", "翻译当前文本/选区")
  map({ "n", "x" }, "mk", "<cmd>TransPlay<CR>", "朗读翻译")
  map("n", "mi", "<cmd>TranslateInput<CR>", "输入翻译")

  -- 诊断 / 列表（Trouble 通过 :Trouble 命令懒加载）
  map("n", "<leader>xx", "<cmd>Trouble diagnostics toggle<CR>", "全部诊断列表")
  map("n", "<leader>xX", "<cmd>Trouble diagnostics toggle filter.buf=0<CR>", "当前缓冲区诊断")
  map("n", "<leader>xq", "<cmd>Trouble qflist toggle<CR>", "Quickfix 列表")
  map("n", "<leader>xl", "<cmd>Trouble loclist toggle<CR>", "Location 列表")

  -- 内置终端
  map({ "n", "i", "t" }, "<C-\\>", function() require("toggleterm").toggle() end, "切换终端")

  -- 手动触发补全（Ctrl+Space 被输入法占用）
  map("i", "<C-l>", function() require("cmp").complete() end, "手动触发补全")

  -- 调试（语言适配器未配置，需要时在 dap.lua 里加）
  map("n", "<F5>", dap_continue, "调试：开始/继续（Lua 自动启动 OSV）")
  map("n", "<F10>", function() require("dap").step_over() end, "调试：单步跳过")
  map("n", "<F11>", function() require("dap").step_into() end, "调试：单步进入")
  map("n", "<F12>", function() require("dap").step_out() end, "调试：单步退出")
  -- 备用单步键：部分终端会吞掉 F10/F11/F12
  map("n", "<leader>dc", dap_continue, "调试：继续")
  map("n", "<leader>do", function() require("dap").step_over() end, "调试：单步跳过")
  map("n", "<leader>di", function() require("dap").step_into() end, "调试：单步进入")
  map("n", "<leader>dO", function() require("dap").step_out() end, "调试：单步退出")
  map("n", "<leader>db", function() require("dap").toggle_breakpoint() end, "调试：切换断点")
  map("n", "<leader>dB", function()
    require("dap").set_breakpoint(vim.fn.input("断点条件: "))
  end, "调试：条件断点")
  map("n", "<leader>du", function() require("dapui").toggle() end, "调试：切换 UI")
  map("n", "<leader>dr", function() require("dap").repl.open() end, "调试：打开 REPL")
  map("n", "<leader>dl", function() require("dap").run_last() end, "调试：重跑上次")

  -- 编译并运行当前文件/项目（Java/C/C++/Lua）
  map("n", "<F6>", function() require("config.run").run() end, "编译并运行")

  -- 回到 alpha 首页
  map("n", "<leader>ah", "<cmd>Alpha<CR>", "回到首页")

  -- 查看当前 buffer 的局部快捷键
  map("n", "<leader>?", function() require("which-key").show({ global = false }) end, "当前 buffer 快捷键")
end

---------------------------------------------------------------------------
-- LSP 缓冲区快捷键（由 lsp.lua 的 on_attach 调用）
---------------------------------------------------------------------------
function M.lsp_on_attach(client, bufnr)
  local function lmap(lhs, rhs, desc)
    vim.keymap.set("n", lhs, rhs, {
      buffer = bufnr,
      noremap = true,
      silent = true,
      desc = "LSP: " .. desc,
    })
  end

  lmap("gd", vim.lsp.buf.definition, "跳转到定义")
  lmap("K", vim.lsp.buf.hover, "悬停文档")
  -- 重命名改到 <leader>cr，避免与 <leader>r（恢复搜索）前缀冲突
  lmap("<leader>cr", vim.lsp.buf.rename, "重命名符号")
  lmap("<leader>ca", vim.lsp.buf.code_action, "代码操作")
  -- 查引用改到 <leader>fr，把 gr* 完整让给 Neovim 内置 LSP 映射
  lmap("<leader>fr", function()
    require("telescope.builtin").lsp_references()
  end, "查找引用")
  -- 签名帮助从 <C-s> 改到 <leader>cs，避免触发终端 XOFF 流控
  lmap("<leader>cs", vim.lsp.buf.signature_help, "函数签名")
  lmap("]d", vim.diagnostic.goto_next, "下一个诊断")
  lmap("[d", vim.diagnostic.goto_prev, "上一个诊断")
  lmap("<leader>de", vim.diagnostic.open_float, "诊断详情")
end

---------------------------------------------------------------------------
-- nvim-tree 缓冲区快捷键（由 navigation.lua 的 on_attach 调用）
---------------------------------------------------------------------------
function M.nvim_tree_on_attach(bufnr)
  local api = require("nvim-tree.api")

  local function opts(desc)
    return {
      desc = "nvim-tree: " .. desc,
      buffer = bufnr,
      noremap = true,
      silent = true,
      nowait = true,
    }
  end

  -- 打开与分屏
  vim.keymap.set("n", "<CR>", api.node.open.edit, opts("打开"))
  vim.keymap.set("n", "o", api.node.open.edit, opts("打开"))
  vim.keymap.set("n", "s", api.node.open.vertical, opts("垂直分割打开"))

  -- 目录导航
  vim.keymap.set("n", "<BS>", api.node.navigate.parent_close, opts("关闭目录"))
  vim.keymap.set("n", "-", api.tree.change_root_to_parent, opts("返回上级目录"))
  vim.keymap.set("n", "<C-]>", api.tree.change_root_to_node, opts("设为根目录"))

  -- 文件操作
  vim.keymap.set("n", "a", api.fs.create, opts("新建并打开"))
  vim.keymap.set("n", "d", api.fs.remove, opts("删除"))
  vim.keymap.set("n", "r", api.fs.rename, opts("重命名"))
  vim.keymap.set("n", "c", api.fs.copy.node, opts("复制"))
  vim.keymap.set("n", "x", api.fs.cut, opts("剪切"))
  vim.keymap.set("n", "p", api.fs.paste, opts("粘贴"))
  vim.keymap.set("n", "y", api.fs.copy.filename, opts("复制文件名"))

  -- 视图
  vim.keymap.set("n", "H", api.tree.toggle_hidden_filter, opts("切换显示隐藏文件"))
  vim.keymap.set("n", "q", api.tree.close, opts("关闭文件树"))
  vim.keymap.set("n", "R", api.tree.reload, opts("刷新"))
  vim.keymap.set("n", "g?", api.tree.toggle_help, opts("帮助"))
end

---------------------------------------------------------------------------
-- Aerial 代码大纲快捷键（由 editor.lua 的 on_attach 调用）
---------------------------------------------------------------------------
function M.aerial_on_attach(bufnr)
  vim.keymap.set("n", "{", "<cmd>AerialPrev<CR>", { buffer = bufnr, silent = true, desc = "Aerial: 上一个符号" })
  vim.keymap.set("n", "}", "<cmd>AerialNext<CR>", { buffer = bufnr, silent = true, desc = "Aerial: 下一个符号" })
end

---------------------------------------------------------------------------
-- cmp 插入模式映射（由 cmp.lua 传给 cmp.setup）
---------------------------------------------------------------------------
function M.cmp_insert_mappings()
  local cmp = require("cmp")
  local luasnip = require("luasnip")

  return cmp.mapping.preset.insert({
    ["<C-k>"] = cmp.mapping.select_prev_item({ behavior = cmp.SelectBehavior.Select }),
    ["<C-j>"] = cmp.mapping.select_next_item({ behavior = cmp.SelectBehavior.Select }),
    ["<C-d>"] = cmp.mapping.scroll_docs(-4),
    ["<C-f>"] = cmp.mapping.scroll_docs(4),
    ["<C-e>"] = cmp.mapping.close(),
    ["<CR>"] = cmp.mapping.confirm({ select = true }),
    -- 菜单可见时只切换高亮，不直接插入；否则跳片段占位符；都没有则原始 Tab
    ["<Tab>"] = cmp.mapping(function(fallback)
      if cmp.visible() then
        cmp.select_next_item({ behavior = cmp.SelectBehavior.Select })
      elseif luasnip.expand_or_jumpable() then
        luasnip.expand_or_jump()
      else
        fallback()
      end
    end, { "i", "s" }),
    ["<S-Tab>"] = cmp.mapping(function(fallback)
      if cmp.visible() then
        cmp.select_prev_item({ behavior = cmp.SelectBehavior.Select })
      elseif luasnip.jumpable(-1) then
        luasnip.jump(-1)
      else
        fallback()
      end
    end, { "i", "s" }),
  })
end

---------------------------------------------------------------------------
-- cmp 命令行映射（/ ? 和 : 共用）
---------------------------------------------------------------------------
function M.cmp_cmdline_mappings()
  local cmp = require("cmp")

  return cmp.mapping.preset.cmdline({
    -- 命令行里 Tab/C-j/C-k 直接把候选写入输入行，Enter 只负责执行当前输入
    ["<C-k>"] = cmp.mapping.select_prev_item({ behavior = cmp.SelectBehavior.Insert }),
    ["<C-j>"] = cmp.mapping.select_next_item({ behavior = cmp.SelectBehavior.Insert }),
    ["<Tab>"] = cmp.mapping(function(fallback)
      if cmp.visible() then
        cmp.select_next_item({ behavior = cmp.SelectBehavior.Insert })
      else
        fallback()
      end
    end, { "c" }),
    ["<S-Tab>"] = cmp.mapping(function(fallback)
      if cmp.visible() then
        cmp.select_prev_item({ behavior = cmp.SelectBehavior.Insert })
      else
        fallback()
      end
    end, { "c" }),
    -- Esc 只关闭补全菜单，不退出命令行
    ["<Esc>"] = cmp.mapping(function(fallback)
      if cmp.visible() then
        cmp.abort()
      else
        fallback()
      end
    end, { "c" }),
    -- Enter 不选第一个候选，直接执行当前输入
    ["<CR>"] = cmp.mapping(function(fallback)
      if cmp.visible() then
        cmp.abort()
      end
      fallback()
    end, { "c" }),
    ["<C-y>"] = cmp.mapping.confirm({ select = true }),
    ["<C-l>"] = cmp.mapping.complete(),
  })
end

---------------------------------------------------------------------------
-- 首页按钮（由 ui.lua 传给 alpha）
---------------------------------------------------------------------------
function M.dashboard_buttons(dashboard)
  return {
    dashboard.button("f", "󰈞  Find file",  ":lua DLuffyTelescope.find_files()<CR>"),
    dashboard.button("n", "󰈔  New file",   ":enew <CR>"),
    dashboard.button("g", "󰊄  Find text",  ":lua DLuffyTelescope.live_grep()<CR>"),
    dashboard.button("p", "󰏖  Smart open", ":lua DLuffyTelescope.smart_open()<CR>"),
    dashboard.button("l", "󰒲  Lazy",       ":Lazy <CR>"),
    dashboard.button("m", "󱌣  Mason",      ":Mason <CR>"),
    dashboard.button("q", "󰈆  Quit",       ":qa <CR>"),
  }
end

return M
