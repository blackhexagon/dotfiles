# Omarchy environment is also needed in non-interactive shells.
[[ -r /usr/share/omarchy/default/bash/env-bootstrap ]] && source /usr/share/omarchy/default/bash/env-bootstrap

# If not running interactively, don't do anything else
[[ $- != *i* ]] && return

[ -f /etc/debian_version ] && IS_DEBIAN=1 || IS_DEBIAN=0

if [ "$IS_DEBIAN" = 1 ]; then
  [[ -r "$HOME/.local/share/blesh/ble.sh" ]] && source -- ~/.local/share/blesh/ble.sh
else
  [[ -r /usr/share/blesh/ble.sh ]] && source /usr/share/blesh/ble.sh --noattach
fi

# All the default Omarchy aliases and functions
# (don't mess with these directly, just overwrite them here!)
if [ "$IS_DEBIAN" != 1 ]; then
  source "${OMARCHY_PATH:-/usr/share/omarchy}/default/bash/rc"
fi

source "$HOME/completion-for-pnpm.bash"
[[ -r "$HOME/.env" ]] && source "$HOME/.env"
source "$HOME/bash/git.sh"
source "$HOME/bash/tmux.sh"
source "$HOME/bash/pwd.sh"
source "$HOME/bash/audio.sh"
source "$HOME/bash/clip.sh"

if [ "$IS_DEBIAN" = 1 ]; then
  export PATH="$HOME/.local/bin:$PATH"
fi
export PATH="$HOME/.opencode/bin:$HOME/.config/composer/vendor/bin:$HOME/.local/share/../bin/env::$PATH"
export EDITOR="nvim"

if [ "$IS_DEBIAN" = 1 ]; then
  alias cat='batcat -pp'
else
  alias cat='bat -pp'
fi
unalias vi 2>/dev/null
vi() {
  if [ $# -eq 0 ]; then
    nvim .
  else
    nvim "$@"
  fi
}
alias c='opencode'
alias ll='eza --long --header --git --icons --all --group-directories-first --time-style=relative'
alias scripts="cat package.json | jq --color-output '.scripts'"
if [ "$IS_DEBIAN" = 1 ]; then
  alias laptop-off='hyprctl keyword monitor eDP-1,disable,auto,auto'
  alias laptop-on='hyprctl keyword monitor eDP-1,preferred,auto,auto'
else
  alias laptop-off='omarchy hyprland monitor internal off'
  alias laptop-on='omarchy hyprland monitor internal on'
fi
alias grhh='git reset --hard'
alias gsb='git status --short --branch'
alias gcan!='git commit --verbose --all --no-edit --amend'
alias glog='git log --oneline --decorate --graph'
alias ggpull='git pull origin "$(git_current_branch)"'
alias ggpush='git push origin "$(git_current_branch)"'
alias gcm='git checkout "$(git_main_branch)"'
alias gcd='git checkout "$(git_develop_branch)"'

killport() {
  # Get port from argument or prompt
  local port=$1
  if [ -z $port ]; then
    read -p Enter the port number you want to kill: port
  fi

  # Use fuser to kill all processes on the port
  if sudo fuser -k $port/tcp 2>/dev/null; then
    sleep 1
    if sudo fuser $port/tcp 2>/dev/null | grep -q .; then
      echo Process did not terminate, forcing it to stop...
      sudo fuser -k -9 $port/tcp 2>/dev/null
    fi
    echo Process killed.
  else
    echo No process found running on port $port.
  fi
}

tunnel() {
  # Get port from argument or prompt
  local port=$1
  if [ -z "$port" ]; then
    read -p "Enter the port number to tunnel: " port
  fi

  # Optional host (defaults to "home")
  local host=${2:-home}

  echo "Tunneling localhost:$port -> $host:$port (Ctrl-C to stop)..."
  ssh -N -L "$port:localhost:$port" "$host"
}

fif() {
  if [ ! "$#" -gt 0 ]; then
    echo "Need a string to search for!"
    return 1
  fi
  rg --files-with-matches --no-messages "$1" | fzf --preview 'bat -pp --color=always {}' --preview-window '~3' | xargs $EDITOR
}

if [ "$IS_DEBIAN" = 1 ]; then
  export MISE_NODE_VERSION=22
  eval "$(zoxide init bash)"
  eval "$(starship init bash)"
  if command -v mise >/dev/null 2>&1; then
    eval "$(mise activate bash)"
  fi
fi

[[ ! ${BLE_VERSION-} ]] || ble-attach
