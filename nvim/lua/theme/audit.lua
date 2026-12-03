-- Dò highlight bị chìm: chữ gần trùng nền của nó, hoặc nền (dòng chọn, con trỏ menu, Visual…) gần trùng Normal.
-- Hai cách chạy, cùng ngưỡng:
--   M.static()   mọi scheme tinted-theming × highlight của theme/groups (scheme đổi được => lỗi phải bắt trước)
--   M.runtime()  scheme đang dùng × MỌI nhóm trong nvim lúc chạy, kể cả nhóm plugin tự tạo / link mặc định
--                (vd BlinkCmpMenuSelection -> PmenuSel)
-- M.fix() (theme/groups/init.lua gọi) đẩy màu của theme/groups qua ngưỡng => static() bắt lỗi của chính fix / link
-- tới nhóm ngoài; runtime() bắt nhóm plugin. scripts/check.sh gọi cả hai.
local color = require("theme.color")

local M = {}

-- Tương phản WCAG tối thiểu: chữ trên nền của nó / nền riêng so với Normal
M.MIN = { fg = 1.25, bg = 1.05 }

-- Cố ý chìm: EndOfBuffer (fillchars eob: " "), Ignore (chữ bị giấu), dòng ===== / ----- của help (fg = bg)
M.SKIP = {
	EndOfBuffer = true,
	Ignore = true,
	["@markup.heading.1.delimiter.vimdoc"] = true,
	["@markup.heading.2.delimiter.vimdoc"] = true,
}

-- Nhóm Nvim* (tô biểu thức trong cmdline, NvimInternalError…) cố ý là khối màu đặc: runtime() bỏ qua

-- Scheme hỏng sẵn (đặt màu ANSI vào ô base, hoặc chữ gần trùng nền): không chỉnh được, bỏ qua
M.BROKEN = { ["base16/zenbones"] = true, ["base24/unikitty"] = true }

-- get(name) -> { fg?, bg?, reverse? } (hex, đã giải link) hoặc nil. Trả danh sách lỗi dạng chuỗi.
function M.check(names, get, normal_bg)
	local out = {}
	for _, name in ipairs(names) do
		local s = not M.SKIP[name] and not name:find("^Nvim") and get(name)
		if s and not s.reverse then
			local bg = s.bg or normal_bg
			if s.bg and s.bg ~= normal_bg and color.contrast(s.bg, normal_bg) < M.MIN.bg then
				out[#out + 1] = ("%s: nền %s gần trùng Normal %s (%.2f)"):format(
					name,
					s.bg,
					normal_bg,
					color.contrast(s.bg, normal_bg)
				)
			end
			if s.fg and color.contrast(s.fg, bg) < M.MIN.fg then
				out[#out + 1] = ("%s: chữ %s gần trùng nền %s (%.2f)"):format(name, s.fg, bg, color.contrast(s.fg, bg))
			end
		end
	end
	table.sort(out)
	return out
end

-- Sửa tại chỗ bảng highlight của theme/groups (spec có fg/bg hex, link bỏ qua): nền riêng sát Normal / chữ sát nền
-- của nó thì đẩy ra xa vừa đủ ngưỡng. Nền sửa trước (chữ đo trên nền đã sửa).
function M.fix(all)
	local normal = all.Normal.bg
	for name, s in pairs(all) do
		if not M.SKIP[name] and not s.link and not s.reverse then
			if s.bg and s.bg ~= normal and color.contrast(s.bg, normal) < M.MIN.bg then
				s.bg = color.away(s.bg, normal, M.MIN.bg)
			end
			local bg = s.bg or normal
			if s.fg and color.contrast(s.fg, bg) < M.MIN.fg then
				s.fg = color.away(s.fg, bg, M.MIN.fg)
			end
		end
	end
end

-- Mọi scheme: { ["base16/x"] = { lỗi… } } (chỉ scheme có lỗi)
function M.static()
	local scheme, groups, res = require("theme.scheme"), require("theme.groups"), {}
	for _, id in ipairs(scheme.all()) do
		if not M.BROKEN[id] then
			local all = groups(scheme.read(id).palette)
			local function get(name, depth)
				local s = all[name]
				if s and s.link then
					return (depth or 0) < 10 and get(s.link, (depth or 0) + 1) or nil
				end
				return s
			end
			local errs = M.check(vim.tbl_keys(all), get, all.Normal.bg)
			if #errs > 0 then
				res[id] = errs
			end
		end
	end
	return res
end

-- Scheme đang dùng, mọi nhóm đang có trong nvim
function M.runtime()
	local function hex(n) return n and ("#%06x"):format(n) end
	local function get(name)
		local h = vim.api.nvim_get_hl(0, { name = name, link = false })
		return { fg = hex(h.fg), bg = hex(h.bg), reverse = h.reverse }
	end
	return M.check(vim.tbl_keys(vim.api.nvim_get_hl(0, {})), get, get("Normal").bg)
end

return M
