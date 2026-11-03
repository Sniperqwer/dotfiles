# CLAUDE.md

Personal macOS dotfiles, deployed with GNU Stow into `~/.config/`. See `README.md` for setup.

## Layout

- `shared/<tool>/`: tracked, portable. Never put machine-specific or identifying content here.
- `local/<tool>/`: per-machine overrides, gitignored, may not exist. Never commit it.
- `~/.config/<tool>/` files are symlinks into this repo, so edit files under `shared/`, not under `~/.config/`.
- Every `shared/` config soft-loads its `local/` counterpart (source if present, skip silently if missing). Keep that working on a clean clone.

## Rules

- Root `.gitignore` is default-deny (`/*`). A new root-level file must be whitelisted with `!/name`.
- Adding or removing a top-level `shared/<tool>/` dir: update both `README.md` and `README.zh-CN.md`. The pre-commit hook (`shared/git/hooks/pre-commit`) enforces this; bypass only with `--no-verify` when asked.
- Stow must use `--no-folding`.
- Yazi plugins installed via `ya pkg` are auto-ignored. Only own plugins are whitelisted in `.gitignore`.
- The repo path must stay `~/dotfiles`; the dotfiles-only git hook and identity include target it.
