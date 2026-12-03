-- ── Quickfix / location list: hiển thị kiểu Trouble ─────────────────────────
--    init.lua  lua/config  3                     tiêu đề nhóm (dòng ảo): icon · tên file · thư mục · số mục
--   ├╴E Undefined global `x`. lua_ls (undefined-global) [12, 5]
--   │ dòng output build không khớp errorformat (mờ)
--   └╴W Unused local `y`. lua_ls (unused-local) [20, 7]
-- Mục liền nhau cùng file gom một nhóm. Loại E/W/I/N = chữ của dấu diagnostic (config/diagnostic.lua), như Trouble.
-- Nhãn đầu nội dung: [Function]… (symbols) => icon kind của mini.icons; [def] / [ref]… (<leader>cS) tô màu.
-- Vẫn là quickfix gốc (mỗi dòng một mục, [q ]q, :cdo…): tiêu đề là virt_lines nên con trỏ đi qua không dừng.
-- Không dùng dấu |: tô bằng extmark (after/syntax/qf.vim xoá syntax qf gốc). Winbar: loại list · tiêu đề · đếm lỗi · vị trí.
--
-- Phím như Trouble của bản main, nhưng là quickfix / loclist của nvim:
--   <leader>xx diagnostics (quickfix) · xX diagnostics buffer (loclist) · xQ quickfix · xL loclist
--   <leader>cs symbols · cS def / type / impl / ref của từ dưới con trỏ (loclist, bên phải)
--   Đang đứng trong list của phím đó => đóng; không thì nạp lại (diagnostics: tự cập nhật khi đổi) + mở + vào.
--   Trong list: q đóng, <CR> nhảy tới, o nhảy tới nhưng ở lại list. [q ]q / [l ]l mặc định của nvim.
local ns = vim.api.nvim_create_namespace("user.qf")
local KIND = { E = "qfError", W = "qfWarning", I = "qfInfo", N = "qfNote", H = "qfNote" }
local SEVERITY = { E = 1, W = 2, I = 3, N = 4, H = 4 }

local function list_of(info) -- info: { quickfix, winid, id }
	local what = { id = info.id, items = 0, qfbufnr = 0, title = 0, idx = 0, size = 0 }
	return info.quickfix == 1 and vim.fn.getqflist(what) or vim.fn.getloclist(info.winid, what)
end

-- Chữ của loại: dấu diagnostic đang cấu hình (Trouble cũng lấy từ đó), không có thì chính chữ cái
local function sign(kind)
	local signs = vim.diagnostic.config().signs
	local text = type(signs) == "table" and type(signs.text) == "table" and signs.text[SEVERITY[kind]]
	return text and vim.trim(text) or kind
end

local function icon(category, name)
	if not _G.MiniIcons then
		return nil
	end
	local glyph, hl, is_default = MiniIcons.get(category, name)
	if not is_default then
		return glyph, hl
	end
end

local function is_file(it) return it.valid == 1 end

-- Nhóm = chuỗi mục liền nhau cùng buffer (dòng không khớp errorformat không cắt nhóm)
-- run[i]: nhóm của dòng i (0 = trước mục file đầu tiên); runs[r]: { first, last, count, bufnr }
local function group(items)
	local run, runs, r = {}, {}, 0
	for i, it in ipairs(items) do
		if is_file(it) then
			if r == 0 or runs[r].bufnr ~= it.bufnr then
				r = r + 1
				runs[r] = { first = i, count = 0, bufnr = it.bufnr }
			end
			runs[r].count = runs[r].count + 1
			runs[r].last = i
		end
		run[i] = r
	end
	return run, runs
end

-- Dòng ảo tiêu đề nhóm:  icon tên  thư mục  số mục
local function header(g)
	local path = g.bufnr > 0 and vim.fn.fnamemodify(vim.api.nvim_buf_get_name(g.bufnr), ":~:.") or ""
	local name = path ~= "" and vim.fs.basename(path) or "[No Name]"
	local dir = path ~= "" and vim.fs.dirname(path) or "."
	if vim.fn.strchars(dir) > 40 then
		dir = "…" .. vim.fn.strcharpart(dir, vim.fn.strchars(dir) - 39)
	end
	local glyph, hl = icon("file", name)
	local chunks = { { " " }, { (glyph or "") .. " ", hl or "qfIndent" }, { name, "qfFileName" } }
	if dir ~= "." then
		chunks[#chunks + 1] = { " " .. dir, "qfDir" }
	end
	vim.list_extend(chunks, { { " " }, { " " .. g.count .. " ", "qfCount" } })
	return chunks
end

-- Dòng ảo phía trên dòng 1 chỉ hiện khi cửa sổ có topfill (mở list, gg… đặt về 0) => đặt lại để thấy tiêu đề đầu
local function show_top(win)
	local buf = vim.api.nvim_win_get_buf(win)
	if vim.bo[buf].buftype ~= "quickfix" or #vim.api.nvim_buf_get_extmarks(buf, ns, { 0, 0 }, { 0, 0 }, {}) == 0 then
		return
	end
	vim.api.nvim_win_call(win, function()
		local view = vim.fn.winsaveview()
		if view.topline == 1 and (view.topfill or 0) == 0 then
			vim.fn.winrestview({ topline = 1, topfill = 1 })
		end
	end)
end
vim.api.nvim_create_autocmd("WinScrolled", {
	callback = function()
		for id in pairs(vim.v.event) do
			local win = tonumber(id)
			if win and vim.api.nvim_win_is_valid(win) then
				show_top(win)
			end
		end
	end,
})
vim.api.nvim_create_autocmd("BufWinEnter", { -- :copen list đã có (không cuộn => không có WinScrolled)
	callback = function()
		local win = vim.api.nvim_get_current_win()
		vim.schedule(function()
			if vim.api.nvim_win_is_valid(win) then
				show_top(win)
			end
		end)
	end,
})

function _G.QfText(info)
	local list = list_of(info)
	local items = list.items or {}
	local run, runs = group(items)
	local lines, marks, heads = {}, {}, {}
	for i = info.start_idx, info.end_idx do
		local it, g = items[i], runs[run[i]]
		local line, m = "", {}
		local function add(s, hl)
			if hl then
				m[#m + 1] = { #line, #line + #s, hl }
			end
			line = line .. s
		end
		local text = vim.trim(it.text:gsub("\n%s*", " "))
		if not is_file(it) then
			add(" " .. ((g and g.last > i) and "│ " or "  "), "qfIndent")
			add(text, "qfContext")
		else
			if g.first == i then
				heads[#heads + 1] = { i, header(g) }
			end
			add(" " .. (g.last == i and "└╴" or "├╴"), "qfIndent")
			local kind = it.type ~= "" and it.type:upper():sub(1, 1) or nil
			if KIND[kind] then
				add(sign(kind), KIND[kind])
				add(" ")
			end
			local tag, rest = text:match("^%[([^%]]+)%]%s*(.*)$")
			if tag then
				local glyph, hl = icon("lsp", tag:lower())
				add(glyph or ("[" .. tag .. "]"), hl or "qfTag")
				add(" ")
				text = rest
			end
			add(text)
			local ud = type(it.user_data) == "table" and it.user_data or {}
			if ud.source or ud.code then
				local src = (ud.source or ""):gsub("%.$", "")
				add(" " .. vim.trim(src .. (ud.code and (" (" .. ud.code .. ")") or "")), "qfSource")
			end
			if it.lnum > 0 then
				add((" [%d%s]"):format(it.lnum, it.col > 0 and (", " .. it.col) or ""), "qfLineNr")
			end
		end
		lines[#lines + 1] = line
		marks[#marks + 1] = m
	end

	-- Buffer qf được ghi sau khi hàm này trả về => tô ở vòng lặp sau
	local first = info.start_idx
	vim.schedule(function()
		local buf = list_of(info).qfbufnr
		if not buf or buf == 0 or not vim.api.nvim_buf_is_valid(buf) then
			return
		end
		-- ghi lại cả list (first = 1): xoá hết, kể cả mark của dòng cũ đã bị dồn về đầu buffer
		vim.api.nvim_buf_clear_namespace(buf, ns, first == 1 and 0 or first - 1, first == 1 and -1 or first - 1 + #marks)
		for n, m in ipairs(marks) do
			for _, s in ipairs(m) do
				pcall(vim.api.nvim_buf_set_extmark, buf, ns, first + n - 2, s[1], { end_col = s[2], hl_group = s[3] })
			end
		end
		for _, h in ipairs(heads) do
			pcall(vim.api.nvim_buf_set_extmark, buf, ns, h[1] - 1, 0, { virt_lines = { h[2] }, virt_lines_above = true })
		end
		for _, win in ipairs(vim.fn.win_findbuf(buf)) do
			show_top(win)
		end
	end)
	return lines
end
vim.o.quickfixtextfunc = "v:lua.QfText"

-- Winbar:  Quickfix  make            E2 W1  3/12   (chữ loại như trong list)
function _G.QfBar()
	local win = vim.g.statusline_winid or vim.api.nvim_get_current_win()
	local loc = vim.fn.getwininfo(win)[1].loclist == 1
	local what = { title = 0, idx = 0, size = 0, items = 0 }
	local l = loc and vim.fn.getloclist(win, what) or vim.fn.getqflist(what)
	local count = {} -- theo severity (N và H cùng là hint)
	for _, it in ipairs(l.items) do
		local sev = it.valid == 1 and SEVERITY[it.type:upper():sub(1, 1)]
		if sev then
			count[sev] = (count[sev] or 0) + 1
		end
	end
	local s = ""
	for sev, k in ipairs({ "E", "W", "I", "N" }) do
		if count[sev] then
			s = s .. ("%%#%s#%s%d "):format(KIND[k], sign(k):gsub("%%", "%%%%"), count[sev])
		end
	end
	local title = (l.title or ""):gsub("^:", ""):gsub("%%", "%%%%")
	return ("%%#QfBarLabel# %s %%#QfBarTitle# %s%%=%s%%#QfBarTitle#%d/%d "):format(
		loc and "Location" or "Quickfix",
		title,
		s,
		l.size > 0 and l.idx or 0,
		l.size
	)
end

vim.api.nvim_create_autocmd("FileType", {
	pattern = "qf",
	callback = function(ev)
		local wo = vim.wo[0][0] -- :setlocal
		wo.number = false
		wo.relativenumber = false
		wo.signcolumn = "no"
		wo.statuscolumn = ""
		wo.foldcolumn = "0"
		wo.list = false
		wo.wrap = false
		wo.cursorline = true
		wo.winfixheight = true
		wo.winbar = "%{%v:lua.QfBar()%}"
		local function map(lhs, rhs, desc) vim.keymap.set("n", lhs, rhs, { buffer = ev.buf, desc = desc }) end
		map("o", "<CR><C-w>p", "Open (keep focus)")
	end,
})

-- ── Mở / đóng ───────────────────────────────────────────────────────────────
-- Cửa sổ đang hiện list: quickfix của tab / loclist của cửa sổ hiện tại (đứng trong loclist => chính nó)
local function list_win(loc)
	local w = loc and vim.fn.getloclist(0, { winid = 0 }).winid or vim.fn.getqflist({ winid = 0 }).winid
	return w ~= 0 and w or nil
end
local function list_title(loc) return (loc and vim.fn.getloclist(0, { title = 0 }) or vim.fn.getqflist({ title = 0 })).title or "" end

-- Mở (nếu chưa) rồi vào. width: loclist dọc bên phải
local function enter(loc, width)
	local win = list_win(loc)
	if win then
		return vim.api.nvim_set_current_win(win)
	end
	local ok, err = pcall(vim.cmd, not loc and "botright copen" or width and ("vertical rightbelow lopen " .. width) or "lopen")
	if not ok then
		return vim.notify((err:gsub("^Vim[^:]*:", "")), vim.log.levels.WARN)
	end
	if width then
		vim.wo.winfixwidth = true
	end
end

---@param o { loc?: boolean, prefix?: string, width?: integer, fill?: fun(win: integer, done: fun()) }
--- prefix: tiêu đề list của phím (đang đứng trong list có tiêu đề này => đóng); fill: nạp list cho cửa sổ win
local function toggle(o)
	return function()
		local cur = vim.api.nvim_get_current_win()
		if list_win(o.loc) == cur and (not o.prefix or vim.startswith(list_title(o.loc), o.prefix)) then
			return vim.cmd(o.loc and "lclose" or "cclose")
		end
		if not o.fill then
			return enter(o.loc, o.width)
		end
		-- Đứng trong một list: nạp theo cửa sổ file (loclist: cửa sổ sở hữu, quickfix: cửa sổ trước đó)
		if vim.bo.buftype == "quickfix" then
			local fw = vim.fn.getloclist(0, { filewinid = 0 }).filewinid
			if fw and fw ~= 0 then
				vim.api.nvim_set_current_win(fw)
			else
				vim.cmd.wincmd("p")
			end
			cur = vim.api.nvim_get_current_win()
		end
		o.fill(cur, function()
			if not vim.api.nvim_win_is_valid(cur) then
				return
			end
			vim.api.nvim_set_current_win(cur)
			local l = o.loc and vim.fn.getloclist(cur, { size = 0, title = 0 }) or vim.fn.getqflist({ size = 0, title = 0 })
			if l.size == 0 then -- như Trouble: không mở list rỗng
				local win = list_win(o.loc)
				if win then
					vim.api.nvim_win_close(win, false)
				end
				return vim.notify("Không có mục nào: " .. l.title)
			end
			enter(o.loc, o.width)
		end)
	end
end

-- ── Diagnostics ─────────────────────────────────────────────────────────────
-- Tự dựng item thay vim.diagnostic.setqflist: giữ source / code (user_data) cho phần mờ cuối dòng như Trouble.
-- Thứ tự như Trouble: theo file, trong file lỗi nặng trước rồi tới vị trí.
local DIAG, BUF_DIAG = "Diagnostics", "Buffer diagnostics"
local TYPE = { "E", "W", "I", "N" }

local function diag_items(buf)
	local items, key = {}, {}
	for _, d in ipairs(vim.diagnostic.get(buf)) do
		local it = {
			bufnr = d.bufnr,
			lnum = d.lnum + 1,
			col = d.col + 1,
			end_lnum = d.end_lnum and d.end_lnum + 1,
			end_col = d.end_col and d.end_col + 1,
			text = d.message,
			type = TYPE[d.severity],
			valid = 1,
			user_data = { source = d.source, code = d.code },
		}
		items[#items + 1] = it
		key[it] = { vim.api.nvim_buf_get_name(d.bufnr), d.severity, d.lnum, d.col }
	end
	table.sort(items, function(a, b)
		local x, y = key[a], key[b]
		for i = 1, 4 do
			if x[i] ~= y[i] then
				return x[i] < y[i]
			end
		end
		return false
	end)
	return items
end

-- win: loclist cho buffer của cửa sổ đó; nil: quickfix mọi buffer. List cùng tiêu đề thì cập nhật tại chỗ ('u':
-- giữ mục đang chọn, không đẻ thêm list)
local function set_diagnostics(win)
	if win then
		local same = vim.fn.getloclist(win, { title = 0 }).title == BUF_DIAG
		local what = { title = BUF_DIAG, items = diag_items(vim.api.nvim_win_get_buf(win)) }
		vim.fn.setloclist(win, {}, same and "u" or " ", what)
		return
	end
	local nr
	for i = 1, vim.fn.getqflist({ nr = "$" }).nr do
		if vim.fn.getqflist({ nr = i, title = 0 }).title == DIAG then
			nr = i
		end
	end
	vim.fn.setqflist({}, nr and "u" or " ", { nr = nr, title = DIAG, items = diag_items() })
	return nr
end

local function diagnostics(_, done)
	local nr = set_diagnostics()
	if nr then -- list cũ cập nhật tại chỗ => chọn nó làm list hiện tại
		vim.cmd(("silent %dchistory"):format(nr))
	end
	done()
end
local function buf_diagnostics(win, done)
	set_diagnostics(win)
	done()
end

-- Diagnostics đổi => list diagnostics đang mở cập nhật theo (gom nhiều lần đổi trong một vòng lặp)
local refresh_queued = false
vim.api.nvim_create_autocmd("DiagnosticChanged", {
	callback = function()
		if refresh_queued then
			return
		end
		refresh_queued = true
		vim.schedule(function()
			refresh_queued = false
			if vim.fn.getqflist({ winid = 0 }).winid ~= 0 and vim.fn.getqflist({ title = 0 }).title == DIAG then
				set_diagnostics()
			end
			for _, w in ipairs(vim.fn.getwininfo()) do
				local l = w.loclist == 1 and vim.fn.getloclist(w.winid, { title = 0, filewinid = 0 })
				if l and l.title == BUF_DIAG and vim.api.nvim_win_is_valid(l.filewinid) then
					set_diagnostics(l.filewinid)
				end
			end
		end)
	end,
})

-- Symbols của buffer (cấu trúc phẳng, thứ tự trong file)
local function symbols(win, done)
	vim.api.nvim_win_call(win, function()
		vim.lsp.buf.document_symbol({
			on_list = function(what)
				vim.fn.setloclist(win, {}, " ", what)
				done()
			end,
		})
	end)
end

-- Như Trouble "lsp": definition / type / implementation / references của từ dưới con trỏ, gộp một list
local LSP = { { "definition", "def" }, { "typeDefinition", "type" }, { "implementation", "impl" }, { "references", "ref" } }
local function lsp_locations(win, done)
	local buf, word = vim.api.nvim_win_get_buf(win), vim.api.nvim_win_call(win, function() return vim.fn.expand("<cword>") end)
	local reqs = {}
	for _, m in ipairs(LSP) do
		local method = "textDocument/" .. m[1]
		if #vim.lsp.get_clients({ bufnr = buf, method = method }) > 0 then
			reqs[#reqs + 1] = { method = method, tag = m[2] }
		end
	end
	if #reqs == 0 then
		return vim.notify("LSP: không server nào hỗ trợ definition / references", vim.log.levels.WARN)
	end
	local pending = #reqs
	for _, r in ipairs(reqs) do
		vim.lsp.buf_request_all(buf, r.method, function(client)
			local p = vim.lsp.util.make_position_params(win, client.offset_encoding)
			if r.tag == "ref" then
				p.context = { includeDeclaration = false } ---@diagnostic disable-line: inject-field
			end
			return p
		end, function(results)
			r.items = {}
			for id, res in pairs(results) do
				local client, locs = vim.lsp.get_client_by_id(id), res.result
				if client and locs and not res.err then
					locs = (locs.uri or locs.targetUri) and { locs } or locs
					vim.list_extend(r.items, vim.lsp.util.locations_to_items(locs, client.offset_encoding))
				end
			end
			pending = pending - 1
			if pending > 0 then
				return
			end
			-- Gộp theo thứ tự def → type → impl → ref, trùng vị trí thì giữ cái trước
			local items, seen = {}, {}
			for _, rr in ipairs(reqs) do
				for _, it in ipairs(rr.items) do
					local key = it.filename .. ":" .. it.lnum .. ":" .. it.col
					if not seen[key] then
						seen[key] = true
						it.text = ("[%s] %s"):format(rr.tag, vim.trim(it.text or ""))
						items[#items + 1] = it
					end
				end
			end
			if #items == 0 then
				return vim.notify("LSP: không tìm thấy gì cho " .. word)
			end
			vim.fn.setloclist(win, {}, " ", { title = "LSP: " .. word, items = items })
			done()
		end)
	end
end

local map = vim.keymap.set
map("n", "<leader>xx", toggle({ prefix = DIAG, fill = diagnostics }), { desc = "Diagnostics" })
map("n", "<leader>xX", toggle({ loc = true, prefix = BUF_DIAG, fill = buf_diagnostics }), { desc = "Buffer Diagnostics" })
map("n", "<leader>xQ", toggle({}), { desc = "Quickfix List" })
map("n", "<leader>xL", toggle({ loc = true }), { desc = "Location List" })
map("n", "<leader>cs", toggle({ loc = true, prefix = "Symbols", width = 50, fill = symbols }), { desc = "Symbols" })
map(
	"n",
	"<leader>cS",
	toggle({ loc = true, prefix = "LSP: ", width = 60, fill = lsp_locations }),
	{ desc = "LSP references/definitions/..." }
)

-- :grep / :make => mở quickfix khi có kết quả
vim.api.nvim_create_autocmd("QuickFixCmdPost", { pattern = "[^l]*", nested = true, command = "cwindow" })
vim.api.nvim_create_autocmd("QuickFixCmdPost", { pattern = "l*", nested = true, command = "lwindow" })
