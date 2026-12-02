vim.g.autoformat = true

local o = vim.opt

o.autoread = true
-- Giao diện
o.number = true
o.relativenumber = true
o.cursorline = true
-- Như LazyVim: thanh nền ngang (CursorLine) + số dòng hiện tại cùng màu khối mode (config/autocmds.lua)
o.cursorlineopt = "both"
o.signcolumn = "yes" -- luôn hiện (không xô chữ); diagnostic/DAP/test dùng chung một cột theo priority
o.laststatus = 3
o.cmdheight = 0 -- statusline nằm ở dòng cuối cùng
o.showmode = false
o.ruler = false
o.wrap = false
o.linebreak = true
o.scrolloff = 4
o.sidescrolloff = 8
o.list = true
o.listchars = { tab = "│ ", nbsp = "␣" }
o.fillchars = { eob = " ", diff = "╱" }
if vim.fn.exists("+winborder") == 1 then
	-- Float không viền nét (dải đệm cùng nền NormalFloat của theme); tiêu đề trên viền (util.title).
	o.winborder = require("config.util").BORDER -- nvim 0.11+
end
-- Con trỏ cùng màu khối mode của statusline (group Cursor<Mode> ở lua/theme/highlights.lua; qua tmux cần ccolour)
o.guicursor = table.concat({
	"n-o-sm:block-CursorNormal",
	"v-ve:block-CursorVisual",
	"c:block-CursorCommand",
	"ci:ver25-CursorCommand",
	"i:ver25-CursorInsert",
	"r-cr:hor20-CursorReplace",
	"t:block-blinkon500-blinkoff500-TermCursor",
}, ",")
-- Dòng wrap (markdown/text, hoặc :set wrap): thụt theo indent, có dấu ↪
o.breakindent = true
o.showbreak = "↪ "
o.pumheight = 10
-- S: số kết quả tìm hiện ở statusline (module "search" ở lua/chadrc.lua), không qua message
o.shortmess:append({ I = true, c = true, C = true, W = true, S = true })

-- Soạn thảo
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.shiftround = true
-- smartindent: không dùng (treesitter indentexpr lo; smartindent đẩy dòng "#" về cột 0)
o.virtualedit = "block"
o.inccommand = "split" -- xem trước :s/// ở cửa sổ riêng
o.smoothscroll = true -- cuộn mượt theo dòng hiển thị khi wrap
o.spelloptions = "camel" -- spell không báo lỗi camelCase
o.wildmode = "longest:full,full"
o.completeopt = "menu,menuone,noselect"
o.formatoptions = "jcrqln" -- ftplugin ghi đè => bỏ "t"/"o" lại ở config/autocmds.lua
o.confirm = true
o.undofile = true
o.undolevels = 10000
o.sessionoptions = { "buffers", "curdir", "folds", "tabpages", "winsize", "globals" }
-- .nvim.lua / .nvimrc theo project (chỉnh LSP/formatter riêng repo). nvim hỏi trust
-- lần đầu (:trust để quản lý) => file lạ không tự chạy
o.exrc = true
-- histogram: diff code dễ đọc hơn myers (indent-heuristic, inline:char đã là mặc định 0.12+)
o.diffopt:append("algorithm:histogram")

-- Tìm kiếm
o.ignorecase = true
o.smartcase = true
o.grepprg = "rg --vimgrep"
o.grepformat = "%f:%l:%c:%m"

-- Cửa sổ
o.splitbelow = true
o.splitright = true
o.splitkeep = "screen"
o.jumpoptions = "view"

-- Gutter: sign | số dòng | fold đóng / Git (như LazyVim): snacks.statuscolumn tự gán 'statuscolumn' lúc setup
-- (plugins/snacks.lua); snacks chưa nạp (nvim < 0.12...) => gutter native (signcolumn + number). Fold đóng dùng
-- foldtext + icon foldclose bên phải số dòng.
o.foldcolumn = "0"
o.foldlevel = 99
o.foldlevelstart = 99
o.foldenable = true
-- Dòng đầu giữ màu Tree-sitter + chip số dòng (config/ui.lua)
o.foldtext = "v:lua.require'config.ui'.foldtext()"
o.fillchars:append({ fold = " ", foldopen = "", foldclose = "", foldsep = " " })

-- showtabline: tabufline NvChad tự bật khi có từ 2 buffer (plugins/nvchad.lua)

-- Hiệu năng / tmux
o.updatetime = 200
o.timeoutlen = 300
o.ttimeoutlen = 10 -- khớp escape-time của tmux

-- ui2 (experimental, nvim 0.12+): message/cmdline mới, hợp với cmdheight=0
-- (không còn "Press ENTER", message hiện ở cửa sổ nổi). g< xem lại message.
-- Lần đầu ui2 tạo 4 buffer cmd/dialog/msg/pager (ngay sau startup, trước nvdash), mỗi buffer bắn FileType =>
-- quét ftplugin/ syntax/ indent/ trên cả runtimepath (~1.8ms/lần, ~7ms tổng) dù không có file nào cho 4 filetype
-- này, config cũng không dùng => lần đầu chạy noautocmd. Các lần dựng lại sau (hiếm) vẫn bắn FileType như thường.
pcall(function()
	local ui2 = require("vim._core.ui2")
	ui2.enable({})
	local check = ui2.check_targets
	if type(check) == "function" then
		ui2.check_targets = function(...)
			ui2.check_targets = check
			local args = { ... }
			return vim._with({ noautocmd = true }, function() return check(unpack(args)) end)
		end
	end
end)

-- Clipboard: local => provider mặc định (wl-copy / xclip, kể cả trong tmux)
-- Qua SSH: trong tmux dùng chung buffer tmux, ngoài tmux dùng OSC52
-- Đặt sau startup: dò provider (xclip/wl-copy) không chặn lúc mở nvim
-- Paste qua OSC52 thường bị terminal/tmux chặn => mỗi lần "p" treo 1-10s.
-- Nên: copy gửi OSC52 ra terminal, paste lấy lại nội dung đã copy trong nvim.
if vim.env.SSH_CONNECTION and vim.env.TMUX then
	-- SSH + tmux: dùng chung buffer với tmux. "load-buffer -w" còn đẩy sang
	-- clipboard máy client qua OSC52 (như copy-mode của tmux), nên copy/paste
	-- giữa nvim <-> tmux <-> máy ssh đều thông, kể cả trên server.
	vim.g.clipboard = {
		name = "tmux",
		copy = {
			["+"] = { "tmux", "load-buffer", "-w", "-" },
			["*"] = { "tmux", "load-buffer", "-w", "-" },
		},
		paste = {
			["+"] = { "tmux", "save-buffer", "-" },
			["*"] = { "tmux", "save-buffer", "-" },
		},
		cache_enabled = false,
	}
elseif vim.env.SSH_CONNECTION then
	local osc = require("vim.ui.clipboard.osc52")
	local cache = { ["+"] = { {}, "v" }, ["*"] = { {}, "v" } }
	local function copy(reg)
		local send = osc.copy(reg)
		return function(lines, regtype)
			cache[reg] = { lines, regtype }
			send(lines, regtype)
		end
	end
	local function paste(reg)
		return function() return cache[reg] end
	end
	vim.g.clipboard = {
		name = "osc52-copy",
		copy = { ["+"] = copy("+"), ["*"] = copy("*") },
		paste = { ["+"] = paste("+"), ["*"] = paste("*") },
	}
end
if vim.env.SSH_CONNECTION then
	-- Qua SSH không dùng unnamedplus: mỗi x/dd/ciw sẽ đè clipboard máy client.
	-- Chỉ yank (y, register mặc định) mới gửi lên "+"; d/c/x giữ trong nvim (ddp, xp vẫn đúng).
	-- Dán từ ngoài vào: Ctrl+Shift+V (terminal) hoặc "+p (tmux buffer).
	vim.api.nvim_create_autocmd("TextYankPost", {
		group = vim.api.nvim_create_augroup("user_clipboard", { clear = true }),
		callback = function()
			local e = vim.v.event
			if e.operator == "y" and e.regname == "" then
				vim.fn.setreg("+", e.regcontents, e.regtype)
			end
		end,
	})
else
	vim.schedule(function() vim.o.clipboard = "unnamedplus" end)
end
