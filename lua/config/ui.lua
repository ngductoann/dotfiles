-- Chi tiết giao diện nhỏ, không plugin. Màu ở lua/theme/highlights.lua.
--   foldtext     dòng fold: dòng đầu giữ màu Tree-sitter + chip "⋯ 24 lines"
--   hlsearch     tự tắt khi con trỏ rời kết quả tìm, bật lại khi / ? n N * #
--   nền terminal Alacritty (padding quanh nvim) đổi theo nền colorscheme khi hai màu lệch
--   float title  hover có tiêu đề như diagnostic float
--   zen          <leader>uz: căn giữa buffer ~90 cột, ẩn gutter (markdown, đọc code dài)
local M = {}
local api = vim.api

function M.git_column()
	local gs = package.loaded.gitsigns
	if not gs or vim.v.virtnum ~= 0 then
		return " "
	end
	-- Gitsigns chừa hai ô mặc định. Gutter chỉ cần một ô.
	local sign = gs.statuscolumn():match("^(.-)%s*$")
	return sign ~= "" and sign or " "
end

-- ─── Foldtext ────────────────────────────────────────────────────────────────
-- 'foldtext' trả về list => vẽ như virtual text "overlay": chunk tự mang màu, nền Folded không trộn vào
-- (vì vậy Folded không có nền riêng, fold nhận ra nhờ chip cuối dòng).
-- Cache theo changedtick: foldtext chạy lại mỗi lần vẽ cho mọi fold đang đóng.
local cache = {}

local function ts_chunks(buf, lnum, line)
	local hl = vim.treesitter.highlighter.active[buf]
	if not hl then
		return nil
	end
	local cols = {} -- byte (1-based) -> group
	hl.tree:for_each_tree(function(tstree, ltree)
		local root = tstree:root()
		local rs, _, re = root:range()
		if lnum < rs or lnum > re then -- injection không phủ dòng này
			return
		end
		local lang = ltree:lang()
		local query = vim.treesitter.query.get(lang, "highlights")
		if not query then
			return
		end
		local groups = {} -- capture id -> group (false = bỏ qua)
		for id, node in query:iter_captures(root, buf, lnum, lnum + 1) do
			local group = groups[id]
			if group == nil then
				local name = query.captures[id]
				local skip = name:sub(1, 1) == "_" or name == "spell" or name == "nospell" or name == "conceal"
				group = not skip and ("@" .. name .. "." .. lang)
				groups[id] = group
			end
			if group then
				local sr, sc, er, ec = node:range()
				for i = (sr < lnum and 0 or sc) + 1, er > lnum and #line or ec do
					cols[i] = group
				end
			end
		end
	end)
	local chunks, start = {}, 1
	for i = 2, #line + 1 do
		if i > #line or cols[i] ~= cols[start] then
			chunks[#chunks + 1] = { line:sub(start, i - 1), cols[start] } -- không group => nền dưới (cursorline) xuyên qua
			start = i
		end
	end
	return chunks
end

function M.foldtext()
	local buf, s, e = api.nvim_get_current_buf(), vim.v.foldstart, vim.v.foldend
	local tick = api.nvim_buf_get_changedtick(buf)
	local c = cache[buf]
	if not c or c.tick ~= tick then
		c = { tick = tick }
		cache[buf] = c
	end
	local key = s * 1e7 + e
	if c[key] then
		return c[key]
	end
	local line = api.nvim_buf_get_lines(buf, s - 1, s, false)[1] or ""
	local chunks = ts_chunks(buf, s - 1, line) or { { line } } -- không Tree-sitter: màu Folded (mờ)
	-- Tab không tự nở trong list => đổi ra dấu cách theo tabstop (chỉ thụt đầu dòng là đáng kể)
	local tab = (" "):rep(vim.bo[buf].tabstop)
	for _, chunk in ipairs(chunks) do
		chunk[1] = chunk[1]:gsub("\t", tab)
	end
	chunks[#chunks + 1] = { "  " }
	chunks[#chunks + 1] = { (" ⋯ %d lines "):format(e - s + 1), "UserFoldCount" }
	c[key] = chunks
	return chunks
end

api.nvim_create_autocmd("BufWipeout", {
	group = api.nvim_create_augroup("user_foldtext", { clear = true }),
	callback = function(ev) cache[ev.buf] = nil end,
})

-- ─── hlsearch tự tắt ─────────────────────────────────────────────────────────
-- Phím tìm ở normal mode => bật, phím khác => tắt. <CR> kết thúc "/" nằm ở cmdline mode nên không đụng tới.
-- Esc vẫn :noh (config/keymaps.lua). Statusline chỉ hiện [3/12] khi v:hlsearch => cũng tự ẩn theo.
local search_keys = { n = true, N = true, ["*"] = true, ["#"] = true, ["/"] = true, ["?"] = true }
vim.on_key(function(_, typed)
	-- Phím tìm đều là 1 byte => tra thẳng, không cần keytrans; kiểm tra rẻ trước rồi mới hỏi mode
	if typed == "" or api.nvim_get_mode().mode ~= "n" then
		return
	end
	local on = search_keys[typed] or false
	if vim.o.hlsearch ~= on then
		vim.o.hlsearch = on
	end
end, api.nvim_create_namespace("user_auto_hlsearch"))

-- ─── Nền terminal theo colorscheme ───────────────────────────────────────────
-- Alacritty vẽ padding bằng nền của chính nó: nvim nền khác (đổi :colorscheme mà chưa chạy
-- scripts/link-dotfiles.sh) => viền lệch màu quanh màn hình. Hỏi nền terminal (OSC 11 ?) lúc khởi động;
-- lệch thì đặt nền terminal = nền Normal, trả lại (OSC 111) khi thoát / suspend / rời pane tmux.
-- Trong tmux: gửi qua passthrough tới Alacritty (allow-passthrough on, focus-events on ở tmux.conf).
local term_bg, applied

local function send(seq)
	if vim.env.TMUX then
		seq = "\27Ptmux;" .. seq:gsub("\27", "\27\27") .. "\27\\"
	end
	pcall(api.nvim_ui_send, seq)
end

local function normal_bg()
	local bg = api.nvim_get_hl(0, { name = "Normal", link = false }).bg
	return bg and ("#%06x"):format(bg)
end

local function term_reset()
	if applied then
		send("\27]111\7")
		applied = false
	end
end

local function term_apply()
	local bg = normal_bg()
	if not term_bg or not bg or bg == term_bg then
		return term_reset()
	end
	send("\27]11;" .. bg .. "\7")
	applied = true
end

do
	local group = api.nvim_create_augroup("user_term_bg", { clear = true })
	api.nvim_create_autocmd("TermResponse", {
		group = group,
		callback = function(ev)
			local r, g, b = (ev.data.sequence or ""):match("^\27%]11;rgb:(%x+)/(%x+)/(%x+)")
			if not r then
				return
			end
			-- rgb:rrrr/gggg/bbbb (16 bit/kênh) hoặc rr/gg/bb => lấy 2 chữ số hex đầu
			term_bg = ("#%s%s%s"):format(r:sub(1, 2), g:sub(1, 2), b:sub(1, 2)):lower()
			term_apply()
			return true
		end,
	})
	api.nvim_create_autocmd("UIEnter", {
		group = group,
		once = true,
		-- Hỏi thẳng (không qua passthrough): tmux trả lời bằng nền nó biết của terminal ngoài
		callback = function() pcall(api.nvim_ui_send, "\27]11;?\7") end,
	})
	api.nvim_create_autocmd({ "ColorScheme", "FocusGained", "VimResume" }, { group = group, callback = term_apply })
	api.nvim_create_autocmd({ "VimLeavePre", "VimSuspend", "FocusLost" }, { group = group, callback = term_reset })
end

-- ─── Tiêu đề float LSP ───────────────────────────────────────────────────────
-- Cùng kiểu " Diagnostics " (config/diagnostic.lua): chữ accent trên viền phẳng. K mặc định gọi
-- vim.lsp.buf.hover() lúc bấm => bọc hàm là đủ, không cần map lại. Gọi kèm title riêng vẫn được.
-- Signature: blink.cmp tự vẽ (plugins/blink.lua) => không bọc signature_help.
local hover = vim.lsp.buf.hover
vim.lsp.buf.hover = function(opts)
	return hover(vim.tbl_extend("keep", opts or {}, { title = { { " Hover ", "FloatTitle" } }, title_pos = "left" }))
end

-- ─── Zen ─────────────────────────────────────────────────────────────────────
-- Tab mới chứa buffer hiện tại, hai cửa sổ đệm trống hai bên => đóng tab là về layout cũ.
-- Rộng: textwidth + 4 nếu có, không thì 90 cột. Đệm không nhận focus (vào là bị đẩy về giữa).
local zen -- { tab, main, pads = { left, right } }
local zen_group = api.nvim_create_augroup("user_zen", { clear = true })

local function zen_width()
	local tw = vim.bo[api.nvim_win_get_buf(zen.main)].textwidth
	return tw > 0 and tw + 4 or 90
end

local function zen_layout()
	if not zen or not api.nvim_win_is_valid(zen.main) then
		return
	end
	local side = math.floor((vim.o.columns - zen_width()) / 2)
	for _, pad in ipairs(zen.pads) do
		if api.nvim_win_is_valid(pad) then
			api.nvim_win_set_width(pad, math.max(side, 1))
		end
	end
end

local function zen_close()
	if not zen then
		return
	end
	local tab = zen.tab
	zen = nil
	api.nvim_clear_autocmds({ group = zen_group })
	if api.nvim_tabpage_is_valid(tab) and #api.nvim_list_tabpages() > 1 then
		vim.cmd.tabclose(api.nvim_tabpage_get_number(tab))
	end
end

local function zen_pad(main, dir)
	local buf = api.nvim_create_buf(false, true)
	vim.bo[buf].bufhidden = "wipe"
	vim.bo[buf].filetype = "zenpad"
	local win = api.nvim_open_win(buf, false, { split = dir, win = main, width = 1 })
	local wo = vim.wo[win][0]
	wo.number, wo.relativenumber, wo.cursorline, wo.list = false, false, false, false
	wo.signcolumn, wo.statuscolumn, wo.foldcolumn, wo.winbar = "no", "", "0", ""
	wo.fillchars = "eob: ,vert: ,horiz: ,horizup: ,horizdown: ,vertleft: ,vertright: ,verthoriz: "
	wo.winfixwidth = true
	wo.winhighlight = "WinSeparator:Normal"
	return win
end

function M.zen()
	if zen then
		return zen_close()
	end
	vim.cmd("tab split")
	local main = api.nvim_get_current_win()
	zen = { tab = api.nvim_get_current_tabpage(), main = main }
	zen.pads = { zen_pad(main, "left"), zen_pad(main, "right") }
	local wo = vim.wo[main]
	wo.number, wo.relativenumber = false, false
	wo.signcolumn, wo.statuscolumn = "no", ""
	wo.winhighlight = "WinSeparator:Normal"
	-- Vạch dọc giữa main và đệm phải do main vẽ => ẩn luôn ở main
	local fc = vim.go.fillchars:gsub("vert:[^,]*", ""):gsub(",,+", ","):gsub("^,", ""):gsub(",$", "")
	wo.fillchars = (fc ~= "" and fc .. "," or "") .. "vert: "
	zen_layout()
	-- Sau lượt update đã schedule của plugins/mini-tabline.lua (TabNew) => tab zen không có tabline
	vim.schedule(function() vim.o.showtabline = 0 end)

	api.nvim_create_autocmd("WinEnter", {
		group = zen_group,
		callback = function()
			local win = api.nvim_get_current_win()
			if zen and vim.tbl_contains(zen.pads, win) and api.nvim_win_is_valid(zen.main) then
				vim.schedule(function() pcall(api.nvim_set_current_win, zen.main) end)
			end
		end,
	})
	api.nvim_create_autocmd("WinClosed", {
		group = zen_group,
		callback = function(ev)
			if zen and tonumber(ev.match) == zen.main then
				vim.schedule(zen_close)
			end
		end,
	})
	api.nvim_create_autocmd("VimResized", { group = zen_group, callback = zen_layout })
	api.nvim_create_autocmd({ "TabEnter", "TabLeave" }, {
		group = zen_group,
		callback = function(ev)
			if zen and api.nvim_get_current_tabpage() == zen.tab then
				vim.o.showtabline = ev.event == "TabEnter" and 0 or 2
			end
		end,
	})
end

vim.keymap.set("n", "<leader>uz", M.zen, { desc = "Toggle zen" })

return M
