#!/usr/bin/env bash
# Khoá màn hình: swaylock (vòng tròn + màu theo theme: swaylock/config sinh bởi scripts/themes.lua) trên ảnh nền làm mờ, tối đi.
#   lock.sh <ảnh nền>           khoá (swayidle gọi qua $locker ở sway/config: hết giờ, trước khi ngủ, loginctl lock-session)
#   lock.sh prepare <ảnh nền>   chỉ dựng sẵn ảnh mờ (sway/config chạy lúc khởi động) để lúc khoá không phải chờ
# Ảnh mờ lưu ở ~/.cache/sway/lock.png, dựng lại khi ảnh nền mới hơn. Không có ImageMagick => dùng nguyên ảnh nền;
# không có ảnh nền => nền màu của theme (color= trong swaylock/config).
set -u

cache="${XDG_CACHE_HOME:-$HOME/.cache}/sway/lock.png"

prepare() { # prepare <ảnh nền>
	local wall="$1"
	[[ -f "$wall" ]] && command -v magick >/dev/null || return 1
	[[ "$cache" -nt "$wall" ]] && return 0
	mkdir -p "${cache%/*}"
	# Thu nhỏ => làm mờ => phóng lại: mờ mạnh mà nhanh (~0.3s thay vì vài giây với ảnh 4K)
	magick "$wall" -resize 1920x1080^ -gravity center -extent 1920x1080 \
		-resize 12.5% -blur 0x3 -resize 800% -fill black -colorize 35% "$cache.tmp.png" &&
		mv "$cache.tmp.png" "$cache"
}

case "${1:-}" in
prepare)
	prepare "${2:-}"
	exit
	;;
esac

wall="${1:-}"
args=(-f)
if [[ -f "$cache" && -f "$wall" && "$cache" -nt "$wall" ]]; then
	args+=(-i "$cache")
elif [[ -f "$wall" ]]; then
	args+=(-i "$wall")
fi
exec swaylock "${args[@]}"
