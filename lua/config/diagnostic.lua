-- Giao diện diagnostic: chỉ chữ, cùng ký hiệu E/W/I/H với statusline và quickfix (config/quickfix.lua).
--
--   12 E │ local x = foo     E  undefined global `foo`  +1      ← chỉ dòng có cursor
--   ^^ ^                    ^^^ chip nền nhạt theo mức, message màu nhạt, +n = số diagnostic khác cùng dòng
--   số dòng + sign chip tô theo mức
--
-- Float (<leader>cd, <C-w>d, khi nhảy ]d [d ]e [e): viền tròn, tiêu đề, mỗi mục "chip message  source(code)".
-- Màu: group Diagnostic{Sign,Num,Chip,FloatChip}* ở lua/theme/highlights.lua.
-- Virtual text tự vẽ (handler user_virtual_text) vì handler gốc tô prefix cùng màu với message => không làm chip được.
local M = {}
local api = vim.api

M.SEV = { "E", "W", "I", "H" } -- theo vim.diagnostic.severity (ERROR = 1 ... HINT = 4)
M.SEV_HL = { "Error", "Warn", "Info", "Hint" }

-- "lua_ls(211)": nguồn (bỏ dấu chấm cuối) + code. Dùng chung với quickfix.
function M.source_label(source, code)
	local s = source and tostring(source):gsub("%.$", "") or ""
	if code and code ~= "" then
		s = ("%s(%s)"):format(s, code)
	end
	return s
end

-- ─── Virtual text: chỉ dòng có cursor ─────────────────────────────────────────
local ns = api.nvim_create_namespace("user_diag_vt")
local store = {} -- buf -> namespace -> diagnostics (do handler nhận được, mỗi nguồn một namespace)
local index = {} -- buf -> lnum -> diagnostics (nặng nhất trước); dựng lại lười khi store đổi
local drawn = {} -- buf -> dòng đang vẽ (-1 = không dòng nào) => CursorMoved trong cùng dòng không vẽ lại

local function build_index(buf)
	local idx = {}
	for _, diags in pairs(store[buf]) do
		for _, d in ipairs(diags) do
			local l = idx[d.lnum] or {}
			l[#l + 1] = d
			idx[d.lnum] = l
		end
	end
	for _, l in pairs(idx) do
		table.sort(l, function(a, b) return a.severity < b.severity end)
	end
	index[buf] = idx
	return idx
end

local function render(buf, force)
	if not api.nvim_buf_is_valid(buf) then
		return
	end
	local win = api.nvim_get_current_win()
	local lnum = -1
	-- insert/replace: diagnostic chưa cập nhật (update_in_insert = false) => ẩn
	if api.nvim_win_get_buf(win) == buf and not api.nvim_get_mode().mode:find("^[iR]") then
		lnum = api.nvim_win_get_cursor(win)[1] - 1
	end
	if not force and drawn[buf] == lnum then
		return
	end
	drawn[buf] = lnum
	api.nvim_buf_clear_namespace(buf, ns, 0, -1)

	local line = store[buf] and (index[buf] or build_index(buf))[lnum]
	if not line then
		return
	end
	local d = line[1]
	local name = M.SEV_HL[d.severity]
	local chunks = {
		{ "  " },
		{ " " .. M.SEV[d.severity] .. " ", "DiagnosticChip" .. name },
		{ " " .. d.message:match("^[^\n]*"), "DiagnosticVirtualText" .. name },
	}
	if #line > 1 then
		chunks[#chunks + 1] = { "  +" .. (#line - 1), "DiagnosticVirtualTextMore" }
	end
	pcall(api.nvim_buf_set_extmark, buf, ns, lnum, 0, { virt_text = chunks, hl_mode = "combine", priority = 200 })
end

-- buf có thể là 0 (vim.diagnostic.set(ns, 0, ...)) => đổi ra số thật để khớp ev.buf của autocmd
local function resolve(buf) return buf == 0 and api.nvim_get_current_buf() or buf end

vim.diagnostic.handlers.user_virtual_text = {
	show = function(namespace, buf, diagnostics)
		buf = resolve(buf)
		store[buf] = store[buf] or {}
		store[buf][namespace] = diagnostics
		index[buf] = nil
		render(buf, true)
	end,
	hide = function(namespace, buf)
		buf = resolve(buf)
		if store[buf] then
			store[buf][namespace] = nil
			index[buf] = nil
		end
		render(buf, true)
	end,
}

local aug = api.nvim_create_augroup("user_diagnostic", { clear = true })
-- ModeChanged đã gồm vào/ra insert
api.nvim_create_autocmd({ "CursorMoved", "BufEnter", "ModeChanged" }, {
	group = aug,
	callback = function(ev)
		if store[ev.buf] then
			render(ev.buf)
		end
	end,
})
api.nvim_create_autocmd("BufWipeout", {
	group = aug,
	callback = function(ev)
		store[ev.buf], index[ev.buf], drawn[ev.buf] = nil, nil, nil
	end,
})

-- ─── Config ──────────────────────────────────────────────────────────────────
local numhl = {}
for i, name in ipairs(M.SEV_HL) do
	numhl[i] = "DiagnosticNum" .. name
end

vim.diagnostic.config({
	severity_sort = true,
	-- virtual_lines chèn/xoá dòng ảo mỗi lần di chuyển cursor => màn hình nhảy. Virtual text chỉ ở dòng cursor
	-- (handler user_virtual_text ở trên), xem đầy đủ bằng float.
	virtual_text = false,
	virtual_lines = false,
	user_virtual_text = true,
	-- Hint/info (unused, gợi ý style...) chỉ có sign, không gạch chân => code đỡ rối
	underline = { severity = { min = vim.diagnostic.severity.WARN } },
	update_in_insert = false,
	float = {
		border = "solid",
		title = { { " Diagnostics ", "DiagnosticFloatTitle" } },
		title_pos = "left",
		header = "",
		source = false,
		-- Prefix chỉ có một màu => chip " E " rồi khoảng trắng nằm ở đầu message (dòng tiếp theo thụt theo)
		prefix = function(d) return " " .. M.SEV[d.severity] .. " ", "DiagnosticFloatChip" .. M.SEV_HL[d.severity] end,
		format = function(d) return " " .. d.message:gsub("\n", "\n ") end,
		suffix = function(d)
			local src = M.source_label(d.source, d.code)
			return src ~= "" and "  " .. src or "", "DiagnosticFloatSource"
		end,
	},
	-- Nhảy diagnostic (]d [d ]D [D mặc định + ]e [e ở config/keymaps.lua) => mở float tại cursor
	jump = { on_jump = function(_, buf) vim.diagnostic.open_float({ bufnr = buf, scope = "cursor", focus = false }) end },
	signs = { text = M.SEV, numhl = numhl },
})

return M
