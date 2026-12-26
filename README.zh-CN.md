[![en](https://img.shields.io/badge/lang-English-blue.svg)](README.md)
[![zh-CN](https://img.shields.io/badge/lang-中文-red.svg)](README.zh-CN.md)

# dotfiles

我个人的 macOS dotfiles，按"跨机器共享 vs 单机专属"分层，保证单机专属与私有配置不会进入 GitHub。部署用 [GNU Stow](https://www.gnu.org/software/stow/)，链接到 `~/.config/`。

## 目录结构

**GitHub 上的样子**（`git clone` 下来你看到的）：

```text
dotfiles/
├── README.md
├── README.zh-CN.md
├── .gitignore
├── .markdownlint-cli2.yaml  ← 本仓库 README lint 配置
├── install.sh                ← 可选的 brew 引导脚本（CLI + cask）
└── shared/                    ← 进 git，跨机器共享
    ├── ghostty/config
    ├── git/{config, dotfiles, gitignore_global, identity-personal, hooks/}
    ├── karabiner/karabiner.json
    ├── starship/starship.toml
    ├── wezterm/wezterm.lua
    ├── yazi/{yazi.toml, keymap.toml, package.toml, plugins/}
    └── zsh/main.zsh
```

**机器上手动添加 `local/` 之后**（gitignored，**永远不会** 上传）：

```text
dotfiles/
├── ... (同上) ...
└── local/                     ← gitignored，单机覆盖层
    ├── ghostty/local.conf     ← 背景图等含绝对路径的字段
    ├── git/config.local       ← 本机的 [user] name + email
    ├── wezterm/local.lua      ← 返回一个修改 wezterm config 的函数
    ├── yazi/local.lua         ← key → 目录路径 的表（yazi 书签）
    └── zsh/local.zsh          ← 本机 PATH / alias / 代理 / conda 初始化（任何单机覆盖）
```

> **重要**：`local/` 在 `.gitignore` 里。**一次干净的 `git clone` 不会带有 `local/` 目录** —— 它只在你手动创建后存在于需要单机配置的那台机器上。所有 `shared/` 配置都被写成"local 缺失则跳过"的形式，所以一台新机器开箱即用，不需要 `local/`。

`shared/` 和 `local/` 是两个独立的 stow package。stow 之后，`~/.config/<tool>/...` 是指向本仓库内文件的符号链接。

## 为什么这样分层

- **`shared/` = 跨机器**。可公开，不含任何单机专属或敏感/身份信息。
- **`local/` = 单机**。只存在于需要它的机器：身份、单机路径、代理/网络设置、私有书签、密钥 —— 任何按机器不同、或不宜公开的东西（工作专属配置只是其中一种情况）。
- **软加载桥接（soft-load bridges）**。每份 `shared/` 配置以"文件存在则加载、不存在静默跳过"的方式 source 对应的 `local/` 覆盖。干净 clone 没有 `local/` 也照常运行。

## 新机器快速部署

要求：macOS 和 Homebrew（见 [brew.sh](https://brew.sh)）。`stow` 及其它 CLI 依赖可通过下面第 2 步的 `install.sh` 一并安装。
请克隆到 `~/dotfiles`，pre-commit 钩子会检查这个路径。已经部署过的机器请在 **`git pull` 前**完成[已有克隆的迁移](#已有克隆的迁移)。

```bash
# 1. Clone
git clone git@github.com:Sniperqwer/dotfiles.git ~/dotfiles

# 2. （可选）安装本仓库依赖的 brew 包。
#    详见 `bash install.sh -h`。若你自己管理 brew 包，跳过即可。
cd ~/dotfiles && bash install.sh        # 仅装 CLI
# bash install.sh --all                  # CLI + cask（Ghostty、WezTerm、Karabiner、Typora、字体）
```

### 首次部署前检查 Git 配置

第 3 步会移走整个 `~/.config/git/`。先检查这两个文件、链接指向和 Git 实际读取的配置来源。下面的命令只列出文件、配置键和来源，不修改配置。

```bash
for file in "$HOME/.gitconfig" "$HOME/.config/git/config"; do
  if [[ -e "$file" || -L "$file" ]]; then
    ls -ld "$file"
  fi
done
printf 'XDG_CONFIG_HOME=%s\n' "${XDG_CONFIG_HOME:-$HOME/.config}"
printf 'GIT_CONFIG_GLOBAL=%s\n' "${GIT_CONFIG_GLOBAL-unset}"
git -C "$HOME" config --includes --list --show-scope --show-origin --name-only
```

**确认配置路径。** Stow 固定部署到 `~/.config`。如果 `XDG_CONFIG_HOME` 指向其他目录，或设置了 `GIT_CONFIG_GLOBAL`，Git 可能跳过 `~/.config/git/config`。遇到这种情况，先保留原有全局配置，确认其他仓库从哪里加载迁移后的设置，再执行第 3 步。

**记录普通仓库的身份。** 如果已有其他仓库，在改动任何文件前，进入一个没有单独设置身份的仓库执行下面的命令。条件 include 可能只在该仓库生效。部署后在同一个仓库复查。

```bash
git config --show-scope --show-origin --get user.email
git var GIT_AUTHOR_IDENT
git var GIT_COMMITTER_IDENT
```

检查上面列出的 `global` 来源及其引用的文件。将可公开的通用设置合并到 `~/dotfiles/shared/git/config`，本机身份和私有设置放到 `~/dotfiles/local/git/config.local`。如果要停用 `~/.gitconfig`，核对迁移内容后单独用 `mv` 备份它，记下位置。保留它时，同名设置可能覆盖 `~/.config/git/config` 中的值。

### 备份和部署

**仅首次部署运行下面这段命令。** 先退出可能写入配置的应用。第 3 步会移走下列工具已有的整个配置目录，包括旧插件和单机配置。如果目录是符号链接，只移动链接本身。记下打印的备份路径。日常更新请直接使用下文的重新部署命令。

```bash
(
  set -e
  cd ~/dotfiles

  # 3. 创建目标目录，按需备份已有配置
  mkdir -p "$HOME/.config"
  backup=""
  for tool in ghostty git karabiner starship wezterm yazi zsh; do
    src="$HOME/.config/$tool"
    [[ -d "$src" || -L "$src" ]] || continue
    if [[ -z "$backup" ]]; then
      backup=$(mktemp -d "$HOME/.config.bak.XXXXXX")
      echo "备份目录 $backup"
    fi
    mv "$src" "$backup/"
  done

  # 4. 部署 shared
  stow -v --target="$HOME/.config" --no-folding shared

  # 5. 仅在 local/ 存在时部署单机配置
  if [[ -d local ]]; then
    stow -v --target="$HOME/.config" --no-folding local
  fi

  # 6. 在这个克隆的 .git/config 中启用 noreply 身份和钩子
  git -C ~/dotfiles config --local --fixed-value --replace-all \
    include.path '~/.config/git/dotfiles' '~/.config/git/dotfiles'
)
```

第 6 步可以单独重复执行。第二个路径用于精确匹配，Git 只合并完全相同的条目，保留其他 `include.path`。

```bash
# 7. 验证 GitHub noreply 邮箱和 ~/.config/git/hooks
git -C ~/dotfiles config --show-scope --show-origin --get user.email
git -C ~/dotfiles config --show-scope --show-origin --get core.hooksPath
git -C ~/dotfiles var GIT_AUTHOR_IDENT
git -C ~/dotfiles var GIT_COMMITTER_IDENT
ls -l ~/.config/git/hooks/pre-commit             # → 指向 shared/git/hooks/ 的符号链接
[ -x ~/.config/git/hooks/pre-commit ] && echo "hook executable: yes"

#    如果钩子存在但缺少执行权限，手动补回执行位
#    chmod +x ~/dotfiles/shared/git/hooks/pre-commit
```

邮箱和钩子路径都应显示 `local`。作者和提交者都应为 `Sniper <169253722+Sniperqwer@users.noreply.github.com>`。如有偏差，先[排查身份覆盖](#排错)再提交。回到[部署前检查过的普通仓库](#首次部署前检查-git-配置)复查身份，dotfiles 的仓库级设置可能掩盖全局配置缺失。

```bash
# 8. 确认 ~/.zshrc 加载了 main.zsh，若没有就加上下面这行
#    source "$HOME/.config/zsh/main.zsh"

# 9. （仅 yazi）安装 package.toml 里声明的上游插件
cd ~/.config/yazi && ya pkg install
```

保留 `--no-folding`，让 `~/.config/<tool>/` 保持为实体目录。工具新建的文件会留在该目录中。通过已有符号链接直接写入文件仍会修改仓库中的源文件。

## 已有克隆的迁移

**每台机器在首次拉取这次变更前，先设置并验证仓库级 include。** 旧版已部署所需文件。这次更新会移除全局 `includeIf`，而 `git pull` 本身就可能通过合并或变基创建提交。跳过首次部署的目录备份。

```bash
git -C ~/dotfiles config --local --fixed-value --replace-all \
  include.path '~/.config/git/dotfiles' '~/.config/git/dotfiles'

git -C ~/dotfiles config --show-scope --show-origin --get user.email
git -C ~/dotfiles config --show-scope --show-origin --get core.hooksPath
git -C ~/dotfiles var GIT_AUTHOR_IDENT
git -C ~/dotfiles var GIT_COMMITTER_IDENT
```

1. 确认前两项都显示 `local`，邮箱来自 `~/.config/git/identity-personal`，钩子路径为 `~/.config/git/hooks`。两条 `git var` 都应显示 `Sniper <169253722+Sniperqwer@users.noreply.github.com>`。如果链接缺失，先重新部署 shared。如果身份不符，先[排错](#排错)。
2. 如果曾自定义 `XDG_CONFIG_HOME`，检查原来的 `$XDG_CONFIG_HOME/zsh/local.zsh`。若它与 `~/dotfiles/local/zsh/local.zsh` 是不同文件，按需手动合并到后者，重新部署 local。新版 Zsh 只加载 `~/.config/zsh/local.zsh`。
3. 核对通过后再运行 `git -C ~/dotfiles pull`。更新后重复上面四条验证命令。如果合并或变基中断，在继续前再次核对身份。

**已经拉取过这次变更？** 立即补做上面的设置和验证，再提交或继续合并、变基。修正配置不会改变已有提交，变基通常也会保留原作者。推送前可用 `git -C ~/dotfiles log -5 --format='%h %ae %ce'` 核对最近提交的作者和提交者邮箱。

## 跟踪文件与加载机制

本仓库固定使用 `~/.config` 作为配置根目录。自定义 `XDG_CONFIG_HOME` 不会改变下表中显式指定的加载路径。

| 工具      | shared 入口                          | local 覆盖                       | 桥接机制                                                                    |
|-----------|---------------------------------------|--------------------------------|---------------------------------------------------------------------------|
| zsh       | `shared/zsh/main.zsh`                 | `local/zsh/local.zsh`          | `main.zsh` 末尾检查 `~/.config/zsh/local.zsh`，文件存在时用 `source` 加载 |
| git       | `shared/git/config`                   | `local/git/config.local`       | `[include] path = ~/.config/git/config.local`                             |
| git (dotfiles) | `shared/git/dotfiles`、`shared/git/identity-personal` | — | `~/dotfiles/.git/config` 通过 `include.path` 加载 `~/.config/git/dotfiles`，再由它加载公开身份 |
| ghostty   | `shared/ghostty/config`               | `local/ghostty/local.conf`     | `config-file = ?local.conf`（前缀 `?` 表示可选）                            |
| wezterm   | `shared/wezterm/wezterm.lua`          | `local/wezterm/local.lua`      | `pcall(dofile, "~/.config/wezterm/local.lua")` 返回一个修改函数             |
| yazi      | `shared/yazi/{*.toml, plugins/}`      | `local/yazi/local.lua`         | shared keymap 预注册了一组 `g+<letter>` 槽位，全部派发到 `goto-bookmark` 插件；插件用 `pcall(dofile, ...)` 读取 `local.lua` —— local 只改 `local.lua` 即可 |
| karabiner | `shared/karabiner/karabiner.json`     | —                              | （无 include 机制；规则全放 shared）                                        |
| starship  | `shared/starship/starship.toml`       | —                              | （纯主题，没有单机覆盖需求）                                                |
| git-hooks | `shared/git/hooks/pre-commit`         | —                              | `shared/git/dotfiles` 为本仓库设置 `core.hooksPath = ~/.config/git/hooks` |

## 常见任务

### 修改已跟踪的配置

```bash
$EDITOR ~/dotfiles/shared/<tool>/<file>
# 符号链接已就位，下次程序加载时改动生效。
```

### 添加单机覆盖

```bash
mkdir -p ~/dotfiles/local/<tool>
$EDITOR ~/dotfiles/local/<tool>/<file>
cd ~/dotfiles && stow -v --restow --target="$HOME/.config" --no-folding local
```

例如 `alias gs='cd ~/self/'` 这种个人目录快捷方式应放在 `local/zsh/local.zsh`，不要放进 `shared/zsh/main.zsh`。

### 把一个新工具加入 shared

将示例中的工具名和文件名换成实际名称。只复制可以公开的配置，原目录整体移到备份中。

```bash
(
  set -e
  cd ~/dotfiles
  tool=mytool
  file=config.toml
  mkdir -p "shared/$tool"
  cp "$HOME/.config/$tool/$file" "shared/$tool/"
  backup=$(mktemp -d "$HOME/.config.bak.XXXXXX")
  echo "备份目录 $backup"
  mv "$HOME/.config/$tool" "$backup/"
  stow -v --restow --target="$HOME/.config" --no-folding shared
)
```

### 在 yazi 中粘贴剪贴板图片

在 yazi 中进入目标目录后按 `Ctrl+V`，macOS 剪贴板中的图片会保存为 `YYYYMMDD-HHMMSS.png`（本地时间；同名时自动追加 `_1`、`_2` …）。随后弹出重命名输入框并预填文件名主体：直接回车保留时间戳名称，按 `Ctrl+U` 清空后可输入新名称（自动补 `.png`）。取消重命名会保留已保存的时间戳图片。保存期间如果切换了目录或标签页，图片仍会以时间戳名称保存，但不会弹出重命名框或强制跳转；粘贴进行中重复按 `Ctrl+V` 会被忽略。依赖 `pngpaste`（`bash install.sh` 会安装，或单独执行 `brew install pngpaste`）。

### 结构变化后重新 stow（新增 / 删除文件）

```bash
(
  set -e
  cd ~/dotfiles
  stow -v -R --target="$HOME/.config" --no-folding shared
  if [[ -d local ]]; then
    stow -v -R --target="$HOME/.config" --no-folding local
  fi
)
```

### 完全卸载（恢复成普通 `~/.config`）

```bash
(
  set -e
  cd ~/dotfiles
  stow -D --target="$HOME/.config" --no-folding shared
  if [[ -d local ]]; then
    stow -D --target="$HOME/.config" --no-folding local
  fi
  if git config --local --fixed-value --get-all include.path '~/.config/git/dotfiles' >/dev/null; then
    git config --local --fixed-value --unset-all include.path '~/.config/git/dotfiles'
  fi
)
```

卸载会移除 Stow 管理的链接和本仓库的 `~/.config/git/dotfiles` 引用，保留其他 Git include。

- 如果曾从包中删除整个工具目录，普通 `-D` 可能留下失效链接。仅在有残留时，用 `cd ~/dotfiles && stow -n -v -D --compat --no-folding -t "$HOME/.config" shared` 预览。它会扫描整个目标目录，可能列出指向其他包的失效链接。逐条核对 `UNLINK`，确认后去掉 `-n` 再执行。处理 local 时，仅在 `local/` 仍存在的情况下将末尾的 `shared` 换成 `local`。
- 如果第 8 步在 `~/.zshrc` 中添加了 `source "$HOME/.config/zsh/main.zsh"`，在打开新终端前移除该行。
- 从记录的 `~/.config.bak.*` 中逐个移回工具目录，按需恢复单独备份的 `~/.gitconfig`。遇到同名文件、目录或符号链接，先比较并合并或移走现有内容，避免覆盖或嵌套。最后在普通仓库复查 Git 身份。

## 约定

- **local 文件命名**。`local/` 里的文件要么以 `.local` 结尾（如 `config.local`），要么以 `local.` 开头（如 `local.conf`）。`.gitignore` 用 `shared/**/*.local` + `shared/**/local.*` 兜底，防止 local 文件手滑落到 shared 还能进 git。
- **yazi 插件**。`shared/yazi/plugins/` 下只跟踪 4 个自写插件。`ya pkg install` 装的上游（piper、rich-preview、toggle-pane 等）被 `shared/yazi/plugins/*.yazi/` + `!`-放行 4 个自写的规则挡住。
- **Git 身份**。`~/dotfiles/.git/config` 加载的公开身份（`Sniper <169253722+Sniperqwer@users.noreply.github.com>`）和钩子路径优先于全局默认值。其他仓库各自沿用原有配置。
- **Git 全局写入**。没有 `~/.gitconfig` 时，`git config --global` 可能通过符号链接修改 `shared/git/config`。只用它写入可公开的通用设置。本机身份和私有设置放在 `local/git/config.local`，提交前检查 `git diff --cached`。
- **`CLAUDE.md` 全局 gitignored**。如果要写仓库级 Claude Code 指引，就直接加在本 README 里。
- **yazi bookmark 槽位**。`shared/yazi/keymap.toml` 预注册了一批 `g+<letter>`：`s w p r i j m n b k t u v x y z q`，全部派发到 `goto-bookmark` 插件。要在某台机器新增跳转，只改 `local/yazi/local.lua`（shared 不动）。未配置的字母会弹通知，不会报错。yazi 内置的 g 导航保留不动：`g+g`、`g+h`、`g+c`、`g+d`、`g+f`、`g+<Space>`。
- **README 必须与 `shared/` 结构同步**。`shared/git/hooks/pre-commit` 只在 `~/dotfiles` 中通过 `shared/git/dotfiles` 接入，新增或删除 `shared/<tool>/` 顶层目录时，如果没有同时 stage `README.md` 和 `README.zh-CN.md`，commit 会被拦下。有意绕过用 `git commit --no-verify`。
- **README lint 是仓库局部配置**。`.markdownlint-cli2.yaml` 只配置本仓库 README 的 `markdownlint-cli2` 规则，不是全机器 Markdown 策略。
- **Typora 依赖**。zsh 的 `md` alias 和 yazi 的 `open-typora` 插件都依赖 Typora。`bash install.sh --cask` 或 `bash install.sh --all` 会安装它。
- **yazi 图片粘贴依赖**。yazi 的 `paste-image` 插件（文件管理器中的 `Ctrl+V`）通过 `pngpaste` 保存 macOS 剪贴板图片。`bash install.sh`（CLI）会安装它，也可单独执行 `brew install pngpaste`。
- **zsh 集成有 guard**。`shared/zsh/main.zsh` 只在对应文件或命令存在时初始化可选 brew shell 集成，所以局部 bootstrap 不会让 shell 启动失败。

## 给 LLM agent 的说明（Claude Code 等）

**新增内容放哪里**：

- 跨机器、不含任何单机专属或敏感信息 → `shared/<tool>/...`
- 单机专属（机器身份/邮箱、本机或内网路径、代理/网络设置、私有书签、API token —— 任何按机器不同或不宜公开的东西）→ `local/<tool>/...`

**红线**：

1. **不要**把私有或机器标识字符串写进 `shared/` —— 它是公开的。凡是把配置绑定到某个人、某台机器或某个网络的东西都算：个人**或**雇主邮箱、公司名、内部域名、kube context 名、内部基础设施路径、绝对机器路径、token/密钥。不确定时默认归入 `local/`。
2. **不要** commit `local/` 下的任何东西。它已被 gitignore，但不要试图绕过。
3. **不要**往 `shared/git/config` 加 `user.name` / `user.email`。本机默认身份属于 `local/git/config.local`，或按仓库放到目标仓库自己的 `.git/config`。
4. **不要**在跑 stow 时省掉 `--no-folding`。karabiner-elements 和 `ya pkg` 依赖 `~/.config/<tool>/` 是实体目录。
5. **不要**往 `shared/yazi/plugins/<upstream>.yazi/` 里放文件。那些归 `ya pkg` 管，`.gitignore` 也会拦住。
6. **新增或删除 `shared/<tool>/` 顶层目录时，必须在同一个 commit 里同步更新 `README.md` 和 `README.zh-CN.md`**：包括 "目录结构" 树、"跟踪文件与加载机制" 表，以及该工具特有的红线。pre-commit hook 要求两份 README 都被 stage。
7. **新增的"红线"（hard rule）也要同步到两份 README**。两份 README 的红线列表是人和 agent 共同遵循的唯一来源。

**侦查上下文的常用命令**：

```bash
git ls-files                            # 所有被跟踪的文件
rg -l '~/\.config/' shared/             # 引用了部署路径的文件
git config --show-scope --show-origin --get user.email  # 当前邮箱的作用域和来源
markdownlint-cli2 README.md README.zh-CN.md
readlink ~/.config/<tool>/<file>        # 确认符号链接指向
```

**新增"软加载桥接"**（让一份 `shared/` 配置去读取对应的 `local/` 覆盖）：优先用工具原生 include 机制 —— zsh `source`、git `[include]`、ghostty `config-file = ?...`。Lua 工具用 `pcall(dofile, ...)`。如果工具没有 include 机制（karabiner、starship），就把所有配置留在 `shared/`，不要自创一套。

## 排错

- **yazi 里按 `g w` 提示 "No bookmark key given"**：`goto-bookmark` 插件 entry 函数签名必须是 `function entry(self, job)` —— yazi 26.x 第一个参数是 `self`。如果升级 yazi 之后回归这个错，回去检查插件文件。
- **Karabiner-Elements 把符号链接覆盖成了普通文件**

  GUI 保存配置时可能通过原子重命名替换符号链接。先退出 Karabiner-Elements，确认 `~/.config/karabiner/karabiner.json` 已变成普通文件。对比两份配置，将需要保留的共享改动合并到仓库中的 `~/dotfiles/shared/karabiner/karabiner.json`，再备份并移走普通文件，重新部署 shared。

  ```bash
  (
    set -e
    cd ~/dotfiles
    config="$HOME/.config/karabiner/karabiner.json"

    [[ -f "$config" && ! -L "$config" ]] || exit 1

    backup=$(mktemp -d "$HOME/.config.bak.XXXXXX")
    echo "Backup directory $backup"
    mv "$config" "$backup/"

    stow -v -R --target="$HOME/.config" --no-folding shared
    readlink "$config"
  )
  ```

- **dotfiles 的邮箱或钩子路径不对**。检查[仓库级 include](#已有克隆的迁移) 和链接。用 `git -C ~/dotfiles config --show-scope --show-origin --get-all user.email` 查看加载顺序。即使 `user.email` 正确，`author.email`、`committer.email` 或环境变量 `GIT_AUTHOR_EMAIL`、`GIT_COMMITTER_EMAIL` 仍可能改变提交身份。核对这些设置，重新运行两条 `git var`。排查钩子时把查询键名换成 `core.hooksPath`。
- **首次部署时 Stow 报冲突**。Stow 可以复用已有的实体目录。检查报错指出的路径，将冲突文件或外部链接移到备份中。如果两个包提供了同一路径，先解决重名。回到 `~/dotfiles`，从失败的部署步骤继续，跳过第 3 步的备份。
- **删除整个工具目录后仍有失效链接**。普通 `-R` 可能跳过包中已不存在的目录。运行 `cd ~/dotfiles && stow -v -R --compat --target="$HOME/.config" --no-folding shared`，让 Stow 在卸载阶段扫描整个目标目录。如果删的是 `local/` 下的工具目录，且 `local/` 仍在，将命令末尾的 `shared` 换成 `local`。
- **pre-commit hook 拦下了 commit，提示 README 未同步**：你新增或删除了 `shared/<tool>/` 顶层目录。更新 `README.md` 和 `README.zh-CN.md`，把两份都 stage 后再提交；只有明确要绕过时才用 `--no-verify`。
- **yazi 里按 `g+s`（或任意 `g+<letter>`）提示 "No bookmark for: X"**：在 `local/yazi/local.lua` 里加 `X = "..."`。shared keymap 中所有保留字母都派发到 bookmark 插件，路径由 local 提供。
