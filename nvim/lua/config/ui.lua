-- Chi tiết giao diện nhỏ, không plugin. Màu: theme gốc (lua/theme/groups/), UserFoldCount ở lua/theme/highlights.lua.
--   foldtext     dòng fold: dòng đầu giữ màu Tree-sitter + chip "⋯ 24 lines"
--   hlsearch     tự tắt khi con trỏ rời kết quả tìm, bật lại khi / ? n N * #
--   nền terminal (padding quanh nvim) đổi theo nền colorscheme khi hai màu lệch
--   float title  hover có tiêu đề như diagnostic float
local M = {}
local api = vim.api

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
-- Terminal (Ghostty, Alacritty) vẽ padding bằng nền của chính nó: nvim nền khác (đổi :colorscheme mà chưa chạy
-- scripts/link-dotfiles.sh) => viền lệch màu quanh màn hình. Hỏi nền terminal (OSC 11 ?) lúc khởi động;
-- lệch thì đặt nền terminal = nền Normal, trả lại (OSC 111) khi thoát / suspend / rời pane tmux.
-- Trong tmux: gửi qua passthrough tới terminal ngoài (allow-passthrough on, focus-events on ở tmux.conf).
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
-- Cùng kiểu tiêu đề khối chéo "Diagnostics" (config/diagnostic.lua, util.title), như pane title tmux. K mặc định gọi
-- vim.lsp.buf.hover() lúc bấm => bọc hàm là đủ, không cần map lại. Gọi kèm title riêng vẫn được.
-- Signature: blink.cmp tự vẽ (plugins/blink.lua) => không bọc signature_help.
-- Bọc ở LspAttach đầu tiên: chạm vim.lsp.buf lúc khởi động sẽ nạp cả vim.lsp (~1.5ms) dù chưa mở file.
api.nvim_create_autocmd("LspAttach", {
	once = true,
	callback = function()
		local util = require("config.util")
		local hover = vim.lsp.buf.hover
		vim.lsp.buf.hover = function(opts)
			return hover(vim.tbl_extend("keep", opts or {}, {
				title = util.title("Hover"),
				title_pos = "left",
				max_width = util.FLOAT.max_width,
				max_height = util.FLOAT.max_height,
			}))
		end
	end,
})

return M
