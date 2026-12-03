-- Màn hình khởi động (nvim không kèm file):
--   N E O V I M / thư mục hiện tại · Actions (gõ chữ đầu; có "Restore session" khi cwd đã lưu session)
--   · Recent: 5 file gần đây trong cwd (gõ số để mở)
--   · footer: số plugin + thời gian khởi động. Màu: MiniStarter* trong theme/init.lua
local starter = require("mini.starter")

local function action(name, fn) return { name = name, action = fn, section = "Actions" } end
-- File gần đây trong cwd: tên file + thư mục chứa nó (tương đối) để phân biệt file trùng tên
local recent = starter.sections.recent_files(5, true, function(path)
	local dir = vim.fn.fnamemodify(path, ":~:.:h")
	return dir == "." and "" or ("  " .. dir)
end)
local function recent_files()
	local items = recent()
	for _, it in ipairs(items) do
		it.section = "Recent"
	end
	return items
end

-- Chỉ có khi cwd đã lưu session (plugins/mini-sessions.lua)
local function restore_session()
	local session = require("plugins.mini-sessions")
	return session.exists() and { action("Restore session", function() MiniSessions.read(session.name()) end) } or {}
end

local startup_ms
starter.setup({
	header = function() return "N E O V I M\n" .. vim.fn.fnamemodify(vim.fn.getcwd(), ":~") end,
	items = {
		restore_session,
		action("Find files", function() MiniPick.builtin.files() end),
		action("Grep", function() MiniPick.builtin.grep_live() end),
		action("Explorer", "Oil"), -- :Oil (nạp oil nếu chưa, plugins/oil.lua)
		action("New file", "enew"),
		action("Update plugins", function() vim.pack.update() end),
		action("Quit", "qall"),
		recent_files,
	},
	content_hooks = {
		starter.gen_hook.adding_bullet("▏ ", false),
		starter.gen_hook.indexing("all", { "Actions" }),
		starter.gen_hook.aligning("center", "center"),
	},
	footer = function()
		startup_ms = startup_ms or (vim.uv.hrtime() - (vim.g.start_ns or vim.uv.hrtime())) / 1e6
		local n = #vim.tbl_filter(function(p) return p.active end, vim.pack.get())
		return ("%d plugins · %d ms"):format(n, startup_ms)
	end,
})
