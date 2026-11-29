-- Điều hướng symbol kiểu nvim-navbuddy, dùng lại cây documentSymbol của nvim-navic (plugins/navic.lua).
-- Float góc trên phải, 2 cột chung viền (viền/tiêu đề như mini.pick):
--   ╭─  Class B ─────┬ 󰊕 Class B ───────────────╮
--   │   Class A     │ 󰊕 method_x            2 › │
--   │   Class B     │ 󰊕 method_y                │
--   ╰────────────────┴──── h/l level  ⏎ jump  q quit ╯
--   trái = cấp cha (nhánh đang đi tô nhạt) · phải = cấp hiện tại (focus, có con thì "số ›", l để vào)
-- Mọi chuyển động trong cột phải (j/k, count, /, gg, chuột) => xem trước ngay ở cửa sổ gốc (con trỏ + tô scope).
-- Phím: h/l ra/vào cấp, <CR>/o nhảy, V chọn scope, y yank, c comment, r rename, q/<Esc> huỷ (về chỗ cũ).
-- Màu Navbuddy* ở theme/highlights.lua.
local api = vim.api
local M = {}
local ns = api.nvim_create_namespace("user_navbuddy")
local ICONS = require("config.util").KIND_ICONS
local CHEVRON = "\u{eab6}" -- như separator breadcrumb winbar
local HINTS =
	{ { "h/l", "level" }, { "⏎", "jump" }, { "V", "select" }, { "y", "yank" }, { "c", "comment" }, { "r", "rename" }, { "q", "quit" } }
-- Viền phẳng (dấu cách cùng nền float) như mini.pick; chỉ giữ một vạch │ mờ ngăn 2 cột
-- (cạnh phải cột trái), cột phải bỏ cạnh trái để dùng chung vạch đó.
local BORDERS = {
	{ " ", " ", " ", "│", " ", " ", " ", " " },
	{ "", " ", " ", " ", " ", " ", "", "" },
}
local WINHL =
	"Normal:NavbuddyNormal,FloatBorder:NavbuddyBorder,FloatTitle:NavbuddyTitle,CursorLine:NavbuddySelected,EndOfBuffer:NavbuddyNormal"
local LEFT, MID = 1, 2

local state -- nil khi đóng

local function lib() return require("nvim-navic.lib") end

local function has_children(node) return node.children ~= nil and #node.children > 0 end

local function kind_of(node) return lib().adapt_lsp_num_to_str(node.kind) end

local function scope_rows(node) -- 0-based, cuối bao gồm
	return node.scope.start.line - 1, node.scope["end"].line - 1
end

local function clean(name) return (name:gsub("%s*\n%s*", " ")) end

-- Cắt theo độ rộng hiển thị, thêm "…" khi bị cắt
local function truncate(str, width)
	if width <= 0 then
		return ""
	end
	if vim.fn.strdisplaywidth(str) <= width then
		return str
	end
	local out, n = "", vim.fn.strchars(str)
	for i = 0, n - 1 do
		local nxt = out .. vim.fn.strcharpart(str, i, 1)
		if vim.fn.strdisplaywidth(nxt) > width - 1 then
			break
		end
		out = nxt
	end
	return out .. "…"
end

local function file_label(buf)
	local name = vim.fs.basename(api.nvim_buf_get_name(buf))
	name = name ~= "" and name or "[No Name]"
	if _G.MiniIcons then
		local icon, hl = MiniIcons.get("file", name)
		return name, icon, hl
	end
	return name, ICONS.File, "NavbuddyTitle"
end

-- Icon + tên của một node (root => file), dùng cho tiêu đề
local function label(node)
	if node.is_root then
		return file_label(state.src_buf)
	end
	local kind = kind_of(node)
	return clean(node.name), ICONS[kind] or ICONS.Text, "NavicIcons" .. kind
end

local function set_title(i, node, muted)
	local win = state.wins[i]
	local title = ""
	if node then
		local name, icon, icon_hl = label(node)
		local room = api.nvim_win_get_width(win) - 6
		title = {
			{ " " },
			{ icon .. " ", icon_hl },
			{ truncate(name, room) .. " ", muted and "NavbuddyTitleMuted" or "NavbuddyTitle" },
		}
	end
	api.nvim_win_set_config(win, { title = title, title_pos = "left" })
end

-- Vẽ danh sách node vào buffer cột i. trail: dòng thuộc nhánh đang đi (tô nhạt)
local function render_list(i, nodes, trail)
	local buf, width = state.bufs[i], api.nvim_win_get_width(state.wins[i])
	local lines, rows = {}, {}
	for n, node in ipairs(nodes) do
		local kind = kind_of(node)
		local icon = ICONS[kind] or ICONS.Text
		local count = has_children(node) and #node.children or nil
		local suffix = count and (" " .. count .. " " .. CHEVRON .. " ") or " "
		local prefix = " " .. icon .. " "
		local name = truncate(clean(node.name), width - vim.fn.strdisplaywidth(prefix) - vim.fn.strdisplaywidth(suffix))
		lines[n] = prefix .. name
		rows[n] = { kind = kind, icon_len = #icon, count = count }
	end
	vim.bo[buf].modifiable = true
	api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	vim.bo[buf].modifiable = false
	api.nvim_buf_clear_namespace(buf, ns, 0, -1)
	for n, r in ipairs(rows) do
		api.nvim_buf_set_extmark(buf, ns, n - 1, 1, { end_col = 1 + r.icon_len, hl_group = "NavicIcons" .. r.kind })
		if r.count then
			api.nvim_buf_set_extmark(buf, ns, n - 1, 0, {
				virt_text = { { tostring(r.count) .. " ", "NavbuddyCount" }, { CHEVRON .. " ", "NavbuddyChevron" } },
				virt_text_pos = "right_align",
				hl_mode = "combine",
			})
		end
	end
	if trail then
		api.nvim_buf_set_extmark(buf, ns, trail - 1, 0, { line_hl_group = "NavbuddyTrail", priority = 10 })
	end
end

-- Cột trái khi đang ở cấp đầu: chỉ có file (root)
local function render_root(i)
	local buf = state.bufs[i]
	local name, icon, hl = file_label(state.src_buf)
	local width = api.nvim_win_get_width(state.wins[i])
	vim.bo[buf].modifiable = true
	api.nvim_buf_set_lines(buf, 0, -1, false, { " " .. icon .. " " .. truncate(name, width - 4) })
	vim.bo[buf].modifiable = false
	api.nvim_buf_clear_namespace(buf, ns, 0, -1)
	api.nvim_buf_set_extmark(buf, ns, 0, 1, { end_col = 1 + #icon, hl_group = hl })
	api.nvim_buf_set_extmark(buf, ns, 0, 0, { line_hl_group = "NavbuddyTrail", priority = 10 })
end

-- Xem trước ở cửa sổ gốc theo state.node: con trỏ tới tên + tô scope
local function refresh_preview()
	local s, node = state, state.node
	local sr, er = scope_rows(node)
	local name = node.name_range
	api.nvim_buf_clear_namespace(s.src_buf, ns, 0, -1)
	api.nvim_buf_set_extmark(
		s.src_buf,
		ns,
		sr,
		0,
		{ end_row = er + 1, hl_group = "NavbuddyScope", hl_eol = true, strict = false, priority = 50 }
	)
	api.nvim_buf_set_extmark(s.src_buf, ns, name.start.line - 1, name.start.character, {
		end_row = name["end"].line - 1,
		end_col = name["end"].character,
		hl_group = "NavbuddyName",
		strict = false,
		priority = 60,
	})
	pcall(api.nvim_win_set_cursor, s.src_win, { name.start.line, name.start.character })
	api.nvim_win_call(s.src_win, function() vim.cmd("normal! zz") end)
end

-- Vẽ lại 2 cột (khi đổi cấp) rồi xem trước
local function refresh(force)
	local s, node = state, state.node
	local parent = node.parent
	if force or s.shown_parent ~= parent then
		s.shown_parent = parent
		local grand = parent.parent
		if grand then
			render_list(LEFT, grand.children, parent.index)
			api.nvim_win_set_cursor(s.wins[LEFT], { parent.index, 0 })
		else
			render_root(LEFT)
		end
		set_title(LEFT, grand, true)
		render_list(MID, parent.children)
		set_title(MID, parent)
	end
	api.nvim_win_set_cursor(s.wins[MID], { node.index, 0 })
	refresh_preview()
end

-- Vị trí 2 cửa sổ, sát góc trên phải (chừa tabline). Cột phải không có cạnh trái => chỉ cộng 1 cột viền
local function layout()
	local tabline = vim.o.showtabline == 2 or (vim.o.showtabline == 1 and #api.nvim_list_tabpages() > 1)
	local top = tabline and 1 or 0
	local bottom = vim.o.lines - vim.o.cmdheight - (vim.o.laststatus > 0 and 1 or 0)
	local cols, rows = vim.o.columns, bottom - top
	local inner = math.max(24, math.min(cols - 5, math.max(60, math.floor(cols * 0.4)), 84))
	local height = math.max(3, math.min(rows - 2, math.max(10, math.floor(rows * 0.45))))
	local lw = math.floor(inner * 0.4)
	local mw = inner - lw
	local col = math.max(0, cols - (inner + 3) - 1)
	return {
		{ row = top, col = col, width = lw, height = height },
		{ row = top, col = col + lw + 2, width = mw, height = height },
	}
end

-- Footer gợi ý phím: bỏ bớt từ cuối (trừ "q quit") cho vừa cột phải (cột focus)
local function footer(width)
	for keep = #HINTS - 1, 0, -1 do
		local chunks, len = { { " ", "NavbuddyHint" } }, 1
		for i, h in ipairs(HINTS) do
			if i <= keep or i == #HINTS then
				table.insert(chunks, { h[1], "NavbuddyKey" })
				table.insert(chunks, { " " .. h[2] .. "  ", "NavbuddyHint" })
				len = len + vim.fn.strdisplaywidth(h[1] .. " " .. h[2] .. "  ")
			end
		end
		if len <= width - 2 or keep == 0 then
			return chunks
		end
	end
end

local function apply_layout(open)
	local s = state
	for i, pos in ipairs(layout()) do
		local cfg = vim.tbl_extend("force", pos, { relative = "editor" })
		if open then
			cfg = vim.tbl_extend("force", cfg, {
				style = "minimal",
				border = BORDERS[i],
				focusable = i == MID,
				zindex = 60,
				noautocmd = true,
			})
			s.wins[i] = api.nvim_open_win(s.bufs[i], i == MID, cfg)
		else
			api.nvim_win_set_config(s.wins[i], cfg)
		end
		if i == MID then
			api.nvim_win_set_config(s.wins[i], { footer = footer(pos.width), footer_pos = "right" })
		end
	end
end

local function win_opts(win, i)
	local wo = vim.wo[win]
	wo.winhighlight = WINHL
	wo.wrap, wo.list, wo.spell, wo.foldenable = false, false, false, false
	wo.cursorline = i == MID
	wo.scrolloff = 3
	wo.winbar, wo.statuscolumn, wo.signcolumn, wo.foldcolumn = "", "", "no", "0"
	wo.number, wo.relativenumber = false, false
	wo.fillchars = "eob: "
end

local function close(restore)
	local s = state
	if not s then
		return
	end
	state = nil
	pcall(api.nvim_del_augroup_by_id, s.group)
	for _, win in ipairs(s.wins) do
		pcall(api.nvim_win_close, win, true)
	end
	for _, buf in ipairs(s.bufs) do
		pcall(api.nvim_buf_delete, buf, { force = true })
	end
	if api.nvim_buf_is_valid(s.src_buf) then
		api.nvim_buf_clear_namespace(s.src_buf, ns, 0, -1)
	end
	if api.nvim_win_is_valid(s.src_win) then
		api.nvim_set_current_win(s.src_win)
		if restore then
			vim.fn.winrestview(s.view)
		end
	end
	return s
end

-- Đóng, về chỗ cũ rồi chạy fn(node) trong cửa sổ gốc
local function action(fn)
	return function()
		local node = state.node
		if close(true) then
			fn(node)
		end
	end
end

local actions = {
	jump = action(function(node)
		vim.cmd("normal! m'") -- vị trí cũ vào jumplist
		local name = node.name_range.start
		pcall(api.nvim_win_set_cursor, 0, { name.line, name.character })
		vim.cmd("normal! zvzz")
	end),
	select = action(function(node)
		local sr, er = scope_rows(node)
		vim.cmd("normal! m'")
		api.nvim_win_set_cursor(0, { sr + 1, 0 })
		vim.cmd("normal! V")
		pcall(api.nvim_win_set_cursor, 0, { er + 1, 0 })
	end),
	yank = action(function(node)
		local sr, er = scope_rows(node)
		vim.cmd(("%d,%dyank %s"):format(sr + 1, er + 1, vim.v.register)) -- TextYankPost => flash vùng yank
	end),
	comment = action(function(node)
		local sr, er = scope_rows(node)
		local view = vim.fn.winsaveview()
		vim.cmd.normal(("%dGV%dGgc"):format(sr + 1, er + 1)) -- gc dạng mapping (không bang)
		vim.fn.winrestview(view)
	end),
	rename = action(function(node)
		local name = node.name_range.start
		api.nvim_win_set_cursor(0, { name.line, name.character })
		vim.lsp.buf.rename()
	end),
}

local function go_parent()
	local node = state.node
	if not node.parent.is_root then
		state.last[node.parent] = node
		state.node = node.parent
		refresh()
	end
end

local function go_child()
	local node = state.node
	if has_children(node) then
		state.node = state.last[node] or node.children[1]
		refresh()
	end
end

-- Node bắt đầu: symbol trong cùng chứa con trỏ, không có thì symbol cấp đầu gần nhất phía trên.
-- Ghi nhớ cả nhánh để h rồi l quay lại đúng chỗ.
local function initial_node(buf, tree)
	lib().update_context(buf)
	local ctx = lib().get_context_data(buf) or {}
	local node = ctx[#ctx]
	if not node or node.is_root then
		local line = api.nvim_win_get_cursor(0)[1]
		node = tree.children[1]
		for _, child in ipairs(tree.children) do
			if child.scope.start.line <= line then
				node = child
			end
		end
	end
	local n = node
	while n.parent and not n.parent.is_root do
		state.last[n.parent] = n
		n = n.parent
	end
	return node
end

function M.open()
	if state then
		return
	end
	local buf, win = api.nvim_get_current_buf(), api.nvim_get_current_win()
	local tree = package.loaded["nvim-navic"] and lib().get_tree(buf)
	if not (tree and has_children(tree)) then
		vim.notify("Navbuddy: no symbols in this buffer (LSP not attached or no documentSymbol support)", vim.log.levels.WARN)
		return
	end

	state = { src_buf = buf, src_win = win, view = vim.fn.winsaveview(), last = {}, bufs = {}, wins = {} }
	state.node = initial_node(buf, tree)

	for i = LEFT, MID do
		local b = api.nvim_create_buf(false, true)
		vim.bo[b].bufhidden = "wipe"
		state.bufs[i] = b
	end
	apply_layout(true)
	for i, w in ipairs(state.wins) do
		win_opts(w, i)
	end

	local mid_buf = state.bufs[MID]
	local function map(keys, rhs)
		for _, lhs in ipairs(type(keys) == "table" and keys or { keys }) do
			vim.keymap.set("n", lhs, rhs, { buffer = mid_buf, nowait = true })
		end
	end
	map({ "h", "<Left>", "<BS>" }, go_parent)
	map({ "l", "<Right>" }, go_child)
	map({ "<CR>", "o" }, actions.jump)
	map({ "V", "v" }, actions.select)
	map("y", actions.yank)
	map("c", actions.comment)
	map("r", actions.rename)
	map({ "q", "<Esc>", "<C-c>" }, function() close(true) end)

	state.group = api.nvim_create_augroup("user_navbuddy", { clear = true })
	api.nvim_create_autocmd("CursorMoved", {
		group = state.group,
		buffer = mid_buf,
		callback = function()
			local s = state
			local node = s and s.node.parent.children[api.nvim_win_get_cursor(0)[1]]
			if node and node ~= s.node then
				s.node = node
				refresh_preview()
			end
		end,
	})
	-- Rời cột phải (<C-w>, chuột...) => huỷ
	api.nvim_create_autocmd("WinLeave", {
		group = state.group,
		buffer = mid_buf,
		callback = function()
			vim.schedule(function() close(true) end)
		end,
	})
	api.nvim_create_autocmd("VimResized", {
		group = state.group,
		callback = function()
			if state then
				apply_layout(false)
				refresh(true)
			end
		end,
	})

	refresh(true)
end

return M
