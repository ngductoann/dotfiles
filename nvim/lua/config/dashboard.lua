-- Start screen (snacks.dashboard, setup ở plugins/snacks.lua), khối giữa màn hình:
--
--   ███╗   ██╗██╗   ██╗...              ← ASCII art, gradient theo dòng (SnacksDashboardArt1..6)
--                                          màn hình thấp/hẹp => bản 3 dòng, quá nhỏ => bỏ art
--   N V I M                              ← tên project giãn chữ (SnacksDashboardProject)
--   ~/.config/nvim  │  GIT main          ← đường dẫn mờ + NHÃN mờ + giá trị, như statusline/tmux
--
--   ACTIONS                              ← section = NHÃN in hoa (như CPU/MEM của tmux)
--       Find file                    f  ← phím tắt bên phải (SnacksDashboardKey)
--     Recent files · Grep text · Session restore (chỉ khi có session cwd) · Config · New file · Quit
--
--   RECENT                               ← file gần đây TRONG cwd, phím 1–5
--     󰢱  ui.lua  lua/config           1  ← thư mục mờ phía sau
--
--   NVIM 0.13.0  │  BOOT 18 ms           ← footer: NHÃN mờ + giá trị, phiên bản nvim + thời gian tới VimEnter
--
-- Bấm phím => chạy ngay. j/k (mũi tên) nhảy giữa các mục, <CR> mở. Màu: SnacksDashboard* của theme gốc / mặc định
-- snacks, phần tự thêm (Art/Project/Label/Value/Sep) ở lua/theme/highlights.lua. Icon actions = bộ mặc định của snacks.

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
local function spaced(name)
	if vim.fn.strchars(name) > 14 then
		return name
	end
	return table.concat(vim.fn.split(name:upper(), "\\zs"), " ")
end

-- Logo "NVIM": bản lớn (kiểu ANSI Shadow) và bản gọn (nét box-drawing). Chọn theo kích thước lúc vẽ
-- (snacks vẽ lại khi resize), cần chừa chỗ cho ~20 dòng menu bên dưới.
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

local function pick_art()
	if vim.o.lines >= 36 and vim.o.columns >= 50 then
		return ART.large
	elseif vim.o.lines >= 28 then
		return ART.small
	end
	return {}
end

-- Dòng kiểu statusline: NHÃN in hoa mờ, "│" mờ, còn lại = giá trị. first_hl: màu cho token đầu (đường dẫn).
local function label_line(text, first_hl)
	local out, first = {}, true
	for space, word in text:gmatch("(%s*)(%S*)") do
		if space ~= "" then
			out[#out + 1] = { space }
		end
		if word ~= "" then
			local hl = (first and first_hl)
				or (word == "│" and "SnacksDashboardSep")
				or (word:find("^%u+$") and "SnacksDashboardLabel")
				or "SnacksDashboardValue"
			out[#out + 1] = { word, hl = hl }
			first = false
		end
	end
	return { text = out, align = "center" }
end

local function header()
	local cwd = vim.fn.getcwd()
	local branch = git_branch(cwd)
	local items = {}
	local art = pick_art()
	for i, line in ipairs(art) do
		items[#items + 1] = { text = { { line, hl = "SnacksDashboardArt" .. math.ceil(i * 6 / #art) } }, align = "center" }
	end
	if #art > 0 then
		items[#items].padding = 1
	end
	items[#items + 1] = { text = { { spaced(vim.fn.fnamemodify(cwd, ":t")), hl = "SnacksDashboardProject" } }, align = "center" }
	local sub = label_line(vim.fn.fnamemodify(cwd, ":~") .. (branch and ("  │  GIT " .. branch) or ""), "SnacksDashboardDir")
	sub.padding = 1
	items[#items + 1] = sub
	return items
end

-- Nhãn section + các mục thụt 2 ô bên dưới, cách section sau 1 dòng trống
local function section(name, items)
	items.indent = 2
	items[#items].padding = 1
	return { { text = { { name, hl = "SnacksDashboardLabel" } } }, items }
end

local function actions()
	local P = function(source, opts)
		return function() Snacks.picker.pick(source, opts) end
	end
	local list = {
		{ icon = "\u{f002}", desc = "Find file", key = "f", action = P("files") },
		{ icon = "\u{f0c5}", desc = "Recent files", key = "r", action = P("recent") },
		{ icon = "\u{f022}", desc = "Grep text", key = "/", action = P("grep") },
	}
	if require("config.session").exists() then
		list[#list + 1] =
			{ icon = "\u{e348}", desc = "Session restore", key = "s", action = function() require("config.session").load() end }
	end
	vim.list_extend(list, {
		{ icon = "\u{f423}", desc = "Config", key = "c", action = P("files", { cwd = vim.fn.stdpath("config") }) },
		{ icon = "\u{f15b}", desc = "New file", key = "n", action = ":ene | startinsert" },
		{ icon = "\u{f426}", desc = "Quit", key = "q", action = ":qa" },
	})
	return section("ACTIONS", list)
end

-- File gần đây trong cwd (từ shada), phím 1–5; tên file trước, thư mục tương đối mờ phía sau (formats.file bên dưới)
local function recent()
	local files = Snacks.dashboard.sections.recent_files({ cwd = true, limit = 5 })()
	if #files == 0 then
		return nil
	end
	return section("RECENT", files)
end

local function footer()
	-- Đọc từ :version: vim.version() gọi api_info (~1ms, ngay lúc mở dashboard)
	local version = vim.fn.execute("version"):match("NVIM v(%d+%.%d+%.%d+)") or "?"
	local ms = vim.g.user_startup_ms
	return label_line("NVIM " .. version .. (ms and ("  │  BOOT %d ms"):format(ms) or ""))
end

vim.api.nvim_create_autocmd("VimEnter", {
	group = vim.api.nvim_create_augroup("user_dashboard", { clear = true }),
	once = true,
	-- Mốc thời gian khởi động cho footer (dashboard vẽ ở UIEnter, sau VimEnter)
	callback = function()
		if vim.g.user_start_ns then
			vim.g.user_startup_ms = math.floor((vim.uv.hrtime() - vim.g.user_start_ns) / 1e6 + 0.5)
		end
	end,
})

local width = 44
return {
	width = width,
	sections = { header, actions, recent, footer },
	formats = {
		-- "ui.lua  lua/config": tên file trước, thư mục (tương đối cwd) mờ phía sau, cắt bớt thư mục khi tràn
		file = function(item, ctx)
			local rel = vim.fs.relpath(vim.fn.getcwd(), item.file) or vim.fn.fnamemodify(item.file, ":~")
			local name, dir = vim.fs.basename(rel), vim.fs.dirname(rel)
			if dir == "." then
				return { { name, hl = "file" } }
			end
			local room = (ctx.width or width) - vim.api.nvim_strwidth(name) - 2
			if vim.api.nvim_strwidth(dir) > room then
				dir = vim.fn.pathshorten(dir)
			end
			if vim.api.nvim_strwidth(dir) > room then
				dir = room > 1 and "…" .. vim.fn.strcharpart(dir, vim.fn.strchars(dir) - room + 1) or ""
			end
			return { { name, hl = "file" }, { dir ~= "" and "  " .. dir or "", hl = "dir" } }
		end,
	},
}
