-- Giao diện diagnostic: sign column chỉ có glyph màu theo mức (util.SEV_ICON, cùng ký hiệu với
-- statusline, winbar), số dòng giữ nguyên màu.
--
--   12  │ local x = foo      ● undefined global `foo`       ← chỉ dòng đang có cursor (error/warning)
--                          ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ một khối nền nhạt theo mức, chữ màu mức
--
-- Float (<leader>cd, <C-w>d, khi nhảy ]d [d ]e [e): viền solid, tiêu đề, mỗi mục "chip message  source(code)".
-- Màu: Diagnostic{Sign,VirtualText}* của theme gốc (lua/theme/groups/); DiagnosticFloat{Chip*,Source,Title} ở
-- lua/theme/highlights.lua.
local M = {}

local util = require("config.util")
local SEV_ICON, SEV_HL = util.SEV_ICON, util.SEV_HL

-- "lua_ls(211)": nguồn (bỏ dấu chấm cuối) + code (suffix của float).
function M.source_label(source, code)
	local s = source and tostring(source):gsub("%.$", "") or ""
	if code and code ~= "" then
		s = ("%s(%s)"):format(s, code)
	end
	return s
end

-- ─── Config ──────────────────────────────────────────────────────────────────
vim.diagnostic.config({
	severity_sort = true,
	-- virtual_lines chèn/xoá dòng ảo mỗi lần di chuyển cursor => màn hình nhảy. Virtual text gốc: " ● message "
	-- trên một khối nền (prefix và message cùng group DiagnosticVirtualText*). Nhiều diagnostic cùng dòng: chỉ một
	-- chấm, màu theo message được hiện (mục cuối), xem đầy đủ bằng float. Chỉ error/warning: hint/info (unused,
	-- gợi ý style…) đã có sign + gạch chân, thêm message ở mọi dòng thì code bị lấp.
	-- current_line: message chỉ hiện ở dòng có cursor, dòng khác chỉ còn sign + gạch chân.
	virtual_text = {
		current_line = true,
		severity = { min = vim.diagnostic.severity.WARN },
		spacing = 4,
		prefix = function(_, i, total) return i == total and " ●" or "" end,
		suffix = " ",
	},
	virtual_lines = false,
	underline = true,
	update_in_insert = false,
	float = {
		border = util.BORDER,
		max_width = util.FLOAT.max_width,
		title = util.title({ { "Diagnostics", "DiagnosticFloatTitle" } }),
		title_pos = "left",
		header = "",
		source = false,
		-- Prefix chỉ có một màu => chip " E " rồi khoảng trắng nằm ở đầu message (dòng tiếp theo thụt theo)
		prefix = function(d) return " " .. SEV_ICON[d.severity] .. " ", "DiagnosticFloatChip" .. SEV_HL[d.severity] end,
		format = function(d) return " " .. d.message:gsub("\n", "\n ") end,
		suffix = function(d)
			local src = M.source_label(d.source, d.code)
			return src ~= "" and "  " .. src or "", "DiagnosticFloatSource"
		end,
	},
	-- Nhảy diagnostic (]d [d ]D [D mặc định + ]e [e ở config/keymaps.lua) => mở float tại cursor
	jump = { on_jump = function(_, buf) vim.diagnostic.open_float({ bufnr = buf, scope = "cursor", focus = false }) end },
	signs = { text = SEV_ICON },
})

return M
