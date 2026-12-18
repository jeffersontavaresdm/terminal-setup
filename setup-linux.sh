#!/bin/bash
# Full terminal setup for Ubuntu/Debian: zsh, Oh My Zsh, Starship, Nerd Font, dark terminal
# colors and the Claude Code statusline.
#
# Safe to run again. It never replaces your ~/.zshrc (it appends one marked block) and it adds a
# new terminal profile instead of changing yours.
#
# Usage: bash setup-linux.sh [--no-compact]
#   --no-compact   keep Claude Code's default auto-compact point

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONF="$HOME/.config/terminal-setup"
STAMP="$(date +%Y%m%d%H%M%S)"

PROFILE_NAME="Terminal Setup"
PROFILE_ID="7e2a11a1-5e70-4d20-8022-1d20221d2022"
FONT="FiraCode Nerd Font Mono 13"
BG="#1d2022"
FG="#e4eef5"
COLORS=("#343638" "#f07178" "#87d788" "#ffc106" "#5eafff" "#d787d7" "#88d7d7" "#a8a8a8"
        "#767676" "#ff8b92" "#a5e6a5" "#ffd75f" "#8cc8ff" "#e6a8e6" "#a8e6e6" "#e4eef5")

step() { printf '\n\033[36m==> %s\033[0m\n' "$1"; }
note() { printf '\033[33m    %s\033[0m\n' "$1"; }
die()  { printf '\033[31m%s\033[0m\n' "$1" >&2; exit 1; }

for arg in "$@"; do
    [ "$arg" = "--no-compact" ] || die "Unknown option: $arg. Usage: bash setup-linux.sh [--no-compact]"
done
[ "$(uname -s)" = "Linux" ] || die "This script is for Linux."
command -v apt-get >/dev/null || die "This script needs apt (Ubuntu, Debian, Mint, Pop!_OS)."
[ "$(id -u)" -ne 0 ] || [ -z "${SUDO_USER:-}" ] || die "Run it without sudo. It asks for your password when needed."
SUDO="sudo"
[ "$(id -u)" -ne 0 ] || SUDO=""

step "Packages"
$SUDO apt-get update -qq
$SUDO apt-get install -y -qq zsh git curl jq bc fzf ripgrep bat zoxide fontconfig xz-utils >/dev/null
# Ubuntu 24.04 and later have eza; 22.04 still has exa.
$SUDO apt-get install -y -qq eza >/dev/null 2>&1 || $SUDO apt-get install -y -qq exa >/dev/null 2>&1 \
    || note "eza not available, 'ls' will be used instead."

step "Oh My Zsh and plugins"
clone() { [ -d "$2" ] || git clone -q --depth 1 "https://github.com/$1.git" "$2"; }
clone ohmyzsh/ohmyzsh "$HOME/.oh-my-zsh"
clone zsh-users/zsh-autosuggestions "$HOME/.oh-my-zsh/custom/plugins/zsh-autosuggestions"
clone zsh-users/zsh-syntax-highlighting "$HOME/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting"

step "Starship prompt"
mkdir -p "$HOME/.local/bin" "$HOME/.config"
if ! command -v starship >/dev/null && [ ! -x "$HOME/.local/bin/starship" ]; then
    curl -fsSL https://starship.rs/install.sh | sh -s -- -y -b "$HOME/.local/bin" >/dev/null
fi
if [ -f "$HOME/.config/starship.toml" ] && ! cmp -s "$HERE/configs/starship/starship.toml" "$HOME/.config/starship.toml"; then
    cp "$HOME/.config/starship.toml" "$HOME/.config/starship.toml.bak.$STAMP"
fi
cp "$HERE/configs/starship/starship.toml" "$HOME/.config/starship.toml"

step "FiraCode Nerd Font"
FONT_DIR="$HOME/.local/share/fonts/FiraCodeNerdFont"
if [ -z "$(fc-list 'FiraCode Nerd Font Mono')" ]; then
    mkdir -p "$FONT_DIR"
    curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/FiraCode.tar.xz | tar -xJ -C "$FONT_DIR"
    fc-cache -f "$FONT_DIR"
fi

step "Zsh config"
mkdir -p "$CONF"
cp "$HERE/configs/zsh/zshrc" "$CONF/zshrc"
cp "$HERE/configs/zsh/shell_aliases" "$CONF/aliases"
MARK="# >>> terminal-setup >>>"
if ! grep -qsF "$MARK" "$HOME/.zshrc"; then
    [ ! -f "$HOME/.zshrc" ] || cp "$HOME/.zshrc" "$HOME/.zshrc.bak.$STAMP"
    cat >> "$HOME/.zshrc" <<'BLOCK'

# >>> terminal-setup >>>
# Keep this block at the end. Put your own settings above it.
[ -f ~/.config/terminal-setup/zshrc ] && source ~/.config/terminal-setup/zshrc
# <<< terminal-setup <<<
BLOCK
fi

step "Terminal colors and font"
has_schema() { command -v gsettings >/dev/null && gsettings list-schemas 2>/dev/null | grep -qx "$1"; }
# Adds an item to a gsettings list value such as ['a', 'b'], '@as []' included.
add_to_list() {
    case "$1" in
        *"'$2'"*) echo "$1" ;;
        "@as []"|"[]") echo "['$2']" ;;
        *) echo "${1%]}, '$2']" ;;
    esac
}
DONE=""
if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
    note "No desktop session here (SSH, container or WSL), so colors and font were not applied."
else
    if has_schema org.gnome.Terminal.ProfilesList; then
        P="org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:$PROFILE_ID/"
        PALETTE="$(printf "'%s', " "${COLORS[@]}")"
        gsettings set "$P" visible-name "$PROFILE_NAME"
        gsettings set "$P" use-theme-colors false
        gsettings set "$P" background-color "$BG"
        gsettings set "$P" foreground-color "$FG"
        gsettings set "$P" palette "[${PALETTE%, }]"
        gsettings set "$P" use-system-font false
        gsettings set "$P" font "$FONT"
        LIST="$(gsettings get org.gnome.Terminal.ProfilesList list)"
        gsettings set org.gnome.Terminal.ProfilesList list "$(add_to_list "$LIST" "$PROFILE_ID")"
        gsettings set org.gnome.Terminal.ProfilesList default "$PROFILE_ID"
        DONE+="GNOME Terminal "
    fi
    if has_schema org.gnome.Ptyxis; then
        PALETTES="$HOME/.local/share/org.gnome.Ptyxis/palettes"
        mkdir -p "$PALETTES"
        {
            printf '[Palette]\nName=%s\nBackground=%s\nForeground=%s\nCursor=%s\n' "$PROFILE_NAME" "$BG" "$FG" "$FG"
            for i in "${!COLORS[@]}"; do printf 'Color%d=%s\n' "$i" "${COLORS[$i]}"; done
        } > "$PALETTES/terminal-setup.palette"
        ID="${PROFILE_ID//-/}"
        P="org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/$ID/"
        gsettings set "$P" label "$PROFILE_NAME"
        gsettings set "$P" palette terminal-setup
        LIST="$(gsettings get org.gnome.Ptyxis profile-uuids)"
        gsettings set org.gnome.Ptyxis profile-uuids "$(add_to_list "$LIST" "$ID")"
        gsettings set org.gnome.Ptyxis default-profile-uuid "$ID"
        gsettings set org.gnome.Ptyxis use-system-font false
        gsettings set org.gnome.Ptyxis font-name "$FONT"
        DONE+="Ptyxis "
    fi
    if [ -n "$DONE" ]; then
        echo "    Profile '$PROFILE_NAME' is now the default in: $DONE"
    fi
fi
if [ -z "$DONE" ]; then
    note "Set these by hand in your terminal: font '$FONT', background $BG, text $FG."
fi

step "Claude Code statusline"
bash "$HERE/configs/claude-code/install.sh" "$@"

step "Default shell"
USER_NAME="$(id -un)"
ZSH_BIN="$(command -v zsh)"
if [ "$(getent passwd "$USER_NAME" | cut -d: -f7)" != "$ZSH_BIN" ]; then
    $SUDO chsh -s "$ZSH_BIN" "$USER_NAME" || note "Could not change it. Run: chsh -s $ZSH_BIN"
fi

# zsh does not read ~/.bashrc: point at tool setup the person may miss. Line numbers only, no values.
if [ -f "$HOME/.bashrc" ]; then
    LINES_FOUND="$(grep -nE '^[^#]*(PATH=|NVM_DIR|sdkman|asdf|pyenv|rbenv|JAVA_HOME|cargo/env)' "$HOME/.bashrc" | cut -d: -f1 | paste -sd, - || true)"
    [ -z "$LINES_FOUND" ] || note "zsh does not read ~/.bashrc. Copy what you need to ~/.zshrc, above the block. Check lines: $LINES_FOUND"
fi

step "Done"
echo "    Log out and back in, then open the terminal."
