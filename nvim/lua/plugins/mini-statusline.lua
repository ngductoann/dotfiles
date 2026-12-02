-- Kiểu "khối nổi" bo tròn: mỗi phần là một viên nền bg_raised (StlBlock) nằm trên nền editor, cách nhau 1 ô;
-- mode (đầu) và vị trí (cuối) là viên đặc màu mode, dính liền viên git / phần trăm qua chỗ nối tròn:
--   ( NORMAL main  3  1) ( lua/config/ui.lua ●)      (󰑊 @q) ( 3/12) ( 2  1) ( lua_ls) (42%  12:4)
--   REC = viên đỏ · đường dẫn: icon filetype + thư mục mờ + tên sáng, ● đã sửa,  = chỉ đọc
--   buffer đặc biệt (picker, help, quickfix, terminal...): ICON + tên
-- Glyph: config/util.lua (ICONS, SEV_ICON, ROUND) — font Nerd Font không Mono nên sau icon luôn có 1 khoảng trắng.
local MS = require("mini.statusline")
local util = require("config.util")
local I, R, sep, escape = util.ICONS, util.ROUND, util.sep_hl, util.stl_escape

local diff_parts = { { "added", I.added, "StlAdd" }, { "changed", I.changed, "StlChange" }, { "removed", I.removed, "StlDelete" } }
local function diff()
	local d = vim.b.gitsigns_status_dict
	if not d then
		return ""
	end
	local out = {}
	for _, p in ipairs(diff_parts) do
		local n = d[p[1]] or 0
		if n > 0 then
			out[#out + 1] = "%#" .. p[3] .. "#" .. p[2] .. " " .. n
		end
	end
	return table.concat(out, " ")
end

-- Đếm lại khi DiagnosticChanged (autocmd cuối file), thay vì duyệt diagnostics mỗi lần vẽ statusline.
local diagnostic_text = {}
local function diagnostics()
	local buf = vim.api.nvim_get_current_buf()
	if diagnostic_text[buf] == nil then
		diagnostic_text[buf] = util.diag_counts(buf, "StlDiag")
	end
	return diagnostic_text[buf]
end

-- Tối đa LSP_MAX ô: lấy lần lượt các tên còn vừa, phần dư gom thành "+N".
local LSP_MAX = 20
local width = vim.fn.strdisplaywidth
local function lsp()
	-- Chưa nạp vim.lsp => chắc chắn chưa có client (tránh kéo cả vim.lsp vào lượt vẽ đầu, vd. dashboard)
	if not package.loaded["vim.lsp"] then
		return ""
	end
	local names = {}
	for _, c in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
		if c.name ~= "copilot" then
			names[#names + 1] = c.name .. (next(c.progress.pending) and " " .. I.loading or "")
		end
	end
	table.sort(names)
	local text = table.concat(names, ", ")
	if width(text) > LSP_MAX then
		local shown, used = {}, 0
		for i, name in ipairs(names) do
			local rest = i < #names and width(" +" .. (#names - i)) or 0
			local add = width(name) + (i > 1 and 2 or 0)
			if used + add + rest > LSP_MAX then
				break
			end
			shown[i], used = name, used + add
		end
		if #shown == 0 then
			-- Tên đầu tiên một mình đã quá dài: cắt bớt.
			shown[1] = vim.fn.strcharpart(names[1], 0, LSP_MAX - 1 - (#names > 1 and width(" +" .. (#names - 1)) or 0)) .. "…"
		end
		text = table.concat(shown, ", ") .. (#shown < #names and " +" .. (#names - #shown) or "")
	end
	return escape(text)
end

local function flags()
	local out = vim.bo.modified and " %#StlModified#" .. I.modified or ""
	if vim.bo.readonly or not vim.bo.modifiable then
		out = out .. " %#StlNameLabel#" .. I.readonly
	end
	return out
end

-- "~/x/y/" mờ + "file.lua" sáng
local function path_parts(path)
	local dir = vim.fs.dirname(path)
	return vim.fs.basename(path), dir == "." and "" or dir .. "/"
end

-- Picker đang mở (snacks.picker): tên picker mới nhất của tab
local function picker_name()
	local pickers = Snacks.picker.get()
	return I.pick, pickers[#pickers] and pickers[#pickers].title or ""
end

-- Buffer không phải file: ICON + tên ngắn
local SPECIAL = {
	help = function() return I.help, vim.fn.expand("%:t:r") end,
	qf = function()
		local loc = vim.fn.win_gettype() == "loclist"
		local title = loc and vim.fn.getloclist(0, { title = 0 }).title or vim.fn.getqflist({ title = 0 }).title
		return loc and I.loclist or I.quickfix, title or ""
	end,
	snacks_picker_input = picker_name,
	snacks_picker_list = picker_name,
	terminal = function() return I.terminal, vim.b.term_title or "" end,
}

local function filename()
	local name = vim.api.nvim_buf_get_name(0)
	local special = SPECIAL[vim.bo.buftype] or SPECIAL[vim.bo.filetype]
	if special then
		local label, value = special()
		return "%#StlNameLabel#" .. label .. " %#StlNameValue#" .. escape(value)
	end
	if vim.bo.buftype ~= "" or name == "" then
		local ft = vim.bo.filetype
		return "%#StlNameValue#" .. (name == "" and "[No Name]" or escape(ft ~= "" and ft or vim.fn.fnamemodify(name, ":t"))) .. flags()
	end
	local file, dir = path_parts(vim.fn.fnamemodify(name, ":~:."))
	return util.file_icon(file, "StlBlock") .. "%#StlPath#" .. escape(dir) .. "%#StlFile#" .. escape(file) .. flags()
end

-- Tên mode đầy đủ; mode lạ => tên viết hoa của mini.statusline
local MODE_LABEL = {
	n = "NORMAL",
	no = "O-PENDING",
	i = "INSERT",
	ic = "INSERT",
	ix = "INSERT",
	v = "VISUAL",
	V = "V-LINE",
	["\22"] = "V-BLOCK",
	s = "SELECT",
	S = "S-LINE",
	["\19"] = "S-BLOCK",
	R = "REPLACE",
	Rv = "V-REPLACE",
	c = "COMMAND",
	cv = "EX",
	r = "PROMPT",
	rm = "MORE",
	["r?"] = "CONFIRM",
	["!"] = "SHELL",
	t = "TERMINAL",
	nt = "NORMAL",
}

local function label(name, value) return "%#StlLabel#" .. name .. " %#StlValue#" .. value end

-- Khối cách nhau 1 ô nền editor
local GAP = "%#StatusLine# "
local function join(parts)
	local out = vim.tbl_filter(function(p) return p ~= "" end, parts)
	return table.concat(out, GAP)
end

-- Viên: đầu tròn (fg = nền của `hl`, nền = StatusLine) + nội dung nền `hl`
local function pill(hl, text) return sep(hl, "StatusLine") .. R.left .. "%#" .. hl .. "#" .. text .. sep(hl, "StatusLine") .. R.right end
local function block(text) return text ~= "" and pill("StlBlock", text) or "" end

-- Viên đặc `hl` dính liền viên StlBlock: head ở trái (mode + git) hoặc ở phải (phần trăm + vị trí)
local function head_left(hl, head, body)
	if body == "" then
		return pill(hl, head)
	end
	return sep(hl, "StatusLine") .. R.left .. "%#" .. hl .. "#" .. head .. sep(hl, "StlBlock") .. R.right
		.. "%#StlBlock# " .. body .. sep("StlBlock", "StatusLine") .. R.right
end
local function head_right(hl, body, head)
	return sep("StlBlock", "StatusLine") .. R.left .. "%#StlBlock#" .. body .. " " .. sep(hl, "StlBlock") .. R.left
		.. "%#" .. hl .. "#" .. head .. sep(hl, "StatusLine") .. R.right
end

MS.setup({
	use_icons = false,
	content = {
		active = function()
			local mode_name, mode_hl = MS.section_mode({ trunc_width = math.huge })
			local m = vim.api.nvim_get_mode().mode
			local mode = MODE_LABEL[m] or MODE_LABEL[m:sub(1, 1)] or mode_name:upper()
			local branch = vim.b.gitsigns_head or vim.g.gitsigns_head or ""
			local changes = diff()
			local git = branch ~= ""
					and ("%#StlLabel#" .. I.branch .. " %#StlValue#" .. escape(branch) .. (changes ~= "" and " " .. changes or ""))
				or ""
			local reg = vim.fn.reg_recording()
			local lsp_names = lsp()
			local search = MS.section_searchcount({ trunc_width = 75 })
			local narrow = vim.o.columns < 100
			-- Trái: [mode|git] [file] · phải: [REC] [search] [diagnostics] [lsp] [%|vị trí] (viên đặc = màu mode)
			return table.concat({
				head_left(mode_hl, I.vim .. " " .. mode, git),
				GAP .. "%<" .. block(filename()),
				"%=",
				join({
					reg ~= "" and pill("StlRec", I.record .. " @" .. reg) or "",
					search ~= "" and block(label(I.search, search)) or "",
					block(diagnostics()),
					(lsp_names ~= "" and not narrow) and block(label(I.lsp, lsp_names)) or "",
					head_right(mode_hl, "%#StlValue#%p%%", I.position .. " %l:%v"),
				}),
			})
		end,
	},
})

local group = vim.api.nvim_create_augroup("user_statusline", { clear = true })
vim.api.nvim_create_autocmd({ "DiagnosticChanged", "BufWipeout" }, {
	group = group,
	callback = function(ev) diagnostic_text[ev.buf] = nil end,
})
local redraw = vim.schedule_wrap(function() vim.cmd.redrawstatus() end)
vim.api.nvim_create_autocmd({ "RecordingEnter", "RecordingLeave" }, { group = group, callback = redraw })
vim.api.nvim_create_autocmd("LspProgress", {
	group = group,
	callback = function(ev)
		local kind = vim.tbl_get(ev.data, "params", "value", "kind")
		if kind == "begin" or kind == "end" then
			redraw()
		end
	end,
})
