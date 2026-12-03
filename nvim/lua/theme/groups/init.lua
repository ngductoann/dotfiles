-- Toàn bộ highlight (không dùng colorscheme / plugin màu nào), chia theo chức năng:
--   editor   giao diện, thanh, thông báo, spell, diff, popup menu, statuscolumn, quickfix
--   syntax   nhóm syntax vim + capture treesitter
--   lsp      semantic token, LspReference / inlay hint / codelens, diagnostic
--   plugins  statusline (mini.statusline), blink.cmp, gitsigns, mini.*
-- Editor, syntax, treesitter, LSP, diagnostic: gán màu y như tinted-nvim (https://github.com/tinted-theming/tinted-nvim,
-- lua/tinted-nvim/highlights/) để giống bản demo của tinted-theming; capture treesitter nào tinted-nvim không định
-- nghĩa thì để nvim tự link về nhóm cha như bên đó. Khác tinted-nvim: gạch sóng thay gạch chân (terminal hỗ trợ),
-- vài nhóm nvim có màu mặc định riêng (Added, Pmenu…, StatusLine) vẫn tô theo scheme, và thanh trạng thái /
-- tabline giữ kiểu chung của rice (thanh nền base00 chữ base04, chỉ khối cần nổi mới có nền: mode, khối giữa base02).
--
-- Mỗi file con: function(p, u) -> { [nhóm] = spec của nvim_set_hl }; p = palette, u = màu dùng chung + helper dưới đây.
local color = require("theme.color")

local PARTS = { "editor", "syntax", "lsp", "plugins" }

return function(p)
	local u = {
		blend = color.blend,
		bar = p.base00, -- nền thanh trạng thái / tabline
		-- tinted-nvim: ui.status.* và màu sáng (base24: base12–17, base16: lấy lại màu thường)
		err = p.base08,
		warn = p.base09,
		info = p.base0A,
		ok = p.base14 or p.base0B,
		title = p.base16 or p.base0D,
		comment = color.dim(p, 4, 5.5),
		-- chữ mờ nhất còn đọc được: NonText / Whitespace (vạch thụt lề, tab, trail), filler của diff
		faint = color.dim(p, 1.4, 1.6),
		-- nền dòng chọn: base02, lùi về base01 nếu chữ phụ (base03) chìm trên nó (color.selection)
		sel = color.selection(p),
	}
	function u.link(name) return { link = name } end
	function u.curl(c) return { undercurl = true, sp = c } end
	function u.chip(c) return { fg = c, bg = u.bar } end

	local all = {}
	for _, part in ipairs(PARTS) do
		-- "error": một nhóm chỉ được định nghĩa ở một file
		all = vim.tbl_extend("error", all, require("theme.groups." .. part)(p, u))
	end
	-- Lưới an toàn: chữ / nền nào dưới ngưỡng của theme.audit (màu nhấn của scheme sát nền…) thì đẩy ra xa vừa đủ
	require("theme.audit").fix(all)
	return all
end
