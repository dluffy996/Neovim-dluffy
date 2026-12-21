-- 界面层：主题、启动页、缓冲区栏、状态栏、通知与命令行
return {
    -- 主题
    {
        "rose-pine/neovim",
        config = function()
            vim.cmd.colorscheme("rose-pine-moon")

            -- 光标高对比：底色取 Normal 背景，光标色取诊断错误色，随主题自动变化
            local normal = vim.api.nvim_get_hl(0, { name = "Normal" })
            local error_hl = vim.api.nvim_get_hl(0, { name = "DiagnosticError" })
            vim.api.nvim_set_hl(0, "Cursor", {
                fg = normal.bg or "#faf4ed",
                bg = error_hl.fg or "#b4637a",
            })
            vim.api.nvim_set_hl(0, "lCursor", { link = "Cursor" })
            vim.api.nvim_set_hl(0, "TermCursor", { link = "Cursor" })
            vim.api.nvim_set_hl(0, "CursorIM", { link = "Cursor" })
        end,
    },

    -- 启动页（按钮定义在 config/keymaps.lua）
    {
        "goolord/alpha-nvim",
        config = function()
            local alpha = require("alpha")
            local dashboard = require("alpha.themes.dashboard")

            local function setup_highlight_groups()
                vim.api.nvim_set_hl(0, "AlphaHeader1", { fg = "#ff6b6b", bold = true })
                vim.api.nvim_set_hl(0, "AlphaHeader2", { fg = "#4ecdc4", bold = true })
                vim.api.nvim_set_hl(0, "AlphaQuote", { fg = "#a8a8a8", italic = true })
                vim.api.nvim_set_hl(0, "AlphaButtons", { fg = "#74b9ff", bold = true })
            end

            setup_highlight_groups()

            dashboard.section.header.val = {
                "",
                "",
                "                   ███╗   ██╗███████╗ ██████╗ ██╗   ██╗██╗███╗   ███╗",
                "                   ████╗  ██║██╔════╝██╔═══██╗██║   ██║██║████╗ ████║",
                "                   ██╔██╗ ██║█████╗  ██║   ██║██║   ██║██║██╔████╔██║",
                "                   ██║╚██╗██║██╔══╝  ██║   ██║╚██╗ ██╔╝██║██║╚██╔╝██║",
                "                   ██║ ╚████║███████╗╚██████╔╝ ╚████╔╝ ██║██║ ╚═╝ ██║",
                "                   ╚═╝  ╚═══╝╚══════╝ ╚═════╝   ╚═══╝  ╚═╝╚═╝     ╚═╝",
                "",
                "",
                "                           🚀 Ready to code with style! 🚀",
                "",
                "",
                "    ████████████████████████████████████████████████████████████████████████████",
                "",
                "",
            }

            dashboard.section.header.opts.hl = "AlphaHeader1"
            dashboard.section.buttons.val = require("config.keymaps").dashboard_buttons(dashboard)
            dashboard.section.buttons.opts.hl = "AlphaButtons"
            dashboard.section.buttons.opts.hl_shortcut = "AlphaHeader2"

            dashboard.config.layout = {
                dashboard.section.header,
                { type = "padding", val = 2 },
                dashboard.section.buttons,
                { type = "padding", val = 2 },
                dashboard.section.footer,
            }

            -- 处理 Lazy 窗口冲突
            if vim.o.filetype == "lazy" then
                vim.cmd.close()
                vim.api.nvim_create_autocmd("User", {
                    once = true,
                    pattern = "AlphaReady",
                    callback = function()
                        require("lazy").show()
                    end,
                })
            end

            alpha.setup(dashboard.config)

            -- 动态更新 footer
            vim.api.nvim_create_autocmd("User", {
                once = true,
                pattern = "LazyVimStarted",
                callback = function()
                    local stats = require("lazy").stats()
                    local ms = (math.floor(stats.startuptime * 100 + 0.5) / 100)

                    dashboard.section.footer.val = {
                        "",
                        "    ═══════════════════════════════════════════════════════════════════════════",
                        "",
                        "       " .. os.date("󰃰 %Y年%b%d日") .. "     " .. os.date("🕐 %H:%M:%S"),
                        "       ⚡ Loaded " .. stats.loaded .. "/" .. stats.count .. " plugins in " .. ms .. "ms",
                        "       🎯 " .. vim.version().major .. "." .. vim.version().minor .. "." .. vim.version().patch .. " • 💻 " .. vim.loop.os_uname().sysname,
                        "",
                        "    ═══════════════════════════════════════════════════════════════════════════",
                        "",
                    }

                    dashboard.section.footer.opts.hl = "AlphaQuote"
                    pcall(vim.cmd.AlphaRedraw)
                end,
            })

            -- 启动时显示欢迎消息
            vim.api.nvim_create_autocmd("User", {
                pattern = "AlphaReady",
                callback = function()
                    vim.defer_fn(function()
                        if vim.bo.filetype == "alpha" then
                            vim.notify("🎉 Welcome back to Neovim!", vim.log.levels.INFO, {
                                title = "Dashboard",
                                timeout = 2000,
                            })
                        end
                    end, 500)
                end,
            })
        end,
    },

    -- 顶部缓冲区栏
    {
        "willothy/nvim-cokeline",
        dependencies = {
            "nvim-lua/plenary.nvim",
            "nvim-tree/nvim-web-devicons",
        },
        config = function()
            local cokeline = require("cokeline")
            local get_hl_attr = require("cokeline.hlgroups").get_hl_attr

            local function get_color(group, attr, fallback)
                local color = get_hl_attr(group, attr)
                return color or (fallback and get_hl_attr(fallback, attr))
            end

            local editor_bg = function() return get_color("Normal", "bg") end
            local sidebar_bg = function() return get_color("NvimTreeNormal", "bg", "Normal") end

            local focused_fg = function() return get_color("Normal", "fg") end
            local focused_bg = function() return get_color("Visual", "bg") end
            local unfocused_fg = function() return get_color("Comment", "fg") end
            local unfocused_bg = function() return get_color("TabLineFill", "bg", "Normal") end

            local pick_fg = "#ffffff"
            local pick_bg = "#e32636"

            cokeline.setup({
                sidebar = {
                    filetype = { "NvimTree", "neo-tree" },
                    components = {
                        {
                            text = "",
                            fg = unfocused_fg,
                            bg = sidebar_bg,
                        },
                        {
                            text = function(buf) return " " .. buf.filetype .. " " end,
                            fg = unfocused_fg,
                            bg = sidebar_bg,
                            bold = true,
                        },
                    },
                },
                components = {
                    {
                        text = "",
                        fg = function(buffer)
                            return buffer.is_focused and focused_bg() or unfocused_bg()
                        end,
                        bg = editor_bg,
                    },
                    {
                        text = function(buffer)
                            return " " .. buffer.devicon.icon .. " "
                        end,
                        fg = function(buffer)
                            return buffer.devicon.color
                        end,
                        bg = function(buffer)
                            return buffer.is_focused and focused_bg() or unfocused_bg()
                        end,
                    },
                    {
                        text = function(buffer)
                            return buffer.unique_prefix .. buffer.filename
                        end,
                        fg = focused_fg,
                        bg = function(buffer)
                            return buffer.is_focused and focused_bg() or unfocused_bg()
                        end,
                        bold = function(buffer)
                            return buffer.is_focused
                        end,
                        on_drag = cokeline.move_buffer,
                    },
                    {
                        text = function(buffer)
                            return buffer.is_modified and " ●" or ""
                        end,
                        fg = focused_fg,
                        bg = function(buffer)
                            return buffer.is_focused and focused_bg() or unfocused_bg()
                        end,
                    },
                    {
                        text = " ",
                        bg = function(buffer)
                            return buffer.is_focused and focused_bg() or unfocused_bg()
                        end,
                    },
                    {
                        text = "",
                        on_click = function(_, _, _, _, buffer)
                            buffer:delete()
                        end,
                        fg = focused_fg,
                        bg = function(buffer)
                            return buffer.is_focused and focused_bg() or unfocused_bg()
                        end,
                        pick = {
                            fg = pick_fg,
                            bg = pick_bg,
                            bold = true,
                        },
                    },
                    {
                        text = "",
                        fg = function(buffer)
                            return buffer.is_focused and focused_bg() or unfocused_bg()
                        end,
                        bg = editor_bg,
                    },
                    {
                        text = " ",
                        bg = editor_bg,
                    },
                },
            })
        end,
    },

    -- 底部状态栏
    {
        "nvim-lualine/lualine.nvim",
        dependencies = { "nvim-tree/nvim-web-devicons" },
        config = function()
            local colors = {
                white = "#c6c6c6",
                error = "#ff5189",
                warn = "#f0c674",
                info = "#0db9d7",
                hint = "#10b981",
            }

            require("lualine").setup({
                options = {
                    icons_enabled = true,
                    theme = "auto",
                    component_separators = "",
                    section_separators = { left = "", right = "" },
                },
                sections = {
                    lualine_a = {
                        { "mode", separator = { left = "" }, right_padding = 2 },
                    },
                    lualine_b = {
                        { "branch", icon = "" },
                        { "filename", icon = "" },
                    },
                    lualine_c = { "%=" },
                    lualine_x = {
                        {
                            "diagnostics",
                            sources = { "nvim_diagnostic", "nvim_lsp" },
                            sections = { "error", "warn", "info", "hint" },
                            diagnostics_color = {
                                error = { fg = colors.error },
                                warn = { fg = colors.warn },
                                info = { fg = colors.info },
                                hint = { fg = colors.hint },
                            },
                            symbols = {
                                error = " ",
                                warn = " ",
                                info = " ",
                                hint = "💡",
                            },
                            colored = true,
                            update_in_insert = true,
                            always_visible = false,
                        },
                        {
                            function()
                                local msg = "No Active Lsp"
                                local clients = vim.lsp.get_clients({ bufnr = 0 })
                                if next(clients) == nil then
                                    return msg
                                end
                                local client_names = {}
                                for _, client in ipairs(clients) do
                                    table.insert(client_names, client.name)
                                end
                                return table.concat(client_names, ", ")
                            end,
                            icon = " ",
                            color = { fg = colors.white, gui = "bold" },
                        },
                    },
                    lualine_y = {
                        { "filetype", icon = "" },
                        { "progress", icon = "" },
                    },
                    lualine_z = {
                        { "location", icon = "", separator = { right = "" }, left_padding = 2 },
                    },
                },
                inactive_sections = {
                    lualine_a = { "filename" },
                    lualine_b = {},
                    lualine_c = {},
                    lualine_x = {},
                    lualine_y = {},
                    lualine_z = { "location" },
                },
            })

            vim.api.nvim_create_augroup("LualineDiagnostics", { clear = true })
            vim.api.nvim_create_autocmd({ "DiagnosticChanged", "LspAttach", "LspDetach" }, {
                group = "LualineDiagnostics",
                callback = function()
                    require("lualine").refresh()
                end,
            })
        end,
    },

    -- 通知与命令行
    {
        "rcarriga/nvim-notify",
        config = function()
            require("notify").setup({
                render = "compact",
                stages = "slide",
                top_down = false,
                background_colour = "#F5F5F5",
            })
            vim.notify = require("notify")
        end,
    },
    {
        "folke/noice.nvim",
        event = "VeryLazy",
        dependencies = { "MunifTanjim/nui.nvim", "rcarriga/nvim-notify" },
        config = function()
            require("noice").setup({
                lsp = {
                    override = {
                        ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
                        ["vim.lsp.util.stylize_markdown"] = true,
                        ["cmp.entry.get_documentation"] = true,
                    },
                },
                presets = {
                    bottom_search = true,
                    command_palette = true,
                    long_message_to_split = true,
                },
                routes = {
                    {
                        filter = {
                            event = "msg_show",
                            kind = "",
                            find = "written",
                        },
                        opts = { skip = true },
                    },
                },
            })
        end,
    },
}
