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

Requires macOS and Homebrew (see [brew.sh](https://brew.sh)). `stow` and other CLI deps can be installed via `install.sh` in step 2.
Clone into `~/dotfiles` so the pre-commit hook recognizes the repository. If you've already deployed these dotfiles, skip to [Migrate an existing clone](#migrate-an-existing-clone).

```bash
# 1. Clone
git clone git@github.com:Sniperqwer/dotfiles.git ~/dotfiles

# 2. (Optional) Install the brew packages this repo depends on.
#    See `bash install.sh -h` for flags. Skip if you manage brew packages yourself.
cd ~/dotfiles && bash install.sh        # CLI only
# bash install.sh --all                  # CLI + casks (Ghostty, WezTerm, Karabiner, Typora, font)

# Check once for an existing global Git config before deployment
if [[ -e "$HOME/.gitconfig" || -L "$HOME/.gitconfig" ]]; then
  ls -ld "$HOME/.gitconfig"
fi
```

If the check lists `~/.gitconfig`, review its contents and any symlink target. Merge shareable settings into `shared/git/config` and put your machine's identity and private settings in `local/git/config.local`. Once you've verified the migration, use `mv` to move the old file to a backup location. The check only lists the file. If you keep it, its settings override matching global defaults.

**Run this block only on the first deployment.** Quit any apps that may write to their configs. Step 3 moves each listed tool's entire existing config directory, including old plugins and local overrides. If the directory is a symlink, it moves only the link. Save the backup path it prints. For routine updates, use the restow instructions below.

```bash
(
  set -e
  cd ~/dotfiles

  # 3. Create the target and back up existing configs as needed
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

  # 4. Deploy shared
  stow -v --target="$HOME/.config" --no-folding shared

  # 5. Deploy machine-specific overrides only when local/ exists
  if [[ -d local ]]; then
    stow -v --target="$HOME/.config" --no-folding local
  fi

  # 6. Enable the noreply identity and hooks in this clone's .git/config
  git -C ~/dotfiles config --local --fixed-value --replace-all \
    include.path '~/.config/git/dotfiles' '~/.config/git/dotfiles'
)
```

You can repeat step 6 on its own. The second path is an exact match filter, so Git consolidates identical entries and preserves other `include.path` values. After deployment, verify that the email and hooks path both have `local` scope.

```bash
# 7. Verify the GitHub noreply email and ~/.config/git/hooks
git -C ~/dotfiles config --show-scope --show-origin --get user.email
git -C ~/dotfiles config --show-scope --show-origin --get core.hooksPath
ls -l ~/.config/git/hooks/pre-commit             # → symlink into shared/git/hooks/
[ -x ~/.config/git/hooks/pre-commit ] && echo "hook executable: yes"

#    If the hook exists but lacks execute permission, restore it
#    chmod +x ~/dotfiles/shared/git/hooks/pre-commit

# 8. Make sure ~/.zshrc sources main.zsh. Add this line if missing
#    source "$HOME/.config/zsh/main.zsh"

# 9. (yazi only) install upstream plugins listed in package.toml
cd ~/.config/yazi && ya pkg install
```

Keep `--no-folding` so `~/.config/<tool>/` stays a real directory. New files created by tools stay there. Writing directly through an existing symlink still changes its source file in the repo.

## Migrate an existing clone

Run this once on each machine where you've already deployed the dotfiles, after updating the repo and before your next commit. Git leaves the local `.git/config` untouched during `pull`. If your Stow links are intact, you can keep the current clone and deployment. Skip the first-time backup step.

```bash
git -C ~/dotfiles config --local --fixed-value --replace-all \
  include.path '~/.config/git/dotfiles' '~/.config/git/dotfiles'

git -C ~/dotfiles config --show-scope --show-origin --get user.email
git -C ~/dotfiles config --show-scope --show-origin --get core.hooksPath
```

Both results should show `local` scope, with the email from `~/.config/git/identity-personal` and the hooks path from `~/.config/git/dotfiles`. If those links are missing, follow the restow instructions below and check again.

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

Uninstalling removes the Stow links and this clone's `~/.config/git/dotfiles` include, leaving other Git includes intact. To restore old configs, move each tool directory back from the `~/.config.bak.*` backup you recorded during setup. If a directory with the same name remains, inspect it and move it aside or merge the files to avoid nesting the backup inside it.

## Conventions

- **Local file naming.** Files inside `local/` either end with `.local` (e.g. `config.local`) or start with `local.` (e.g. `local.conf`). `.gitignore` enforces `shared/**/*.local` and `shared/**/local.*` as a typo guard, so a misplaced local file can't sneak into git.
- **Yazi plugins.** Only the four self-written plugins under `shared/yazi/plugins/` are tracked. Anything `ya pkg install` installs (piper, rich-preview, toggle-pane, …) is blocked by `shared/yazi/plugins/*.yazi/` plus a `!`-allowlist for the four self-written ones.
- **Git identity.** The public identity (`Sniper <169253722+Sniperqwer@users.noreply.github.com>`) and hooks path loaded through `~/dotfiles/.git/config` take precedence over global defaults. Other repositories keep their own settings.
- **Global Git writes.** When `~/.gitconfig` is absent, `git config --global` may write through the symlink to `shared/git/config`. Use it only for shareable settings. Keep your machine's identity and private settings in `local/git/config.local` and review `git diff --cached` before committing.
- **`CLAUDE.md` is gitignored repo-wide.** If you want repo-level Claude Code instructions, add a section here instead.
- **Yazi bookmark slots.** `shared/yazi/keymap.toml` pre-registers `g+<letter>` for `s w p r i j m n b k t u v x y z q` — they all dispatch to the `goto-bookmark` plugin. To add a new jump on a machine, edit `local/yazi/local.lua` only (no shared change needed). The plugin shows a notification if a letter has no entry. Built-in yazi g-navigations are kept untouched: `g+g`, `g+h`, `g+c`, `g+d`, `g+f`, `g+<Space>`.
- **README stays in sync with `shared/` structure.** A pre-commit hook at `shared/git/hooks/pre-commit`, wired only for `~/dotfiles` via `shared/git/dotfiles`, blocks any commit that adds or removes a top-level `shared/<tool>/` directory unless both `README.md` and `README.zh-CN.md` are staged. Bypass intentionally with `git commit --no-verify`.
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
6. **When you add or remove a tool under `shared/<tool>/`, you MUST update BOTH `README.md` and `README.zh-CN.md`** in the same commit: the "Layout" tree, the "What's tracked + load mechanism" table, and any tool-specific hard rules. The pre-commit hook requires both files to be staged.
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

- **Wrong email or hooks path in dotfiles.** Follow [Migrate an existing clone](#migrate-an-existing-clone) to check the repository include and symlinks. If the problem persists, run `git -C ~/dotfiles config --show-scope --show-origin --get-all user.email` to see whether a later setting overrides the public identity. For hooks, use `core.hooksPath` as the key.
- **Stow reports a conflict on first deploy.** Stow can reuse existing directories. Check the reported path and move any conflicting file or external symlink into a backup. If both packages provide the same path, resolve that overlap first. Return to `~/dotfiles` and resume at the failed deployment step, skipping the backup in step 3.
- **Broken links remain after removing a tool directory.** A normal `-R` may skip directories that no longer exist in the package. Run `cd ~/dotfiles && stow -v -R --compat --target="$HOME/.config" --no-folding shared` to scan the entire target tree during unstow. If you removed a tool from `local/` and the package still exists, replace the final `shared` with `local`.
- **`pre-commit` hook blocks a commit complaining about README sync.** You added or removed a top-level `shared/<tool>/` directory. Update both `README.md` and `README.zh-CN.md`, stage both files, and commit again; pass `--no-verify` only when bypassing intentionally.
- **`g+s` (or any `g+<letter>`) in yazi shows "No bookmark for: X".** Add `X = "..."` to `local/yazi/local.lua`. All reserved letters in shared keymap dispatch to the bookmark plugin; the actual paths live in `local/`.
