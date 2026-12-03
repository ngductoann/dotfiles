-- vim.o: có kiểu cho từng option (vim.opt chỉ dùng cho :append)
local o = vim.o

-- Giao diện
o.number = true
o.relativenumber = true
o.cursorline = true
o.signcolumn = "yes"
o.numberwidth = 3 -- cột số tối thiểu 2 chữ số (statuscolumn gọn)
o.laststatus = 3
o.showmode = false
-- Dòng cmd ẩn, chỉ hiện khi gõ : / ? hoặc có message. ui2 (nvim 0.12+, experimental): message hiện ở cửa sổ nổi,
-- không còn "Press ENTER" khi cmdheight=0 (g< xem lại message)
o.cmdheight = 0
pcall(function() require("vim._core.ui2").enable({}) end)
o.wrap = false
o.linebreak = true
o.breakindent = true
o.scrolloff = 4
o.sidescrolloff = 8
o.list = true
o.listchars = "tab:│ ,trail:·,nbsp:␣"
o.fillchars = "eob: ,diff:╱"
o.winborder = "single"
o.pumheight = 10
vim.opt.shortmess:append("IcC")

-- Soạn thảo
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.shiftround = true
o.virtualedit = "block"
o.inccommand = "split"
o.smoothscroll = true
o.confirm = true
o.undofile = true
o.undolevels = 10000
o.completeopt = "menu,menuone,noselect,fuzzy"
o.wildmode = "longest:full,full"
o.sessionoptions = "buffers,curdir,folds,tabpages,winsize"
o.exrc = true -- .nvim.lua theo project (nvim hỏi trust lần đầu)
-- Diff: mặc định 0.12+ (internal,filler,closeoff,indent-heuristic,inline:char) +
-- histogram (dễ đọc hơn myers) · linematch:60 (ghép dòng sửa trong hunk, mặc định 40 hụt với hunk dài)
-- · vertical (:diffsplit chia dọc) · hiddenoff (buffer bị ẩn thì tắt diff, không kẹt diff khi :b sang file khác)
-- gitsigns đọc diffopt => dấu ở statuscolumn cũng dùng histogram + linematch
o.diffopt = "internal,filler,closeoff,indent-heuristic,inline:char,linematch:60,algorithm:histogram,vertical,hiddenoff"

-- Tìm kiếm
o.ignorecase = true
o.smartcase = true
o.grepprg = "rg --vimgrep"
o.grepformat = "%f:%l:%c:%m"

-- Cửa sổ
o.splitbelow = true
o.splitright = true
o.splitkeep = "screen"

-- Fold: treesitter đặt foldexpr (plugins/treesitter.lua), mở hết khi vào file
o.foldlevel = 99
o.foldlevelstart = 99
o.foldtext = ""

o.updatetime = 200
o.timeoutlen = 400
o.ttimeoutlen = 10

-- Clipboard: local => provider mặc định (wl-copy / xclip). Qua SSH => OSC52 (copy) + giữ nội dung trong nvim (paste)
if vim.env.SSH_CONNECTION then
	local osc = require("vim.ui.clipboard.osc52")
	local cache = { ["+"] = { {}, "v" }, ["*"] = { {}, "v" } }
	local function copy(reg)
		local send = osc.copy(reg)
		return function(lines, regtype)
			cache[reg] = { lines, regtype }
			send(lines)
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
vim.schedule(function() vim.o.clipboard = "unnamedplus" end)
