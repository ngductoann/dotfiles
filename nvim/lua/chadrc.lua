-- Cấu hình NvChad/ui + base46 (plugins/nvchad.lua nạp). Mặc định đầy đủ: nvconfig.lua của NvChad/ui.
-- `theme = "…"` bên dưới do theme picker (<leader>th) và scripts/themes.lua ghi lại => giữ đúng một dòng dạng này
-- và đừng ghi tên theme trong ngoặc kép ở chỗ khác của file (picker thay mọi chuỗi "<theme cũ>").
---@type ChadrcConfig
local M = {}

-- Nền trong suốt theo Ghostty: background-opacity < 1 ở ghostty/config (scripts/opacity.sh bật/tắt cả hai)
local function ghostty_transparent()
	local f = io.open(vim.fn.expand("~/.config/ghostty/config"))
	if not f then
		return false
	end
	local opacity = f:read("a"):match("\nbackground%-opacity%s*=%s*([%d.]+)")
	f:close()
	return (tonumber(opacity) or 1) < 1
end

M.base46 = {
	theme = "gruvbox",
	transparency = ghostty_transparent(),
	-- Integration ngoài danh sách mặc định của base46 (blink, defaults, devicons, git, lsp, mason, nvimtree,
	-- statusline, syntax, treesitter, tbline…): plugin đang dùng
	integrations = { "dap", "navic", "neotest", "render-markdown", "semantic_tokens", "snacks", "todo" },
	-- Không dùng: telescope, nvim-cmp, indent-blankline, which-key
	excluded = { "telescope", "cmp", "blankline", "whichkey" },
	-- Ghi đè / thêm group: tên màu base_30 ("blue"), { "blue", 10 } = sáng hơn 10, { "red", "black", 30 } = pha
	hl_override = {},
	-- Group plugin base46 không có integration (đi cùng "defaults", nạp lại theo theme / transparency):
	--   indent của snacks = màu IblChar / IblScopeChar của integration blankline (đã excluded ở trên)
	hl_add = {
		SnacksIndent = { fg = "line" },
		SnacksIndentScope = { fg = "grey" },
		SnacksIndentChunk = { fg = "grey" },
		-- snacks.input (rename, vim.ui.input…) = ô prompt telescope borderless (TelescopePrompt* của base46): khối
		-- black2, tiêu đề chip đỏ, icon prompt đỏ
		SnacksInputNormal = { fg = "white", bg = "black2" },
		SnacksInputBorder = { fg = "black2", bg = "black2" },
		SnacksInputTitle = { fg = "black", bg = "red", bold = true },
		SnacksInputIcon = { fg = "red", bg = "black2" },
		-- Lịch sử thông báo / nháp (snacks) = float NvChad: nền darker_black, tiêu đề chip như picker
		SnacksScratchTitle = { fg = "black", bg = "green", bold = true },
		SnacksScratchFooter = { fg = "light_grey", bg = "darker_black" },
		-- overseer (plugins/overseer.lua): trạng thái task như dấu neotest (integration "neotest" của base46)
		OverseerPENDING = { fg = "grey_fg" },
		OverseerRUNNING = { fg = "yellow" },
		OverseerSUCCESS = { fg = "green" },
		OverseerCANCELED = { fg = "light_grey" },
		OverseerFAILURE = { fg = "red" },
		OverseerTask = { fg = "blue", bold = true },
		OverseerTaskBorder = { fg = "line" },
		OverseerOutput = { fg = "light_grey" },
		OverseerComponent = { fg = "purple" },
		OverseerField = { fg = "cyan" },
	},
	-- theme_toggle (nút toggle trên tabufline, đổi bản tối/sáng): plugins/nvchad.lua tự đặt theo theme đang dùng
}

-- ─── Statusline / tabufline ────────────────────────────────────────────────────
-- Module thêm vào statusline "default": REC khi đang ghi macro, [x/y] kết quả tìm (cmdheight = 0 => không thấy ở
-- dòng lệnh, 'shortmess' có S)
local modules = {
	rec = function()
		local reg = vim.fn.reg_recording()
		return reg ~= "" and "%#St_ReplaceMode# REC @" .. reg .. " %#StatusLine# " or ""
	end,
	search = function()
		if vim.v.hlsearch == 0 then
			return ""
		end
		local ok, s = pcall(vim.fn.searchcount, { maxcount = 999, timeout = 50 })
		if not ok or not s.total or s.total == 0 then
			return ""
		end
		local total = s.incomplete == 2 and ">" .. s.maxcount or s.total
		return ("%%#St_Lsp# %d/%s "):format(s.current, total)
	end,
}

M.ui = {
	-- Menu blink theo NvChad (plugins/blink.lua dùng nvchad.blink + màu BlinkCmp* của integration "blink"):
	--   style default / flat_light / flat_dark / atom / atom_colored (atom*: không viền, icon kind thành chip màu)
	--   match: tô ký tự khớp (BlinkCmpLabelMatch; nvconfig mặc định ghi nhầm khoá "matchl" nên phải bật ở đây)
	cmp = { style = "atom_colored", icons_left = true, match = true },
	-- Kiểu picker: base46 tô Snacks* (integration "snacks") theo khoá này, như telescope của NvChad
	--   borderless: khối đặc darker_black, ô nhập black2, tiêu đề chip đỏ / preview xanh · bordered: viền one_bg3
	telescope = { style = "borderless" },
	statusline = {
		separator_style = "block",
		order = { "mode", "file", "git", "rec", "%=", "lsp_msg", "%=", "search", "diagnostics", "lsp", "cwd", "cursor" },
		modules = modules,
	},
	tabufline = {
		lazyload = true, -- chỉ hiện khi có từ 2 buffer
		order = { "treeOffset", "buffers", "tabs", "btns" },
	},
}

-- ─── nvdash (màn hình khởi động) ───────────────────────────────────────────────
local function pick(source, opts) return ("lua Snacks.picker.pick(%q, %s)"):format(source, vim.inspect(opts or {})) end

M.nvdash = {
	load_on_startup = true,
	header = {
		"                                  ",
		"███╗   ██╗██╗   ██╗██╗███╗   ███╗",
		"████╗  ██║██║   ██║██║████╗ ████║",
		"██╔██╗ ██║██║   ██║██║██╔████╔██║",
		"██║╚██╗██║╚██╗ ██╔╝██║██║╚██╔╝██║",
		"██║ ╚████║ ╚████╔╝ ██║██║ ╚═╝ ██║",
		"╚═╝  ╚═══╝  ╚═══╝  ╚═╝╚═╝     ╚═╝",
		"                                  ",
	},
	buttons = {
		{ txt = "  Find file", keys = "f", cmd = pick("files") },
		{ txt = "  Recent files", keys = "r", cmd = pick("recent") },
		{ txt = "  Grep text", keys = "/", cmd = pick("grep") },
		{ txt = "  Session restore", keys = "s", cmd = "lua require('config.session').load()" },
		{ txt = "󱥚  Themes", keys = "t", cmd = "lua require('nvchad.themes').open()" },
		{ txt = "  Config", keys = "c", cmd = pick("files", { cwd = vim.fn.stdpath("config") }) },
		{ txt = "  New file", keys = "n", cmd = "ene | startinsert" },
		{ txt = "  Quit", keys = "q", cmd = "qa" },

		{ txt = "─", hl = "NvDashFooter", no_gap = true, rep = true },
		{
			-- vim.g.user_start_ns: đặt đầu init.lua
			txt = function()
				local ms = (vim.uv.hrtime() - (vim.g.user_start_ns or vim.uv.hrtime())) / 1e6
				local n = #vim.tbl_filter(function(p) return p.active end, vim.pack.get(nil, { info = false }))
				return ("  %d plugins · %.1f ms"):format(n, ms)
			end,
			hl = "NvDashFooter",
			no_gap = true,
			content = "fit",
		},
		{ txt = "─", hl = "NvDashFooter", no_gap = true, rep = true },
	},
}

-- ─── Khác ─────────────────────────────────────────────────────────────────────
-- Signature help: blink.cmp tự vẽ (plugins/blink.lua)
M.lsp = { signature = false }

-- Màu hex + màu từ LSP (documentColor: cssls, tailwindcss…): ô màu ảo trước mã màu (thay vim.lsp.document_color)
M.colorify = {
	enabled = true,
	mode = "virtual",
	virt_text = require("config.util").COLOR_SWATCH,
	highlight = { hex = true, lspvars = true },
}

-- Theme picker (<leader>th): chọn xong => đổi luôn cả rice (plugins/nvchad.lua)
M.themepicker = {
	style = "bordered",
	mappings = function(buf) require("plugins.nvchad").picker_mappings(buf) end,
}

M.cheatsheet = { theme = "grid" }

return M
