# 使用指南

[新机部署](../README.zh-CN.md#新-mac-快速部署) · [安装选项](#安装选项) · [Zsh](#zsh) · [Yazi](#yazi) · [本机配置](#本机配置) · [维护与排错](maintenance.md)

## 安装选项

首次部署可按 [README](../README.zh-CN.md#新-mac-快速部署) 使用 HTTPS 克隆。如果已配置 GitHub SSH 密钥，也可以改用 `git clone git@github.com:Sniperqwer/dotfiles.git ~/dotfiles`。

在 `~/dotfiles` 下运行 [install.sh](../install.sh)。脚本先用 Homebrew 查询已安装的软件，再补装缺少的包。配置链接由 Stow 单独创建。自行管理依赖时可跳过脚本。

| 命令 | 用途 |
| --- | --- |
| `bash install.sh --all --dry-run` | 预览所有待安装项。也可单独用 `--dry-run` 预览命令行工具 |
| `bash install.sh` | 安装命令行工具，包括 Stow、Yazi、pngpaste 和 Neovim |
| `bash install.sh --cask` | 安装 Ghostty、WezTerm、Karabiner-Elements、Typora 和霞鹜文楷字体 |
| `bash install.sh --all` | 同时安装命令行工具、应用和字体 |
| `bash install.sh -h` 或 `bash install.sh --help` | 查看帮助 |

如果个别软件安装失败，脚本会继续安装其他软件，最后列出失败项。处理后可重新运行同一条命令。

## Zsh

确认 `~/.zshrc` 中有一行 `source "$HOME/.config/zsh/main.zsh"`，打开新终端后试试这些命令。

| 命令 | 效果 |
| --- | --- |
| `y ~/Downloads` | 用 Yazi 浏览下载目录。按 `q` 退出时，终端跟到最后浏览的目录。按 `Q` 则留在原处 |
| `git status --short \| ccp` | 在终端显示输出，同时复制到 macOS 剪贴板。单独运行 `ccp` 会提示用法 |
| `gc` | 进入 `~/.config` |
| `lg` | 打开 LazyGit。查看 Git 提交图用 `git lg` |
| `md README.md` | 用 Typora 打开文件 |

[main.zsh](../shared/zsh/main.zsh) 会去除 `PATH` 中的重复目录，优先查找 `~/.local/bin`、`/opt/homebrew/sbin` 和 `/opt/homebrew/bin`。自动建议、Starship、zoxide 和语法高亮只在相应脚本或命令可用时加载。

## Yazi

部署 `shared/` 后，在终端运行以下命令，安装 [package.toml](../shared/yazi/package.toml) 声明的 piper、rich-preview 和 toggle-pane 插件。

```bash
(cd ~/.config/yazi && ya pkg install)
```

在文件列表中，空格分隔的按键依次按下。[keymap.toml](../shared/yazi/keymap.toml) 只列出自定义按键，按 `F1` 可查看当前可用的全部快捷键。

| 按键 | 效果 |
| --- | --- |
| `Space` | 切换当前项的选中状态，再移到下一项 |
| `t` | 在当前目录新建标签页 |
| `c p` | 复制光标所在本地文件的内容，支持[常见文本格式及 PNG、JPEG、GIF、TIFF](../shared/yazi/plugins/copy-content.yazi/main.lua) |
| `e` | 用 Typora 打开光标所在的本地 `.md` 或 `.markdown` 文件 |
| `T` | 放大或还原预览窗格 |
| `Ctrl+V` | 把剪贴板图片保存到当前目录 |
| `g h`、`g c`、`g d` | 回到主目录、进入 `~/.config`、进入下载目录 |
| `g g`、`g f`、`g Space` | 跳到列表顶部、跟随符号链接、交互式切换目录 |

复制 `README`、`.editorconfig` 等**无扩展名的文件**时，`c p` 会根据 Yazi 检测到的 MIME 类型识别文本、JSON 和 XML。如果提示 `File type unavailable`，稍等片刻再试。

### 保存剪贴板图片

进入可写的本地目录，按 `Ctrl+V`。[粘贴插件](../shared/yazi/plugins/paste-image.yazi/main.lua) 需要 `pngpaste`，可单独运行 `brew install pngpaste` 安装。

1. 图片先按本地时间保存为 `YYYYMMDD-HHMMSS.png`。重名时自动追加 `_1`、`_2` 等后缀。
2. 重命名框会预填文件名。直接回车或取消都保留已保存的图片。按 `Ctrl+U` 清空后输入新名称，插件会自动补上 `.png`。

保存期间重复按 `Ctrl+V` 会被忽略。如果切换了目录或标签页，图片仍保存在原目录，沿用时间戳名称，插件不会弹窗或跳回原处。

### 设置目录书签

例如，想按 `g w` 跳到文稿目录，可以在 `~/dotfiles/local/yazi/local.lua` 中写入以下内容。首次创建后按[本机配置](#本机配置)中的步骤建立链接。

```lua
return {
  w = os.getenv("HOME") .. "/Documents",
}
```

可用字母为 `s w p r i j m n b k t u v x y z q`。新增书签只需在表里加一行。[书签插件](../shared/yazi/plugins/goto-bookmark.yazi/main.lua) 每次跳转时读取这张表，按到未配置的字母会弹出提示。

## 本机配置

`shared/` 用于跨机器共享。要修改已部署的文件，直接编辑仓库中的源文件，例如 `$EDITOR ~/dotfiles/shared/zsh/main.zsh`。程序下次加载时生效，无需重新运行 Stow。

`local/` 由 Git 忽略，首次克隆时不存在。按需创建即可。下表路径均相对于 `~/dotfiles`，Stow 将文件链接到 `~/.config/`。即使设置了 `XDG_CONFIG_HOME`，Zsh 仍从 `~/.config/zsh/local.zsh` 加载本机设置。

| 共享入口 | 本机文件 | 加载方式与用途 |
| --- | --- | --- |
| [Zsh](../shared/zsh/main.zsh) | `local/zsh/local.zsh` | 启动末尾用 `source` 加载本机 PATH、别名、代理或 Conda 初始化 |
| [Git](../shared/git/config) | `local/git/config.local` | 通过 `[include]` 读取本机的 `[user]` 姓名和邮箱 |
| [Ghostty](../shared/ghostty/config) | `local/ghostty/local.conf` | `config-file = ?local.conf` 可选加载背景图路径等设置 |
| [WezTerm](../shared/wezterm/wezterm.lua) | `local/wezterm/local.lua` | 返回修改配置的函数，例如 `return function(config) config.font_size = 18 end` |
| [Yazi](../shared/yazi/yazi.toml) | `local/yazi/local.lua` | 返回[目录书签](#设置目录书签)表 |
| [Karabiner-Elements](../shared/karabiner/karabiner.json) | 无 | 共享按键映射，包括互换 Caps Lock 和 Esc，将右 Shift 映射为 Caps Lock |
| [Starship](../shared/starship/starship.toml) | 无 | 共享提示符主题，由 Zsh 设置 `STARSHIP_CONFIG` |

将**本机 Git 姓名和邮箱**直接写入 `local/git/config.local`。没有 `~/.gitconfig` 时，`git config --global` 可能通过链接改写公开的 `shared/git/config`。本仓库的 [noreply 身份和钩子](../shared/git/dotfiles) 由 `~/dotfiles/.git/config` 单独引入，设置方法见[维护指南](maintenance.md)。

### 添加本机别名

如果只想在这台 Mac 上使用 `alias gs='cd ~/self/'`，把它写入本机的 Zsh 文件。

```bash
cd ~/dotfiles
mkdir -p local/zsh
$EDITOR local/zsh/local.zsh
```

`shared/` 和 `local/` 是两个独立的 Stow 包。首次创建或增删本机文件后，在 `~/dotfiles` 下先预览。

```bash
stow -nv -R --no-folding -t "$HOME/.config" local
```

确认没有[冲突](maintenance.md#处理部署冲突)后执行以下命令，再重新打开相应程序。

```bash
stow -v -R --no-folding -t "$HOME/.config" local
```
