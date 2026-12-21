return {
    -- 行号：按模式在绝对/相对行号间切换
    {
        "shrynx/line-numbers.nvim",
        opts = {},
    },
    {
        "HiPhish/rainbow-delimiters.nvim",
    },
    {
        "windwp/nvim-autopairs",
        event = "InsertEnter",
        config = true,
    },
    -- 注释：gcc 当前行、gbc 块注释、gc 选区/动作；Lua/C/C++/Java 用各自 commentstring
    {
        "numToStr/Comment.nvim",
        event = { "BufReadPre", "BufNewFile" },
        opts = {},
    },
    -- 格式化：C/C++/Lua 走 formatter.nvim；Java 在 config/autocmds.lua 里交给 jdtls
    {
        "mhartington/formatter.nvim",
        cmd = { "Format", "FormatWrite", "FormatWriteLock" },
        config = function()
            local cache_dir = vim.fn.stdpath("cache") .. "/formatter"

            -- 缓存一份 4 空格的 clang-format 配置，避免依赖项目里的 .clang-format
            local function clang_cfg()
                local cfg = cache_dir .. "/.clang-format"
                vim.fn.mkdir(cache_dir, "p")
                if vim.fn.filereadable(cfg) == 0 then
                    vim.fn.writefile({
                        "BasedOnStyle: LLVM",
                        "IndentWidth: 4",
                        "UseTab: Never",
                    }, cfg)
                end
                return cfg
            end

            -- c/cpp 共用 clang-format，用 assume-filename 让它识别语言并找到缓存配置
            local function clang(lang)
                return function()
                    clang_cfg()
                    return {
                        exe = "clang-format",
                        args = {
                            "--style=file",
                            "--assume-filename=" .. cache_dir .. "/Buffer." .. lang,
                        },
                        stdin = true,
                    }
                end
            end

            require("formatter").setup({
                filetype = {
                    c = { clang("c") },
                    cpp = { clang("cpp") },
                    lua = {
                        function()
                            return {
                                exe = "stylua",
                                args = {
                                    "--indent-type",
                                    "Spaces",
                                    "--indent-width",
                                    "4",
                                    "-",
                                },
                                stdin = true,
                            }
                        end,
                    },
                },
            })
        end,
    },
    -- 代码大纲（快捷键在 config/keymaps.lua）
    {
        "stevearc/aerial.nvim",
        dependencies = {
            "nvim-treesitter/nvim-treesitter",
            "nvim-tree/nvim-web-devicons",
        },
        config = function()
            require("aerial").setup({
                on_attach = function(bufnr)
                    require("config.keymaps").aerial_on_attach(bufnr)
                end,
            })
        end,
    },
    -- 诊断/Quickfix 列表（快捷键在 config/keymaps.lua）
    {
        "folke/trouble.nvim",
        dependencies = { "nvim-tree/nvim-web-devicons" },
        cmd = "Trouble",
        opts = {},
    },
    -- 内置终端（Ctrl+\ 的映射在 config/keymaps.lua）
    {
        "akinsho/toggleterm.nvim",
        version = "*",
        opts = {
            direction = "horizontal",
            hide_numbers = true,
            start_in_insert = true,
            persist_mode = true,
            close_on_exit = true,
        },
    },
    {
        "folke/which-key.nvim",
        event = "VeryLazy",
        opts = {},
    },
    {
        "JuanZoran/Trans.nvim",
        build = function()
            require("Trans").install()
        end,
        cmd = { "Translate", "TransPlay", "TranslateInput" },
        dependencies = { "kkharji/sqlite.lua" },
        opts = {},
    },
    {
        "nvim-mini/mini.map",
        version = false,

        config = function()
            require("mini.map").setup()
        end,
    },
}
