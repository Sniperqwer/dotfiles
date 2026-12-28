[![en](https://img.shields.io/badge/lang-English-blue.svg)](README.md)
[![zh-CN](https://img.shields.io/badge/lang-中文-red.svg)](README.zh-CN.md)

# dotfiles

用 [GNU Stow](https://www.gnu.org/software/stow/) 管理的 macOS 个人配置。

- [`shared/`](shared/) 存放通用配置，通过 Git 在多台 Mac 间同步。
- [`local/`](docs/usage.md#本机配置) 按需创建，存放本机的 Git 身份、代理等设置，默认由 Git 忽略。

## 新 Mac 快速部署

已部署旧版的机器，请在 **`git pull` 前**完成[已有克隆的迁移](docs/maintenance.md#已有克隆的迁移)。

先安装 [Homebrew](https://brew.sh/)。请克隆到 `~/dotfiles`，提交钩子会检查这个路径。

[install.sh](install.sh) 默认安装 Stow 等命令行工具。加上 [`--all`](docs/usage.md#安装选项) 可以一并安装应用和字体。自行管理依赖时可跳过脚本。

```bash
git clone https://github.com/Sniperqwer/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash install.sh
mkdir -p "$HOME/.config"
stow -nv --no-folding -t "$HOME/.config" shared
```

最后一行只预览链接到 `~/.config/` 的文件。继续前请[检查 Git 配置](docs/maintenance.md#部署前检查-git)，并[备份冲突文件](docs/maintenance.md#处理部署冲突)。

确认后部署配置，并仅为当前克隆启用[公开 Git 身份](shared/git/identity-personal)和提交钩子。

```bash
(
  set -e
  cd ~/dotfiles
  stow -v --no-folding -t "$HOME/.config" shared
  if [ -d local ]; then stow -v --no-folding -t "$HOME/.config" local; fi
  git config --local --fixed-value --replace-all \
    include.path '~/.config/git/dotfiles' '~/.config/git/dotfiles'
)
```

[验证 Git 身份和钩子](docs/maintenance.md#验证-git-身份和钩子)后，在 `~/.zshrc` 中加入下面这行（已有则跳过），再打开一个终端窗口。

```zsh
source "$HOME/.config/zsh/main.zsh"
```

如果使用 Yazi，再运行 `(cd ~/.config/yazi && ya pkg install)` 安装插件。

## 配置入口

| 工具 | 我的设置 |
| --- | --- |
| [Zsh](shared/zsh/main.zsh) | 别名、剪贴板、目录跳转 |
| [Starship](shared/starship/starship.toml) | Gruvbox 提示符，显示 Git 状态和语言版本 |
| [Ghostty](shared/ghostty/config) | Nord 主题，选中即复制 |
| [WezTerm](shared/wezterm/wezterm.lua) | Nord 主题，自动重载配置 |
| [Yazi](shared/yazi/yazi.toml) | 文件预览、[快捷键](shared/yazi/keymap.toml)和[自写插件](shared/yazi/plugins/) |
| [Git](shared/git/config) | 常用别名、[全局忽略规则](shared/git/gitignore_global)和仓库专用身份 |
| [Karabiner-Elements](shared/karabiner/karabiner.json) | 交换 Caps Lock 和 Esc，右 Shift 也可切换大写锁定 |

[使用指南](docs/usage.md) · [维护与排错](docs/maintenance.md)
