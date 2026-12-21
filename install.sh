#!/usr/bin/env bash
# ============================================================
# install.sh - Cài backup config từ repo này vào ~/.config
#
# Cách dùng (trên máy mới):
#   git clone https://github.com/NguyenNoname/rlinux.git ~/rlinux
#   cd ~/rlinux
#   ./install.sh
#
# Tuỳ chọn:
#   -y, --yes          Không hỏi xác nhận
#   --packages         Cài thêm gói trong packages.txt (Arch: yay/paru/pacman)
#   --no-fix-paths     Không thay đường dẫn /home/true_larp -> $HOME
#   --no-nvim          Không clone LazyVim starter vào ~/.config/nvim
#   -h, --help         Hiện trợ giúp
#
# Script sẽ:
#   1. Backup các file sẽ bị ghi đè vào ~/.config-backup-<timestamp>/
#   2. Copy toàn bộ file đã commit vào ~/.config (không copy file chưa track)
#   3. Thay đường dẫn home cũ (/home/true_larp) bằng $HOME hiện tại
#   4. Clone LazyVim starter vào ~/.config/nvim (nếu chưa có)
#   5. (Tuỳ chọn) Cài gói từ packages.txt
# Cập nhật sau này: cd <repo> && git pull && ./install.sh
# ============================================================
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${XDG_CONFIG_HOME:-$HOME/.config}"
OLD_HOME="/home/true_larp"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$HOME/.config-backup-$STAMP"

ASSUME_YES=0
DO_PACKAGES=0
FIX_PATHS=1
DO_NVIM=1

usage() {
    sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//'
}

for arg in "$@"; do
    case "$arg" in
        -y|--yes)       ASSUME_YES=1 ;;
        --packages)     DO_PACKAGES=1 ;;
        --no-fix-paths) FIX_PATHS=0 ;;
        --no-nvim)      DO_NVIM=0 ;;
        -h|--help)      usage; exit 0 ;;
        *) echo "Tuỳ chọn không hợp lệ: $arg (dùng --help)" >&2; exit 1 ;;
    esac
done

echo "==> Repo : $REPO_DIR"
echo "==> Đích : $DEST"
echo "==> Backup file bị ghi đè: $BACKUP_DIR"

if [[ "$(realpath -m "$REPO_DIR")" == "$(realpath -m "$DEST")" ]]; then
    echo "==> Đang chạy ngay tại $DEST, bỏ qua bước copy."
    SAME_DIR=1
else
    SAME_DIR=0
fi

if [[ "$ASSUME_YES" != 1 ]]; then
    read -r -p "Tiếp tục cài config vào $DEST? [y/N] " ans
    [[ "$ans" =~ ^[Yy]$ ]] || { echo "Đã huỷ."; exit 1; }
fi

if [[ "$SAME_DIR" == 0 ]]; then
    mkdir -p "$DEST"

    # Chỉ lấy đúng các file đã commit (git archive) -> không bao giờ copy
    # file chưa track như secret/browser profile dù chạy từ ~/.config.
    COPY_SRC="$REPO_DIR"
    if [[ -d "$REPO_DIR/.git" ]] && command -v git >/dev/null 2>&1; then
        TMP_DIR="$(mktemp -d)"
        trap 'rm -rf "$TMP_DIR"' EXIT
        git -C "$REPO_DIR" archive --format=tar HEAD | tar -x -C "$TMP_DIR"
        COPY_SRC="$TMP_DIR"
    fi

    # Backup các file hiện có rồi copy đè (không xoá file lạ của máy mới).
    if command -v rsync >/dev/null 2>&1; then
        rsync -a --backup --backup-dir="$BACKUP_DIR" "$COPY_SRC"/ "$DEST"/
    else
        # Fallback khi máy chưa có rsync.
        [[ -d "$DEST" ]] && cp -a "$DEST" "$BACKUP_DIR" 2>/dev/null || true
        cp -a "$COPY_SRC"/. "$DEST"/
    fi

    echo "==> Đã copy config."
fi

# Font đi kèm (Roboto Flex cho UI, fallback icon JetBrainsMono Nerd Font đã có trong packages.txt).
FONT_SRC="$REPO_DIR/fonts"
FONT_DEST="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"
if [[ -d "$FONT_SRC" ]]; then
    echo "==> Cài font vào $FONT_DEST..."
    mkdir -p "$FONT_DEST"
    rsync -a --backup --backup-dir="$BACKUP_DIR/fonts" "$FONT_SRC"/ "$FONT_DEST"/ 2>/dev/null \
        || cp -a "$FONT_SRC"/. "$FONT_DEST"/
    if command -v fc-cache >/dev/null 2>&1; then
        fc-cache -f >/dev/null 2>&1 || true
    fi
fi

# Thay đường dẫn home cũ trong các file text (wallpaper, config...).
if [[ "$FIX_PATHS" == 1 && "$OLD_HOME" != "$HOME" ]]; then
    echo "==> Thay $OLD_HOME -> $HOME trong config..."
    while IFS= read -r -d '' f; do
        sed -i "s|$OLD_HOME|$HOME|g" "$f"
    done < <(grep -rlIZ --exclude-dir=.git --exclude-dir=backup -- "$OLD_HOME" "$DEST" 2>/dev/null || true)
fi

# LazyVim starter (repo nvim là nested git nên không nằm trong backup).
if [[ "$DO_NVIM" == 1 && ! -d "$DEST/nvim" ]]; then
    if command -v git >/dev/null 2>&1; then
        echo "==> Clone LazyVim starter vào $DEST/nvim..."
        mkdir -p "$DEST"
        git clone --depth 1 https://github.com/LazyVim/starter "$DEST/nvim" || true
        rm -rf "$DEST/nvim/.git" 2>/dev/null || true
    else
        echo "!! Không có git, bỏ qua clone LazyVim starter." >&2
    fi
fi

# Cài gói (tuỳ chọn).
if [[ "$DO_PACKAGES" == 1 ]]; then
    if [[ ! -f "$REPO_DIR/packages.txt" ]]; then
        echo "!! Không tìm thấy packages.txt" >&2
    elif command -v yay >/dev/null 2>&1; then
        echo "==> Cài gói bằng yay (--needed)..."
        yay -S --needed - < "$REPO_DIR/packages.txt"
    elif command -v paru >/dev/null 2>&1; then
        echo "==> Cài gói bằng paru (--needed)..."
        paru -S --needed - < "$REPO_DIR/packages.txt"
    elif command -v pacman >/dev/null 2>&1; then
        echo "==> Cài gói bằng pacman (có thể thiếu gói AUR)..."
        sudo pacman -S --needed - < "$REPO_DIR/packages.txt"
    else
        echo "!! Không phải hệ Arch/pacman, bỏ qua --packages." >&2
    fi
fi

echo
echo "==> Xong! Việc cần làm tiếp:"
echo "    - Đăng xuất/đăng nhập lại (hoặc reboot) để Hyprland/Waybar/Quickshell nhận config."
echo "    - Nếu chưa có gói: chạy lại './install.sh --packages' (Arch) hoặc cài thủ công."
echo "    - Kiểm tra wallpaper trong ~/.config/hypr/ (ảnh đặt ở ~/Pictures/Wallpapers)."
[[ -d "$BACKUP_DIR" ]] && echo "    - File cũ đã backup tại: $BACKUP_DIR"
echo "    - Cập nhật sau này: cd <thư mục repo> && git pull && ./install.sh"
