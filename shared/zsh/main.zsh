typeset -gU path PATH
export PATH="$HOME/.local/bin:/opt/homebrew/sbin:/opt/homebrew/bin:$PATH"
export STARSHIP_CONFIG=~/.config/starship/starship.toml
export EDITOR="nvim"

alias gc='cd ~/.config/'
alias lg='lazygit'
alias md='open -a "Typora"'

# Copy piped or redirected input to the clipboard and echo it to the terminal.
ccp() {
  if [ -t 0 ]; then
    echo "Usage: some_command | ccp" >&2
    return 1
  fi
  tee /dev/tty | pbcopy
}

function y() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  yazi "$@" --cwd-file="$tmp"
  IFS= read -r -d '' cwd < "$tmp"
  [ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
  rm -f -- "$tmp"
}

ZSH_HIGHLIGHTING="/opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
ZSH_AUTOSUGGESTIONS="/opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh"

# Bind autosuggestion widgets only on the first prompt.
ZSH_AUTOSUGGEST_MANUAL_REBIND=1
[ -r "$ZSH_AUTOSUGGESTIONS" ] && source "$ZSH_AUTOSUGGESTIONS"

if command -v starship >/dev/null 2>&1; then
  eval "$(starship init zsh)"
  # Skip rendering the unused Starship right prompt.
  RPROMPT=''
fi

command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init zsh)"

[ -r "$ZSH_HIGHLIGHTING" ] && source "$ZSH_HIGHLIGHTING"

# Load machine-local overrides if present.
if [[ -f "$HOME/.config/zsh/local.zsh" ]]; then
  source "$HOME/.config/zsh/local.zsh"
fi
