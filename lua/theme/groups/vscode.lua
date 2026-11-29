-- VS Code "2026 Dark": UI, plugin theo vscode.nvim (groups/dark_plus.lua) + syntax đặt lại theo tokenColors của
-- 2026-dark.json. Scope TextMate -> group nvim theo cách VS Code gán semantic token sang scope (vd. enumMember ->
-- variable.other.enummember, *.defaultLibrary -> support.*). Màu: lua/theme/palettes/vscode.lua (token_*).
local base = vim.api.nvim_get_runtime_file("lua/theme/groups/dark_plus.lua", false)[1]

return function(c)
	local g = dofile(base)(c)
	local function set(names, spec)
		for _, name in ipairs(names) do
			g[name] = spec
		end
	end
	local fg = function(color) return { fg = color } end

	-- comment
	set({ "Comment", "SpecialComment", "@comment" }, fg(c.token_comment))
	-- keyword, keyword.control, keyword.operator, storage, storage.type, storage.modifier
	set({
		"Statement",
		"Conditional",
		"Repeat",
		"Label",
		"Keyword",
		"Exception",
		"Operator",
		"PreProc",
		"Include",
		"Define",
		"PreCondit",
		"StorageClass",
		"@keyword",
		"@keyword.conditional",
		"@keyword.repeat",
		"@keyword.return",
		"@keyword.exception",
		"@keyword.import",
		"@keyword.modifier",
		"@keyword.type",
		"@keyword.directive",
		"@keyword.operator",
		"@operator",
		"@type.builtin",
		"@type.qualifier",
		"@lsp.typemod.keyword.controlFlow",
	}, fg(c.token_keyword))
	-- string, string.regexp, string.other.link
	set({ "String", "Character", "@string", "@string.regexp", "@character", "@markup.link.label" }, fg(c.token_string))
	g["@string.special.url"] = { fg = c.token_string, underline = true }
	g["@markup.link.url"] = { fg = c.token_string, underline = true }
	-- constant, variable.language, support, entity.other.attribute-name, meta.property-name (CSS)
	set({
		"Constant",
		"Number",
		"Float",
		"Boolean",
		"Special",
		"@constant",
		"@constant.builtin",
		"@constant.macro",
		"@number",
		"@number.float",
		"@boolean",
		"@variable.builtin",
		"@function.builtin",
		"@module.builtin",
		"@tag.attribute",
		"@property.css",
		"@lsp.typemod.function.defaultLibrary",
		"@lsp.typemod.variable.defaultLibrary",
		"@lsp.typemod.class.defaultLibrary",
		"@lsp.typemod.type.defaultLibrary",
		"@markup.raw",
		"@markup.raw.markdown",
		"@markup.raw.markdown_inline",
	}, fg(c.token_constant))
	-- entity.name (type, class, namespace, label), new Foo()
	set({ "Type", "Typedef", "Structure", "@type", "@type.definition", "@module", "@label", "@constructor" }, fg(c.token_entity))
	g["@lsp.type.macro"] = "@function.macro"
	-- entity.name.function (cả macro: entity.name.function.preprocessor), decorator
	set({ "Function", "Macro", "@function", "@function.call", "@function.method", "@function.macro", "@attribute" }, fg(c.token_function))
	-- variable.other, variable.parameter, meta.object.member; punctuation không có scope riêng => chữ editor
	set(
		{ "Identifier", "@variable", "@variable.parameter", "@variable.parameter.reference", "@variable.member", "@property" },
		fg(c.token_text)
	)
	set({ "Delimiter", "Tag", "@punctuation.bracket", "@punctuation.delimiter", "@tag.delimiter" }, fg(c.front))
	-- entity.name.tag, support.type.property-name.json
	set({ "@tag", "@tag.builtin", "@property.json", "@property.jsonc" }, fg(c.token_tag))
	-- constant.character (escape), punctuation.section.embedded (${ } của template string)
	set({ "SpecialChar", "@string.escape", "@character.special", "@punctuation.special" }, fg(c.token_escape))
	g.Error = { fg = c.token_invalid, italic = true } -- invalid.*

	-- markup (markdown)
	g["@markup.heading"] = { fg = c.token_constant, bold = true }
	for level = 1, 6 do
		g[("@markup.heading.%d.markdown"):format(level)] = "@markup.heading"
	end
	g["@markup.list"] = fg(c.token_entity)
	g["@markup.quote"] = fg(c.token_tag)
	g["@markup.strong"] = { fg = c.token_text, bold = true }
	g["@markup.italic"] = { fg = c.token_text, italic = true }
	g["@markup.underline"] = { underline = true }
	g["@markup.strikethrough"] = { strikethrough = true }
	-- markup.inserted / deleted / changed, meta.diff.range, meta.diff.header
	set({ "@diff.plus", "diffAdded" }, fg(c.token_tag))
	set({ "@diff.minus", "diffRemoved" }, fg(c.token_invalid))
	set({ "@diff.delta", "diffChanged" }, fg(c.token_entity))
	return g
end
