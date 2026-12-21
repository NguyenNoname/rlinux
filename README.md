# rlinux

<p align="center">
  <strong>Cấu hình desktop Arch Linux · Hyprland · Quickshell</strong><br>
  Kho lưu cấu hình cá nhân cho môi trường Wayland, được tổ chức để có thể tái lập nhanh trên máy mới.
</p>

<p align="center">
  <img alt="Arch Linux" src="https://img.shields.io/badge/Arch%20Linux-1793D1?logo=archlinux&logoColor=white">
  <img alt="Hyprland" src="https://img.shields.io/badge/Hyprland-Wayland-58E1FF">
  <img alt="Quickshell" src="https://img.shields.io/badge/Quickshell-QML-4A90E2">
</p>

> Repository chỉ chứa tệp cấu hình. Không chứa profile trình duyệt, token, mật khẩu hay dữ liệu ứng dụng.

## Ảnh chụp

<p align="center">
  <img src="Screenshot_20260831_230604.png" width="900" alt="Ảnh chụp desktop">
</p>

<details>
<summary>Xem thêm ảnh chụp</summary>
<br>
<p align="center">
  <img src="Screenshot_20261204_222358.png" width="49%" alt="Ảnh chụp desktop 2">
  <img src="Screenshot_20261205_130610.png" width="49%" alt="Ảnh chụp desktop 3">
</p>
</details>

## Thành phần

| Nhóm | Thư mục / tệp | Ghi chú |
|---|---|---|
| Giao diện chính | `quickshell/` | Bar, Control Center, Settings, Launcher, Dock, OSD (QML) |
| Quản lý cửa sổ | `hypr/` | Hyprland và các cấu hình liên quan |
| Bar / panel bổ trợ | `waybar/`, `swaync/`, `eww/` | Cấu hình dự phòng và thông báo |
| Terminal & editor | `kitty/`, `ghostty/`, `zed/` | Cấu hình terminal và trình soạn thảo |
| Tiện ích | `btop/`, `cava/`, `mpv/`, `fcitx5/`, `networkmanager-dmenu/`, `yay/`, `OpenRGB/` | Theo dõi hệ thống, âm thanh, nhập liệu, mạng… |
| Font | `fontconfig/fonts.conf`, `fonts/` | Roboto Flex cho UI, fallback icon JetBrainsMono Nerd Font |
| Khác | `autostart/`, `mimeapps.list`, `user-dirs.*`, `pavucontrol.ini` | Cấu hình phiên làm việc và ứng dụng mặc định |

## Yêu cầu

- **Arch Linux** hoặc bản phân phối dựa trên Arch.
- Phiên **Wayland** với **Hyprland**.
- `git` và `rsync` (khuyến nghị).
- Các gói cần thiết nằm trong [`packages.txt`](packages.txt), bao gồm `quickshell-git`, `hyprland`, `ttf-jetbrains-mono-nerd`…

## Cài đặt

### 1. Clone repository

```bash
git clone https://github.com/NguyenNoname/rlinux.git ~/rlinux
cd ~/rlinux
```

### 2. Chạy script cài đặt

```bash
./install.sh
```

Script sẽ:

1. Sao lưu các tệp sắp bị ghi đè vào `~/.config-backup-<timestamp>/`.
2. Chỉ copy các tệp đã commit vào `~/.config` (không đụng tệp chưa được theo dõi).
3. Cài font trong `fonts/` vào `~/.local/share/fonts` và chạy `fc-cache`.
4. Thay đường dẫn home cũ `/home/true_larp` bằng `$HOME`.
5. Clone LazyVim starter vào `~/.config/nvim` nếu chưa có.
6. Tuỳ chọn cài gói từ `packages.txt`.

### 3. Tuỳ chọn

| Tham số | Mô tả |
|---|---|
| `-y`, `--yes` | Không hỏi xác nhận |
| `--packages` | Cài gói trong `packages.txt` bằng `yay`, `paru` hoặc `pacman` |
| `--no-fix-paths` | Không thay đường dẫn home cũ |
| `--no-nvim` | Không clone LazyVim starter |
| `-h`, `--help` | Hiển thị trợ giúp |

Ví dụ cài đầy đủ, không hỏi lại:

```bash
./install.sh --yes --packages
```

### 4. Đăng nhập lại

Sau khi cài, đăng xuất và đăng nhập lại (hoặc khởi động lại) để Hyprland, Waybar và Quickshell nhận cấu hình mới.

## Cập nhật

Trên máy đã cài, kéo thay đổi mới và chạy lại installer:

```bash
cd ~/rlinux
git pull
./install.sh
```

Installer luôn tạo bản sao lưu trước khi ghi đè, nên có thể khôi phục từ `~/.config-backup-<timestamp>/` nếu cần.

## Duy trì repository

Trên máy gốc, đồng bộ các thư mục thay đổi từ `~/.config` vào repository rồi commit:

```bash
cd ~/rlinux
rsync -a --delete ~/.config/quickshell/ quickshell/
# Lặp lại với các thư mục khác khi có thay đổi
git add -A
git commit -m "Update config"
git push
```

## Bảo mật

Repository sử dụng `.gitignore` dạng **allowlist**: bỏ qua toàn bộ thư mục gốc, chỉ mở lại những mục được liệt kê. Nhờ đó các dữ liệu sau không bị đưa lên GitHub:

- Profile và dữ liệu trình duyệt (`mozilla/`, `zen/`, `net.imput.helium/`…).
- Tài khoản và thông tin nhạy cảm (`opencode/`, `Masterstrap/`…).
- Cache, log, bản sao lưu cũ và nested repository (`nvim/`).

Trước khi push, nên kiểm tra nhanh nội dung sẽ commit:

```bash
git diff --cached
```

## Ghi công

- [Hyprland](https://hyprland.org/) — Wayland compositor.
- [Quickshell](https://quickshell.org/) — bộ công cụ giao diện QML.
- [Catppuccin](https://catppuccin.com/) — bảng màu.
- [Nerd Fonts](https://www.nerdfonts.com/) — font icon.
- [LazyVim](https://www.lazyvim.org/) — cấu hình Neovim.
- Giao diện Settings lấy cảm hứng từ [DarkShadowShell](https://github.com/shadowww-dev/DarkShadowShell) và [hakuspace](https://github.com/hakuimaku/hakuspace).

## Giấy phép

Đây là cấu hình cá nhân, không kèm giấy phép riêng. Bạn có thể tham khảo và tái sử dụng; các thành phần bên thứ ba tuân theo giấy phép tương ứng của chúng.
