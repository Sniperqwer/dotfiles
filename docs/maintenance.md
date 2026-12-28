# 维护与排错

[新机部署](../README.zh-CN.md#新-mac-快速部署) · [旧版迁移](#已有克隆的迁移) · [日常使用](usage.md) · [增删配置](#增删配置) · [提交前检查](#提交前检查) · [排错](#排错) · [卸载](#卸载)

以下命令都在 `~/dotfiles` 下运行。`shared/` 和 `local/` 是两个独立的 Stow 包，分别将文件链接到 `~/.config/`。

**保留 `--no-folding`**。这样 `~/.config/<工具>/` 仍是普通目录，Karabiner 和 `ya pkg install` 在其中新建的文件不会落进仓库。通过现有链接写入仍会修改仓库源文件。

## 部署前检查 Git

首次部署前，确认 Git 从哪里读取全局配置。以下命令只列出路径和配置键。

```bash
for file in "$HOME/.gitconfig" "$HOME/.config/git/config"; do
  if [ -e "$file" ] || [ -L "$file" ]; then ls -ld "$file"; fi
done
printf 'XDG_CONFIG_HOME=%s\n' "${XDG_CONFIG_HOME:-$HOME/.config}"
printf 'GIT_CONFIG_GLOBAL=%s\n' "${GIT_CONFIG_GLOBAL-unset}"
git -C "$HOME" config --includes --list --show-scope --show-origin --name-only
```

如果设置了 `GIT_CONFIG_GLOBAL` 或将 `XDG_CONFIG_HOME` 指向其他目录，Git 可能跳过 `~/.config/git/config`。先保留原有全局配置，确认普通仓库能加载迁移后的设置。`~/.gitconfig` 中的同名设置可能覆盖新配置，停用前请单独备份。

如果有其他仓库，选一个没有单独设置身份的仓库，在其中记录下面三项，部署后在同一仓库复查。dotfiles 的专用身份可能掩盖全局身份丢失的问题。

```bash
git config --show-scope --show-origin --get user.email
git var GIT_AUTHOR_IDENT
git var GIT_COMMITTER_IDENT
```

通用设置可合并到 [shared/git/config](../shared/git/config)，本机身份和私有设置放进 [local/git/config.local](usage.md#本机配置)。没有 `~/.gitconfig` 时，`git config --global` 可能沿符号链接写回公开文件，切勿用它写入私有信息。

## 处理部署冲突

先退出可能写入配置的应用，再用 `-n` 预览。已有目录通常可以保留，重点检查 Stow 报告的冲突路径。

```bash
mkdir -p "$HOME/.config"
stow -nv --no-folding -t "$HOME/.config" shared
```

例如，若 `~/.config/git/config` 已经是普通文件，先[检查并迁移需要保留的设置](#部署前检查-git)，再移走旧文件。若是符号链接，先用 `readlink` 查明来源，只移动链接本身。

```bash
backup=$(mktemp -d "$HOME/.config.bak.XXXXXX") &&
  echo "备份目录 $backup" &&
  mv ~/.config/git/config "$backup/git-config"
stow -nv --no-folding -t "$HOME/.config" shared
```

如果两个包提供了同一路径，先消除重名。确认预览符合预期后，回到 [README](../README.zh-CN.md#新-mac-快速部署) 运行完整的部署命令。用 `readlink ~/.config/zsh/main.zsh` 确认链接指向仓库里的 `shared/zsh/main.zsh`。

## 已有克隆的迁移

旧版用全局 `includeIf` 加载身份和钩子，新版由每个克隆自己的 `.git/config` 加载。**在每台 Mac 首次拉取这项变更前**完成以下步骤，避免合并或变基使用错误的身份。无需重复首次部署时的备份。

先确认 `~/.config/git/dotfiles` 已链接，缺失时[重新部署 shared](#增删配置)。然后启用仓库专用配置。命令可以重复执行，保留其他 `include.path`。

```bash
git -C ~/dotfiles config --local --fixed-value --replace-all \
  include.path '~/.config/git/dotfiles' '~/.config/git/dotfiles'
```

如果曾自定义 `XDG_CONFIG_HOME`，检查原来的 `$XDG_CONFIG_HOME/zsh/local.zsh`，按需合并到 `~/dotfiles/local/zsh/local.zsh` 并重新部署 `local`。新版 Zsh 只加载 `~/.config/zsh/local.zsh`。

[验证身份和钩子](#验证-git-身份和钩子)后再运行 `git -C ~/dotfiles pull --ff-only`，更新后复查。若已经拉取，先补做设置和验证，再提交或继续合并、变基。修改配置不会改写已有提交，推送前用 `git -C ~/dotfiles log -5 --format='%h %ae %ce'` 核对作者与提交者邮箱。

## 验证 Git 身份和钩子

```bash
git -C ~/dotfiles config --show-scope --show-origin --get user.email
git -C ~/dotfiles config --show-scope --show-origin --get core.hooksPath
git -C ~/dotfiles var GIT_AUTHOR_IDENT
git -C ~/dotfiles var GIT_COMMITTER_IDENT
ls -l ~/.config/git/hooks/pre-commit
[ -x ~/.config/git/hooks/pre-commit ] && echo "hook executable: yes"
```

- 前两项的作用域应为 `local`。邮箱来自 [identity-personal](../shared/git/identity-personal)，钩子路径由 [dotfiles](../shared/git/dotfiles) 设为 `~/.config/git/hooks`。
- 作者和提交者都应为 `Sniper <169253722+Sniperqwer@users.noreply.github.com>`。若不一致，先[排查覆盖项](#git-身份或钩子异常)再提交。
- `pre-commit` 应链接到[仓库里的可执行文件](../shared/git/hooks/pre-commit)。首次部署后，在[原先的普通仓库](#部署前检查-git)复查身份。

## 增删配置

**只改内容**时，直接编辑 `shared/` 或 `local/` 下的源文件，重新加载对应程序即可。共享改动提交并推送后，在其他 Mac 的 `~/dotfiles` 下运行 `git pull --ff-only`。

**增删文件**后，用 `-R`（`--restow`）为受影响的包重建链接。通过 Git 拉取的更新如果增删了文件，也需要这一步。可先加 `-n` 预览。

```bash
stow -v -R --no-folding -t "$HOME/.config" shared
if [ -d local ]; then
  stow -v -R --no-folding -t "$HOME/.config" local
fi
```

**移除整个工具目录**前，先用[卸载](#卸载)中的 `stow -D` 命令解除对应包的链接，移除目录后再部署该包。若拉取更新后仍有失效链接，先[预览清理范围](#删除工具后仍有失效链接)。

### 接入一个新工具

以已有的 `~/.config/bat/config` 为例。先确认它是普通文件，备份名称也未被占用。

1. 新建 `shared/bat/config`，从旧文件中复制可以公开的通用设置。涉及本机路径的内容留在本机。

   ```bash
   mkdir -p shared/bat
   "$EDITOR" shared/bat/config
   ```

2. 保存新文件后，把旧文件移到备份位置，预览新链接。保留 `~/.config/bat/` 下的其他文件。

   ```bash
   mv -i ~/.config/bat/config ~/.config/bat/config.before-dotfiles
   stow -nv --no-folding -t "$HOME/.config" shared
   ```

3. 确认预览后执行 `stow -v --no-folding -t "$HOME/.config" shared`，打开工具验证设置。同步更新[两份 README](#提交前检查)。

### 让本机配置可选

新增本机配置时，先看[现有工具的加载方式](usage.md#本机配置)。优先使用工具自带的机制，例如 Zsh 检查文件后再 `source`、Git 的 `[include]`、Ghostty 的 `config-file = ?local.conf`。Lua 用 `pcall(dofile, ...)` 读取并检查返回类型。没有合适入口时，只共享通用设置。新机器上没有 `local/` 也应能正常启动。

本机文件名采用 `*.local` 或 `local.*`。[.gitignore](../.gitignore) 同时忽略 `shared/**/*.local` 和 `shared/**/local.*`，防止放错位置。仓库根目录也默认忽略新条目，增加公开文件时检查是否需要单独放行。

## 提交前检查

- **隐私**。不要提交 `local/`，也不要把私人或工作邮箱、公司名、内部域名、代理、集群上下文、本机绝对路径、私有书签、令牌或密钥写进公开配置。拿不准时先留在本机。
- **Git 身份**。机器默认的 `user.name` 和 `user.email` 放在 `local/git/config.local`，单个项目的身份放在它自己的 `.git/config`。不要写入 [shared/git/config](../shared/git/config)。
- **Yazi 插件**。[plugins/](../shared/yazi/plugins/) 只跟踪自写的 `copy-content`、`goto-bookmark`、`open-typora`、`paste-image`。上游插件由 [package.toml](../shared/yazi/package.toml) 和 `ya pkg` 管理。新增自写插件时，在 `.gitignore` 中单独放行它的目录。
- **双语同步**。新增、删除或重命名 `shared/<工具>/` 顶层目录时，在同一次提交中更新 [英文 README](../README.md#configuration) 和 [中文 README](../README.zh-CN.md#配置入口) 的工具表与相关说明。影响使用或部署的新约定也要在两份 README 中同步说明，细节写入对应指南。

```bash
git ls-files
rg -l '(~|\$HOME)/\.config/' shared/
git diff --cached
markdownlint-cli2 README.md README.zh-CN.md AGENTS.md CLAUDE.md 'docs/*.md'
```

[Markdown 检查配置](../.markdownlint-cli2.yaml) 只在本仓库生效。

## 排错

### Git 身份或钩子异常

1. 检查 `~/.config/git/dotfiles` 和钩子的链接。缺失时先[重新部署 shared](#增删配置)，然后确认当前克隆已[启用仓库级 include](#已有克隆的迁移)。
2. 用 `git -C ~/dotfiles config --show-scope --show-origin --get-all user.email` 查看加载顺序。排查钩子时把键名换成 `core.hooksPath`。
3. 若邮箱正确但实际提交身份不同，检查 `author.email`、`committer.email`、`GIT_AUTHOR_EMAIL` 和 `GIT_COMMITTER_EMAIL`，再用[两条 git var 命令](#验证-git-身份和钩子)复查。
4. 钩子只在 `~/dotfiles` 生效。Git 通常会保留它的可执行权限（`100755`）。若链接正确但没有执行权限，运行 `chmod +x ~/dotfiles/shared/git/hooks/pre-commit`。

### 提交被 README 同步检查拦下

顶层工具目录发生增删或重命名时，运行 `git diff --cached --name-status -- README.md README.zh-CN.md`，两份 README 都应显示 `A`（新增）或 `M`（修改）。删除文件不算更新。按[提交前检查](#提交前检查)核对内容，运行 `git add README.md README.zh-CN.md` 再提交。仅在明确决定跳过提交检查时使用 `git commit --no-verify`。

### 删除工具后仍有失效链接

普通 `-R` 和 `-D` 可能跳过包中已不存在的目录。仅在有残留时使用 `--compat`。它会扫描整个目标目录，可能连其他包的失效链接也一起清理。

```bash
stow -nv -R --compat --no-folding -t "$HOME/.config" shared
```

卸载时把 `-R` 换成 `-D`。处理本机配置时，确认 `local/` 存在再将 `shared` 换成 `local`。逐条核对 `UNLINK` 和 `LINK` 后，将 `-nv` 改为 `-v` 执行。

### Karabiner 的改动没有出现在 Git 中

Karabiner-Elements 的图形界面有时会用普通文件替换符号链接。先退出应用，用 `ls -l ~/.config/karabiner/karabiner.json` 检查。若链接已被替换，先比对两个文件。

```bash
diff -u shared/karabiner/karabiner.json ~/.config/karabiner/karabiner.json
```

将需要共享的改动合并回仓库，按[处理部署冲突](#处理部署冲突)备份并移开普通文件，再重新部署 `shared`。

### Yazi 的目录书签不能跳转

| 提示 | 检查方法 |
| --- | --- |
| `No bookmarks configured` | 确认 `~/.config/yazi/local.lua` 已链接，且 Lua 文件能正常返回一张表 |
| `No bookmark for: w` | 在[书签表](usage.md#设置目录书签)中补上 `w` 对应的路径，其他字母同理 |
| `No bookmark key given` | 检查[按键配置](../shared/yazi/keymap.toml)是否传入字母。Yazi 26.x 的[插件入口](../shared/yazi/plugins/goto-bookmark.yazi/main.lua)应为 `entry(self, job)`，参数来自 `job.args` |

## 卸载

先从 `~/.zshrc` 移除为本仓库添加的 `source "$HOME/.config/zsh/main.zsh"`。在移动或删除仓库之前，解除链接并移除当前克隆对专用配置的引用。其他 Git include 会保留。

```bash
(
  set -e
  cd ~/dotfiles
  if [ -d local ]; then
    stow -v -D --no-folding -t "$HOME/.config" local
  fi
  stow -v -D --no-folding -t "$HOME/.config" shared
  if git config --local --fixed-value --get-all include.path '~/.config/git/dotfiles' >/dev/null; then
    git config --local --fixed-value --unset-all include.path '~/.config/git/dotfiles'
  fi
)
```

`-D` 只解除 Stow 管理的链接。源文件、Homebrew 软件和 Yazi 下载的插件都会保留。若有[失效链接](#删除工具后仍有失效链接)，先核对再清理。

从记录的 `~/.config.bak.*` 中逐项恢复配置，例如将 `git-config` 移回 `~/.config/git/config`。按需恢复单独备份的 `~/.gitconfig`。遇到同名路径先比对内容，避免覆盖或嵌套。最后在普通仓库复查 Git 身份。
