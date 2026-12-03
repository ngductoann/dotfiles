-- Màu = một scheme base16 / base24 của tinted-theming (https://github.com/tinted-theming/schemes).
-- Repo schemes tải bằng vim.pack (load = false: không vào runtimepath, khoá commit trong nvim-pack-lock.json, cập
-- nhật bằng vim.pack.update()). nvim tô thẳng bằng nvim_set_hl (không dùng colorscheme / plugin màu nào);
-- scripts/themes.lua sinh file màu cho rice (sway, waybar, tmux, ghostty, alacritty, yazi…) từ cùng scheme.
--
--   theme/init.lua      API dùng chung (nvim + scripts/themes.lua) + apply()
--   theme/scheme.lua    scheme đang dùng (file state, DEFAULT), đọc yaml => palette, màu ANSI
--   theme/color.lua     pha màu, tương phản WCAG, độ sáng comment
--   theme/groups/       highlight theo chức năng: editor · syntax · lsp · plugins
--
-- Đổi scheme: scripts/theme.sh [<tên>] (ghi file state, sinh lại rice, nạp lại nvim / tmux / sway… đang chạy).
-- Scheme đang dùng ("<base16|base24>/<tên file yaml>") lưu ở ${XDG_STATE_HOME:-~/.local/state}/dotfiles/scheme,
-- NGOÀI repo => đổi theme không tạo git diff. Chưa có file đó thì dùng DEFAULT (theme/scheme.lua).
--
-- Vai trò của từng ô trong nvim (theo tinted-nvim, xem theme/groups/):
--   base00 nền, nền thanh · base01 Visual · base02 số dòng, LspReference · base03 viền float
--   base03 ↔ base04/05 comment (pha cho tương phản 4–5.5:1 trên nền, scheme nào cũng đọc được mà không chói)
--   base04 chữ thanh, dấu câu . , ; và ngoặc · base05 chữ, biến, tham số, field, toán tử
--   base08 CHỈ lỗi / xoá · base09 hằng / số, cảnh báo · base0A kiểu, attribute, info · base0B chuỗi, ký tự, thêm
--   base0C module, macro, escape · base0D hàm, import, Directory · base0E keyword
-- Lệch tinted-nvim có chủ đích (dịu mắt, tập trung code): đỏ không dùng cho module/macro/Identifier/Statement,
-- dấu câu lùi về base04 thay vì base0F, docstring tô như comment, comment chỉnh độ sáng theo nền.
-- Rice (scripts/themes.lua) vẫn dùng base0E cho cảnh báo, base0C cho info.
-- base24 thêm base10/11 (nền tối hơn) và base12–17 (đỏ vàng xanh lá cyan xanh dương tím sáng) => màu ANSI sáng
-- (M.ansi); trong nvim chỉ Title (base16) và DiagnosticOk (base14) dùng, như tinted-nvim.
local scheme = require("theme.scheme")

local M = {}

M.state = scheme.state
M.scheme = scheme.name
M.dir = scheme.dir
-- { system, name, author, variant, slug, palette = { base00 = "#rrggbb", … } }
M.load = scheme.load

function M.colors() return M.load().palette end

-- 16 màu ANSI (terminal_color_*, ghostty / alacritty…)
function M.ansi() return scheme.ansi(M.colors()) end

function M.apply()
	local ok, s = pcall(M.load)
	if not ok then
		vim.notify("theme: " .. s, vim.log.levels.ERROR)
		vim.cmd.colorscheme("habamax")
		return
	end
	if vim.g.colors_name then
		vim.cmd("highlight clear")
	end
	vim.o.background = s.variant
	for i, c in ipairs(M.ansi()) do
		vim.g["terminal_color_" .. (i - 1)] = c
	end
	for name, spec in pairs(require("theme.groups")(s.palette)) do
		vim.api.nvim_set_hl(0, name, spec)
	end
	vim.g.colors_name = s.slug
	-- "highlight clear" xoá cả nhóm do plugin tự tạo (GitSignsStaged*, MiniPickCursor…) => báo ColorScheme để plugin
	-- tạo lại (chúng dùng default = true nên không đè màu ở trên) và tô lại (mini.hipatterns)
	vim.api.nvim_exec_autocmds("ColorScheme", { pattern = s.slug, modeline = false })
end

-- Đọc lại file state + mọi module theme.* (scheme mới, sửa highlight) rồi tô lại; scripts/theme.sh gọi qua socket
function M.reload()
	for name in pairs(package.loaded) do
		if name == "theme" or name:find("^theme%.") then
			package.loaded[name] = nil
		end
	end
	require("theme").apply()
end

return M
