-- Start screen tối giản, khối trái căn giữa màn hình:
--
--   ███╗   ██╗██╗   ██╗...              ← ASCII art, gradient accent → hint theo dòng (MiniStarterArt1..6)
--                                          màn hình thấp/hẹp => bản 3 dòng, quá nhỏ => bỏ art
--   N V I M                              ← tên project giãn chữ (MiniStarterTitle)
--   ~/.config/nvim  ·   main            ← đường dẫn + branch (MiniStarterHeader)
--
--   Actions                              ← section màu accent
--     Find file                          ← chữ đầu = phím tắt (unique prefix của mini.starter, màu accent)
--     Recent files · Grep text · Session restore (chỉ khi có session cwd) · Config · New file · Quit
--
--   Recent                               ← file gần đây TRONG cwd, phím 1–5
--     1  ui.lua  lua/config              ← thư mục mờ phía sau
--
--   0.13.0  ·  18 ms                     ← footer mờ: phiên bản nvim + thời gian tới VimEnter
--
-- Gõ chữ/số => chọn ngay (evaluate_single). j/k di chuyển, <CR> mở. Màu ở lua/theme/highlights.lua.
local starter = require("mini.starter")
local function item(name, action, section) return { name = name, action = action, section = section } end

local function first_line(path)
	local f = io.open(path)
	if not f then
		return nil
	end
	local line = f:read("*l")
	f:close()
	return line
end

-- Branch đọc thẳng từ .git/HEAD (không spawn git lúc startup); worktree/submodule: .git là file "gitdir: ..."
local function git_branch(cwd)
	local dotgit = vim.fs.find(".git", { path = cwd, upward = true })[1]
	if not dotgit then
		return nil
	end
	if vim.fn.isdirectory(dotgit) == 0 then
		local gitdir = (first_line(dotgit) or ""):match("^gitdir:%s*(.+)$")
		if not gitdir then
			return nil
		end
		dotgit = gitdir:sub(1, 1) == "/" and gitdir or vim.fs.normalize(vim.fs.joinpath(vim.fs.dirname(dotgit), gitdir))
	end
	local head = first_line(dotgit .. "/HEAD")
	if not head then
		return nil
	end
	return head:match("^ref: refs/heads/(.+)$") or head:sub(1, 7)
end

-- Tên ngắn thì giãn chữ in hoa ("N V I M"), dài thì giữ nguyên cho khỏi tràn
local function title(name)
	if vim.fn.strchars(name) > 14 then
		return name
	end
	return table.concat(vim.fn.split(name:upper(), "\\zs"), " ")
end

-- Logo "NVIM": bản lớn (kiểu ANSI Shadow) và bản gọn (nét box-drawing). Chọn theo kích thước lúc vẽ
-- (refresh lại khi VimResized), cần chừa chỗ cho ~20 dòng menu bên dưới.
local ART = {
	large = {
		"███╗   ██╗██╗   ██╗██╗███╗   ███╗",
		"████╗  ██║██║   ██║██║████╗ ████║",
		"██╔██╗ ██║██║   ██║██║██╔████╔██║",
		"██║╚██╗██║╚██╗ ██╔╝██║██║╚██╔╝██║",
		"██║ ╚████║ ╚████╔╝ ██║██║ ╚═╝ ██║",
		"╚═╝  ╚═══╝  ╚═══╝  ╚═╝╚═╝     ╚═╝",
	},
	small = {
		"┏┓╻╻ ╻╻┏┳┓",
		"┃┗┫┃┏┛┃┃┃┃",
		"╹ ╹┗┛ ╹╹ ╹",
	},
}
local art_lines = 0 -- số dòng art của lần vẽ hiện tại (hook decorate tô màu theo đó)

local function pick_art()
	if vim.o.lines >= 36 and vim.o.columns >= 50 then
		return ART.large
	elseif vim.o.lines >= 28 then
		return ART.small
	end
	return {}
end

local function header()
	local cwd = vim.fn.getcwd()
	local branch = git_branch(cwd)
	local sub = vim.fn.fnamemodify(cwd, ":~") .. (branch and ("  ·   " .. branch) or "")
	local art = pick_art()
	art_lines = #art
	local lines = { unpack(art) }
	if #art > 0 then
		lines[#lines + 1] = ""
	end
	vim.list_extend(lines, { title(vim.fn.fnamemodify(cwd, ":t")), sub })
	return table.concat(lines, "\n")
end

local function footer()
	local v = vim.version()
	local ms = vim.g.user_startup_ms
	return ("%d.%d.%d"):format(v.major, v.minor, v.patch) .. (ms and ("  ·  %d ms"):format(ms) or "")
end

local function act(name, action) return item(name, action, "Actions") end
local function actions()
	local list = {
		act("Find file", "lua require('config.pick').builtin.files()"),
		act("Recent files", "lua require('config.pick').extra.oldfiles()"),
		act("Grep text", "lua require('config.pick').grep_live()"),
	}
	if require("config.session").exists() then
		list[#list + 1] = act("Session restore", "lua require('config.session').load()")
	end
	vim.list_extend(list, {
		act("Config", "lua require('config.pick').builtin.files({}, { source = { cwd = vim.fn.stdpath('config') } })"),
		act("New file", "ene | startinsert"),
		act("Quit", "qa"),
	})
	return list
end

-- File gần đây trong cwd (từ shada), tên "1  ui.lua"; thư mục tương đối vẽ sau (hook bên dưới, qua item._dir)
local function recent()
	local cwd = vim.fn.getcwd() .. "/"
	local list = {}
	for _, path in ipairs(vim.v.oldfiles) do
		if #list == 5 then
			break
		end
		if vim.startswith(path, cwd) and vim.uv.fs_stat(path) then
			local rel = path:sub(#cwd + 1)
			local dir = vim.fs.dirname(rel)
			list[#list + 1] = {
				name = ("%d  %s"):format(#list + 1, vim.fs.basename(rel)),
				action = "edit " .. vim.fn.fnameescape(path),
				section = "Recent",
				_dir = dir ~= "." and dir or nil,
			}
		end
	end
	return list
end

-- Biến buffer + j/k cho buffer starter. Không dùng FileType: mini.starter đặt filetype bằng `noautocmd`;
-- MiniStarterOpened thì bị schedule lúc startup (buffer hiện tại có thể không còn là starter). Hook nhận
-- đúng buf_id mỗi lần refresh => đặt ở đây (lặp lại vô hại).
local function buffer_setup(content, buf)
	vim.b[buf].ministatusline_disable = true
	-- Item thụt 2 ô (bullet) => indentscope tưởng là một scope
	vim.b[buf].miniindentscope_disable = true
	local move = function(dir)
		return function() starter.update_current_item(dir, buf) end
	end
	vim.keymap.set("n", "j", move("next"), { buffer = buf, nowait = true })
	vim.keymap.set("n", "k", move("prev"), { buffer = buf, nowait = true })
	return content
end

local function line_width(line)
	local w = 0
	for _, unit in ipairs(line) do
		w = w + vim.api.nvim_strwidth(unit.string)
	end
	return w
end

-- Header: art tô gradient theo dòng, dòng sau art = tiêu đề. Thư mục mờ sau tên file gần đây.
-- Art rộng hơn menu => căn giữa header/footer từng dòng và đẩy cả khối menu vào giữa theo art
-- (aligning chạy sau chỉ căn khối trái, không căn từng dòng).
local function decorate(content)
	local header_i, art_w, body_w = 0, 0, 0
	for _, line in ipairs(content) do
		local kind = line[1] and line[1].type
		for i = #line, 1, -1 do
			local unit = line[i]
			if unit.type == "item" and unit.item._dir then
				table.insert(line, i + 1, { string = "  " .. unit.item._dir, hl = "MiniStarterDir", type = "empty" })
			end
		end
		if kind == "header" then
			header_i = header_i + 1
			local unit = line[1]
			if header_i <= art_lines then
				unit.hl = "MiniStarterArt" .. math.ceil(header_i * 6 / art_lines)
				art_w = math.max(art_w, line_width(line))
			elseif header_i == art_lines + (art_lines > 0 and 2 or 1) then
				unit.hl = "MiniStarterTitle"
			end
		elseif kind ~= "footer" then
			body_w = math.max(body_w, line_width(line))
		end
	end
	if art_w == 0 then
		return content
	end
	local width = math.max(art_w, body_w)
	local body_pad = math.floor((width - body_w) / 2)
	for _, line in ipairs(content) do
		local kind = line[1] and line[1].type
		local pad = body_pad
		if kind == "header" or kind == "footer" then
			pad = math.floor((width - line_width(line)) / 2)
		end
		if pad > 0 and #line > 0 then
			table.insert(line, 1, { string = (" "):rep(pad), type = "empty" })
		end
	end
	return content
end

local group = vim.api.nvim_create_augroup("user_starter", { clear = true })
vim.api.nvim_create_autocmd("VimEnter", {
	group = group,
	once = true,
	-- Trước khi starter vẽ footer (starter mở ở VimEnter, autocmd này đăng ký trước nên chạy trước)
	callback = function()
		if vim.g.user_start_ns then
			vim.g.user_startup_ms = math.floor((vim.uv.hrtime() - vim.g.user_start_ns) / 1e6 + 0.5)
		end
	end,
})

starter.setup({
	evaluate_single = true,
	header = header,
	footer = footer,
	items = { actions, recent },
	content_hooks = {
		starter.gen_hook.adding_bullet("  ", false),
		decorate,
		starter.gen_hook.aligning("center", "center"),
		buffer_setup,
	},
	silent = true,
})
