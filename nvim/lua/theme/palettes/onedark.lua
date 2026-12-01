-- Palette "onedark": tông One Dark đã chỉnh riêng (nền gần đen #0d0d0d, chữ xám trung tính, màu nhấn dịu hơn).
-- Tên màu = tên gốc của navarasu/onedark.nvim (style dark), highlight nvim = bản gốc chép tĩnh
-- (lua/theme/groups/onedark.lua); chỉ có giá trị hex là bản chỉnh riêng:
--   • Nền chia bậc đều (OKLCH L 0.16 → 0.21 → 0.26 → 0.31): bg0 → bg1 → bg2 → bg3.
--   • Chữ chính 11:1 so với nền, comment (grey) 5.3:1, màu nhấn 6–11:1 (L ≤ 0.83, độ rực C ≈ 0.1–0.12).
--   • dark_* (chữ ảo diagnostic) = màu nhấn tối theo cùng tỉ lệ như bản gốc; bg_blue/bg_yellow = màu nhấn sáng hơn.
-- Phần dưới cùng ánh xạ sang tên chung của lua/theme (dùng cho terminal/tmux và group riêng của config).
-- Sửa màu xong: `scripts/link-dotfiles.sh` để sinh lại theme terminal/tmux/i3/rofi/polybar/dunst.
return {
	background = "dark",

	bg0 = "#0d0d0d",
	bg1 = "#181818", -- CursorLine, popup, float, statusline phụ
	bg2 = "#242424", -- StatusLine, mục chọn, reference
	bg3 = "#303030", -- Visual, MatchParen, WinSeparator
	bg_blue = "#89c3ff", -- PmenuSel
	bg_yellow = "#ebd09c", -- Search
	fg = "#c6c6c6",
	grey = "#868686", -- comment, số dòng, NonText
	light_grey = "#a0a0a0", -- dấu câu, delimiter

	red = "#d07575",
	orange = "#d19a66",
	yellow = "#e5c07b",
	green = "#7bc17d",
	cyan = "#1abdc5",
	blue = "#7abcff",
	purple = "#bb83c0",
	-- Chữ ảo diagnostic (onedark.nvim: diagnostics.darker = true)
	dark_red = "#89413b",
	dark_yellow = "#93691d",
	dark_cyan = "#0d7379",
	dark_purple = "#82458b",
	-- Nền diff: pha màu nhấn lên nền (vai trò bg_diff_* ở lua/theme/init.lua)
	diff_add = "bg_diff_add",
	diff_delete = "bg_diff_delete",
	diff_change = "bg_diff_change",
	diff_text = "bg_diff_text",

	-- Tên chung (lua/theme)
	bg = "bg0",
	bg_menu = "bg1",
	bg_cursorline = "bg2",
	bg_raised = "bg3",
	bg_visual = "bg3",
	bg_search = "#6b4f1f", -- tmux/alacritty: kết quả tìm (nvim dùng nền bg_yellow + chữ tối)
	fg_faint = "#565656",
	fg_muted = "#838383",
	comment = "grey",
	gray = "light_grey",
	fg_secondary = "#b2b2b2",
	fg_bright = "#d8d8d8",
	fg_emphasis = "#e7e7e7",

	-- Vai trò cho terminal/tmux và group riêng của config (theo onedark.nvim)
	warn = "yellow",
	info = "cyan",
	hint = "purple",
	changed = "blue",
	mode_normal = "green",
	mode_command = "yellow",
	mode_other = "cyan",
}
