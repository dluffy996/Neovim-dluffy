-- nvim-cmp 补全与 LuaSnip 代码片段
-- 快捷键统一在 config/keymaps.lua
return {
    -- 代码片段引擎
    {
        "L3MON4D3/LuaSnip",
        version = "v2.*",
        lazy = true,
        dependencies = {
            "rafamadriz/friendly-snippets",
        },
        config = function()
            require("luasnip.loaders.from_vscode").lazy_load()

            -- 自定义 Lua 片段目录存在时自动加载
            local snippet_dir = vim.fn.stdpath("config") .. "/snippets"
            if (vim.uv or vim.loop).fs_stat(snippet_dir) then
                require("luasnip.loaders.from_lua").load({ paths = { snippet_dir } })
            end
        end,
    },

    -- 通用补全
    {
        "hrsh7th/nvim-cmp",
        event = { "InsertEnter", "CmdlineEnter" },
        dependencies = {
            "hrsh7th/cmp-nvim-lsp",
            "hrsh7th/cmp-nvim-lua",
            "hrsh7th/cmp-buffer",
            "hrsh7th/cmp-path",
            "hrsh7th/cmp-cmdline",
            "L3MON4D3/LuaSnip",
            "saadparwaiz1/cmp_luasnip",
            "onsails/lspkind-nvim",
        },
        config = function()
            local cmp = require("cmp")
            local luasnip = require("luasnip")
            local lspkind = require("lspkind")
            local keymaps = require("config.keymaps")

            cmp.setup({
                preselect = cmp.PreselectMode.None,
                completion = {
                    autocomplete = {
                        require("cmp.types").cmp.TriggerEvent.TextChanged,
                        require("cmp.types").cmp.TriggerEvent.InsertEnter,
                    },
                    -- 引用 lua/config/options.lua 里的 completeopt，两边只维护一份
                    completeopt = table.concat(vim.opt.completeopt:get(), ","),
                },

                snippet = {
                    expand = function(args)
                        luasnip.lsp_expand(args.body)
                    end,
                },

                mapping = keymaps.cmp_insert_mappings(),

                sources = cmp.config.sources({
                    { name = "nvim_lsp" },
                    { name = "luasnip" },
                    { name = "nvim_lua" },
                    { name = "path" },
                }, {
                    { name = "buffer", keyword_length = 3 },
                }),

                formatting = {
                    fields = { cmp.ItemField.Menu, cmp.ItemField.Abbr, cmp.ItemField.Kind },
                    format = lspkind.cmp_format({
                        mode = "symbol_text",
                        maxwidth = 50,
                        ellipsis_char = "...",
                        menu = {
                            nvim_lsp = "[LSP]",
                            luasnip = "[SNIP]",
                            nvim_lua = "[LUA]",
                            buffer = "[BUF]",
                            path = "[PATH]",
                        },
                    }),
                },

                window = {
                    completion = cmp.config.window.bordered(),
                    documentation = cmp.config.window.bordered(),
                },
            })

            -- 搜索命令行（/ ?）：补全当前缓冲区内容
            cmp.setup.cmdline({ "/", "?" }, {
                mapping = keymaps.cmp_cmdline_mappings(),
                sources = cmp.config.sources({
                    { name = "buffer" },
                }, {
                    { name = "path" },
                }),
            })

            -- 命令行（:）：补全命令与路径
            cmp.setup.cmdline(":", {
                mapping = keymaps.cmp_cmdline_mappings(),
                sources = cmp.config.sources({
                    { name = "cmdline" },
                }, {
                    { name = "path" },
                }),
            })

            -- nvim-autopairs 与 cmp 的回车联动，避免两者抢 <CR>
            local ok, cmp_autopairs = pcall(require, "nvim-autopairs.completion.cmp")
            if ok then
                cmp.event:on("confirm_done", cmp_autopairs.on_confirm_done())
            end

            -- LSP 在插入模式中途 attach 时补一次触发，避免只能手动 <C-l>
            vim.api.nvim_create_autocmd("LspAttach", {
                callback = function()
                    if vim.api.nvim_get_mode().mode:sub(1, 1) == "i" then
                        vim.schedule(function()
                            require("cmp").complete()
                        end)
                    end
                end,
            })
        end,
    },
}
