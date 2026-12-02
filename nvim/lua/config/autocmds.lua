local aug = vim.api.nvim_create_augroup("user", { clear = true })
local au = function(ev, opts)
	opts.group = aug
	vim.api.nvim_create_autocmd(ev, opts)
end

-- Highlight vùng vừa yank / paste (vim.hl.hl_op + TextPutPost: nvim 0.13+).
-- nvim cũ (vd server qua SSH): chỉ yank, tránh lỗi event không tồn tại làm hỏng cả file này
if vim.fn.has("nvim-0.13") == 1 then
	au({ "TextYankPost", "TextPutPost" }, { callback = function() vim.hl.hl_op({ higroup = "Visual" }) end })
else
	au("TextYankPost", { callback = function() (vim.hl or vim.highlight).on_yank({ higroup = "Visual" }) end })
end

-- Chỉ tô dòng con trỏ và dùng số dòng tương đối ở split đang focus; split file không focus có nền riêng
-- (namespace user_inactive, màu ở theme/highlights.lua M.inactive).
-- Bỏ qua float. Tắt bằng :setlocal => giá trị global của cửa sổ giữ lựa chọn gốc (`vim.go`).
local theme = require("theme")
local function is_float() return vim.api.nvim_win_get_config(0).relative ~= "" end
local function set_inactive(win, enabled)
	if enabled ~= (vim.w[win].user_inactive == true) then
		vim.api.nvim_win_set_hl_ns(win, enabled and theme.inactive_ns or 0)
		vim.w[win].user_inactive = enabled or nil
	end
end
local function leave()
	local wo = vim.wo[0][0]
	vim.w.user_ui = { cul = wo.cursorline, rnu = wo.relativenumber, buf = vim.api.nvim_get_current_buf() }
	wo.cursorline, wo.relativenumber = false, false
	set_inactive(0, theme.is_active() and vim.bo.buftype == "")
end
local function restore(saved)
	local wo = vim.wo[0][0]
	set_inactive(0, false)
	if saved and saved.buf == vim.api.nvim_get_current_buf() then
		wo.cursorline, wo.relativenumber = saved.cul, saved.rnu
	elseif vim.bo.buftype == "" and not wo.cursorline and not wo.relativenumber then
		-- File thường nhận option đang tắt: chép từ split khác / từ dashboard, :tab split, <C-w>T... => lựa chọn gốc
		wo.cursorline, wo.relativenumber = vim.go.cursorline, vim.go.relativenumber
	end
end
au("WinLeave", {
	callback = function()
		if not is_float() then
			leave()
		end
	end,
})
au("WinEnter", {
	callback = function()
		if not is_float() then
			restore(vim.w.user_ui)
			vim.w.user_ui = nil
		end
	end,
})
-- Mở buffer vào cửa sổ (kể cả cửa sổ không focus, vd. picker chọn file vào cửa sổ dashboard)
au("BufWinEnter", {
	callback = function()
		if is_float() then
			return
		end
		local inactive = vim.w.user_ui ~= nil
		restore(nil)
		if inactive then
			leave()
		end
	end,
})

-- Số dòng hiện tại cùng màu khối mode của statusline (group CursorLineNr<Mode> ở theme/highlights.lua).
-- Chỉ đổi link khi nhóm mode đổi (đổi highlight => vẽ lại toàn màn hình).
-- Cùng bảng mode của mini.statusline (terminal/r/! => Other)
local MODE_HL = {
	n = "Normal",
	i = "Insert",
	v = "Visual",
	V = "Visual",
	["\22"] = "Visual",
	s = "Visual",
	S = "Visual",
	["\19"] = "Visual",
	R = "Replace",
	c = "Command",
}
local mode_hl
local function mode_color()
	if not theme.is_active() then
		return
	end
	local link = "CursorLineNr" .. (MODE_HL[vim.api.nvim_get_mode().mode:sub(1, 1)] or "Other")
	if link ~= mode_hl then
		local current = vim.api.nvim_get_hl(0, { name = "CursorLineNr", create = false }).link
		if current == (mode_hl or "CursorLineNrNormal") then
			vim.api.nvim_set_hl(0, "CursorLineNr", { link = link })
			mode_hl = link
		end
	end
end
au("ModeChanged", { callback = mode_color })
au("ColorScheme", {
	callback = function()
		mode_hl = nil -- theme vừa đặt lại CursorLineNr
		mode_color()
		for _, win in ipairs(vim.api.nvim_list_wins()) do
			local saved = vim.w[win].user_ui
			local buf = vim.api.nvim_win_get_buf(win)
			set_inactive(win, theme.is_active() and saved ~= nil and saved.buf == buf and vim.bo[buf].buftype == "")
		end
	end,
})

-- Văn bản: ngắt dòng mềm (showbreak/breakindent ở config/options.lua)
au("FileType", {
	pattern = { "markdown", "text" },
	callback = function() vim.opt_local.wrap = true end,
})
-- Markdown: ẩn ký hiệu **, `, [](url) trên các dòng không có con trỏ (dòng đang sửa vẫn hiện đủ).
-- Màu @markup.* của theme gốc (lua/theme/groups/)
au("FileType", {
	pattern = "markdown",
	callback = function()
		vim.opt_local.conceallevel = 2
		vim.opt_local.concealcursor = ""
	end,
})

-- Nhớ vị trí con trỏ
au("BufReadPost", {
	callback = function(ev)
		-- Bỏ qua khi viết commit/rebase (filetype có thể chưa set lúc này => xét cả tên file)
		local ft, name = vim.bo[ev.buf].filetype, vim.api.nvim_buf_get_name(ev.buf)
		if ft == "gitcommit" or ft == "gitrebase" or name:match("COMMIT_EDITMSG$") or name:match("git%-rebase%-todo$") then
			return
		end
		if vim.b[ev.buf].last_loc_done then
			return
		end
		vim.b[ev.buf].last_loc_done = true
		local m = vim.api.nvim_buf_get_mark(ev.buf, '"')
		if m[1] > 0 and m[1] <= vim.api.nvim_buf_line_count(ev.buf) then
			pcall(vim.api.nvim_win_set_cursor, 0, m)
		end
	end,
})

-- Reload file khi đổi pane tmux / quay lại (cần focus-events on)
au("FocusGained", {
	callback = function()
		-- cmdwin (q:) không cho chạy :checktime => bỏ qua
		if vim.o.buftype ~= "nofile" and vim.fn.getcmdwintype() == "" then
			vim.cmd("checktime")
		end
	end,
})

-- Cân lại split khi resize pane tmux / cửa sổ terminal, giữ nguyên tab và cửa sổ đang focus.
au("VimResized", {
	callback = function()
		for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
			vim.api.nvim_win_call(vim.api.nvim_tabpage_get_win(tab), function() vim.cmd("wincmd =") end)
		end
	end,
})

-- Big file (> 1.5MB / dòng quá dài): snacks.bigfile, cấu hình ở plugins/snacks.lua

-- :grep / :make / :vimgrep... => mở quickfix khi có kết quả (:lgrep, :lmake... => loclist)
au("QuickFixCmdPost", { pattern = "[^l]*", nested = true, command = "cwindow" })
au("QuickFixCmdPost", { pattern = "l*", nested = true, command = "lwindow" })

-- Đóng nhanh các buffer phụ bằng q
au("FileType", {
	pattern = { "help", "qf", "checkhealth", "man", "lspinfo", "nvim-pack" },
	callback = function(ev)
		vim.bo[ev.buf].buflisted = false
		vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = ev.buf, silent = true })
	end,
})

-- Dọn buffer [No Name] trống sót lại (vd. sau khi xoá buffer cuối cùng lúc đang split)
-- khi nó bị ẩn (BufHidden: chỉ chạy cho đúng buffer đó, không quét mọi buffer mỗi BufEnter).
-- Chỉ xoá buffer: không tên, buftype thường, chưa sửa, rỗng, và không hiện ở cửa sổ nào.
au("BufHidden", {
	callback = function(ev)
		local b = ev.buf
		if vim.api.nvim_buf_get_name(b) ~= "" or vim.bo[b].buftype ~= "" then
			return
		end
		-- schedule: không được xoá buffer ngay trong BufHidden; kiểm tra lại sau khi đổi xong
		vim.schedule(function()
			if
				vim.api.nvim_buf_is_valid(b)
				and vim.bo[b].buflisted
				and not vim.bo[b].modified
				and vim.api.nvim_buf_get_name(b) == ""
				and vim.api.nvim_buf_line_count(b) == 1
				and vim.api.nvim_buf_get_lines(b, 0, 1, false)[1] == ""
				and #vim.fn.win_findbuf(b) == 0
			then
				pcall(vim.api.nvim_buf_delete, b, {})
			end
		end)
	end,
})

-- ftplugin ghi đè 'formatoptions' => bỏ sau khi ftplugin chạy:
--   "t": tự ngắt dòng code, "o": o/O trên dòng comment tự thêm ký tự comment (Enter vẫn thêm nhờ "r")
au("FileType", {
	callback = function() vim.opt_local.formatoptions:remove({ "t", "o" }) end,
})
