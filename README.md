# rlinux

<p align="center">
  <strong>Arch Linux · Hyprland · Quickshell desktop configuration</strong><br>
  A Wayland desktop setup organized for quick reproduction on a new machine.
</p>

<p align="center">
  <img alt="Arch Linux" src="https://img.shields.io/badge/Arch%20Linux-1793D1?logo=archlinux&logoColor=white">
  <img alt="Hyprland" src="https://img.shields.io/badge/Hyprland-Wayland-58E1FF">
  <img alt="Quickshell" src="https://img.shields.io/badge/Quickshell-QML-4A90E2">
</p>

> This repository contains configuration files only. Browser profiles, tokens, passwords, and application data are not included.

## Preview

<p align="center">
  <img src="Screenshot_20260831_230604.png" width="900" alt="Desktop preview">
</p>

<details>
<summary>More screenshots</summary>
<br>
<p align="center">
  <img src="Screenshot_20261204_222358.png" width="49%" alt="Desktop preview 2">
  <img src="Screenshot_20261205_130610.png" width="49%" alt="Desktop preview 3">
</p>
</details>

## Components

| Category | Directory / file | Notes |
|---|---|---|
| Desktop shell | `quickshell/` | Bar, Control Center, Settings, Launcher, Dock, OSD (QML) |
| Window management | `hypr/` | Hyprland and related configuration |
| Secondary bars / panels | `waybar/`, `swaync/`, `eww/` | Alternative panel and notification configuration |
| Terminal and editor | `kitty/`, `ghostty/`, `zed/` | Terminal and editor settings |
| Utilities | `btop/`, `cava/`, `mpv/`, `fcitx5/`, `networkmanager-dmenu/`, `yay/`, `OpenRGB/` | System monitoring, audio, input, networking, and more |
| Fonts | `fontconfig/fonts.conf`, `fonts/` | Roboto Flex for the UI, with JetBrainsMono Nerd Font as icon fallback |
| Other | `autostart/`, `mimeapps.list`, `user-dirs.*`, `pavucontrol.ini` | Session startup and default application settings |

## Requirements

- **Arch Linux** or an Arch-based distribution.
- A **Wayland** session running **Hyprland**.
- `git` and `rsync` (recommended).
- Packages listed in [`packages.txt`](packages.txt), including `quickshell-git`, `hyprland`, and `ttf-jetbrains-mono-nerd`.

## Installation

### 1. Clone the repository

```bash
git clone https://github.com/NguyenNoname/rlinux.git ~/rlinux
cd ~/rlinux
```

### 2. Run the installer

```bash
./install.sh
```

The script will:

1. Back up files that are about to be overwritten to `~/.config-backup-<timestamp>/`.
2. Copy committed files into `~/.config` without touching untracked files.
3. Install the fonts in `fonts/` into `~/.local/share/fonts` and refresh the font cache.
4. Normalize legacy home paths to `$HOME`.
5. Initialise a Neovim configuration when none exists.
6. Optionally install packages from `packages.txt`.

### 3. Options

| Option | Description |
|---|---|
| `-y`, `--yes` | Skip confirmation prompts |
| `--packages` | Install packages from `packages.txt` using `yay`, `paru`, or `pacman` |
| `--no-fix-paths` | Keep legacy home paths unchanged |
| `--no-nvim` | Skip Neovim setup |
| `-h`, `--help` | Show help |

Full installation without prompts:

```bash
./install.sh --yes --packages
```

### 4. Sign in again

After installation, sign out and sign back in (or reboot) so Hyprland, Waybar, and Quickshell load the new configuration.

## Updating

On an existing installation, pull the latest changes and run the installer again:

```bash
cd ~/rlinux
git pull
./install.sh
```

The installer always creates a backup before overwriting files, so the previous state can be restored from `~/.config-backup-<timestamp>/`.

## Maintaining the repository

On the source machine, synchronize changed directories from `~/.config` into the repository and commit:

```bash
cd ~/rlinux
rsync -a --delete ~/.config/quickshell/ quickshell/
# Repeat for other directories when they change
git add -A
git commit -m "Update config"
git push
```

## Security

The repository uses an **allowlist-based** `.gitignore`: every top-level entry is ignored, and only the listed directories are included. The following data is therefore kept out of GitHub:

- Browser profiles and application data (`mozilla/`, `zen/`, `net.imput.helium/`, and similar).
- Accounts and sensitive information (`opencode/`, `Masterstrap/`, and similar).
- Caches, logs, old backups, and nested repositories (`nvim/`).

Review staged changes before pushing:

```bash
git diff --cached
```

## License

No separate license is provided. Third-party components retain their respective licenses.
