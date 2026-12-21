-- LSP 配置：诊断样式、通用快捷键、Mason 管理器、lazydev
-- 目前启用 Lua (lua_ls)、C/C++ (clangd)；Java 由 java.lua 的 nvim-jdtls 启动（为了 DAP 集成）
return {
    {
        "neovim/nvim-lspconfig",
        dependencies = {
            "hrsh7th/cmp-nvim-lsp",
            {
                "williamboman/mason.nvim",
                config = function()
                    require("mason").setup({
                        ui = { border = "rounded" },
                    })
                end,
            },
            {
                "williamboman/mason-lspconfig.nvim",
                config = function()
                    require("mason-lspconfig").setup({
                        ensure_installed = {}, -- 不自动安装；以后需要时把 server 名加进来
                        automatic_enable = false, -- 服务器仍由下方 servers 表统一 setup
                    })
                end,
            },
        },
        config = function()
            local capabilities = require("cmp_nvim_lsp").default_capabilities()
            -- 关闭 LSP 语义高亮（semantic tokens），代码高亮交给 Treesitter
            capabilities.textDocument.semanticTokens = nil
            local diagnostics = vim.diagnostic

            -------------------------------------------------------------------
            -- 诊断显示
            -------------------------------------------------------------------
            local severity_icons = {
                [diagnostics.severity.ERROR] = "●",
                [diagnostics.severity.WARN] = "●",
                [diagnostics.severity.INFO] = "●",
                [diagnostics.severity.HINT] = "●",
            }

            diagnostics.config({
                signs = { text = severity_icons },
                virtual_text = {
                    severity = { min = diagnostics.severity.HINT },
                    source = "if_many",
                    spacing = 2,
                    prefix = function(diagnostic)
                        return severity_icons[diagnostic.severity]
                    end,
                    format = function(diagnostic)
                        return string.format(" %s", diagnostic.message)
                    end,
                },
                underline = true,
                update_in_insert = true,
                severity_sort = true,
                float = {
                    border = "rounded",
                    source = "always",
                    header = "",
                    prefix = function(diag)
                        return severity_icons[diag.severity]
                    end,
                },
            })

            -- 光标停留时弹出诊断浮窗
            vim.api.nvim_create_autocmd("CursorHold", {
                group = vim.api.nvim_create_augroup("DLuffyLspDiagnosticsFloat", { clear = true }),
                callback = function()
                    if vim.fn.pumvisible() == 0 then
                        diagnostics.open_float(nil, { focusable = false })
                    end
                end,
            })

            -- 所有 LSP 浮窗统一圆角边框
            local orig_open_floating_preview = vim.lsp.util.open_floating_preview
            function vim.lsp.util.open_floating_preview(contents, syntax, opts, ...)
                opts = opts or {}
                opts.border = opts.border or "rounded"
                return orig_open_floating_preview(contents, syntax, opts, ...)
            end

            -------------------------------------------------------------------
            -- 通用 on_attach：快捷键与文档高亮
            -------------------------------------------------------------------
            local function on_attach(client, bufnr)
                if client.server_capabilities.completionProvider then
                    vim.bo[bufnr].omnifunc = "v:lua.vim.lsp.omnifunc"
                end

                require("config.keymaps").lsp_on_attach(client, bufnr)

                if client.server_capabilities.documentHighlightProvider then
                    local group = vim.api.nvim_create_augroup("DLuffyLspHighlight" .. bufnr, { clear = true })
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

            -------------------------------------------------------------------
            -- 语言服务器注册表：在这里加条目即可启用对应语言
            -- 服务器可执行文件从本机 PATH 查找，不经 Mason 安装
            -- jdtls 不在这里：Java 由 java.lua 的 nvim-jdtls 启动
            -------------------------------------------------------------------
            local servers = {
                lua_ls = { -- Lua / 本配置自身，Neovim API 由 lazydev 注入
                    settings = {
                        Lua = {
                            runtime = { version = "LuaJIT" },
                            diagnostics = { globals = { "vim" } },
                            workspace = { checkThirdParty = false },
                            telemetry = { enable = false },
                        },
                    },
                },
                clangd = {}, -- C / C++
            }

            -- 使用 Neovim 0.11+ 原生 API，避免 require("lspconfig") 的弃用警告
            for server, opts in pairs(servers) do
                vim.lsp.config(server, vim.tbl_deep_extend("force", {
                    capabilities = capabilities,
                    on_attach = on_attach,
                }, opts or {}))
            end

            vim.lsp.enable(vim.tbl_keys(servers))
        end,
    },

    -- Lua 语言服务器增强：让 lua_ls 识别 Neovim API、运行时和插件模块
    {
        "folke/lazydev.nvim",
        ft = "lua",
        opts = {
            library = {
                { path = "${3rd}/luv/library", words = { "vim%.uv" } },
            },
        },
    },
}
