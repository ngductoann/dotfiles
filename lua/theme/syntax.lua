-- Các preset giữ sắc màu riêng và dùng chung thứ bậc nhấn.
local M = {}
local blend = require("theme").blend

local subdued = {
	["@attribute"] = "Macro",
	["@constructor"] = "Type",
	["@label"] = "Label",
	["@module"] = "Include",
	["@module.builtin"] = "Include",
	["@namespace"] = "Include",
	["@property"] = "Identifier",
	["@tag.attribute"] = "Identifier",
}

local calls = {
	["@function.call"] = "Function",
	["@function.method.call"] = "@function.call",
	["@function.builtin"] = "Function",
	["@function.macro"] = "Macro",
}

local code_captures = {
	attribute = true,
	boolean = true,
	character = true,
	comment = true,
	constant = true,
	["function"] = true,
	keyword = true,
	label = true,
	lsp = true,
	module = true,
	namespace = true,
	number = true,
	operator = true,
	property = true,
	punctuation = true,
	string = true,
	tag = true,
	type = true,
	variable = true,
}

function M.groups(c, base, foreground)
	local function tint(name, fallback, strength)
		local fg = foreground(name) or foreground(fallback)
		return { fg = fg and blend(fg, c.fg, strength) or c.fg_secondary }
	end

	local g = {
		Comment = { fg = c.comment, italic = true },
		Identifier = { fg = c.fg },
		Operator = { fg = c.fg_secondary },
		Delimiter = { fg = c.fg_muted },
		["@comment"] = "Comment",
		["@comment.documentation"] = "Comment",
		["@variable"] = "Identifier",
		["@variable.builtin"] = { fg = c.fg_secondary, italic = true },
		["@variable.parameter"] = "Identifier",
		["@variable.parameter.builtin"] = "@variable.builtin",
		["@parameter"] = "@variable.parameter",
		["@variable.member"] = "@property",
		["@field"] = "@property",
		["@operator"] = "Operator",
		["@keyword.operator"] = "Operator",
		["@keyword.conditional.ternary"] = "Operator",
		["@punctuation.bracket"] = "Delimiter",
		["@punctuation.delimiter"] = "Delimiter",
		["@punctuation.special"] = "Operator",
		["@string.special.url"] = { fg = c.fg_secondary, underline = true },
	}

	for name, fallback in pairs(subdued) do
		g[name] = tint(name, fallback, 0.28)
	end
	for name, fallback in pairs(calls) do
		g[name] = tint(name, fallback, 0.36)
	end

	for name, fallback in pairs({
		String = "String",
		Character = "String",
		Number = "Number",
		Float = "Number",
		Boolean = "Constant",
		Constant = "Constant",
		Define = "PreProc",
		Function = "Function",
		Include = "PreProc",
		Label = "Statement",
		Macro = "PreProc",
		PreCondit = "PreProc",
		PreProc = "Statement",
		Special = "Identifier",
		SpecialChar = "Special",
		StorageClass = "Type",
		Structure = "Type",
		Tag = "Identifier",
		Type = "Type",
		Typedef = "Type",
		Keyword = "Statement",
		Statement = "Keyword",
		["@string"] = "String",
		["@string.escape"] = "SpecialChar",
		["@string.regexp"] = "String",
		["@character"] = "Character",
		["@character.special"] = "SpecialChar",
		["@number"] = "Number",
		["@number.float"] = "Float",
		["@boolean"] = "Boolean",
		["@constant"] = "Constant",
		["@constant.builtin"] = "Constant",
		["@type"] = "Type",
		["@type.builtin"] = "Type",
		["@tag"] = "Tag",
		["@keyword"] = "Keyword",
		["@keyword.directive"] = "PreProc",
		["@keyword.import"] = "Include",
		["@keyword.modifier"] = "Keyword",
	}) do
		g[name] = tint(name, fallback, 0.60)
	end
	for name, fallback in pairs({
		["@function"] = "Function",
		["@function.method"] = "Function",
		["@type.definition"] = "Type",
	}) do
		g[name] = tint(name, fallback, 0.74)
		g[name].bold = true
	end
	for name, fallback in pairs({
		Conditional = "Statement",
		Exception = "Statement",
		Repeat = "Statement",
		["@keyword.return"] = "Keyword",
		["@keyword.conditional"] = "Conditional",
		["@keyword.repeat"] = "Repeat",
		["@keyword.exception"] = "Exception",
	}) do
		g[name] = tint(name, fallback, 0.74)
	end

	-- Các token hàm và biến để Tree-sitter phân biệt khai báo, lời gọi và biến builtin.
	-- LSP vẫn bổ sung những vai trò như kiểu, enum member và trạng thái deprecated.
	for _, name in ipairs({ "function", "method", "variable" }) do
		g["@lsp.type." .. name] = {}
		g["@lsp.typemod." .. name .. ".defaultLibrary"] = {}
	end
	for token, capture in pairs({
		comment = "@comment",
		decorator = "@attribute",
		enumMember = "@constant",
		keyword = "@keyword",
		macro = "@function.macro",
		member = "@variable.member",
		modifier = "@keyword",
		namespace = "@module",
		number = "@number",
		operator = "@operator",
		parameter = "@variable.parameter",
		property = "@property",
		regexp = "@string.regexp",
		string = "@string",
	}) do
		g["@lsp.type." .. token] = capture
	end
	for _, token in ipairs({ "builtinType", "class", "enum", "interface", "struct", "type", "typeParameter" }) do
		local name = "@lsp.type." .. token
		g[name] = tint(name, token == "builtinType" and "@type.builtin" or "@type", 0.60)
		g["@lsp.typemod." .. token .. ".defaultLibrary"] = name
	end
	g["@lsp.typemod.keyword.controlFlow"] = "@keyword.conditional"
	g["@lsp.typemod.operator.injected"] = "@operator"
	g["@lsp.typemod.property.readonly"] = "@property"
	g["@lsp.typemod.string.injected"] = "@string"
	g["@lsp.typemod.variable.constant"] = "@constant"
	g["@lsp.typemod.variable.injected"] = {}
	g["@lsp.typemod.variable.readonly"] = {}
	g["@lsp.typemod.variable.static"] = {}
	for _, name in ipairs({ "function", "method" }) do
		local capture = name == "method" and "@function.method" or "@function"
		g["@lsp.typemod." .. name .. ".declaration"] = capture
		g["@lsp.typemod." .. name .. ".definition"] = capture
	end
	-- Capture riêng theo ngôn ngữ kế thừa thứ bậc chung. Khoá dữ liệu, property
	-- CSS và literal giữ tông riêng của preset, với cùng mức nhấn.
	local variants = {}
	for name in pairs(base) do
		if g[name] == nil and code_captures[name:match("^@([^.]+)")] then
			local parent = name:match("^(.*)%.[^.]+$")
			while parent and g[parent] == nil do
				parent = parent:match("^(.*)%.[^.]+$")
			end
			-- Ghi riêng để việc tìm group cha không phụ thuộc thứ tự duyệt base.
			variants[name] = parent or tint(name, nil, 0.45)
		end
	end
	for _, lang in ipairs({ "css", "json", "jsonc", "toml", "yaml" }) do
		local property, str = "@property." .. lang, "@string." .. lang
		if base[property] then
			variants[property] = tint(property, "@property", 0.42)
		end
		if base[str] then
			variants[str] = tint(str, "@string", 0.60)
		end
	end
	return vim.tbl_extend("force", g, variants)
end

return M
