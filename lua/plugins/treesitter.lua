return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    commit = "d3b72927d068ca6d30a7e2abf2eea660a14414a9",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      if vim.fn.has("nvim-0.12") == 0 then
        vim.notify(
          "nvim-treesitter main requires Neovim 0.12 or newer",
          vim.log.levels.ERROR
        )
        return
      end

      local local_bin = vim.fs.joinpath(vim.fn.expand("~"), ".local", "bin")
      local local_cli = vim.fs.joinpath(local_bin, "tree-sitter")
      if vim.fn.executable("tree-sitter") ~= 1 and vim.uv.fs_stat(local_cli) then
        vim.env.PATH = local_bin .. ":" .. vim.env.PATH
      end

      local cli_ready = vim.fn.executable("tree-sitter") == 1
      if cli_ready then
        local cli_version = vim.version.parse(vim.trim(vim.fn.system({ "tree-sitter", "--version" })))
        cli_ready = cli_version ~= nil and vim.version.ge(cli_version, { 0, 26, 1 })
      end

      if not cli_ready then
        vim.notify(
          "tree-sitter CLI 0.26.1 or newer is required to install parsers",
          vim.log.levels.ERROR
        )
      end

      local treesitter = require("nvim-treesitter")
      treesitter.setup()

      if cli_ready then
        treesitter.install({
          "bash",
          "c",
          "cpp",
          "css",
          "go",
          "html",
          "java",
          "javascript",
          "json",
          "lua",
          "markdown",
          "markdown_inline",
          "python",
          "query",
          "regex",
          "rust",
          "toml",
          "tsx",
          "typescript",
          "vim",
          "vimdoc",
          "yaml",
        })
      end

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("DLuffyTreesitterStart", { clear = true }),
        callback = function()
          pcall(vim.treesitter.start, 0)
        end,
      })
    end,
  },
}
