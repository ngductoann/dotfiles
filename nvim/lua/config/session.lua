-- Session theo thư mục làm việc (mini.sessions), lưu ở stdpath("data")/session
-- Tự ghi lại session khi thoát nếu đã lưu/mở session đó trước.
local M = {}

local dir = vim.fn.stdpath("data") .. "/session"
local function name() return (vim.fn.getcwd():gsub("[/\\:]", "_")) .. ".vim" end

-- Có session cho cwd chưa (không cần setup mini.sessions: dashboard gọi lúc khởi động)
function M.exists() return vim.uv.fs_stat(dir .. "/" .. name()) ~= nil end

function M.setup()
	if not _G.MiniSessions then
		vim.fn.mkdir(dir, "p")
		require("mini.sessions").setup({ autoread = false, autowrite = true, verbose = { write = false } })
	end
end

function M.save()
	M.setup()
	MiniSessions.write(name())
	Snacks.notify.info("Đã lưu: " .. vim.fn.fnamemodify(vim.fn.getcwd(), ":~"), { title = "Session" })
end

function M.load()
	M.setup()
	if MiniSessions.detected[name()] then
		MiniSessions.read(name())
	else
		Snacks.notify.warn("Chưa có session cho " .. vim.fn.fnamemodify(vim.fn.getcwd(), ":~"), { title = "Session" })
	end
end

function M.select()
	M.setup()
	MiniSessions.select("read")
end

function M.delete()
	M.setup()
	if MiniSessions.detected[name()] then
		MiniSessions.delete(name(), { force = true })
		Snacks.notify.info("Đã xoá", { title = "Session" })
	end
end

return M
