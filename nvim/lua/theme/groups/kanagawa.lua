-- Highlight gốc của rebelot/kanagawa.nvim (MIT) @ bb85e4b: chạy đúng như lua/kanagawa/highlights/init.lua setup() —
-- editor → syntax → treesitter → lsp → plugins (chép nguyên văn ở groups/kanagawa/), với config mặc định
-- (M.config của lua/kanagawa/init.lua, chép nguyên văn bên dưới). Màu: `palette` + `theme` của palettes/kanagawa-*.lua.
-- terminalColors: lua/theme tự đặt terminal_color_0–15 từ ansi0–15 (= theme.term).
local config = {
	undercurl = true,
	commentStyle = { italic = true },
	functionStyle = {},
	keywordStyle = { italic = true },
	statementStyle = { bold = true },
	typeStyle = {},
	transparent = false,
	dimInactive = false,
	terminalColors = true,
	colors = { theme = { wave = {}, lotus = {}, dragon = {}, all = {} }, palette = {} },
	---@type fun(colors: KanagawaColorsSpec): table<string, table>
	overrides = function() return {} end,
	---@type { dark: string, light: string }
	background = { dark = "wave", light = "lotus" },
	theme = "wave",
	compile = false,
}

return function(_, upstream)
	local colors = { palette = upstream.palette, theme = upstream.theme }
	local highlights = {}
	for _, part in ipairs({ "editor", "syntax", "treesitter", "lsp", "plugins" }) do
		local module = "theme.groups.kanagawa." .. part
		package.loaded[module] = nil -- sửa file rồi :colorscheme là thấy ngay
		for hl, spec in pairs(require(module).setup(colors, config)) do
			highlights[hl] = spec
		end
	end
	for hl, spec in pairs(config.overrides(colors)) do
		if highlights[hl] and next(spec) then
			highlights[hl].link = nil
		end
		highlights[hl] = vim.tbl_extend("force", highlights[hl] or {}, spec)
	end
	return highlights
end
