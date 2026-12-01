-- Visual Studio 2022 Dark dùng nền Dark+ và ghi đè các nhóm cú pháp riêng.
-- Màu lấy từ palettes/visualstudio.lua.

local base = vim.api.nvim_get_runtime_file("lua/theme/groups/dark_plus.lua", false)[1]

return function(c)
	return vim.tbl_extend("force", dofile(base)(c), {
		-- Cú pháp Vim
		Define = { fg = c.preproc },
		Include = { fg = c.preproc },
		Macro = { fg = c.macro },
		Operator = { fg = c.operator },
		PreCondit = { fg = c.preproc },
		PreProc = { fg = c.preproc },
		SpecialChar = { fg = c.yellow_orange },

		-- Tree-sitter
		["@character.special"] = { fg = c.yellow_orange },
		["@comment.documentation"] = { fg = c.doc_comment },
		["@constant.macro"] = { fg = c.macro },
		["@function.macro"] = { fg = c.macro },
		["@keyword.directive"] = { fg = c.preproc },
		["@keyword.directive.define"] = { fg = c.preproc },
		["@operator"] = { fg = c.operator },
		["@property"] = { fg = c.light_blue },
		["@string.escape"] = { fg = c.yellow_orange },
		["@string.regexp"] = { fg = c.light_red },

		-- Diagnostics và LSP
		["@lsp.type.enum"] = { fg = c.interface },
		["@lsp.type.interface"] = { fg = c.interface },
		["@lsp.type.macro"] = { fg = c.macro },
		["@lsp.type.regexp"] = { fg = c.light_red },
		["@lsp.type.struct"] = { fg = c.struct },
	})
end
