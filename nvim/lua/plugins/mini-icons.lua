-- Icon dùng chung: mini.pick (tự nhận), oil (cột icon), blink (kind), statusline (filetype).
-- mock_nvim_web_devicons: plugin nào chỉ biết nvim-web-devicons cũng dùng được mini.icons

-- Kind LSP kiểu VS Code: glyph codicon (nf-cod-symbol_*), màu chia nhóm như VS Code bằng màu của bảng base16:
--   hàm / method / constructor = tím (MiniIconsPurple) · biến / field / interface / enum member = xanh (Azure)
--   class / enum / struct / event = cam (Orange) · còn lại = màu chữ (Grey)
local function kinds(hl, list)
	local t = {}
	for name, glyph in pairs(list) do
		t[name] = { glyph = glyph, hl = hl }
	end
	return t
end
local lsp = vim.tbl_extend(
	"error",
	kinds("MiniIconsPurple", {
		method = "\u{ea8c}",
		["function"] = "\u{ea8c}",
		constructor = "\u{ea8c}",
	}),
	kinds("MiniIconsAzure", {
		field = "\u{eb5f}",
		variable = "\u{ea88}",
		interface = "\u{eb61}",
		enummember = "\u{eb5e}",
	}),
	kinds("MiniIconsOrange", {
		class = "\u{eb5b}",
		enum = "\u{ea95}",
		struct = "\u{ea91}",
		event = "\u{ea86}",
	}),
	kinds("MiniIconsGrey", {
		text = "\u{ea93}",
		module = "\u{ea8b}",
		property = "\u{eb65}",
		unit = "\u{ea96}",
		value = "\u{ea95}",
		keyword = "\u{eb62}",
		snippet = "\u{eb66}",
		color = "\u{eb5c}",
		file = "\u{eb60}",
		reference = "\u{ea94}",
		folder = "\u{ea83}",
		constant = "\u{eb5d}",
		operator = "\u{eb64}",
		typeparameter = "\u{ea92}",
	})
)

require("mini.icons").setup({ lsp = lsp })
MiniIcons.mock_nvim_web_devicons()
