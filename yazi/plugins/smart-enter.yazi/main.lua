--- @sync entry
-- Thư mục => vào trong, file => mở (như <Enter>). Dùng cho phím l ở keymap.toml.
return {
	entry = function()
		local h = cx.active.current.hovered
		ya.emit(h and h.cha.is_dir and "enter" or "open", { hovered = true })
	end,
}
