[![en](https://img.shields.io/badge/lang-English-blue.svg)](README.md)
[![zh-CN](https://img.shields.io/badge/lang-中文-red.svg)](README.zh-CN.md)

# dotfiles

My macOS dotfiles, managed with [GNU Stow](https://www.gnu.org/software/stow/).

- [`shared/`](shared/) holds common settings synced across Macs via Git.
- [`local/`](docs/usage.md#本机配置) holds optional overrides for each Mac, such as Git identity and proxy settings. Git ignores this directory.

## Set up a new Mac

Already using an older setup? [Migrate your clone](docs/maintenance.md#已有克隆的迁移) **before running `git pull`**.

Install [Homebrew](https://brew.sh/) first. Clone into `~/dotfiles` so the pre-commit hook recognizes this repository.

[install.sh](install.sh) installs CLI tools, including Stow. Use [`--all`](docs/usage.md#安装选项) for apps and fonts too, or skip the script if you manage dependencies yourself.

```bash
git clone https://github.com/Sniperqwer/dotfiles.git ~/dotfiles
cd ~/dotfiles
bash install.sh
mkdir -p "$HOME/.config"
stow -nv --no-folding -t "$HOME/.config" shared
```

The last command previews the links into `~/.config/`. [Check your Git settings](docs/maintenance.md#部署前检查-git) and [back up conflicting files](docs/maintenance.md#处理部署冲突) before proceeding.

Link the configs and enable the [public Git identity](shared/git/identity-personal) and hook for this clone only.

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

[Verify the Git identity and hook](docs/maintenance.md#验证-git-身份和钩子). Add this line to `~/.zshrc` if it's missing, then open a new terminal window.

```zsh
source "$HOME/.config/zsh/main.zsh"
```

If you use Yazi, run `(cd ~/.config/yazi && ya pkg install)` to install its plugins.

## Configuration

| Tool | What I use it for |
| --- | --- |
| [Zsh](shared/zsh/main.zsh) | Aliases, clipboard helpers, and directory navigation |
| [Starship](shared/starship/starship.toml) | Gruvbox prompt with Git status and language versions |
| [Ghostty](shared/ghostty/config) | Nord theme and copy on selection |
| [WezTerm](shared/wezterm/wezterm.lua) | Nord theme and automatic config reloads |
| [Yazi](shared/yazi/yazi.toml) | File previews, [key bindings](shared/yazi/keymap.toml), and [custom plugins](shared/yazi/plugins/) |
| [Git](shared/git/config) | Aliases, [global ignores](shared/git/gitignore_global), and a repository-specific identity |
| [Karabiner-Elements](shared/karabiner/karabiner.json) | Swap Caps Lock and Esc. Right Shift also toggles Caps Lock |

[Usage](docs/usage.md) · [Maintenance and troubleshooting](docs/maintenance.md) (both in Chinese)
