--- 文件与搜索：nvim-tree + Telescope（含 smart-open、todo-comments）
--- _G.DLuffyTelescope 定义在 spec 顶层，保证首页按钮直接按 f/g/p 时函数已存在
local pickers = {}

local ignore_patterns = {
    "node_modules",
    ".git",
    ".next",
    ".lock",
    "package-lock.json",
    "%.jpg",
    "%.jpeg",
    "%.png",
    "%.PNG",
    "%.JPEG",
    "%.JPG",
}

local function picker_opts()
    return {
        no_ignore = true,
        hidden = true,
        file_ignore_patterns = ignore_patterns,
    }
end

function pickers.find_files()
    require("telescope.builtin").find_files(picker_opts())
end

function pickers.live_grep()
    require("telescope.builtin").live_grep(picker_opts())
end

function pickers.smart_open()
    local telescope = require("telescope")
    pcall(telescope.load_extension, "smart_open")
    telescope.extensions.smart_open.smart_open()
end

_G.DLuffyTelescope = pickers

return {
    -- 文件树（快捷键在 config/keymaps.lua）
    {
        "nvim-tree/nvim-tree.lua",
        version = "*",
        dependencies = {
            "nvim-tree/nvim-web-devicons",
        },
        config = function()
            local api = require("nvim-tree.api")

            local function on_attach(bufnr)
                require("config.keymaps").nvim_tree_on_attach(bufnr)
            end

            require("nvim-tree").setup({
                sync_root_with_cwd = true,
                update_focused_file = {
                    enable = true,
                    update_root = true,
                },
                filters = {
                    dotfiles = false,
                },
                view = {
                    side = "left",
                    width = 30,
                },
                on_attach = on_attach,
            })

            -- 在 NvimTree 中新建文件后自动打开它
            api.events.subscribe(api.events.Event.FileCreated, function(data)
                if vim.fn.filereadable(data.fname) == 1 then
                    vim.schedule(function()
                        api.node.open.edit(nil, { focus = true })
                    end)
                end
            end)
        end,
    },

    -- 模糊搜索
    {
        "nvim-telescope/telescope.nvim",
        event = "VeryLazy",
        dependencies = {
            "nvim-lua/plenary.nvim",
            "nvim-tree/nvim-web-devicons",
            {
                "danielfalk/smart-open.nvim",
                branch = "0.2.x",
                dependencies = {
                    "kkharji/sqlite.lua",
                },
            },
            {
                "folke/todo-comments.nvim",
                dependencies = { "nvim-lua/plenary.nvim" },
                opts = {},
            },
        },
        config = function()
            local telescope = require("telescope")

            telescope.setup({})
            pcall(telescope.load_extension, "smart_open")

            -- 离开 Telescope 提示窗口时退出插入模式
            vim.api.nvim_create_autocmd("WinLeave", {
                group = vim.api.nvim_create_augroup("DLuffyTelescopeLeavePrompt", { clear = true }),
                callback = function()
                    if vim.bo.filetype == "TelescopePrompt" and vim.fn.mode() == "i" then
                        vim.api.nvim_feedkeys(
                            vim.api.nvim_replace_termcodes("<Esc>", true, false, true),
                            "i",
                            false
                        )
                    end
                end,
            })
        end,
    },
}
