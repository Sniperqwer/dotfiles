[![en](https://img.shields.io/badge/lang-English-blue.svg)](README.md)
[![zh-CN](https://img.shields.io/badge/lang-中文-red.svg)](README.zh-CN.md)

# dotfiles

My personal macOS dotfiles, layered for cross-machine sharing while keeping machine-specific and private config off GitHub. Deployed with [GNU Stow](https://www.gnu.org/software/stow/) into `~/.config/`.

## Layout

**On GitHub** (what you see after `git clone`):

```text
dotfiles/
├── README.md
├── README.zh-CN.md
├── .gitignore
├── .markdownlint-cli2.yaml  ← repo-local README lint config
├── install.sh                ← optional brew bootstrap (formulas + casks)
└── shared/                    ← tracked, portable across machines
    ├── ghostty/config
    ├── git/{config, dotfiles, gitignore_global, identity-personal, hooks/}
    ├── karabiner/karabiner.json
    ├── starship/starship.toml
    ├── wezterm/wezterm.lua
    ├── yazi/{yazi.toml, keymap.toml, package.toml, plugins/}
    └── zsh/main.zsh
```

**After you populate `local/` on a machine** (gitignored, **never** uploaded):

```text
dotfiles/
├── ... (everything above) ...
└── local/                     ← gitignored, per-machine overrides
    ├── ghostty/local.conf     ← background-image, absolute paths
    ├── git/config.local       ← [user] name + email for this machine
    ├── wezterm/local.lua      ← returns a function that mutates wezterm config
    ├── yazi/local.lua         ← table: key → directory path (yazi bookmarks)
    └── zsh/local.zsh          ← machine-local PATH / aliases / proxy / conda init (any per-machine override)
```

> **Important**: `local/` is `.gitignore`d. A fresh `git clone` produces **no** `local/` directory — you create it by hand only on machines that need machine-specific overrides. Every `shared/` config is written to tolerate a missing `local/`, so the repo works as-is on a clean machine.

Both `shared/` and `local/` are independent stow packages. After stow, `~/.config/<tool>/...` becomes symlinks pointing into this repo.

## Why this layout

- **`shared/` = portable.** Cross-machine, publicly visible, no machine-specific or sensitive/identifying content.
- **`local/` = per-machine.** Lives only where it's needed: user identity, machine-specific paths, proxy/network settings, private bookmarks, secrets — anything that differs between machines or shouldn't be public (work-specific config being one such case).
- **Soft-load bridges.** Each `shared/` config loads its `local/` counterpart with a "file exists → source, missing → silent skip" pattern. A clean clone runs cleanly without any `local/` file.

## Quick start (new machine)

Requires macOS and [Homebrew](https://brew.sh). If you've already deployed these dotfiles, [migrate the existing clone](#migrate-an-existing-clone) **before running `git pull`**.

**Step 1.** Clone into `~/dotfiles` so the pre-commit hook recognizes the repository.

```bash
git clone git@github.com:Sniperqwer/dotfiles.git ~/dotfiles
```

**Step 2 (optional).** Install Stow and the other CLI tools. Append `--all` to also install Ghostty, WezTerm, Karabiner, Typora, and the font. See `bash install.sh -h` for other options.

```bash
cd ~/dotfiles && bash install.sh
```

### Check Git before first deployment

Step 3 moves the entire `~/.config/git/` directory. Check both files, any symlink targets, and the sources Git actually reads. These commands list configuration keys and origins without changing anything.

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

**Check paths.** Stow targets `~/.config`. If `XDG_CONFIG_HOME` points elsewhere or `GIT_CONFIG_GLOBAL` is set, Git may skip `~/.config/git/config`. In that case, keep the existing global settings in place and pause before step 3 until you know how other repositories will load the migrated settings.

**Record your usual identity.** Before changing any files, run the commands below in an unrelated repository without its own identity, if you have one. Conditional includes may apply only in that repository. Repeat the checks there after deployment.

```bash
git config --show-scope --show-origin --get user.email
git var GIT_AUTHOR_IDENT
git var GIT_COMMITTER_IDENT
```

Review the `global` sources above and the files they include. Merge shareable settings into `~/dotfiles/shared/git/config` and put your machine's identity and private settings in `~/dotfiles/local/git/config.local`. If retiring `~/.gitconfig`, verify the migrated settings, back it up separately with `mv`, and record its location. Keeping it may override matching settings in `~/.config/git/config`.

### Back up and deploy

**Run steps 3–6 as one block on the first deployment only.** Quit any apps that may write to their configs. For routine updates, use the restow instructions below.

- **Step 3.** Create `~/.config` and move each listed tool's entire existing config directory into a backup, including old plugins and local overrides. For symlinked directories, move only the link. Save the printed backup path.
- **Steps 4 and 5.** Deploy `shared/` first, then `local/` if it exists.
- **Step 6.** Enable the noreply identity and hooks in this clone's `.git/config`.

```bash
(
  set -e
  cd ~/dotfiles

  mkdir -p "$HOME/.config"
  backup=""
  for tool in ghostty git karabiner starship wezterm yazi zsh; do
    src="$HOME/.config/$tool"
    [[ -d "$src" || -L "$src" ]] || continue
    if [[ -z "$backup" ]]; then
      backup=$(mktemp -d "$HOME/.config.bak.XXXXXX")
      echo "Backup directory $backup"
    fi
    mv "$src" "$backup/"
  done

  stow -v --target="$HOME/.config" --no-folding shared
  if [[ -d local ]]; then
    stow -v --target="$HOME/.config" --no-folding local
  fi

  git -C ~/dotfiles config --local --fixed-value --replace-all \
    include.path '~/.config/git/dotfiles' '~/.config/git/dotfiles'
)
```

You can repeat step 6 on its own. The second path is an exact match filter, so Git consolidates identical entries and preserves other `include.path` values.

**Step 7.** Verify the GitHub noreply email and the hooks path `~/.config/git/hooks`.

```bash
git -C ~/dotfiles config --show-scope --show-origin --get user.email
git -C ~/dotfiles config --show-scope --show-origin --get core.hooksPath
git -C ~/dotfiles var GIT_AUTHOR_IDENT
git -C ~/dotfiles var GIT_COMMITTER_IDENT
ls -l ~/.config/git/hooks/pre-commit
[ -x ~/.config/git/hooks/pre-commit ] && echo "hook executable: yes"
```

The email and hooks path should both have `local` scope. The author and committer should both be `Sniper <169253722+Sniperqwer@users.noreply.github.com>`. [Resolve any mismatch](#troubleshooting) before committing. Repeat the [identity checks in the other repository](#check-git-before-first-deployment) because dotfiles' local settings can mask missing global defaults.

`pre-commit` should link to `shared/git/hooks/pre-commit`. If the link is correct but the hook lacks execute permission, run `chmod +x ~/dotfiles/shared/git/hooks/pre-commit`.

**Step 8.** If `~/.zshrc` doesn't already load `main.zsh`, add `source "$HOME/.config/zsh/main.zsh"` to that file.

**Step 9 (Yazi only).** Install the upstream plugins listed in `package.toml`.

```bash
cd ~/.config/yazi && ya pkg install
```

Keep `--no-folding` so `~/.config/<tool>/` stays a real directory. New files created by tools stay there. Writing directly through an existing symlink still changes its source file in the repo.

## Migrate an existing clone

**Set up and verify the repository include on each machine before pulling this change.** The previous deployment already provides the files. This update removes the global `includeIf`, and `git pull` itself can create commits during a merge or rebase. Skip the first-time directory backup.

```bash
git -C ~/dotfiles config --local --fixed-value --replace-all \
  include.path '~/.config/git/dotfiles' '~/.config/git/dotfiles'

git -C ~/dotfiles config --show-scope --show-origin --get user.email
git -C ~/dotfiles config --show-scope --show-origin --get core.hooksPath
git -C ~/dotfiles var GIT_AUTHOR_IDENT
git -C ~/dotfiles var GIT_COMMITTER_IDENT
```

1. Check that the first two results show `local` scope, with the email from `~/.config/git/identity-personal` and the hooks path set to `~/.config/git/hooks`. Both `git var` commands should show `Sniper <169253722+Sniperqwer@users.noreply.github.com>`. Restow shared if links are missing and [resolve any identity mismatch](#troubleshooting) before proceeding.
2. If you used a custom `XDG_CONFIG_HOME`, check the old `$XDG_CONFIG_HOME/zsh/local.zsh`. If it differs from `~/dotfiles/local/zsh/local.zsh`, manually merge the settings you need into the latter and restow local. The updated Zsh config only loads `~/.config/zsh/local.zsh`.
3. Once the checks pass, run `git -C ~/dotfiles pull`. Repeat the four verification commands after updating. If a merge or rebase stops, recheck the identities before continuing.

**Already pulled this change?** Run the setup and checks above before committing or continuing a merge or rebase. Updating the config leaves existing commits unchanged, and a rebase normally preserves the original author. Before pushing, inspect recent author and committer emails with `git -C ~/dotfiles log -5 --format='%h %ae %ce'`.

## What's tracked + load mechanism

This repo uses `~/.config` as its fixed config directory. Setting `XDG_CONFIG_HOME` leaves the explicit paths below unchanged.

| Tool      | shared entry                          | local override                 | Bridge                                                                    |
|-----------|---------------------------------------|--------------------------------|---------------------------------------------------------------------------|
| zsh       | `shared/zsh/main.zsh`                 | `local/zsh/local.zsh`          | `main.zsh` sources `~/.config/zsh/local.zsh` at the end if it exists       |
| git       | `shared/git/config`                   | `local/git/config.local`       | `[include] path = ~/.config/git/config.local`                             |
| git (dotfiles) | `shared/git/dotfiles`, `shared/git/identity-personal` | — | `include.path` in `~/dotfiles/.git/config` loads `~/.config/git/dotfiles`, which includes the public identity |
| ghostty   | `shared/ghostty/config`               | `local/ghostty/local.conf`     | `config-file = ?local.conf` (the `?` prefix makes it optional)            |
| wezterm   | `shared/wezterm/wezterm.lua`          | `local/wezterm/local.lua`      | `pcall(dofile, "~/.config/wezterm/local.lua")` returns a mutator function |
| yazi      | `shared/yazi/{*.toml, plugins/}`      | `local/yazi/local.lua`         | shared keymap pre-registers `g+<letter>` slots that all dispatch to the `goto-bookmark` plugin; the plugin reads `local.lua` via `pcall(dofile, ...)` — local just edits `local.lua` |
| karabiner | `shared/karabiner/karabiner.json`     | —                              | (no include mechanism; keep all rules in shared)                          |
| starship  | `shared/starship/starship.toml`       | —                              | (theme only; no per-machine overrides)                                    |
| git-hooks | `shared/git/hooks/pre-commit`         | —                              | `shared/git/dotfiles` sets `core.hooksPath = ~/.config/git/hooks` for this repository |

## Common tasks

### Edit a tracked config

```bash
$EDITOR ~/dotfiles/shared/<tool>/<file>
# Symlinks are already in place — the change takes effect on the next program load.
```

### Add a machine-local override

```bash
mkdir -p ~/dotfiles/local/<tool>
$EDITOR ~/dotfiles/local/<tool>/<file>
cd ~/dotfiles && stow -v --restow --target="$HOME/.config" --no-folding local
```

Example: personal directory shortcuts such as `alias gs='cd ~/self/'` belong in `local/zsh/local.zsh`, not in `shared/zsh/main.zsh`.

### Add a new tool to shared

Replace the sample tool and file names with your own. Copy only a config you can share publicly and move the entire original directory into the backup.

```bash
(
  set -e
  cd ~/dotfiles
  tool=mytool
  file=config.toml
  mkdir -p "shared/$tool"
  cp "$HOME/.config/$tool/$file" "shared/$tool/"
  backup=$(mktemp -d "$HOME/.config.bak.XXXXXX")
  echo "Backup directory $backup"
  mv "$HOME/.config/$tool" "$backup/"
  stow -v --restow --target="$HOME/.config" --no-folding shared
)
```

### Paste a clipboard image in yazi

In yazi, press `Ctrl+V` in the target directory to save the macOS clipboard image as `YYYYMMDD-HHMMSS.png` (local time; collisions get `_1`, `_2`, …). A rename prompt opens with the filename stem prefilled: press `Enter` to keep it, or `Ctrl+U` to clear it and type a new name (`.png` is appended automatically). Canceling keeps the timestamp-named image. If you switch directory or tab while the image is saving, it is still saved under the timestamp name without opening the rename prompt or moving you back; repeated presses while a paste is in progress are ignored. Requires `pngpaste` (`bash install.sh` installs it, or `brew install pngpaste`).

### Restow after structural changes (adding/removing files)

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

### Uninstall (revert to a plain `~/.config`)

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

Uninstalling removes the Stow links and this clone's `~/.config/git/dotfiles` include, leaving other Git includes intact.

- If a tool directory was removed from a package, a normal `-D` can leave broken links. Only if links remain, preview cleanup with `cd ~/dotfiles && stow -n -v -D --compat --no-folding -t "$HOME/.config" shared`. This scans the entire target tree and can list broken links into other packages. Review every `UNLINK` before rerunning without `-n`. For local, substitute `local` for the final `shared` only if `local/` still exists.
- If you added `source "$HOME/.config/zsh/main.zsh"` to `~/.zshrc` in step 8, remove that line before opening a new terminal.
- Move the tool directories back individually from the recorded `~/.config.bak.*` backup. Restore the separate `~/.gitconfig` backup if needed. Check any existing files, directories or symlinks first and merge or move them aside to avoid overwriting or nesting. Recheck your Git identity in an unrelated repository.

## Conventions

- **Local file naming.** Files inside `local/` either end with `.local` (e.g. `config.local`) or start with `local.` (e.g. `local.conf`). `.gitignore` enforces `shared/**/*.local` and `shared/**/local.*` as a typo guard, so a misplaced local file can't sneak into git.
- **Yazi plugins.** Only the four self-written plugins under `shared/yazi/plugins/` are tracked. Anything `ya pkg install` installs (piper, rich-preview, toggle-pane, …) is blocked by `shared/yazi/plugins/*.yazi/` plus a `!`-allowlist for the four self-written ones.
- **Git identity.** The public identity (`Sniper <169253722+Sniperqwer@users.noreply.github.com>`) and hooks path loaded through `~/dotfiles/.git/config` take precedence over global defaults. Other repositories keep their own settings.
- **Global Git writes.** When `~/.gitconfig` is absent, `git config --global` may write through the symlink to `shared/git/config`. Use it only for shareable settings. Keep your machine's identity and private settings in `local/git/config.local` and review `git diff --cached` before committing.
- **Yazi bookmark slots.** `shared/yazi/keymap.toml` pre-registers `g+<letter>` for `s w p r i j m n b k t u v x y z q` — they all dispatch to the `goto-bookmark` plugin. To add a new jump on a machine, edit `local/yazi/local.lua` only (no shared change needed). The plugin shows a notification if a letter has no entry. Built-in yazi g-navigations are kept untouched: `g+g`, `g+h`, `g+c`, `g+d`, `g+f`, `g+<Space>`.
- **Keep both READMEs in sync with `shared/`.** `shared/git/dotfiles` enables `shared/git/hooks/pre-commit` only for `~/dotfiles`. When you add, remove or rename a top-level `shared/<tool>/` directory, the hook requires a staged addition or modification to each of `README.md` and `README.zh-CN.md`. Deleting a README does not count. Bypass intentionally with `git commit --no-verify`.
- **README lint is repo-local.** `.markdownlint-cli2.yaml` configures `markdownlint-cli2` for this repository's READMEs only; it is not a machine-wide Markdown policy.
- **Typora dependency.** The zsh `md` alias and yazi `open-typora` plugin expect Typora. It is installed by `bash install.sh --cask` or `bash install.sh --all`.
- **Yazi image paste dependency.** The yazi `paste-image` plugin (`Ctrl+V` in the manager) uses `pngpaste` to save the macOS clipboard image. It is installed by `bash install.sh` (CLI), or separately with `brew install pngpaste`.
- **Guarded zsh integrations.** `shared/zsh/main.zsh` only initializes optional brew shell integrations when the relevant files or commands exist, so a partial bootstrap does not break shell startup.

## For LLM agents (Claude Code etc.)

**Where new content goes**:

- Cross-machine, nothing machine-specific or sensitive → `shared/<tool>/...`
- Specific to one machine (machine identity/email, local or internal paths, proxy/network settings, private bookmarks, API tokens — anything that differs per machine or shouldn't be public) → `local/<tool>/...`

**Hard rules**:

1. **Never** write private or machine-identifying strings into `shared/` — it's public. This covers anything that ties the config to a person, machine, or network: personal **or** employer email, company names, internal hostnames, kube context names, internal infra paths, absolute machine paths, tokens/secrets. When unsure, default to `local/`.
2. **Never** commit anything under `local/`. It's gitignored — don't bypass it.
3. **Never** add a `user.name` / `user.email` to `shared/git/config`. The machine's default identity belongs in `local/git/config.local`, or per-repo in a target repo's own `.git/config`.
4. **Don't** disable `--no-folding` when running stow. Karabiner-Elements and `ya pkg` depend on `~/.config/<tool>/` being a real directory.
5. **Don't** add files under `shared/yazi/plugins/<upstream>.yazi/`. Those are managed by `ya pkg` and `.gitignore` will block them anyway.
6. **When you add, remove or rename a top-level `shared/<tool>/` directory, you MUST update both `README.md` and `README.zh-CN.md` in the same commit.** Update the "Layout" tree, the "What's tracked + load mechanism" table and any tool-specific hard rules. Stage both files as additions or modifications.
7. **When you introduce a hard rule that changes contributor behavior, add it to both READMEs.** The "Hard rules" lists are the source of truth for both humans and agents.

**Useful greps for context**:

```bash
git ls-files                            # everything tracked
rg -l '~/\.config/' shared/             # files that reference deployed paths
git config --show-scope --show-origin --get user.email  # scope and source of the effective email
markdownlint-cli2 README.md README.zh-CN.md
readlink ~/.config/<tool>/<file>        # confirm the symlink target
```

**Adding a new soft-load bridge** (a `shared/` config that should pick up a `local/` override): prefer the tool's native include mechanism — zsh `source`, git `[include]`, ghostty `config-file = ?...`. For Lua-based tools use `pcall(dofile, ...)`. If the tool has no include mechanism (karabiner, starship), keep everything in `shared/` and don't invent one.

## Troubleshooting

- **`g w` in yazi shows "No bookmark key given".** The `goto-bookmark` plugin's entry signature must be `function entry(self, job)` — yazi 26.x passes `self` as the first argument. Verify the plugin file if this regresses after a yazi upgrade.
- **Karabiner-Elements replaced the symlink with a regular file**

  The GUI may replace the symlink through an atomic rename when saving changes. Quit Karabiner-Elements and confirm that `~/.config/karabiner/karabiner.json` is now a regular file. Compare both configs and merge any changes you want to share into `~/dotfiles/shared/karabiner/karabiner.json`. Move the regular file into a backup, then restow shared.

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

- **Wrong email or hooks path in dotfiles.** Check the [repository include](#migrate-an-existing-clone) and symlinks. Run `git -C ~/dotfiles config --show-scope --show-origin --get-all user.email` to see the load order. Even if `user.email` is correct, `author.email`, `committer.email`, or the environment variables `GIT_AUTHOR_EMAIL` and `GIT_COMMITTER_EMAIL` can change the commit identities. Check those settings and rerun both `git var` commands. For hooks, use `core.hooksPath` as the query key.
- **Stow reports a conflict on first deploy.** Stow can reuse existing directories. Check the reported path and move any conflicting file or external symlink into a backup. If both packages provide the same path, resolve that overlap first. Return to `~/dotfiles` and resume at the failed deployment step, skipping the backup in step 3.
- **Broken links remain after removing a tool directory.** A normal `-R` may skip directories that no longer exist in the package. Preview with `cd ~/dotfiles && stow -n -v -R --compat --no-folding -t "$HOME/.config" shared`. The `--compat` scan covers the entire target tree and may remove broken links to other packages too. Review the `UNLINK` and `LINK` entries before rerunning without `-n`. If you removed a tool from `local/` and the package still exists, replace the final `shared` with `local`.
- **The pre-commit hook reports missing README updates.** You added, removed or renamed a top-level `shared/<tool>/` directory. Run `git diff --cached --name-status -- README.md README.zh-CN.md` and check that both files show `A` or `M`. Update and stage any missing README, then retry the commit. Use `--no-verify` only when bypassing intentionally.
- **`g+s` (or any `g+<letter>`) in yazi shows "No bookmark for: X".** Add `X = "..."` to `local/yazi/local.lua`. All reserved letters in shared keymap dispatch to the bookmark plugin; the actual paths live in `local/`.
