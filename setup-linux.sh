#!/bin/bash
# Full terminal setup for Ubuntu/Debian: zsh, Oh My Zsh, Starship, Nerd Font, dark terminal
# colors and the Claude Code statusline.
#
# Safe to run again. It never replaces your ~/.zshrc (it appends one marked block) and it adds a
# new terminal profile instead of changing yours.
#
# Usage: bash setup-linux.sh [--no-compact | --undo]
#   --no-compact   keep Claude Code's default auto-compact point
#   --undo         put everything back as it was before the first run

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONF="$HOME/.config/terminal-setup"
STAMP="$(date +%Y%m%d%H%M%S)"

PROFILE_NAME="Terminal Setup"
PROFILE_ID="7e2a11a1-5e70-4d20-8022-1d20221d2022"
FONT="FiraCode Nerd Font Mono 13"
BG="#222733"
FG="#e0e0e0"
COLORS=("#35424c" "#b45648" "#6caa71" "#c4ac62" "#6d96b4" "#bd7bcd" "#7ccbcd" "#dee5eb"
        "#465c6d" "#df6c5a" "#79be7e" "#e5c872" "#67b5ed" "#d389e5" "#84dde0" "#e5eff5")

step() { printf '\n\033[36m==> %s\033[0m\n' "$1"; }
note() { printf '\033[33m    %s\033[0m\n' "$1"; }
die()  { printf '\033[31m%s\033[0m\n' "$1" >&2; exit 1; }

UNDO=0
case "${1:-}" in
    ""|--no-compact) ;;
    --undo) UNDO=1 ;;
    *) die "Unknown option: $1. Usage: bash setup-linux.sh [--no-compact | --undo]" ;;
esac
[ "$(uname -s)" = "Linux" ] || die "This script is for Linux."
command -v apt-get >/dev/null || die "This script needs apt (Ubuntu, Debian, Mint, Pop!_OS)."
[ "$(id -u)" -ne 0 ] || [ -z "${SUDO_USER:-}" ] || die "Run it without sudo. It asks for your password when needed."
SUDO="sudo"
[ "$(id -u)" -ne 0 ] || SUDO=""
# Without a terminal to type in (for example, run by an AI assistant), sudo asks in a desktop dialog.
# The password goes straight to sudo and is not stored or printed.
if [ -n "$SUDO" ] && ! { : < /dev/tty; } 2>/dev/null && ! sudo -n true 2>/dev/null; then
    { [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] && command -v zenity >/dev/null; } \
        || die "sudo needs your password. Run this in your own terminal: bash $HERE/setup-linux.sh $*"
    SUDO_ASKPASS="$(mktemp)"
    export SUDO_ASKPASS
    trap 'rm -f "$SUDO_ASKPASS"' EXIT
    printf '#!/bin/sh\nexec zenity --password --title="Terminal Setup: senha do computador" 2>/dev/null\n' > "$SUDO_ASKPASS"
    chmod 700 "$SUDO_ASKPASS"
    SUDO="sudo -A"
fi

BEFORE="$CONF/before"
USER_NAME="$(id -un)"
CLAUDE="$HOME/.claude"
GT_LIST="org.gnome.Terminal.ProfilesList"
GT_PROFILE="org.gnome.Terminal.Legacy.Profile:/org/gnome/terminal/legacy/profiles:/:$PROFILE_ID/"
PX_ID="${PROFILE_ID//-/}"
PX_PROFILE="org.gnome.Ptyxis.Profile:/org/gnome/Ptyxis/Profiles/$PX_ID/"
PX_PALETTE="$HOME/.local/share/org.gnome.Ptyxis/palettes/terminal-setup.palette"

has_schema() {
    [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ] && command -v gsettings >/dev/null \
        && gsettings list-schemas 2>/dev/null | grep -x "$1" >/dev/null  # not -q: it could break the pipe
}
current_shell() { getent passwd "$USER_NAME" | cut -d: -f7; }
is_local_account() { grep -q "^$USER_NAME:" /etc/passwd; }
# Adds or removes an item in a gsettings list value such as ['a', 'b'], '@as []' included.
add_to_list() {
    case "$1" in
        *"'$2'"*) echo "$1" ;;
        "@as []"|"[]") echo "['$2']" ;;
        *) echo "${1%]}, '$2']" ;;
    esac
}
drop_from_list() { echo "$1" | sed -e "s/, '$2'//" -e "s/'$2', //" -e "s/'$2'//"; }

# Keeps what --undo needs. Only the first run writes it, so a second run does not lose the original.
save_before() {
    [ ! -d "$BEFORE" ] || return 0
    rm -rf "$BEFORE.tmp"; mkdir -p "$BEFORE.tmp"; chmod 700 "$BEFORE.tmp"
    current_shell > "$BEFORE.tmp/shell"
    if has_schema "$GT_LIST"; then gsettings get "$GT_LIST" default > "$BEFORE.tmp/gnome-default"; fi
    if has_schema org.gnome.Ptyxis; then
        for key in default-profile-uuid use-system-font font-name; do
            gsettings get org.gnome.Ptyxis "$key" > "$BEFORE.tmp/ptyxis-$key"
        done
    fi
    [ ! -f "$HOME/.config/starship.toml" ] || cp "$HOME/.config/starship.toml" "$BEFORE.tmp/starship.toml"
    [ ! -f "$CLAUDE/statusline.sh" ] || cp "$CLAUDE/statusline.sh" "$BEFORE.tmp/statusline.sh"
    if [ -s "$CLAUDE/settings.json" ]; then
        jq '{statusLine, autoCompactWindow, pct: .env.CLAUDE_AUTOCOMPACT_PCT_OVERRIDE}' "$CLAUDE/settings.json" \
            > "$BEFORE.tmp/claude.json"
    else
        echo '{}' > "$BEFORE.tmp/claude.json"
    fi
    mv "$BEFORE.tmp" "$BEFORE"
}

# Puts a saved file back, or removes the one this script created.
restore_file() { if [ -f "$BEFORE/$1" ]; then cp "$BEFORE/$1" "$2"; else rm -f "$2"; fi; }

undo() {
    [ -d "$BEFORE" ] || die "Nothing to undo: no saved state in $BEFORE."
    step "Terminal colors and font"
    if [ -f "$BEFORE/gnome-default" ] && has_schema "$GT_LIST"; then
        gsettings set "$GT_LIST" default "$(cat "$BEFORE/gnome-default")"
        gsettings set "$GT_LIST" list "$(drop_from_list "$(gsettings get "$GT_LIST" list)" "$PROFILE_ID")"
        gsettings reset-recursively "$GT_PROFILE"
    fi
    if [ -f "$BEFORE/ptyxis-font-name" ] && has_schema org.gnome.Ptyxis; then
        for key in default-profile-uuid use-system-font font-name; do
            gsettings set org.gnome.Ptyxis "$key" "$(cat "$BEFORE/ptyxis-$key")"
        done
        LIST="$(drop_from_list "$(gsettings get org.gnome.Ptyxis profile-uuids)" "$PX_ID")"
        [ "$LIST" != "[]" ] || LIST="@as []"
        gsettings set org.gnome.Ptyxis profile-uuids "$LIST"
        gsettings reset-recursively "$PX_PROFILE"
        rm -f "$PX_PALETTE"
    fi

    step "Zsh, prompt and Claude Code"
    if [ -f "$HOME/.zshrc" ]; then
        sed -i '/^# >>> terminal-setup >>>$/,/^# <<< terminal-setup <<<$/d' "$HOME/.zshrc"
        grep -q '[^[:space:]]' "$HOME/.zshrc" || rm -f "$HOME/.zshrc"
    fi
    restore_file starship.toml "$HOME/.config/starship.toml"
    restore_file statusline.sh "$CLAUDE/statusline.sh"
    if [ -s "$CLAUDE/settings.json" ]; then
        TMP="$(mktemp)"
        jq --slurpfile b "$BEFORE/claude.json" '
            def back(p; v): if v == null then delpaths([p]) else setpath(p; v) end;
            back(["statusLine"]; $b[0].statusLine)
            | back(["autoCompactWindow"]; $b[0].autoCompactWindow)
            | back(["env", "CLAUDE_AUTOCOMPACT_PCT_OVERRIDE"]; $b[0].pct)
            | if .env == {} then del(.env) else . end' "$CLAUDE/settings.json" > "$TMP"
        if [ "$(cat "$TMP")" = "{}" ] && [ "$(cat "$BEFORE/claude.json")" = "{}" ]; then
            rm -f "$CLAUDE/settings.json"
        else
            cat "$TMP" > "$CLAUDE/settings.json"
        fi
        rm -f "$TMP"
    fi

    step "Default shell"
    OLD_SHELL="$(cat "$BEFORE/shell")"
    if is_local_account && [ "$(current_shell)" != "$OLD_SHELL" ]; then
        $SUDO chsh -s "$OLD_SHELL" "$USER_NAME" || note "Could not change it. Run: chsh -s $OLD_SHELL"
    fi
    rm -rf "$CONF"

    step "Done, everything is back"
    echo "    Open a new terminal window from the apps menu."
    echo "    Installed packages, Oh My Zsh and the font are still there, unused."
}

if [ "$UNDO" -eq 1 ]; then
    undo
    exit 0
fi

step "Packages"
$SUDO apt-get update -qq
$SUDO apt-get install -y -qq zsh git curl jq bc fzf ripgrep bat zoxide fontconfig xz-utils >/dev/null
# Ubuntu 24.04 and later have eza; 22.04 still has exa.
$SUDO apt-get install -y -qq eza >/dev/null 2>&1 || $SUDO apt-get install -y -qq exa >/dev/null 2>&1 \
    || note "eza not available, 'ls' will be used instead."

save_before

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
# Coming from bash: bring the plain "export X=" and "alias" lines along. The file may hold the person's
# tokens, as ~/.bashrc does, so it is private and its content is never printed.
FROM_BASH="$CONF/from-bash"
rm -f "$FROM_BASH"
case "$(cat "$BEFORE/shell")" in
    */bash)
        (umask 077; cat "$HOME/.bashrc" "$HOME/.bash_aliases" 2>/dev/null \
            | grep -E '^(export [A-Za-z_][A-Za-z0-9_]*=|alias [^ ]+=)' > "$FROM_BASH" || true)
        if ! zsh -n "$FROM_BASH" 2>/dev/null; then
            rm -f "$FROM_BASH"
            note "Could not bring your variables and aliases from ~/.bashrc. Copy them to ~/.zshrc, above the block."
        fi ;;
esac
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
ZSH_BIN="$(command -v zsh)"
DONE=""
if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
    note "No desktop session here (SSH, container or WSL), so colors and font were not applied."
else
    if has_schema "$GT_LIST"; then
        P="$GT_PROFILE"
        PALETTE="$(printf "'%s', " "${COLORS[@]}")"
        gsettings set "$P" visible-name "$PROFILE_NAME"
        gsettings set "$P" use-theme-colors false
        gsettings set "$P" background-color "$BG"
        gsettings set "$P" foreground-color "$FG"
        gsettings set "$P" palette "[${PALETTE%, }]"
        gsettings set "$P" use-system-font false
        gsettings set "$P" font "$FONT"
        # The profile opens zsh by itself: works without logging out and when chsh is not possible.
        gsettings set "$P" use-custom-command true
        gsettings set "$P" custom-command "$ZSH_BIN"
        LIST="$(gsettings get "$GT_LIST" list)"
        gsettings set "$GT_LIST" list "$(add_to_list "$LIST" "$PROFILE_ID")"
        gsettings set "$GT_LIST" default "$PROFILE_ID"
        DONE+="GNOME Terminal "
    fi
    if has_schema org.gnome.Ptyxis; then
        mkdir -p "$(dirname "$PX_PALETTE")"
        {
            printf '[Palette]\nName=%s\nBackground=%s\nForeground=%s\nCursor=%s\n' "$PROFILE_NAME" "$BG" "$FG" "$FG"
            for i in "${!COLORS[@]}"; do printf 'Color%d=%s\n' "$i" "${COLORS[$i]}"; done
        } > "$PX_PALETTE"
        P="$PX_PROFILE"
        gsettings set "$P" label "$PROFILE_NAME"
        gsettings set "$P" palette terminal-setup
        gsettings set "$P" use-custom-command true
        gsettings set "$P" custom-command "$ZSH_BIN"
        LIST="$(gsettings get org.gnome.Ptyxis profile-uuids)"
        gsettings set org.gnome.Ptyxis profile-uuids "$(add_to_list "$LIST" "$PX_ID")"
        gsettings set org.gnome.Ptyxis default-profile-uuid "$PX_ID"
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
if [ "$(current_shell)" != "$ZSH_BIN" ]; then
    # Domain accounts (LDAP, Active Directory) are not in /etc/passwd and chsh cannot change them.
    if is_local_account; then
        $SUDO chsh -s "$ZSH_BIN" "$USER_NAME" || note "Could not change it. Run: chsh -s $ZSH_BIN"
    else
        note "'$USER_NAME' is not a local account, so the system default shell stays as it is."
        [ -n "$DONE" ] || note "Set your terminal to run $ZSH_BIN."
    fi
fi

# Other things loaded by ~/.bashrc are left for the person to review. Line numbers only, no values.
if [ -f "$FROM_BASH" ]; then
    LEFT="$(grep -nE '^[[:space:]]*(\[.*\] *&& *)?(source|\.|eval) ' "$HOME/.bashrc" \
        | grep -vE 'nvm|NVM_DIR|sdkman|SDKMAN|asdf|cargo|bash_completion|bash_aliases|lesspipe|dircolors|starship|zoxide' \
        | cut -d: -f1 | paste -sd, - || true)"
    [ -z "$LEFT" ] || note "Not brought from ~/.bashrc, check if you need them in ~/.zshrc: lines $LEFT"
fi

step "Done"
if [ -n "$DONE" ]; then
    echo "    Open a NEW terminal window from the apps menu. Tabs already open stay as they are."
    echo "    If icons show up as squares, log out and back in."
else
    echo "    Log out and back in, then open the terminal."
fi
echo "    Did not like it? bash $HERE/setup-linux.sh --undo"
