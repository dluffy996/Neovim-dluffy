--- 自动格式化与自动保存（配置方式沿用 ~/下载/nvim-main/lua/autocmds.lua）
local group = vim.api.nvim_create_augroup("DLuffyFormatWrite", { clear = true })

-- 保存后自动格式化：C/C++/Lua 走 formatter.nvim；Java 单独交给 jdtls
-- .h/.hpp 属于 C/C++，所以一起交给 clang-format
vim.api.nvim_create_autocmd("BufWritePost", {
    group = group,
    pattern = { "*.c", "*.h", "*.cpp", "*.hpp", "*.lua" },
    command = "FormatWrite",
    desc = "保存后自动格式化 C/C++/Lua",
})

-- Java 用 jdtls 的 LSP 格式化：保存前执行，尊重项目的 Eclipse formatter 设置
vim.api.nvim_create_autocmd("BufWritePre", {
    group = group,
    pattern = "*.java",
    callback = function(args)
        local buf = args.buf
        local clients = vim.lsp.get_clients({ bufnr = buf, name = "jdtls" })
        if #clients == 0 then
            return
        end
        vim.lsp.buf.format({
            bufnr = buf,
            async = false,
            timeout_ms = 2000,
            filter = function(client)
                return client.name == "jdtls"
            end,
        })
    end,
    desc = "保存前用 jdtls 格式化 Java",
})

-- 离开插入模式时自动保存已修改的普通文件
vim.api.nvim_create_autocmd("InsertLeave", {
    group = group,
    pattern = "*",
    callback = function(args)
        local buf = args.buf
        if
            vim.bo[buf].buftype == ""
            and vim.bo[buf].modifiable
            and vim.bo[buf].modified
            and vim.api.nvim_buf_get_name(buf) ~= ""
        then
            vim.cmd("silent write")
        end
    end,
    desc = "离开插入模式时自动保存",
})
