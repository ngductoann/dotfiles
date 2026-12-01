#!/usr/bin/env bash
# Phím hệ thống của i3: âm lượng, mic, độ sáng, chụp màn hình — kèm thông báo OSD qua dunst.
# Dùng: system.sh vol up|down|mute · mic mute · bright up|down · media play-pause|next|previous|stop · shot region|region-save|full|window
set -u

step=5
dir="$HOME/Pictures/Screenshots"

# OSD kiểu terminal: "vol  [██████████░░░░░░░░░░]  50%" — thanh vẽ bằng ký tự, font mono của dunst
osd() { # osd <tag> <nhãn> [<phần trăm>|<chữ>]
	local text="$2" v="${3:-}"
	if [[ "$v" =~ ^[0-9]+$ ]]; then
		local n=$(((v > 100 ? 100 : v) / 5)) on off
		printf -v on '%*s' "$n" '' && on=${on// /█}
		printf -v off '%*s' $((20 - n)) '' && off=${off// /░}
		printf -v text '%s  [%s%s]  %3d%%' "$2" "$on" "$off" "$v"
	elif [[ -n "$v" ]]; then
		text="$2  $v"
	fi
	dunstify -a system -t 1500 -h "string:x-dunst-stack-tag:$1" "$text"
}

# wpctl get-volume => "Volume: 0.40" hoặc "Volume: 0.40 [MUTED]"
volume() { # volume <sink|source> => phần trăm, rỗng nếu đang mute
	local out
	out=$(wpctl get-volume "$1")
	[[ "$out" == *MUTED* ]] && return
	awk '{ printf "%d", $2 * 100 + 0.5 }' <<<"$out"
}

vol() {
	local sink=@DEFAULT_AUDIO_SINK@ v
	case "$1" in
	up) wpctl set-mute "$sink" 0 && wpctl set-volume -l 1.0 "$sink" "$step%+" ;;
	down) wpctl set-volume "$sink" "$step%-" ;;
	mute) wpctl set-mute "$sink" toggle ;;
	esac
	v=$(volume "$sink")
	if [[ -z "$v" ]]; then osd volume "vol" "[ tắt tiếng ]"; else osd volume "vol" "$v"; fi
}

mic() {
	local src=@DEFAULT_AUDIO_SOURCE@
	wpctl set-mute "$src" toggle
	if [[ -z "$(volume "$src")" ]]; then osd mic "mic" "[ tắt ]"; else osd mic "mic" "[ bật ]"; fi
}

bright() {
	case "$1" in
	up) brightnessctl -q set "$step%+" ;;
	down) brightnessctl -q -n1% set "$step%-" ;;
	esac
	local v
	v=$(brightnessctl -m | cut -d, -f4 | tr -d %)
	osd brightness "bri" "$v"
}

media() {
	case "$1" in
	play-pause | next | previous | stop) playerctl "$1" 2>/dev/null || {
		osd media "media" "[ không có trình phát nào ]"
		return
	} ;;
	*) exit 1 ;;
	esac
	sleep 0.2 # đợi player cập nhật metadata bài mới
	local status icon title artist
	status=$(playerctl status 2>/dev/null) || return
	case "$status" in Playing) icon=">" ;; Paused) icon="||" ;; *) icon="[]" ;; esac
	title=$(playerctl metadata title 2>/dev/null)
	artist=$(playerctl metadata artist 2>/dev/null)
	osd media "$icon" "${title:-$status}${artist:+ · $artist}"
}

shot() {
	local file
	file="$dir/$(date +%Y%m%d-%H%M%S).png"
	mkdir -p "$dir"
	case "$1" in
	region) # chỉ vào clipboard
		maim -su | xclip -selection clipboard -t image/png || exit 0
		osd shot "shot" "đã chép vùng chọn vào clipboard"
		return
		;;
	region-save) maim -su "$file" || exit 0 ;; # Esc khi đang chọn => maim lỗi, bỏ qua
	full) maim -u "$file" ;;
	window) maim -u -i "$(xprop -root _NET_ACTIVE_WINDOW | cut -d' ' -f5)" "$file" ;;
	*) exit 1 ;;
	esac
	xclip -selection clipboard -t image/png <"$file"
	dunstify -a screenshot -t 4000 -I "$file" "Đã lưu ảnh chụp" "${file/#$HOME/\~} (đã chép vào clipboard)"
}

cmd="${1:-}"
shift || true
case "$cmd" in
vol | mic | bright | media | shot) "$cmd" "${1:-}" ;;
*)
	echo "Dùng: $0 vol up|down|mute · mic mute · bright up|down · media play-pause|next|previous|stop · shot region|region-save|full|window" >&2
	exit 1
	;;
esac
