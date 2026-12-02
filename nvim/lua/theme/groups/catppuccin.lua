-- Highlight gốc của catppuccin/nvim (MIT) @ edefef7, chạy như upstream với config mặc định:
--   setup() (lua/catppuccin/init.lua): options = default_options + integration dò được (auto_integrations = true)
--   mapper.apply(flavour) (lua/catppuccin/lib/mapper.lua, thân hàm chép nguyên văn bên dưới): editor + lsp, syntax +
--     semantic_tokens + treesitter, integrations (groups/catppuccin/, chép nguyên văn), dùng biến toàn cục O/C/U như upstream
--   compiler.compile() (lua/catppuccin/lib/compiler.lua): gộp custom > integrations > syntax > editor, style => thuộc tính
-- auto_integrations dò plugin qua vim.pack: ở đây cố định = integration của các plugin đang cài (nvim/lua/plugins/);
-- thêm plugin có integration thì chép groups/integrations/<tên>.lua của upstream vào groups/catppuccin/integrations/ và
-- thêm tên vào `detected`. term_colors = false (mặc định): lua/theme tự đặt terminal_color_0–15 từ ansi0–15.
-- Màu: `palette` (bảng màu flavour) của palettes/catppuccin-*.lua.
local detected = { "blink_cmp", "dap", "gitsigns", "mason", "mini", "neotest", "render_markdown", "snacks" }

return function(_, upstream)
	local flavour, palette = upstream.flavour, upstream.palette
	for name in pairs(package.loaded) do
		if name:find("^theme%.groups%.catppuccin%.") then
			package.loaded[name] = nil -- sửa file rồi :colorscheme là thấy ngay; options mới cho mỗi lần dựng
		end
	end
	local catppuccin = require("theme.groups.catppuccin.catppuccin")

	-- setup(): options + auto_integrations (detect_integrations.create_integrations_table)
	catppuccin.options = vim.tbl_deep_extend("keep", {}, catppuccin.default_options)
	local integrations = {}
	local ctp_defaults = catppuccin.default_options.integrations
	for _, integration in ipairs(detected) do
		if type(ctp_defaults[integration]) == "table" then
			integrations[integration] = ctp_defaults[integration]
			integrations[integration].enabled = true
		else
			integrations[integration] = true
		end
	end
	catppuccin.options.integrations = vim.tbl_deep_extend("force", integrations, catppuccin.options.integrations or {})
	catppuccin.options.highlight_overrides.all = catppuccin.options.custom_highlights or catppuccin.options.highlight_overrides.all
	catppuccin.flavour = flavour

	-- mapper.apply(flavour)
	local _O, _C, _U = O, C, U -- Borrowing global var (setfenv doesn't work with require)
	O = require("theme.groups.catppuccin.catppuccin").options
	C = vim.deepcopy(palette) -- get_palette(flavour): color_overrides rỗng, kitty = false
	U = require("theme.groups.catppuccin.colors")

	C.none = "NONE"

	local dim_percentage = O.dim_inactive.percentage
	C.dim = O.dim_inactive.shade == "dark"
			and U.vary_color({ latte = U.darken(C.base, dim_percentage, C.mantle) }, U.darken(C.base, dim_percentage, C.mantle))
		or U.vary_color({ latte = U.lighten("#FBFCFD", dim_percentage, C.base) }, U.lighten(C.surface0, dim_percentage, C.base))

	local theme = {}
	theme.editor =
		vim.tbl_deep_extend("force", require("theme.groups.catppuccin.editor").get(), require("theme.groups.catppuccin.lsp").get())

	theme.syntax = {}
	local syntax_modules = { "syntax", "semantic_tokens", "treesitter" }
	for i = 1, #syntax_modules do
		theme.syntax = vim.tbl_deep_extend("force", theme.syntax, require("theme.groups.catppuccin." .. syntax_modules[i]).get())
	end
	local final_integrations = {}

	-- https://github.com/catppuccin/nvim/pull/624
	if type(O.integrations.dap) == "table" and O.integrations.dap.enable_ui ~= nil then
		O.integrations.dap_ui = O.integrations.dap.enable_ui
		O.integrations.dap.enable_ui = nil
	end

	for integration in pairs(O.integrations) do
		local cot = false
		if type(O.integrations[integration]) == "table" then
			if O.integrations[integration].enabled == true then
				cot = true
			end
		else
			if O.integrations[integration] == true then
				local default = require("theme.groups.catppuccin.catppuccin").default_options.integrations[integration]
				O.integrations[integration] = type(default) == "table" and default or {}
				O.integrations[integration].enabled = true
				cot = true
			end
		end

		local ok, result = pcall(require, "theme.groups.catppuccin.integrations." .. integration)
		if ok and result.get and cot then
			final_integrations = vim.tbl_deep_extend("force", final_integrations, result.get())
		end
	end

	theme.integrations = final_integrations -- plugins
	theme.terminal = require("theme.groups.catppuccin.terminal").get() -- terminal colors
	local user_highlights = O.highlight_overrides
	if type(user_highlights[flavour]) == "function" then
		user_highlights[flavour] = user_highlights[flavour](C)
	end
	theme.custom_highlights = vim.tbl_deep_extend(
		"keep",
		user_highlights[flavour] or {},
		type(user_highlights.all) == "function" and user_highlights.all(C) or user_highlights.all or {}
	)

	O, C, U = _O, _C, _U -- Returning global var

	-- compiler.compile(flavour)
	local O = catppuccin.options
	local tbl = vim.tbl_deep_extend("keep", theme.custom_highlights, theme.integrations, theme.syntax, theme.editor)
	for group, color in pairs(tbl) do
		if color.style then
			for _, style in pairs(color.style) do
				color[style] = true
				if O.no_italic and style == "italic" then
					color[style] = false
				end
				if O.no_bold and style == "bold" then
					color[style] = false
				end
				if O.no_underline and style == "underline" then
					color[style] = false
				end
			end
		end
		color.style = nil
		if color.link and (theme.custom_highlights[group] and not theme.custom_highlights[group].link) then
			color.link = nil
		end
	end
	return tbl
end
