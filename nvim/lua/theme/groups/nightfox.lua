-- Highlight gốc của EdenEast/nightfox.nvim (MIT) @ 4dacd3f, chạy như upstream với config mặc định:
--   group.from(spec) (lua/nightfox/group.lua, thân hàm chép nguyên văn bên dưới): editor + syntax + mọi module
--   (module_default = true; groups/nightfox/, chép nguyên văn), không override (không gọi nightfox.setup)
--   compiler.compile() (lua/nightfox/lib/compiler.lua): link, hoặc style => thuộc tính (parse_style) + fg/bg/sp
-- terminal_colors: lua/theme tự đặt terminal_color_0–15 từ ansi0–15 (= group/terminal.lua của upstream).
-- Màu: `spec` (generate_spec(palette), spec.palette = palette) của palettes/<fox>.lua.
return function(_, upstream)
	local spec = upstream.spec
	for name in pairs(package.loaded) do
		if name:find("^theme%.groups%.nightfox%.") and name ~= "theme.groups.nightfox.color" and name ~= "theme.groups.nightfox.shade" then
			package.loaded[name] = nil -- sửa file rồi :colorscheme là thấy ngay; config mới cho mỗi lần dựng
		end
	end
	local collect = require("theme.groups.nightfox.collect")
	local parse_styles = require("theme.groups.nightfox.highlight").parse_style

	-- group.from(spec)
	local config = require("theme.groups.nightfox.config").options

	local editor = require("theme.groups.nightfox.editor").get(spec, config)
	local syntax = require("theme.groups.nightfox.syntax").get(spec, config)

	local result = collect.deep_extend(editor, syntax)

	local default_enable_value = config.module_default
	local mod_names = require("theme.groups.nightfox.config").module_names
	for _, name in ipairs(mod_names) do
		local kind = type(config.modules[name])
		local opts = kind == "boolean" and { enable = config.modules[name] } or kind == "table" and config.modules[name] or {}
		opts.enable = opts.enable == nil and default_enable_value or opts.enable

		if opts.enable then
			result = collect.deep_extend(result, require("theme.groups.nightfox.modules." .. name).get(spec, config, opts))
		end
	end

	-- compiler.compile()
	local groups = {}
	for name, values in pairs(result) do
		if values.link and values.link ~= "" then
			groups[name] = { link = values.link }
		else
			local op = parse_styles(values.style)
			op.bg = values.bg
			op.fg = values.fg
			op.sp = values.sp
			groups[name] = op
		end
	end
	return groups
end
