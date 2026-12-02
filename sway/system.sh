#!/usr/bin/env bash
# Phím hệ thống của sway (sway/config, waybar): âm lượng, mic, độ sáng, chụp màn hình — kèm thông báo OSD qua dunst.
# Chụp màn hình: grim chụp, slurp chọn vùng, wl-copy chép clipboard. idle: swayidle gọi (sway/config), chỉ chạy khi dùng pin.
# Dùng: system.sh vol up|down|mute · mic mute · bright up|down · media play-pause|next|previous|stop · shot region|region-save|full|window · idle screen-off|suspend · notify status|toggle
set -u

step=5
dir="$HOME/Pictures/Screenshots"

# OSD: "󰕾 vol  50%" + thanh tiến trình bo góc của dunst (màu bar_accent, dunst/dunstrc progress_bar_*).
# Glyph đổi theo mức (âm lượng, độ sáng) như format-icons của waybar.
osd() { # osd <tag> <nhãn> [<phần trăm>|<chữ>]
	local text="$2" v="${3:-}" hints=(-h "string:x-dunst-stack-tag:$1")
	if [[ "$v" =~ ^[0-9]+$ ]]; then
		printf -v text '%s  %d%%' "$2" "$v"
		hints+=(-h "int:value:$((v > 100 ? 100 : v))")
	elif [[ -n "$v" ]]; then
		text="$2  $v"
	fi
	dunstify -a system -t 1500 "${hints[@]}" "$text"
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
	if [[ -z "$v" ]]; then
		osd volume "󰝟 vol" "tắt tiếng"
	else
		local icon="󰕿"
		((v >= 34)) && icon="󰖀"
		((v >= 67)) && icon="󰕾"
		osd volume "$icon vol" "$v"
	fi
}

mic() {
	local src=@DEFAULT_AUDIO_SOURCE@
	wpctl set-mute "$src" toggle
	if [[ -z "$(volume "$src")" ]]; then osd mic "󰍭 mic" "tắt"; else osd mic "󰍬 mic" "bật"; fi
}

bright() {
	case "$1" in
	up) brightnessctl -q set "$step%+" ;;
	down) brightnessctl -q -n1% set "$step%-" ;;
	esac
	local v
	v=$(brightnessctl -m | cut -d, -f4 | tr -d %)
	local icon="󰃞"
	((v >= 34)) && icon="󰃟"
	((v >= 67)) && icon="󰃠"
	osd brightness "$icon bri" "$v"
}

media() {
	case "$1" in
	play-pause | next | previous | stop) playerctl "$1" 2>/dev/null || {
		osd media "󰎊 media" "không có trình phát nào"
		return
	} ;;
	*) exit 1 ;;
	esac
	sleep 0.2 # đợi player cập nhật metadata bài mới
	local status icon title artist
	status=$(playerctl status 2>/dev/null) || return
	case "$status" in Playing) icon="󰐊" ;; Paused) icon="󰏤" ;; *) icon="󰓛" ;; esac
	title=$(playerctl metadata title 2>/dev/null)
	artist=$(playerctl metadata artist 2>/dev/null)
	osd media "$icon" "${title:-$status}${artist:+ · $artist}"
}

# Esc khi đang chọn vùng => slurp lỗi, bỏ qua
shot() {
	local file geo
	file="$dir/$(date +%Y%m%d-%H%M%S).png"
	case "$1" in
	region | region-save) geo=$(slurp -d) || exit 0 ;;
	window) geo=$(swaymsg -t get_tree | jq -r '.. | select(.focused? == true) | .rect | "\(.x),\(.y) \(.width)x\(.height)"' | head -n 1) ;;
	full) geo="" ;;
	*) exit 1 ;;
	esac
	if [[ "$1" == region ]]; then # chỉ vào clipboard
		grim -g "$geo" - | wl-copy -t image/png
		osd shot "󰄀 shot" "đã chép vùng chọn vào clipboard"
		return
	fi
	mkdir -p "$dir"
	grim ${geo:+-g "$geo"} "$file" && wl-copy -t image/png <"$file" || exit 1
	dunstify -a screenshot -t 4000 -I "$file" "󰄀 Đã lưu ảnh chụp" "${file/#$HOME/\~} (đã chép vào clipboard)"
}

# Nút thông báo của waybar (custom/notification): status in JSON cho waybar, toggle bật/tắt "không làm phiền".
#   alt on/paused => icon (format-icons) · class paused/waiting => màu (waybar/style.css) · text = số thông báo đang chờ
#   (đang không làm phiền thì dunst giữ lại, bật lại mới hiện). dunst chưa chạy => không in gì (module ẩn).
notify() {
	case "$1" in
	status)
		local paused waiting
		paused=$(dunstctl is-paused 2>/dev/null) || return 0
		waiting=$(dunstctl count waiting 2>/dev/null || echo 0)
		if [[ "$paused" == true ]]; then
			local text="" class=paused
			((waiting > 0)) && text=" $waiting" class=waiting
			printf '{"text":"%s","alt":"paused","class":"%s","tooltip":"Không làm phiền · %s đang chờ"}\n' "$text" "$class" "$waiting"
		else
			printf '{"text":"","alt":"on","class":"on","tooltip":"Thông báo: bật"}\n'
		fi
		;;
	toggle)
		dunstctl set-paused toggle
		pkill -RTMIN+8 -x waybar || true
		;;
	*) exit 1 ;;
	esac
}

# Cắm sạc => không làm gì (màn hình luôn sáng, không suspend). Không thấy adapter (máy bàn) => coi như cắm sạc.
idle() {
	local ac
	for ac in /sys/class/power_supply/*/; do
		[[ "$(cat "$ac/type" 2>/dev/null)" == Mains && "$(cat "$ac/online" 2>/dev/null)" == 0 ]] || continue
		case "$1" in
		screen-off) swaymsg 'output * power off' >/dev/null ;;
		suspend) systemctl suspend ;;
		*) exit 1 ;;
		esac
		return
	done
}

cmd="${1:-}"
shift || true
case "$cmd" in
vol | mic | bright | media | shot | idle | notify) "$cmd" "${1:-}" ;;
*)
	echo "Dùng: $0 vol up|down|mute · mic mute · bright up|down · media play-pause|next|previous|stop · shot region|region-save|full|window · idle screen-off|suspend · notify status|toggle" >&2
	exit 1
	;;
esac
