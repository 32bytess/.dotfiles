# Dotfiles

Personal dotfiles managed with [GNU Stow](https://www.gnu.org/software/stow/).

- **WM:** Hyprland (Omarchy) & Sway
- **Shell:** Zsh (Oh My Zsh + Powerlevel10k)
- **Terminal:** Kitty / Ghostty
- **Multiplexer:** Tmux / Herdr
- **Editor:** [Neovim](https://github.com/32bytess/nvim), Zed, VS Code
- **Other:** Yazi, Rofi, Waybar, Quickshell, SwayNC, Wallust, EasyEffects, Obsidian

## Usage

```sh
git clone --recurse-submodules https://github.com/32bytess/dotfiles-omarchy ~/dotfiles
cd ~/dotfiles

# Symlink the packages you want
stow zsh kitty tmux

# Use --no-folding for apps that store runtime state in their config dir
stow --no-folding code zed
```

- For Obsidian vaults, use `scripts/.local/bin/obsidian-stow`.
- For optional system-level files (`/etc`, `/usr/local`), see [system/README.md](system/README.md).
