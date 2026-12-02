-- snacks.nvim: gom các plugin lẻ / code tự viết trước đây vào một plugin, mỗi module chỉ nạp khi cần (snacks tự lazy
-- theo event):
--   notifier   thay mini.notify       vim.notify ở góc phải trên (dưới winbar), kiểu toast tự vẽ, <leader>n lịch sử,
--              <leader>un xoá
--   indent     thay indent-blankline  vạch indent "│" + scope "╎" của khối đang đứng (nạp ở file đầu tiên)
--   picker     thay mini.pick/extra   layout + vim.ui.select ở config/pick.lua, phím ở plugins/snacks-picker.lua
--   bufdelete  thay mini.bufremove    xoá buffer giữ layout (<leader>bd / <leader>bo ở config/keymaps.lua)
--   bigfile    thay autocmd tự viết   file > 1.5MB hoặc dòng trung bình > 1000 ký tự => filetype "bigfile"
--   words      thay autocmd tự viết   tô các chỗ dùng symbol dưới con trỏ (LSP documentHighlight, LspReference*)
--   zen        thay zen tự viết       <leader>uz: buffer hiện tại căn giữa, rộng textwidth + 4 (không có: 90 cột)
--   input      thay vim.ui.input      prompt float cạnh con trỏ (LSP rename, dap, code action...), tự gán ở UIEnter
--   rename     thay lsp_file_methods  đổi tên file báo LSP sửa import: <leader>cR (config/lsp.lua), nvim-tree
--   keymap     thay LspAttach map tay keymap theo LSP method / tên client / filetype (config/lsp.lua, jdtls.lua)
--   statuscolumn  thay gutter tự viết  [mark/sign] số dòng [fold đóng/git] (giống LazyVim, snacks tự gán 'statuscolumn')
--   toggle     thay map bật/tắt tay   <leader>u*: thông báo Enabled/Disabled (cuối file; plugin khác map ở file riêng)
--   scope      text object ii/ai (khối indent / treesitter đang đứng), [i ]i nhảy tới mép trên / dưới của khối
--   image      mở ảnh / pdf (:e x.png) thành ảnh qua kitty graphics (Ghostty, tmux allow-passthrough);
--              picker preview ảnh sẵn. Không render ảnh trong markdown/html/css (doc): khỏi parse thêm buffer code
--   scratch    <leader>. buffer nháp theo filetype + cwd + branch (lưu tự động), <leader>S chọn; nháp lua: <CR> chạy
--   gitbrowse  <leader>go mở file/dòng trên GitHub/GitLab..., <leader>gY copy link (plugins/snacks-picker.lua)
--   debug      dd(...) in giá trị ra notifier kèm vị trí gọi, bt() in backtrace (debug config Lua)
-- Màu: Snacks* của base46 (lua/chadrc.lua): picker theo ui.telescope.style (integration "snacks"), indent theo
-- hl_add (màu blankline của NvChad); thiếu thì link mặc định của snacks. Nạp sau NvChad (init.lua) => base46 đã đặt màu.
-- Màn hình khởi động = nvdash (NvChad/ui, lua/chadrc.lua). Icon: mini.icons (nạp trước, plugins/mini-icons.lua).
vim.pack.add({ "https://github.com/folke/snacks.nvim" })

local util = require("config.util")

-- Big file: option cục bộ của cửa sổ (buffer mở tiếp theo trong cửa sổ đó vẫn giữ cấu hình bình thường).
-- Treesitter (plugins/treesitter.lua), LSP / conform (util.is_file_buffer), blink, indent (filter bên dưới), màu hex
-- tự bỏ qua filetype "bigfile"; syntax regex của filetype thật vẫn bật để còn màu.
local function bigfile_window(win)
	local wo = vim.wo[win][0]
	wo.foldmethod = "manual"
	wo.foldcolumn = "0"
	wo.signcolumn = "no"
	wo.list = false
	wo.statuscolumn = ""
	wo.conceallevel = 0
end
vim.api.nvim_create_autocmd("BufWinEnter", {
	group = vim.api.nvim_create_augroup("user_bigfile", { clear = true }),
	-- Buffer có thể đã được nạp ở nền hoặc hiện trong cửa sổ khác.
	callback = function(ev)
		if vim.bo[ev.buf].filetype == "bigfile" then
			bigfile_window(0)
		end
	end,
})

-- Thông báo kiểu "toast" (thay style "compact" của snacks): khối nền float như mọi float (NormalFloat), vạch "▎" màu
-- mức chạy dọc cạnh trái, tiêu đề = chip màu mức (icon + title) bên trái. Chữ thông báo giữ màu chữ thường (style
-- gốc tô cả nội dung theo màu mức). Group Notify* ở lua/theme/highlights.lua.
local BAR = "▎"
local function toast(buf, notif, ctx)
	local lvl = notif.level:sub(1, 1):upper() .. notif.level:sub(2)
	local label = vim.trim(notif.icon .. " " .. (notif.title or ""))
	ctx.opts.title = util.title({ { label, "NotifyChip" .. lvl } }, "NotifyChip" .. lvl .. "Cap")
	ctx.opts.title_pos = "left"
	-- topleft, top, topright, right, botright, bottom, botleft, left
	ctx.opts.border = { BAR, " ", " ", " ", " ", " ", BAR, BAR }
	ctx.opts.wo.winhighlight = table.concat({
		"Normal:NormalFloat",
		"NormalNC:NormalFloat",
		"FloatBorder:NotifyBorder" .. lvl,
		"FloatFooter:NotifyBorder" .. lvl,
	}, ",")
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(notif.msg, "\n"))
end

require("snacks").setup({
	-- LSP progress không qua notify (basedpyright/jdtls/lua_ls gửi sau mỗi lần sửa => spam): ⟳ cạnh tên server ở
	-- statusline (lsp_msg của NvChad). Tiêu đề = icon mức trên viền "solid" như mọi float.
	notifier = {
		style = toast,
		width = { min = 40, max = 0.45 },
		margin = { top = 1, right = 1, bottom = 0 }, -- dưới winbar: không che tên file của split phải
		gap = 1, -- các khối cùng nền float: không cách thì dính thành một
		icons = { error = util.SEV_ICON[1], warn = util.SEV_ICON[2], info = util.SEV_ICON[3] }, -- như diagnostic
		more_format = " ↓ %d dòng ",
	},
	indent = {
		indent = { char = "│" },
		scope = { char = "╎" },
		animate = { enabled = false }, -- scope hiện ngay, không chạy hiệu ứng
		-- Mặc định của snacks: chỉ buffer file thường (help, qf, picker, dashboard... có buftype riêng); thêm bigfile
		filter = function(buf)
			return vim.g.snacks_indent ~= false
				and vim.b[buf].snacks_indent ~= false
				and vim.bo[buf].buftype == ""
				and vim.bo[buf].filetype ~= "bigfile"
		end,
	},
	bigfile = {
		notify = false, -- thông báo riêng (info, ngắn) trong setup
		-- Không :NoMatchParen như mặc định của snacks: lệnh đó tắt matchparen cho cả phiên, mọi buffer
		setup = function(ctx)
			local buf = ctx.buf
			vim.bo[buf].undofile = false
			vim.b[buf].completion = false
			for _, win in ipairs(vim.fn.win_findbuf(buf)) do
				bigfile_window(win)
			end
			Snacks.notify.info(("Tắt treesitter/LSP/fold (%s)"):format(ctx.ft ~= "" and ctx.ft or "?"), { title = "Big File" })
			vim.schedule(function()
				if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].filetype == "bigfile" then
					vim.bo[buf].syntax = ctx.ft
				end
			end)
		end,
	},
	-- Chỉ ở normal mode: trong insert đã có completion/signature gửi request liên tục
	words = { modes = { "n" } },
	zen = {
		toggles = { dim = false }, -- không làm mờ code ngoài scope
		show = { statusline = true }, -- giữ statusline global (mode, git, diagnostics...)
		win = {
			width = function(win)
				local tw = vim.bo[win.buf or 0].textwidth
				return tw > 0 and tw + 4 or 90
			end,
			-- Ẩn gutter: chỉ còn chữ
			wo = { number = false, relativenumber = false, signcolumn = "no", statuscolumn = "", foldcolumn = "0" },
		},
	},
	picker = require("config.pick").opts,
	input = { icon = "\u{f002} " }, -- icon prompt  như telescope của NvChad (màu ở hl_add của lua/chadrc.lua)
	-- Như LazyVim (mặc định snacks): trái mark (a-z) rồi sign (diagnostic/DAP/test), phải fold đóng rồi Git (icon
	-- foldclose ở options.lua). Setup gán thẳng 'statuscolumn' = snacks (không qua wrapper: hàm này chạy mỗi dòng mỗi
	-- lần vẽ); snacks không nạp được (nvim < 0.12, lỗi cài) => gutter native của options.lua
	statuscolumn = {},
	-- Chỉ thêm phím ii/ai/[i/]i (indent đã tự dò scope cho vạch "╎"); i/a của mini.ai không có id "i" nên không đụng
	scope = { enabled = true },
	image = { doc = { enabled = false } },
	toggle = { which_key = false }, -- dùng mini.clue, desc tĩnh "Toggle <tên>"
	styles = {
		-- Viền "solid" + tiêu đề trái như mọi float; ngay dưới con trỏ (như rename / select của config/pick.lua)
		input = {
			border = util.BORDER,
			title_pos = "left",
			relative = "cursor",
			row = 1,
			col = 0,
			width = 50,
		},
		-- Khối đặc như mọi float (mặc định winblend 5: chữ bên dưới lộ qua)
		notification = { wo = { winblend = 0 } },
		-- Tiêu đề viên thuốc bên trái như hover / diagnostic float (util.title)
		-- Nền float như mọi float (gốc: SnacksNotifierHistory, theme không đặt => nền editor)
		notification_history = {
			title = util.title("Notifications"),
			title_pos = "left",
			wo = { winhighlight = "Normal:NormalFloat,NormalNC:NormalFloat" },
		},
		scratch = { title_pos = "left" },
	},
	scroll = { enabled = true },
})

-- Gutter gọn hơn 1 ô: snacks luôn đệm mỗi bên thành 2 ô, nhưng sign bên phải (git "▎"/"", fold "") chỉ rộng 1
-- ô => cắt dấu cách đệm cuối. M.get gọi M._get qua bảng (kết quả vẫn được snacks cache theo dòng). Chỉ khớp khi có
-- cột phải: "<icon> %*%T" (sign có hl) hoặc "  %T" (dòng trống); "12 %T" (không cột phải) giữ nguyên.
do
	local sc = require("snacks.statuscolumn")
	local get = sc._get
	sc._get = function()
		local s, n = get():gsub(" (%%%*)%%T$", "%1%%T", 1)
		if n == 0 then
			s = s:gsub("  %%T$", " %%T", 1)
		end
		return s
	end
end

-- Debug Lua: :lua dd(vim.lsp.get_clients()) => notifier (giữ vim.print gốc cho :=)
_G.dd = function(...) Snacks.debug.inspect(...) end
_G.bt = function() Snacks.debug.backtrace() end

local map = vim.keymap.set
-- Lịch sử thông báo: <leader>n (picker, plugins/snacks-picker.lua)
map("n", "<leader>un", function() Snacks.notifier.hide() end, { desc = "Dismiss all notifications" })
-- Nháp: count chọn nháp khác cùng filetype (2<leader>. ...)
map("n", "<leader>.", function() Snacks.scratch() end, { desc = "Toggle scratch buffer" })
map("n", "<leader>S", function() Snacks.scratch.select() end, { desc = "Select scratch buffer" })

-- ─── Toggles (theo config/keymaps.lua của LazyVim) ──────────────────────────────
-- Toggle của plugin riêng nằm ở file plugin đó: <leader>uc codelens (lspconfig), <leader>ue Copilot (copilot),
-- <leader>um markdown render (render-markdown), <leader>uG git signs (gitsigns), <leader>up auto pairs (mini-pairs)
local toggle = Snacks.toggle
toggle({
	name = "Auto Format (Global)",
	get = function() return vim.g.autoformat ~= false end,
	set = function(state) vim.g.autoformat = state end,
}):map("<leader>uf")
toggle({
	name = "Auto Format (Buffer)",
	get = function() return vim.b.autoformat ~= false end,
	set = function(state) vim.b.autoformat = state end,
}):map("<leader>uF")
toggle.option("spell", { name = "Spelling" }):map("<leader>us")
toggle.option("wrap", { name = "Wrap" }):map("<leader>uw")
toggle.option("relativenumber", { name = "Relative Number" }):map("<leader>uL")
toggle.line_number():map("<leader>ul")
-- <leader>uC / <leader>th là theme picker NvChad (plugins/nvchad.lua), <leader>uc là codelens
toggle
	.option("conceallevel", { off = 0, on = vim.o.conceallevel > 0 and vim.o.conceallevel or 2, name = "Conceal Level" })
	:map("<leader>uK")
-- Nền trong suốt của base46 cho phiên này (không ghi chadrc: mặc định đọc từ ghostty/config, $mod+o đổi cả hai)
toggle({
	name = "Transparent Background",
	get = function() return require("nvconfig").base46.transparency == true end,
	set = function(state) require("plugins.nvchad").set_transparency(state) end,
}):map("<leader>ub")
-- Tabufline NvChad tự bật khi có từ 2 buffer; tắt tạm để thêm chỗ
toggle.option("showtabline", { off = 0, on = 2, name = "Tabline" }):map("<leader>uA")
toggle.diagnostics():map("<leader>ud")
-- Global (snacks mặc định chỉ buffer hiện tại): gopls/vtsls hiện rất nhiều nên tắt sẵn, bật một lần cho mọi buffer
toggle({
	name = "Inlay Hints",
	get = function() return vim.lsp.inlay_hint.is_enabled() end,
	set = function(state) vim.lsp.inlay_hint.enable(state) end,
}):map("<leader>uh")
toggle.treesitter():map("<leader>uT")
toggle.indent():map("<leader>ug")
toggle.dim():map("<leader>uD")
toggle.animate():map("<leader>ua")
toggle.scroll():map("<leader>uS")
toggle.profiler():map("<leader>dpp")
toggle.profiler_highlights():map("<leader>dph")
toggle.words():map("<leader>uW")
toggle.zen():map("<leader>uz")
toggle.zoom():map("<leader>wm"):map("<leader>uZ")
