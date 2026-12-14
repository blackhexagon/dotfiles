# Dotfiles Setup

Automated setup for new computers with proper dependency management and error handling.

## Omarchy Quatro

Quatro uses `.config/hypr/*.lua` and `.config/omarchy/shell.json` for the desktop.
Terminal and Neovim themes now come from `~/.local/state/omarchy/current/theme/`.
The existing keybindings, centered-master layout, and 5/15-minute idle timings
are preserved.

```bash
# Install the custom keyboard before applying the Hyprland configuration
./scripts/keyboard.sh --user

# First run: installs Stow if needed (Omarchy and Debian/Ubuntu), then links
./scripts/dotfiles.sh --simulate
./scripts/dotfiles.sh

# Install the shell plugins; shell.json places them in the bar
./scripts/omarchy-plugins.sh

hyprctl reload
hyprctl configerrors
omarchy restart terminal
```

`.XCompose` uses standard locale defaults so the personal sequences work on
both platforms.

### Keeping in sync

The repository is one Stow package: every file in it is symlinked from the same
path under `~`. Editing `~/.config/...` therefore edits the repository, and
`git status` shows the change.

| File | Purpose |
| --- | --- |
| `.stowrc` | Options for `stow .`: target `~`, and one link per file instead of per directory, so apps can keep their own files next to the linked ones. |
| `.stow-local-ignore` | What is not linked: `README.md`, `scripts/`, `keyboard/`, `skills.sh`, `wallpaper.jpg`, `.env.example`. It replaces Stow's built-in ignore list. |

#### After pulling

Run these from the repository root; Stow only reads `.stowrc` from the current
directory.

```bash
git pull
stow .           # link files the pull added
mise install     # install tools the pull added to .config/mise/config.toml
hyprctl reload   # when .config/hypr changed
```

`stow -n -v .` lists what is still unlinked; it prints only the simulation
notice when everything is in place.

mise runs a tool's `postinstall` only when it installs that tool. On a machine
that already had Python, install PyGObject once by hand; the Hertz Radio plugin
needs it:

```bash
mise exec python -- python -m pip install PyGObject
```

#### Conflicts

Stow links nothing while any target conflicts, so one stale file leaves every
newly added file unlinked. A conflict means the target is a real file instead
of a symlink:

- it existed before the repository tracked it, or
- an app saved its config by replacing the symlink. The `omarchy bar` and
  `omarchy dock` commands do this to `shell.json`; changes made in the bar
  itself keep the link.

Pull those copies into the repository, then decide per file:

```bash
git status       # commit or stash first; --adopt overwrites the repository copy
stow --adopt .   # move the live copies into the repository and relink them
git diff         # commit what the app changed, or drop it with: git restore .
omarchy-shell shell reloadConfig
```

#### Shell plugins

`./scripts/omarchy-plugins.sh` only installs the plugins. `shell.json` enables
them and places them in the bar, so the script fails with a warning when
`~/.config/omarchy/shell.json` is not linked to the repository: the plugins
would be installed but stay `disabled` in `omarchy plugin list`.

#### Monitors

Monitor scale, resolution and arrangement are not versioned. Set them on each
machine in the Omarchy monitor panel in the top bar, or with
`omarchy hyprland monitor scaling`. The choice is saved for that monitor in
`~/.local/state/omarchy/monitors/settings`. `.config/hypr/monitors.lua` keeps
Omarchy's template with every example commented out.

## Quick Start

### Automated Setup (Recommended)

```bash
# Clone the repository
git clone https://github.com/blackhexagon/dotfiles.git
cd dotfiles

# Run automated setup
./master-setup.sh
```

### Setup Options

```bash
# Interactive setup with prompts (default)
./master-setup.sh

# Fully automated (skip interactive scripts)
./master-setup.sh --unattended

# Preview what would be executed
./master-setup.sh --dry-run

# Resume after shell restart
./master-setup.sh --resume

# Install specific phase only
./master-setup.sh --phase dev-tools

# Reset and start fresh
./master-setup.sh --reset
```

## Setup Phases

The automated setup runs in these phases with proper dependency management:

### 1. Foundation
- **essential-installs.sh** - Base system packages
- **zsh.sh** - Zsh shell installation (requires terminal restart)

### 2. Shell Configuration  
- **zsh-plugins.sh** - Oh My Zsh plugins
- **font.sh** - JetBrains Mono Nerd Font

### 3. Development Tools
- **nvm.sh** - Node Version Manager
- **github.sh** - GitHub CLI (interactive)
- **neovim.sh** - Neovim editor
- **docker.sh** - Docker installation
- **docker-post-install.sh** - Docker post-setup

### 4. Configuration
- **tmux.sh** - Terminal multiplexer
- **dotfiles.sh** - Apply configurations with stow (interactive)

### 5. Customization
- **keyboard.sh** - Custom keyboard layout (interactive)

### 6. Optional Tools
- **bat.sh**, **gcloud.sh**, **phpactor.sh**, **ddev.sh**
- **aicommits.sh**, **style-gnome-terminal.sh**

## Features

- **Smart dependency management** - Scripts run in correct order
- **Shell restart handling** - Automatic resume after zsh installation
- **Error recovery** - Retry failed scripts, continue on non-critical failures
- **Interactive script management** - Skip or run scripts requiring user input
- **Idempotent execution** - Safe to re-run, skips completed scripts
- **Progress tracking** - Visual progress and detailed logging
- **Flexible execution** - Run all, specific phases, or individual scripts

## Manual Setup (Legacy)

If you prefer manual control, you can still run individual scripts:

### Set up SSH

```bash
mkdir .ssh
touch .ssh/id_rsa .ssh/id_rsa.pub
chmod 600 .ssh/id_rsa .ssh/id_rsa.pub
```

Populate with content from password manager.

### Individual Scripts

All scripts are located in the `scripts/` directory:

```bash
# Essential packages
./scripts/essential-installs.sh

# Zsh setup (requires restart)
./scripts/zsh.sh
# After restart:
./scripts/zsh-plugins.sh

# Development tools
./scripts/nvm.sh
./scripts/github.sh  # Interactive
./scripts/neovim.sh
./scripts/docker.sh
./scripts/docker-post-install.sh

# Configuration
./scripts/tmux.sh
./scripts/dotfiles.sh  # Interactive
```

## Troubleshooting

- **Setup logs**: Check `~/.dotfiles-setup.log` for detailed execution logs
- **Resume setup**: Use `./master-setup.sh --resume` after interruptions  
- **Reset state**: Use `./master-setup.sh --reset` to start fresh
- **Individual scripts**: Run specific scripts manually if needed

## Legacy Dotfiles Sync (Manual Method)

For manual dotfiles management using bare git repo:

```bash
# Create bare repo
git clone --bare git@github.com:blackhexagon/dotfiles.git $HOME/.cfg

# Set up config alias
echo "alias config='/usr/bin/git --git-dir=$HOME/.cfg/ --work-tree=$HOME'" >> ~/.bashrc
source ~/.bashrc

# Hide untracked files
config config --local status.showUntrackedFiles no

# Checkout dotfiles
config checkout
```
