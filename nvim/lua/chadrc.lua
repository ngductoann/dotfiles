-- Cấu hình NvChad/ui + base46 (plugins/nvchad.lua nạp). Mặc định đầy đủ: nvconfig.lua của NvChad/ui.
-- Theme và nền trong suốt đang dùng KHÔNG nằm ở đây mà ở file state ngoài repo (lua/theme/state.lua): theme picker
-- (<leader>th), nút toggle, scripts/theme.sh, scripts/opacity.sh đổi state => repo không có git diff khi đổi theme.
---@type ChadrcConfig
local M = {}

local state = require("theme.state")

M.base46 = {
	theme = state.theme(),
	transparency = state.transparent(),
	-- Integration ngoài danh sách mặc định của base46 (blink, defaults, devicons, git, lsp, mason,
	-- statusline, syntax, treesitter, tbline…): plugin đang dùng
	integrations = { "dap", "navic", "neotest", "render-markdown", "semantic_tokens", "snacks", "todo", "trouble" },
	-- Không dùng: telescope, nvim-cmp, indent-blankline, which-key, nvim-tree (thay bằng oil)
	excluded = { "telescope", "cmp", "blankline", "whichkey", "nvimtree" },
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
		-- oil (plugins/oil.lua): float = telescope borderless (khối darker_black, tiêu đề chip đỏ, preview chip xanh,
		-- dòng chọn black2); thư mục folder_bg (như nvim-tree của NvChad), thao tác chờ :w theo màu diff
		OilNormal = { fg = "white", bg = "darker_black" },
		OilBorder = { fg = "darker_black", bg = "darker_black" },
		OilTitle = { fg = "black", bg = "red", bold = true },
		OilPreviewTitle = { fg = "black", bg = "green", bold = true },
		OilCursorLine = { bg = "black2" },
		OilDir = { fg = "folder_bg", bold = true },
		OilDirIcon = { fg = "folder_bg" },
		OilLink = { fg = "cyan" },
		OilLinkTarget = { fg = "light_grey", italic = true },
		OilOrphanLink = { fg = "red" },
		OilSocket = { fg = "purple" },
		OilHidden = { fg = "light_grey" },
		OilEmpty = { fg = "light_grey", italic = true },
		OilCreate = { fg = "green", bold = true },
		OilDelete = { fg = "red", bold = true },
		OilMove = { fg = "yellow", bold = true },
		OilCopy = { fg = "blue", bold = true },
		OilChange = { fg = "orange", bold = true },
		OilRestore = { fg = "teal", bold = true },
		OilPurge = { fg = "red", bold = true },
		OilTrash = { fg = "red", bold = true },
		OilTrashSourcePath = { fg = "light_grey" },
		-- oil-git-status: màu như `git status -s`, đã stage (cột trái) xanh lá, chưa stage / chưa track đỏ, bị ignore
		-- xám. Các nhóm OilGitStatus{Index,WorkingTree}<Trạng thái> khác plugin tự link về 2 nhóm gốc
		OilGitStatusIndex = { fg = "green" },
		OilGitStatusWorkingTree = { fg = "red" },
		OilGitStatusIndexUntracked = { fg = "red" },
		OilGitStatusIndexIgnored = { fg = "light_grey" },
		OilGitStatusWorkingTreeIgnored = { fg = "light_grey" },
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
	-- Như module cwd gốc (separator "block") nhưng tên thư mục dài quá 20 ký tự thì cắt, thêm "…"
	cwd = function()
		if vim.o.columns <= 85 then
			return ""
		end
		local path = vim.uv.cwd() or ""
		local name = path:match("([^/\\]+)[/\\]*$") or path
		local max = 20
		if vim.fn.strchars(name) > max then
			name = vim.fn.strcharpart(name, 0, max - 1) .. "…"
		end
		return "%#St_cwd_sep#█%#St_cwd_icon#󰉋 %#St_cwd_text# " .. name .. " "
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
		order = { "buffers", "tabs", "btns" },
	},
}

-- ─── nvdash (màn hình khởi động) ───────────────────────────────────────────────
-- Bố cục (logo, Shortcuts │ Recent files, Projects, footer): lua/config/nvdash.lua
M.nvdash = {
	-- Chỉ khi mở nvim không tham số: NvChad cũng mở nvdash cho `nvim <thư mục>`, trùng với oil (hijack thư mục)
	load_on_startup = vim.fn.argc() == 0,
	header = {},
	buttons = function() return require("config.nvdash").buttons() end,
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
