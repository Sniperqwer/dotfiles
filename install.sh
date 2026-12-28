#!/usr/bin/env bash
# Install Homebrew packages for these dotfiles.

set -euo pipefail

if [[ -t 1 ]]; then
  C_RESET=$'\033[0m'; C_DIM=$'\033[2m'; C_RED=$'\033[31m'
  C_GREEN=$'\033[32m'; C_YELLOW=$'\033[33m'; C_BLUE=$'\033[34m'
else
  C_RESET=''; C_DIM=''; C_RED=''; C_GREEN=''; C_YELLOW=''; C_BLUE=''
fi

info()  { printf '%s[info]%s %s\n'  "$C_BLUE"   "$C_RESET" "$*"; }
ok()    { printf '%s[ ok ]%s %s\n'  "$C_GREEN"  "$C_RESET" "$*"; }
skip()  { printf '%s[skip]%s %s\n'  "$C_DIM"    "$C_RESET" "$*"; }
warn()  { printf '%s[warn]%s %s\n'  "$C_YELLOW" "$C_RESET" "$*" >&2; }
err()   { printf '%s[fail]%s %s\n'  "$C_RED"    "$C_RESET" "$*" >&2; }

usage() {
  cat <<'EOF'
Usage: bash install.sh [--cask | --all] [--dry-run]

  (default)     Install CLI formulas only
  --cask        Install casks only
  --all         Install CLI formulas and casks
  --dry-run     Preview without installing anything
  -h, --help    Show this help
EOF
}

MODE=cli
DRY_RUN=0

for arg in "$@"; do
  case "$arg" in
    --cask)    [[ $MODE == all ]] || MODE=cask ;;
    --all)     MODE=all ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) usage; exit 0 ;;
    *)         err "unknown flag: $arg"; usage; exit 1 ;;
  esac
done

if ! command -v brew >/dev/null 2>&1; then
  err "Homebrew not found. Install it from https://brew.sh and re-run this script."
  cat <<'EOF' >&2
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
EOF
  exit 1
fi

CLI_FORMULAS=(
  # Yazi and related tools
  yazi
  pngpaste
  glow
  bat
  exiftool
  ffmpeg
  imagemagick
  poppler
  rich-cli
  sevenzip
  fd
  ripgrep
  fzf
  zoxide

  # Shell
  starship
  zsh-autosuggestions
  zsh-syntax-highlighting

  # Editor, Git, and dotfiles tools
  neovim
  tmux
  lazygit
  stow

  # Command-line utilities
  jq
  tree
  tlrc
  eza
  lsd
  node
  markdownlint-cli2
  ruff
  uv
  kubernetes-cli
  gnupg
)

CASKS=(
  ghostty
  wezterm
  karabiner-elements
  typora
  font-lxgw-wenkai
)

FAILED=()

install_group() {
  local kind="$1" installed="$2" pkg
  shift 2

  # Pad both ends so the first and last names also match as whole lines.
  installed=$'\n'"$installed"$'\n'
  for pkg in "$@"; do
    if [[ $installed == *$'\n'"$pkg"$'\n'* ]]; then
      skip "$kind: $pkg (already installed)"
      continue
    fi
    if (( DRY_RUN )); then
      info "[dry-run] would install $kind: $pkg"
      continue
    fi

    info "installing $kind: $pkg"
    if brew install "--$kind" "$pkg"; then
      ok "installed: $pkg 🍺"
    else
      err "failed to install: $pkg"
      FAILED+=("$kind:$pkg")
    fi
  done
}

if (( DRY_RUN )); then
  info "dry-run mode: no packages will be installed"
fi

# Query all requested lists first to avoid a partial install if a query fails.
if [[ $MODE != cask ]]; then
  installed_formulas=$(brew list --formula -1) || exit 1
fi
if [[ $MODE != cli ]]; then
  installed_casks=$(brew list --cask -1) || exit 1
fi

if [[ $MODE != cask ]]; then
  info "==> CLI formulas (${#CLI_FORMULAS[@]} packages)"
  install_group formula "$installed_formulas" "${CLI_FORMULAS[@]}"
fi

if [[ $MODE != cli ]]; then
  info "==> Casks (${#CASKS[@]} packages)"
  install_group cask "$installed_casks" "${CASKS[@]}"
fi

echo
if (( ${#FAILED[@]} )); then
  warn "Some packages failed to install:"
  printf '  - %s\n' "${FAILED[@]}" >&2
  exit 1
fi

ok "Done. 🍺"
