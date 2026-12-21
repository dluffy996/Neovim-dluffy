--- 这个lua文件用于更改neovim自己的默认配置
--- 所有选项可以看目录下的options.md自行修改
--- @author DLuffy

local opt = vim.opt

opt.clipboard = "unnamedplus" --开启剪贴板共享
opt.completeopt = { "menu", "menuone", "noselect", "preview" } --补全菜单：不自动选中，Tab 才选择
opt.cursorline = true --高亮当前行
opt.expandtab = true --<Tab>键改变从填充制符表变空格
opt.ignorecase = true --忽略大小写
opt.incsearch = false --不自动跳转到搜索结果
opt.linebreak = true --分行时不拆单词
opt.list = true --显示制符表，行尾空格
opt.mouse = "a" --全部模式支持鼠标操作
-- 光标形状：普通=方块、插入=竖线、替换=下划线，并开启闪烁
opt.guicursor = "n-v-c:block-Cursor/lCursor,i-ci-ve:ver25-Cursor/lCursor,r-cr:hor20-Cursor/lCursor,o:hor50-Cursor/lCursor,a:blinkwait700-blinkoff400-blinkon250-Cursor/lCursor"
opt.smartcase = true --模式含大写时不忽略大小写
opt.softtabstop = 4 --开启了smarttab后非行首进行tab时为4
opt.shiftwidth = 4 --同上不过是行首
opt.splitright = true --垂直分割时新窗口在右边
opt.swapfile = false --不创建交换文件
opt.tabstop = 4 --设置制表符宽度
opt.termguicolors = true --启用真彩色
opt.undofile = true --保留文件撤销历史
opt.signcolumn = "yes:1" -- LSP/Git 图标出现时界面不左右跳动
opt.updatetime = 250 -- LSP 诊断和 CursorHold 更快响应
opt.timeoutlen = 300 -- 减少等待按键映射的时间
opt.pumheight = 20 -- 补全菜单最多显示 20 项
opt.wildmenu = false -- 命令行补全统一交给 cmp
opt.wildoptions = "" -- 关闭原生命令行 pum 候选

-- 使用 Treesitter 计算折叠范围
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("DLuffyTreesitterFolds", { clear = true }),
  callback = function()
    vim.wo.foldmethod = "expr"
    vim.wo.foldexpr = "v:lua.vim.treesitter.foldexpr()"
    vim.wo.foldlevel = 99
    vim.wo.foldenable = true
  end,
})
