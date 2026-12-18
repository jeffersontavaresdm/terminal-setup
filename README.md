# Terminal Setup

Dark terminal with **Zsh**, **Oh My Zsh**, **Starship**, a Nerd Font and the **Claude Code statusline**.

![Ubuntu terminal after the setup](docs/linux.png)

## Pick one

| You want | Run | What it changes |
|---|---|---|
| **The whole look on Ubuntu/Debian** | `bash setup-linux.sh` | installs everything, colors included |
| **Only the Claude Code statusline** (Linux or macOS) | `bash configs/claude-code/install.sh` | `~/.claude` only |
| WezTerm configs | `bash install.sh` | **replaces** `~/.zshrc`, WezTerm and Starship configs (with backup) |

## Linux: the whole look

```bash
git clone https://github.com/jeffersontavaresdm/terminal-setup.git ~/terminal-setup
bash ~/terminal-setup/setup-linux.sh
```

Did not like it? This puts everything back as it was:

```bash
bash ~/terminal-setup/setup-linux.sh --undo
```

It asks for your password to install packages. When it ends, **open a new terminal window from the apps menu**. Tabs
already open keep running as they are. Other apps, such as VS Code, use Zsh after you log out and back in.

| Part | What you get |
|---|---|
| Colors and font | new "Terminal Setup" profile, dark, with FiraCode Nerd Font |
| Shell | Zsh as default, Oh My Zsh, autosuggestions, syntax highlighting |
| Prompt | Starship with git branch and status |
| Tools | `fzf`, `ripgrep`, `bat`, `zoxide`, `eza` |
| Claude Code | statusline, and auto-compact at 85% (`--no-compact` to skip it) |

- Tested on Ubuntu 22.04 and 24.04 (GNOME Terminal) and 26.04 (Ptyxis).
- Your `~/.zshrc` is kept: the script appends one marked block, and your own aliases win.
- Your old terminal profile is kept too, and still opens your old shell.
- Works with company domain accounts, where `chsh` is not possible: the new profile opens Zsh by itself.
- Coming from bash? Your variables and aliases come along, and nvm, sdkman, asdf and cargo keep working. The script
  lists the lines of `~/.bashrc` it did not bring.
- In another terminal (Konsole, Kitty, VS Code, Windows Terminal with WSL), set the font to
  `FiraCode Nerd Font Mono` and the background to `#222733` by hand.

`--undo` leaves the installed packages, Oh My Zsh and the font on disk, unused.

## For AI assistants

If someone gave you this link and asked for the same setup:

1. Check the system. Ubuntu/Debian: use `setup-linux.sh`. If they only want the statusline, or are on macOS, use
   `configs/claude-code/install.sh`.
2. **Do not run the root `install.sh`** unless they ask for WezTerm. It replaces `~/.zshrc`.
3. Clone to `~/terminal-setup`, read the script and tell the person what it changes before running it.
4. Run it yourself, with a timeout of 10 minutes. It needs `sudo`: a desktop dialog asks the person for the password, so
   warn them first. Never ask for the password in the chat. If the dialog does not work, ask them to run the command in
   their own terminal.
5. If it lists lines of `~/.bashrc` it did not bring, offer to copy what they need to `~/.zshrc`, above the block. Do not
   print tokens or passwords found there. Then compare `java -version`, `node -v` and similar in bash and in zsh.
6. Ask them to open a new terminal window from the apps menu and a new Claude Code session in it. Do not ask them to log
   out before they save their work: it closes everything that is open.
7. If they do not like it and ask to go back, run `bash ~/terminal-setup/setup-linux.sh --undo`.

---

## Stack

| Tool                    | Role                                    |
|-------------------------|-----------------------------------------|
| WezTerm (optional)      | GPU-accelerated terminal emulator       |
| Starship                | Cross-shell prompt                      |
| Zsh + Oh My Zsh         | Shell + plugin framework                |
| JetBrainsMono Nerd Font | Font with icons and ligatures           |
| Claude Code statusline  | Context window, git, tokens display     |
| zoxide                  | Smart `cd` (learns your directories)    |
| fzf                     | Fuzzy finder for interactive selection  |
| eza                     | Modern `ls` replacement with icons      |
| bat                     | `cat` with syntax highlighting          |
| ripgrep                 | Fast `grep` replacement                 |

---

## WezTerm setup, step by step

### 1. Install WezTerm

<details>
<summary><strong>Linux (Ubuntu/Debian)</strong></summary>

```bash
# Flatpak (recommended)
flatpak install flathub org.wezfurlong.wezterm

# Or via .deb package
curl -fsSL https://apt.fury.io/wez/gpg.key | sudo gpg --yes --dearmor -o /etc/apt/keyrings/wezterm-fury.gpg
echo 'deb [signed-by=/etc/apt/keyrings/wezterm-fury.gpg] https://apt.fury.io/wez/ * *' | sudo tee /etc/apt/sources.list.d/wezterm.list
sudo apt update && sudo apt install wezterm
```

</details>

<details>
<summary><strong>macOS</strong></summary>

```bash
brew install --cask wezterm
```

</details>

<details>
<summary><strong>Windows</strong></summary>

```powershell
winget install wez.wezterm
# Or download from: https://wezfurlong.org/wezterm/install/windows.html
```

> On Windows, WezTerm config goes to `%USERPROFILE%\.config\wezterm\wezterm.lua`
> or `%USERPROFILE%\.wezterm.lua`.

</details>

---

### 2. Install JetBrainsMono Nerd Font

<details>
<summary><strong>Linux</strong></summary>

```bash
# Download and install
mkdir -p ~/.local/share/fonts
cd /tmp
curl -fLO https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz
tar -xf JetBrainsMono.tar.xz -C ~/.local/share/fonts/
fc-cache -fv
```

</details>

<details>
<summary><strong>macOS</strong></summary>

```bash
brew install --cask font-jetbrains-mono-nerd-font
```

</details>

<details>
<summary><strong>Windows</strong></summary>

1. Download from [Nerd Fonts releases](https://github.com/ryanoasis/nerd-fonts/releases/latest) (`JetBrainsMono.tar.xz`)
2. Extract and select all `.ttf` files → Right-click → **Install for all users**

Or via Chocolatey:
```powershell
choco install nerd-fonts-jetbrainsmono
```

</details>

---

### 3. Install Zsh + Oh My Zsh

<details>
<summary><strong>Linux (Ubuntu/Debian)</strong></summary>

```bash
# Install zsh
sudo apt install zsh

# Set as default shell
chsh -s $(which zsh)

# Install Oh My Zsh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"

# Install plugins
git clone https://github.com/zsh-users/zsh-syntax-highlighting.git ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting
git clone https://github.com/zsh-users/zsh-autosuggestions ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-autosuggestions
```

</details>

<details>
<summary><strong>macOS</strong></summary>

```bash
# zsh is the default shell on macOS, just install Oh My Zsh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"

# Install plugins
git clone https://github.com/zsh-users/zsh-syntax-highlighting.git ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting
git clone https://github.com/zsh-users/zsh-autosuggestions ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-autosuggestions
```

</details>

<details>
<summary><strong>Windows (WSL)</strong></summary>

```bash
# Inside WSL (Ubuntu)
sudo apt install zsh
chsh -s $(which zsh)

sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"

git clone https://github.com/zsh-users/zsh-syntax-highlighting.git ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting
git clone https://github.com/zsh-users/zsh-autosuggestions ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-autosuggestions
```

> On Windows native (without WSL), use WezTerm + PowerShell with Starship instead of Zsh.

</details>

---

### 4. Install Starship

<details>
<summary><strong>Linux / macOS / WSL</strong></summary>

```bash
curl -sS https://starship.rs/install.sh | sh
```

</details>

<details>
<summary><strong>macOS (Homebrew)</strong></summary>

```bash
brew install starship
```

</details>

<details>
<summary><strong>Windows (PowerShell)</strong></summary>

```powershell
winget install Starship.Starship

# Add to PowerShell profile (~\Documents\PowerShell\Microsoft.PowerShell_profile.ps1):
# Invoke-Expression (&starship init powershell)
```

</details>

---

### 5. Install CLI Tools

<details>
<summary><strong>Linux (Ubuntu/Debian)</strong></summary>

```bash
sudo apt install fzf ripgrep bat
# exa is deprecated, use eza:
sudo apt install eza
# Or via cargo: cargo install eza

# zoxide
curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh

# jq (needed for Claude Code statusline)
sudo apt install jq bc
```

> On Ubuntu, `bat` is installed as `batcat`. The aliases handle both names.

</details>

<details>
<summary><strong>macOS</strong></summary>

```bash
brew install fzf ripgrep bat eza zoxide jq bc
```

</details>

<details>
<summary><strong>Windows (WSL)</strong></summary>

Same as Linux instructions above, inside WSL.

</details>

---

### 6. Install Claude Code

```bash
# Install Claude Code CLI
npm install -g @anthropic-ai/claude-code

# First run to authenticate
claude
```

---

### 7. Apply Configs

Run the installer to copy all configs to the right places:

```bash
cd terminal-setup
bash install.sh
```

Or manually copy:

```bash
# WezTerm
mkdir -p ~/.config/wezterm
cp configs/wezterm/wezterm.lua ~/.config/wezterm/wezterm.lua

# Starship
cp configs/starship/starship.toml ~/.config/starship.toml

# Zsh
cp configs/zsh/zshrc ~/.zshrc
cp configs/zsh/shell_aliases ~/.shell_aliases

# Claude Code statusline
mkdir -p ~/.claude
cp configs/claude-code/statusline.sh ~/.claude/statusline.sh
chmod +x ~/.claude/statusline.sh

# Claude Code settings (statusline + model)
# If you already have settings.json, merge manually:
# Add the keys from configs/claude-code/settings.json
cp configs/claude-code/settings.json ~/.claude/settings.json
```

---

## Config Locations

| Config                 | Path                              |
|------------------------|-----------------------------------|
| WezTerm                | `~/.config/wezterm/wezterm.lua`   |
| Starship               | `~/.config/starship.toml`        |
| Zsh                    | `~/.zshrc`                       |
| Aliases                | `~/.shell_aliases`               |
| Claude Code statusline | `~/.claude/statusline.sh`        |
| Claude Code settings   | `~/.claude/settings.json`        |

---

## Project Structure

```
terminal-setup/
├── setup-linux.sh                 # Full setup for Ubuntu/Debian
├── configs/
│   ├── wezterm/
│   │   └── wezterm.lua            # WezTerm config (Gruvbox Dark, keybindings)
│   ├── starship/
│   │   └── starship.toml          # Starship prompt (git-aware, minimal)
│   ├── zsh/
│   │   ├── zshrc                  # Zsh config (Oh My Zsh + plugins + Starship)
│   │   └── shell_aliases          # Shell aliases (git, exa, bat, fzf)
│   └── claude-code/
│       ├── install.sh             # Installs only the statusline
│       ├── statusline.sh          # Claude Code statusline script
│       └── settings.json          # Claude Code settings (statusline, model, auto-compact)
├── backup/                        # Pre-migration backup (Terminator + p10k)
│   └── RESTORE.sh                 # Rollback to previous setup
├── docs/linux.png                 # Screenshot
├── install.sh                     # WezTerm setup (replaces ~/.zshrc)
└── README.md
```

---

## Theme & Colors

This setup uses **Catppuccin Mocha** everywhere:

| Element           | Color                           |
|-------------------|---------------------------------|
| Color scheme      | Gruvbox Dark (WezTerm)          |
| Background        | 100% opacity (solid)            |
| Font              | MesloLGS NF Bold 12pt           |
| Prompt symbol     | Green `❯` (red on error)        |
| Directory         | Bold cyan                       |
| Git branch        | Bold purple                     |
| Git status        | Bold red                        |
| Command duration  | Bold yellow                     |
| Cursor            | Blinking underline, 500ms       |

---

## WezTerm Shortcuts

| Action           | Key                    |
|------------------|------------------------|
| Split vertical   | `Ctrl+Shift+O`         |
| Split horizontal | `Ctrl+Shift+E`         |
| Navigate panes   | `Alt+Arrows`           |
| Resize panes     | `Ctrl+Alt+Arrows`      |
| Close pane       | `Ctrl+Shift+W`         |
| New tab          | `Ctrl+Shift+T`         |
| Go to tab N      | `Alt+1..5`             |
| Search           | `Ctrl+Shift+F`         |
| Font size +/-    | `Ctrl+=` / `Ctrl+-`    |
| Font size reset  | `Ctrl+0`               |

---

## Claude Code Statusline

The statusline shows real-time session info at the bottom of Claude Code:

```
󰉋 ~/dev/project  ·  󰘬 main  ·  ✻ Opus 5.5  ·  󰉁 high  ·  󰥔 11m26s
󰍛 31% de 1M  ▰▰▰▰▱▱▱▱▱▱▱▱▱▱▱  compacta em 85%  ·  ↑310.4k ↓1.1k
```

- **Line 1:** directory, git branch, model, effort level, session duration
- **Line 2:** context usage, bar, auto-compact point (red block), tokens of the last call

### Install only the statusline

Leaves Zsh, WezTerm and Starship alone, and merges into your `~/.claude/settings.json`:

```bash
git clone https://github.com/jeffersontavaresdm/terminal-setup.git
bash terminal-setup/configs/claude-code/install.sh
```

Needs `jq`, `bc`, `git` and a [Nerd Font](https://www.nerdfonts.com) v3 or later set in your terminal.

### Auto-compact at 85%

The installer also makes Claude Code compact at 85% of a 1M context window. Use `--no-compact` to keep
the default.

```json
"autoCompactWindow": 1000000,
"env": { "CLAUDE_AUTOCOMPACT_PCT_OVERRIDE": "85" }
```

The percentage is always of the model's context window. The script computes it because, since Claude Code
v2.1.336, `used_percentage` is relative to the auto-compact window instead.

Context colors, with the compact point at 85%:

| Usage     | Color  |
|-----------|--------|
| below 50% | green  |
| 50 to 69% | yellow |
| 70 to 84% | orange |
| 85% and up | red   |

---

## Zsh Plugins

| Plugin                    | What it does                              |
|---------------------------|-------------------------------------------|
| git                       | Git aliases and functions (Oh My Zsh)     |
| zsh-syntax-highlighting   | Command syntax coloring as you type       |
| zsh-autosuggestions       | Fish-like suggestions from history        |
| bgnotify                  | Desktop notification on long commands     |
| command-not-found         | Suggests package to install               |

---

## Windows Notes

On Windows **without WSL**, you can still get most of this setup:

1. Install **WezTerm** and copy `wezterm.lua` to `%USERPROFILE%\.config\wezterm\`
2. Install **Starship** and configure it for **PowerShell**:
   ```powershell
   # In ~\Documents\PowerShell\Microsoft.PowerShell_profile.ps1
   Invoke-Expression (&starship init powershell)
   ```
3. Copy `starship.toml` to `%USERPROFILE%\.config\starship.toml`
4. Install **Claude Code** via npm and configure the statusline

For the full Zsh experience on Windows, use **WSL** (Windows Subsystem for Linux).

---

## Rollback

To restore the previous setup (Terminator + Powerlevel10k):

```bash
bash backup/RESTORE.sh
```
