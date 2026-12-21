# rlinux

idc,u can steal my repo for free

Read my config to see which apps or tools you need.

![My Desktop rice](https://github.com/NguyenNoname/rlinux/blob/main/Screenshot_20260831_230604.png)

- **PM (pacman):** waybar, awww, hyprlock, swaync, kitty, networkmanager_dmenu, rofi, fcitx5, grim, thunar, hypridle, pipes.sh
- **yay (AUR):** waycal, wlogout, slurp (with grim), helium browser, lavat, tty-clock, spotify, wl-gammarelay-rs

Backup config sạch cho `~/.config` (Hyprland + Quickshell desktop).

## Cài trên máy mới

```bash
git clone https://github.com/NguyenNoname/rlinux.git ~/rlinux
cd ~/rlinux
./install.sh
# hoặc cài luôn gói Arch:
./install.sh --packages
```

Script sẽ:
1. Backup các file sắp bị ghi đè vào `~/.config-backup-<timestamp>/`
2. Copy các file đã commit trong repo vào `~/.config` (không đụng file chưa track)
3. Cài font trong `fonts/` (Roboto Flex, Bricolage Grotesque) vào `~/.local/share/fonts` và chạy `fc-cache`
4. Thay đường dẫn home cũ `/home/true_larp` → `$HOME`
5. Clone LazyVim starter vào `~/.config/nvim` nếu chưa có
6. Tuỳ chọn `--packages`: cài danh sách gói trong `packages.txt` (Arch: yay/paru/pacman)

Sau khi cài: logout/login (hoặc reboot) để Hyprland/Waybar/Quickshell nhận config.

Cập nhật sau này:

```bash
cd ~/rlinux
git pull
./install.sh
```

## Nội dung backup

| Nhóm | Thư mục / file |
|---|---|
| Hyprland | `hypr/` (wallpaper nằm ở `~/Pictures/Wallpapers`, không nằm trong repo) |
| Bar / panel | `quickshell/`, `waybar/`, `swaync/`, `eww/` |
| Launcher / WM khác | `rofi/`, `wofi/`, `wlogout/`, `mango/`, `niri/` |
| Terminal / editor | `kitty/`, `ghostty/`, `zed/`, `btop/`, `cava/`, `mpv/`, `fcitx5/` |
| Font UI | `fontconfig/fonts.conf` (fallback icon JetBrainsMono Nerd Font), `fonts/` (Roboto Flex, Bricolage Grotesque) |
| Khác | `autostart/`, `networkmanager-dmenu/`, `yay/`, `OpenRGB/`, `mimeapps.list`, `user-dirs.*`, `pavucontrol.ini` |

## Không đưa lên repo (vì repo public)

- Browser/app data: `ai.opencode.desktop/`, `Code/`, `Antigravity/`, `mozilla/`, `net.imput.helium/`, `zen/`, `xKCode/`, `GIMP/`, `libreoffice/`…
- Có mật khẩu / tài khoản: `opencode/`, `Masterstrap/`
- `nvim/` (LazyVim starter, tự clone lại bằng `install.sh`)
- Wallpaper `hypr/Hyprpaper/` (đã xoá khỏi repo từ trước; ảnh nằm trong `~/Pictures/Wallpapers/`)
- Backup cũ: `*.bak`, `eww.backup-*`, `quickshell/backup/`, `waybar/original2/*.backup-*`, `__pycache__/`

Chi tiết trong `.gitignore` (dùng allowlist: bỏ qua mọi thứ ở root trừ các mục được liệt kê).

## Cập nhật backup

Trên máy gốc (repo nằm ngay tại `~/.config`):

```bash
cd ~/.config
git add -A
git commit -m "update config"
git push
```

Trên máy mới (đã clone ở `~/rlinux`):

```bash
cd ~/rlinux
git pull
./install.sh
```

> Lưu ý: repo đang **public**. Trước khi commit, kiểm tra không có token/mật khẩu lọt vào
> (`git diff --cached`). Nếu muốn private: `gh repo edit NguyenNoname/rlinux --visibility private`.
