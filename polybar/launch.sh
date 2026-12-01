#!/usr/bin/env bash
# Chạy polybar trên mọi màn hình (i3/config gọi qua exec_always => reload/restart i3 cũng chạy lại).
# Màn hình primary chạy trước để giữ tray.
set -u
command -v polybar >/dev/null || {
	dunstify -u critical polybar "Chưa cài polybar: sudo apt install polybar"
	exit 1
}

polybar-msg cmd quit >/dev/null 2>&1 || killall -q polybar
while pgrep -u "$UID" -x polybar >/dev/null; do sleep 0.1; done

log="${XDG_RUNTIME_DIR:-/tmp}/polybar.log"
: >"$log"
# "eDP: 1920x1080+0+0 (primary)" => primary lên đầu
polybar --list-monitors | awk -F: '{ print ($0 ~ /primary/ ? 0 : 1) " " $1 }' | sort | while read -r _ m; do
	MONITOR="$m" polybar --reload main >>"$log" 2>&1 &
	disown
done
