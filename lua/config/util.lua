-- Tiện ích dùng chung, không side effect (require lúc nào cũng được).
local M = {}

function M.is_file_buffer(buf)
	local bo = vim.bo[buf]
	return bo.buftype == "" and bo.filetype ~= "bigfile" and not vim.api.nvim_buf_get_name(buf):match("^%a[%w+.-]*://")
end

-- Ký hiệu + hậu tố group màu theo vim.diagnostic.severity (ERROR = 1 ... HINT = 4).
-- Dùng chung: diagnostic (sign, virtual text, float), quickfix, statusline.
M.SEV = { "E", "W", "I", "H" }
M.SEV_HL = { "Error", "Warn", "Info", "Hint" }

-- Icon kind LSP = codicons (nf-cod-*) như VSCode. Dùng chung: blink (completion), navic (breadcrumb winbar).
-- Các kind cuối chỉ có ở documentSymbol (navic), completion không dùng.
M.KIND_ICONS = {
	Text = "\u{ea93}",
	Method = "\u{ea8c}",
	Function = "\u{ea8c}",
	Constructor = "\u{ea8c}",
	Field = "\u{eb5f}",
	Variable = "\u{ea88}",
	Class = "\u{eb5b}",
	Interface = "\u{eb61}",
	Module = "\u{ea8b}",
	Property = "\u{eb65}",
	Unit = "\u{ea96}",
	Value = "\u{ea95}",
	Enum = "\u{ea95}",
	Keyword = "\u{eb62}",
	Snippet = "\u{eb66}",
	Color = "\u{eb5c}",
	File = "\u{eb60}",
	Reference = "\u{ea94}",
	Folder = "\u{ea83}",
	EnumMember = "\u{eb5e}",
	Constant = "\u{eb5d}",
	Struct = "\u{ea91}",
	Event = "\u{ea86}",
	Operator = "\u{eb64}",
	TypeParameter = "\u{ea92}",
	Namespace = "\u{ea8b}",
	Package = "\u{eb29}",
	String = "\u{eb8d}",
	Number = "\u{ea90}",
	Boolean = "\u{ea8f}",
	Array = "\u{ea8a}",
	Object = "\u{ea8b}",
	Key = "\u{ea93}",
	Null = "\u{eb63}",
}

-- Gom nhiều lần gọi trong cùng một lượt event loop thành một lần chạy fn (đã schedule).
function M.batch(fn)
	local pending = false
	return function()
		if pending then
			return
		end
		pending = true
		vim.schedule(function()
			pending = false
			fn()
		end)
	end
end

return M
