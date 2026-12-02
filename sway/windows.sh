#!/usr/bin/env bash
# Super+Tab trên sway: chọn cửa sổ bằng fuzzel rồi focus (fuzzel không có mode window). Mỗi dòng:
#   <icon app> <workspace>  <app>  <tiêu đề>
# Icon app: icon thật theo app_id/class (giao thức dmenu của fuzzel: "chữ\0icon\x1f<tên icon>", icon-theme ở fuzzel.ini).
set -euo pipefail

# Mỗi cửa sổ (kể cả floating, scratchpad) => "con_id<TAB>ws  app  title"
list=$(swaymsg -t get_tree | jq -r '
	recurse(.nodes[]?, .floating_nodes[]?) | select(.type == "workspace") as $ws
	| $ws | recurse(.nodes[]?, .floating_nodes[]?)
	| select((.type == "con" or .type == "floating_con") and (.pid != null))
	| (.app_id // .window_properties.class // "?") as $app
	| "\(.id)\t\($ws.name)  \($app)  \(.name // "")\t\($app | ascii_downcase)"')
[[ -n "$list" ]] || exit 0

# --index: fuzzel trả số thứ tự (từ 0) của dòng đã chọn => lấy con_id cùng dòng
# NUL không đi qua được biến bash => chèn "\0icon\x1f<app>" lúc đưa vào fuzzel
i=$(while IFS=$'\t' read -r _ text icon; do printf '%s\0icon\x1f%s\n' "$text" "$icon"; done <<<"$list" | fuzzel --dmenu --index --prompt=" win  ") || exit 0
[[ -n "$i" ]] || exit 0
id=$(sed -n "$((i + 1))p" <<<"$list" | cut -f1)
swaymsg "[con_id=$id] focus" >/dev/null
