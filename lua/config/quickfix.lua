-- Quickfix / location list: chỉ chữ, nhóm theo file với header ảo, cột thẳng hàng, và hành vi cửa sổ.
--
--    Diagnostics   E 1  W 1  H 1                                   2/3     ← winbar
--   keymaps.lua  lua/config/      E1 W1                                    ← header ảo (virt_lines, con trỏ bỏ qua)
--      12:5    E  undefined global `foo`
--      40:13   W  unused local `bar`  lua_ls(211)                          ← nguồn(code) mờ (list diagnostics)
--   oil.lua  lua/plugins/         H1
--       3:1    H  unused function  lua_ls
--
-- Màu bằng extmark (group Qf* ở lua/theme/highlights.lua); syntax/qf.lua chặn syntax mặc định
-- (nó tô theo dấu | của format gốc => sẽ tô cả dòng thành tên file).
-- Cửa sổ: quickfix luôn ở đáy, rộng hết màn hình; location list dưới cửa sổ của nó; cao vừa đủ số mục + header.
-- Trong cửa sổ qf: <CR> mở, o mở + đóng list, p xem trước (con trỏ ở lại), <C-v>/<C-s> mở ở split,
--   dd / d (visual) xoá mục, < > list cũ hơn / mới hơn, q đóng (config/autocmds.lua).
-- Diagnostics → list (M.diagnostics) tự cập nhật khi diagnostic đổi.
local M = {}
local api, fn = vim.api, vim.fn
local diag = require("config.diagnostic")
local util = require("config.util")
local ns = api.nvim_create_namespace("user_qf")
local ns_head = api.nvim_create_namespace("user_qf_head")

local MAX_DIR = 40 -- thư mục dài hơn => cắt đầu, giữ phần cuối
local MIN_HEIGHT, MAX_HEIGHT = 3, 14
local INDENT = "    "

-- Ký hiệu mức giống diagnostic (E W I H, theo thứ tự hiển thị) => tên group màu
local TYPES = util.SEV
local TYPE_HL = {}
for i, t in ipairs(TYPES) do
	TYPE_HL[t] = util.SEV_HL[i]
end
-- Mức của mục, nil nếu không thuộc E/W/I/H. N (note, như vim.diagnostic.toqflist) => H như sign/statusline.
local function level(it)
	local t = it.type:upper()
	t = t == "N" and "H" or t
	return TYPE_HL[t] and t or nil
end

local function tally(counts, it)
	local t = level(it)
	if t then
		counts[t] = (counts[t] or 0) + 1
	end
end

local function is_loc(win) return fn.win_gettype(win or 0) == "loclist" end

-- getqflist / getloclist chung một chỗ. `win`: cửa sổ sở hữu location list (0 = hiện tại).
local function get(loc, what, win)
	if loc then
		return fn.getloclist(win or 0, what)
	end
	return fn.getqflist(what)
end

-- Tên hiển thị của nhóm: tên file, thư mục (module => chỉ tên)
local function label(it)
	if it.module ~= "" then
		return it.module, ""
	end
	local path = it.bufnr > 0 and fn.fnamemodify(fn.bufname(it.bufnr), ":~:.") or ""
	if path == "" then
		return "[No Name]", ""
	end
	local dir = fn.fnamemodify(path, ":h")
	dir = dir == "." and "" or dir .. "/"
	local n = fn.strchars(dir)
	if n > MAX_DIR then
		dir = "…" .. fn.strcharpart(dir, n - MAX_DIR + 1)
	end
	return fn.fnamemodify(path, ":t"), dir
end

local function same_group(a, b) return a and a.valid == 1 and a.bufnr == b.bufnr and a.module == b.module end

local function source_of(it)
	local u = it.user_data
	return type(u) == "table" and diag.source_label(u.source, u.code) or ""
end

-- Header ảo cho mọi nhóm file của buffer qf (vẽ lại toàn bộ: thêm mục 'a' làm đổi số đếm của nhóm cũ)
local function headers(buf, items, typed)
	local groups, wmax = {}, 0
	for i, it in ipairs(items) do
		if it.valid == 1 then
			local g = groups[#groups]
			if not same_group(items[i - 1], it) then
				local name, dir = label(it)
				g = { row = i - 1, name = name, dir = dir, w = fn.strdisplaywidth(name .. "  " .. dir), n = 0, counts = {} }
				groups[#groups + 1] = g
				wmax = math.max(wmax, g.w)
			end
			g.n = g.n + 1
			tally(g.counts, it)
		end
	end

	api.nvim_buf_clear_namespace(buf, ns_head, 0, -1)
	local count = api.nvim_buf_line_count(buf)
	for _, g in ipairs(groups) do
		if g.row >= count then
			break
		end
		local chunks = { { " " }, { g.name, "QfFileName" }, { "  " }, { g.dir, "QfDir" }, { (" "):rep(wmax - g.w + 3) } }
		if typed and next(g.counts) then
			for _, t in ipairs(TYPES) do -- "E1 W2"
				if g.counts[t] then
					chunks[#chunks + 1] = { t .. g.counts[t], "QfCount" .. TYPE_HL[t] }
					chunks[#chunks + 1] = { " " }
				end
			end
			chunks[#chunks] = nil
		else
			chunks[#chunks + 1] = { tostring(g.n), "QfCount" }
		end
		pcall(api.nvim_buf_set_extmark, buf, ns_head, g.row, 0, { virt_lines = { chunks }, virt_lines_above = true })
	end
	vim.b[buf].qf_headers = #groups
end

-- 'quickfixtextfunc': trả về đúng một dòng cho mỗi mục start_idx..end_idx.
-- Độ rộng cột tính trên cả list => thêm mục (setqflist 'a') vẫn thẳng hàng với phần đã có.
function M.textfunc(info)
	local list = get(info.quickfix == 0, { id = info.id, items = 0, qfbufnr = 0 }, info.winid)
	local items = list.items

	local wl, wc, typed = 0, 0, false
	for _, it in ipairs(items) do
		if it.valid == 1 then
			wl = math.max(wl, #tostring(it.lnum))
			wc = math.max(wc, #tostring(it.col))
			typed = typed or level(it) ~= nil
		end
	end
	local pos_w = wl + 1 + wc -- "lnum:col"
	local lnum_fmt, col_fmt = "%" .. wl .. "d", ":%-" .. wc .. "d"
	local cont_pad = INDENT .. (" "):rep(pos_w + 2 + (typed and 4 or 0)) -- canh vào cột nội dung

	local lines, marks = {}, {} -- mark: { row, start_col, end_col, hl }
	for i = info.start_idx, info.end_idx do
		local it, row = items[i], i - 1
		local text = it.text:gsub("%s*\n%s*", " "):gsub("^%s+", "")
		if it.valid ~= 1 then
			-- Dòng tiếp nối (vd. output :make nhiều dòng): chữ mờ
			lines[#lines + 1] = cont_pad .. text
			marks[#marks + 1] = { row, #cont_pad, #lines[#lines], "QfContinue" }
		else
			local pos = (" "):rep(pos_w)
			if it.lnum > 0 then
				pos = lnum_fmt:format(it.lnum) .. (it.col > 0 and col_fmt:format(it.col) or (" "):rep(wc + 1))
			end
			local line = INDENT .. pos
			marks[#marks + 1] = { row, #INDENT, #line, "QfPosition" }
			line = line .. "  "
			if typed then
				local t = level(it)
				if t then
					marks[#marks + 1] = { row, #line, #line + 3, "Qf" .. TYPE_HL[t] }
				end
				line = line .. (t and " " .. t .. " " or "   ") .. " "
			end
			line = line .. text
			local src = source_of(it)
			if src ~= "" then
				marks[#marks + 1] = { row, #line + 2, #line + 2 + #src, "QfSource" }
				line = line .. "  " .. src
			end
			lines[#lines + 1] = line
		end
	end

	-- Buffer qf chỉ có nội dung sau khi hàm này trả về => tô màu, header, chiều cao ở lượt sau
	local buf = list.qfbufnr
	vim.schedule(function()
		if not buf or buf == 0 or not api.nvim_buf_is_valid(buf) then
			return
		end
		local count = api.nvim_buf_line_count(buf)
		api.nvim_buf_clear_namespace(buf, ns, info.start_idx - 1, info.end_idx)
		for _, m in ipairs(marks) do
			if m[1] < count then
				pcall(api.nvim_buf_set_extmark, buf, ns, m[1], m[2], { end_col = m[3], hl_group = m[4] })
			end
		end
		headers(buf, items, typed)
		for _, win in ipairs(fn.win_findbuf(buf)) do
			M.resize(win)
			M.show_top(win)
		end
	end)
	return lines
end
vim.o.quickfixtextfunc = "v:lua.require'config.quickfix'.textfunc"

-- Header ảo của dòng 1 chỉ hiện khi topfill > 0, mà nvim đặt lại topfill = 0 khi cuộn => khi con trỏ
-- về dòng 1 thì hiện lại
function M.show_top(win)
	api.nvim_win_call(win, function()
		local v = fn.winsaveview()
		if v.topline == 1 and v.topfill == 0 and v.lnum == 1 then
			fn.winrestview({ topfill = 1 })
		end
	end)
end

-- Winbar: tiêu đề list, đếm theo mức, vị trí mục hiện tại. Đếm cache theo changedtick (redraw gọi rất nhiều),
-- một ô cho quickfix, một ô cho location list => hai cửa sổ cùng mở không đá cache của nhau.
local wb_cache = {}
function M.winbar()
	local win = vim.g.statusline_winid
	local loc = is_loc(win)
	local l = get(loc, { id = 0, changedtick = 0, idx = 0, size = 0, title = 0 }, win)
	local key = l.id .. ":" .. l.changedtick
	local c = wb_cache[loc]
	if not c or c.key ~= key then
		local counts = {}
		for _, it in ipairs(get(loc, { id = l.id, items = 0 }, win).items) do
			if it.valid == 1 then
				tally(counts, it)
			end
		end
		local s = {}
		for _, t in ipairs(TYPES) do
			if counts[t] then
				s[#s + 1] = ("  %%#QfCount%s#%s%%#QfWinBar# %d"):format(TYPE_HL[t], t, counts[t])
			end
		end
		c = { key = key, counts = table.concat(s) }
		wb_cache[loc] = c
	end
	local title = l.title:gsub("^:", ""):gsub("%%", "%%%%")
	if title == "" then
		title = loc and "Location list" or "Quickfix"
	end
	return (" %%#QfTitle#%s%%#QfWinBar#%s%%=%d/%d "):format(title, c.counts, l.idx, l.size)
end

-- Chiều cao vừa đủ số mục + header + winbar, trong [MIN_HEIGHT, MAX_HEIGHT]. Bỏ qua khi cửa sổ là duy nhất trong tab.
function M.resize(win)
	if #api.nvim_tabpage_list_wins(api.nvim_win_get_tabpage(win)) == 1 then
		return
	end
	local buf = api.nvim_win_get_buf(win)
	local lines = api.nvim_buf_line_count(buf) + (vim.b[buf].qf_headers or 0) + (vim.wo[win].winbar ~= "" and 1 or 0)
	pcall(api.nvim_win_set_height, win, math.max(MIN_HEIGHT, math.min(MAX_HEIGHT, lines)))
end

-- Bật/tắt quickfix (loc = false) hoặc location list của cửa sổ hiện tại (loc = true)
function M.toggle(loc)
	if get(loc, { winid = 0 }).winid ~= 0 then
		return vim.cmd(loc and "lclose" or "cclose")
	end
	if loc and get(true, { size = 0 }).size == 0 then
		return vim.notify("Location list trống", vim.log.levels.WARN)
	end
	vim.cmd(loc and "lopen" or "botright copen")
end

-- ─── Diagnostics → list, tự cập nhật ─────────────────────────────────────────
-- Tự dựng mục (thay vim.diagnostic.setqflist) để giữ nguồn + code trong user_data => textfunc hiện "lua_ls(211)".
-- Quickfix: list có title trong `diag_lists` được cập nhật tại chỗ khi diagnostic đổi (action 'u' giữ mục đang chọn).
-- Location list "Buffer diagnostics": cập nhật cho mọi cửa sổ đang xem buffer đổi diagnostic.
local LOC_TITLE = "Buffer diagnostics"
local QF_TYPE = { "E", "W", "I", "N" } -- như vim.diagnostic.toqflist
local diag_lists = {} -- title -> severity filter (false = mọi mức)

local function diag_items(buf, severity)
	local diags = vim.diagnostic.get(buf, { severity = severity or nil })
	table.sort(diags, function(a, b)
		if a.bufnr ~= b.bufnr then
			return a.bufnr < b.bufnr
		end
		if a.lnum ~= b.lnum then
			return a.lnum < b.lnum
		end
		return a.col < b.col
	end)
	local items = {}
	for i, d in ipairs(diags) do
		items[i] = {
			bufnr = d.bufnr,
			lnum = d.lnum + 1,
			col = d.col + 1,
			end_lnum = d.end_lnum and d.end_lnum + 1,
			end_col = d.end_col and d.end_col + 1,
			text = d.message,
			type = QF_TYPE[d.severity] or "E",
			user_data = { source = d.source, code = d.code },
		}
	end
	return items
end

-- id + vị trí trong stack của list quickfix có `title`
local function qf_find(title)
	for nr = 1, fn.getqflist({ nr = "$" }).nr do
		local l = fn.getqflist({ nr = nr, id = 0, title = 0 })
		if l.title == title then
			return l.id, nr
		end
	end
end

local function set_qf(title, severity, id)
	fn.setqflist({}, id and "u" or " ", { id = id, title = title, items = diag_items(nil, severity) })
end

local function set_loc(win)
	local action = fn.getloclist(win, { title = 0 }).title == LOC_TITLE and "u" or " "
	fn.setloclist(win, {}, action, { title = LOC_TITLE, items = diag_items(api.nvim_win_get_buf(win)) })
end

function M.diagnostics(opts)
	opts = opts or {}
	if opts.loclist then
		set_loc(api.nvim_get_current_win())
		return vim.cmd("lwindow")
	end
	local title = opts.title or "Diagnostics"
	diag_lists[title] = opts.severity or false
	local id, nr = qf_find(title)
	set_qf(title, opts.severity, id)
	if nr then
		vim.cmd(("silent %dchistory"):format(nr))
	end
	vim.cmd("botright cwindow")
end

local timer, pending = nil, {}
local function refresh()
	for title, severity in pairs(diag_lists) do
		local id = qf_find(title)
		if id then
			set_qf(title, severity, id)
		else
			diag_lists[title] = nil -- list đã trôi khỏi stack (quá 10 list)
		end
	end
	for buf in pairs(pending) do
		if api.nvim_buf_is_valid(buf) then
			for _, win in ipairs(fn.win_findbuf(buf)) do
				if fn.getloclist(win, { title = 0 }).title == LOC_TITLE then
					set_loc(win)
				end
			end
		end
	end
	pending = {}
end

local aug = api.nvim_create_augroup("user_quickfix", { clear = true })
api.nvim_create_autocmd("DiagnosticChanged", {
	group = aug,
	callback = function(ev)
		pending[ev.buf] = true
		-- Gộp các lượt publish liên tiếp của LSP thành một lần cập nhật
		timer = timer or vim.uv.new_timer()
		timer:start(150, 0, vim.schedule_wrap(refresh))
	end,
})

-- ─── Cửa sổ qf ───────────────────────────────────────────────────────────────
-- Mở list sau :grep / :make / :vimgrep... (lgrep, lmake => location list). nested: để BufWinEnter/FileType chạy.
api.nvim_create_autocmd("QuickFixCmdPost", { group = aug, pattern = "[^l]*", nested = true, command = "botright cwindow" })
api.nvim_create_autocmd("QuickFixCmdPost", { group = aug, pattern = "l*", nested = true, command = "lwindow" })

-- Option cửa sổ: BufWinEnter vì FileType chỉ chạy lần đầu tạo buffer qf, mở lại thì không
api.nvim_create_autocmd("BufWinEnter", {
	group = aug,
	callback = function(ev)
		if vim.bo[ev.buf].buftype ~= "quickfix" then
			return
		end
		local win = api.nvim_get_current_win()
		local wo = vim.wo[win][0]
		wo.number, wo.relativenumber, wo.signcolumn, wo.statuscolumn = false, false, "no", ""
		wo.wrap, wo.list, wo.cursorline, wo.winfixheight = false, false, true, true
		wo.cursorlineopt = "both"
		wo.winbar = "%!v:lua.require'config.quickfix'.winbar()"
		wo.winhighlight = "WinBar:QfWinBar,WinBarNC:QfWinBar"
		-- :copen không có botright => vẫn đưa quickfix xuống đáy, rộng hết màn hình
		if not is_loc(win) and api.nvim_win_get_width(win) < vim.o.columns then
			vim.cmd("wincmd J")
		end
		M.resize(win)
		M.show_top(win)
	end,
})

-- Xoá mục first..last (1-based), giữ title và con trỏ
local function remove(first, last)
	local loc = is_loc()
	local items = get(loc, { items = 0 }).items
	for i = math.min(last, #items), first, -1 do
		table.remove(items, i)
	end
	local what = { items = items, idx = math.max(1, math.min(first, #items)) }
	if loc then
		fn.setloclist(0, {}, "r", what)
	else
		fn.setqflist({}, "r", what)
	end
	if #items > 0 then
		api.nvim_win_set_cursor(0, { what.idx, 0 })
	end
end

api.nvim_create_autocmd("FileType", {
	group = aug,
	pattern = "qf",
	callback = function(ev)
		local function map(mode, lhs, rhs, desc)
			vim.keymap.set(mode, lhs, rhs, { buffer = ev.buf, silent = true, nowait = true, desc = desc })
		end
		local function cmd(qf, ll)
			return function() pcall(vim.cmd, is_loc() and ll or qf) end
		end
		map("n", "o", function()
			local close = is_loc() and "lclose" or "cclose"
			vim.cmd.normal({ "\r", bang = true })
			vim.cmd(close)
		end, "Open and close list")
		map("n", "p", "<CR><C-w>p", "Preview")
		map("n", "<C-s>", "<C-w><CR>", "Open in split")
		map("n", "<C-v>", "<C-w><CR><C-w>L", "Open in vsplit")
		map("n", "dd", function()
			local l = api.nvim_win_get_cursor(0)[1]
			remove(l, l + vim.v.count1 - 1)
		end, "Remove item")
		map("x", "d", function()
			local a, b = fn.line("v"), fn.line(".")
			api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
			remove(math.min(a, b), math.max(a, b))
		end, "Remove items")
		map("n", "<", cmd("colder", "lolder"), "Older list")
		map("n", ">", cmd("cnewer", "lnewer"), "Newer list")

		api.nvim_clear_autocmds({ group = aug, event = "CursorMoved", buffer = ev.buf })
		api.nvim_create_autocmd("CursorMoved", {
			group = aug,
			buffer = ev.buf,
			callback = function() M.show_top(api.nvim_get_current_win()) end,
		})
	end,
})

return M
