-- Visual Studio 2022 Dark: highlight của vscode.nvim (groups/dark_plus.lua, màu VS2022 trong cùng ô màu) + chỗ VS2022
-- tô khác Dark+: preprocessor xám, macro tím nhạt, interface/enum/struct lục, field/property trắng, operator xám sáng,
-- escape vàng, XML doc comment lục tối. Màu: lua/theme/palettes/visualstudio.lua.
local base = vim.api.nvim_get_runtime_file("lua/theme/groups/dark_plus.lua", false)[1]

return function(c)
	local g = dofile(base)(c)
	local function set(names, spec)
		for _, name in ipairs(names) do
			g[name] = spec
		end
	end

	set({ "PreProc", "Include", "Define", "PreCondit", "@keyword.directive", "@keyword.directive.define" }, { fg = c.preproc })
	set({ "Macro", "@function.macro", "@constant.macro", "@lsp.type.macro" }, { fg = c.macro })
	set({ "@lsp.type.interface", "@lsp.type.enum" }, { fg = c.interface })
	g["@lsp.type.struct"] = { fg = c.struct }
	set({ "@variable.member", "@property", "@lsp.type.property" }, { fg = c.front })
	set({ "Operator", "@operator" }, { fg = c.operator })
	set({ "SpecialChar", "@string.escape", "@character.special" }, { fg = c.yellow_orange })
	set({ "@string.regexp", "@lsp.type.regexp" }, { fg = c.light_red })
	g["@comment.documentation"] = { fg = c.doc_comment }
	return g
end
