# Neovim 配置

基于 **lazy.nvim** 的个人 Neovim 配置，主题为 `rose-pine-moon`。所有快捷键集中在 `lua/config/keymaps.lua`，插件配置在 `lua/plugins/`。

## 环境要求

- **Neovim ≥ 0.12**（`nvim-treesitter` `main` 分支要求）
- 基础工具：`git`、`ripgrep (rg)`、`tree-sitter` CLI ≥ 0.26.1、Nerd Font
- 语言与调试：`lua-language-server`、`clangd`、JDK 17+ / `jdtls`、`lldb-dap`、`java-debug`（或 Mason 的 `java-debug-adapter`）
- 可选：`clang-format`、`stylua`、`clang` / `clang++`、`javac` / `java`、`lua` / `luajit`

Mason 的 `ensure_installed` 默认为空，语言服务器优先使用系统 `PATH`。

## 目录结构

```text
~/.config/nvim
├── init.lua                 # 入口：lazy → options → keymaps → autocmds
├── lazy-lock.json           # 插件版本锁定
├── snippets/                # 自定义 LuaSnip 片段
└── lua/
    ├── config/
    │   ├── lazy.lua         # lazy.nvim 引导与 leader
    │   ├── options.lua      # 编辑器选项与 Treesitter 折叠
    │   ├── keymaps.lua      # 全部快捷键（唯一改键入口）
    │   ├── autocmds.lua     # 保存格式化与自动保存
    │   ├── run.lua          # F6 编译运行（Java / C / C++ / Lua）
    │   └── options.md       # 选项中文参考
    └── plugins/
        ├── ui.lua           # 主题、alpha 首页、cokeline、lualine、notify / noice
        ├── navigation.lua   # nvim-tree、Telescope、smart-open、todo-comments
        ├── editor.lua       # 行号、rainbow、autopairs、Comment、formatter、aerial、trouble、toggleterm、which-key、Trans
        ├── treesitter.lua   # 语法高亮与解析器
        ├── lsp.lua          # nvim-lspconfig、Mason、lua_ls / clangd、lazydev
        ├── java.lua         # nvim-jdtls（Java LSP + DAP）
        ├── dap.lua          # 调试（LLDB / OSV）
        └── cmp.lua          # nvim-cmp 与 LuaSnip
```

## 常用快捷键

`<Space>` 为 leader，按 `<Space>?` 可用 which-key 查看当前缓冲区映射。

### 文件与界面

| 按键 | 功能 |
|---|---|
| `<Space>e` | 切换文件树 |
| `<Space>a` | 切换代码大纲（Aerial），`{` / `}` 跳转上下符号 |
| `<Space>mm` | 切换 minimap（`mf` 聚焦、`ms` 换侧、`mr` 刷新） |
| `<Space>t` / `<Space>g` | 查找文件 / 全局搜索（含隐藏文件） |
| `<Space>s` / `<Space>b` | 智能打开最近文件 / 切换缓冲区 |
| `<Space>r` / `<Space>h` | 恢复上次搜索 / 查找帮助 |
| `<Space>dt` | 查找 TODO |
| `<Space>q` | 关闭当前缓冲区 |
| `<Space>ah` | 回到 alpha 首页 |
| `Ctrl+\` | 切换内置终端 |

### 编码与诊断

| 按键 | 功能 |
|---|---|
| `gd` / `K` | 跳转定义 / 悬停文档 |
| `<Space>fr` | 查找引用 |
| `<Space>cr` / `<Space>ca` | 重命名符号 / 代码操作 |
| `<Space>cs` / `<Space>cf` | 函数签名 / 手动格式化 |
| `]d` / `[d` / `<Space>de` | 下一个诊断 / 上一个诊断 / 诊断详情浮窗 |
| `<Space>xx` / `<Space>xX` | 全部诊断 / 当前缓冲区诊断 |
| `<Space>xq` / `<Space>xl` | Quickfix / Location 列表 |
| `gcc` / `gbc` / `gc` | 行注释 / 块注释 / 选区注释 |
| `mm` / `mk` / `mi` | 翻译选区 / 朗读翻译 / 输入翻译 |
| `Ctrl+l` | 插入模式手动触发补全 |

### 运行与调试

| 按键 | 功能 |
|---|---|
| `F6` | 编译并运行当前文件 / 项目（Java / C / C++ / Lua） |
| `F5` / `<Space>dc` | 开始或继续调试（C/C++ 需 `-g -O0` 编译） |
| `F10` / `F11` / `F12` | 单步跳过 / 进入 / 退出（备用：`<Space>do` / `di` / `dO`） |
| `<Space>db` / `<Space>dB` | 切换断点 / 条件断点 |
| `<Space>du` / `<Space>dr` / `<Space>dl` | 切换调试 UI / 打开 REPL / 重跑上次 |

## 常用维护命令

```vim
:Lazy sync       " 安装 / 更新插件
:Lazy restore    " 按 lazy-lock.json 恢复版本
:Lazy clean      " 清理已移除插件
:TSUpdate        " 更新 Treesitter 解析器
:checkhealth     " 检查依赖与健康状态
```
