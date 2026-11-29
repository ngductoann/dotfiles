-- Session theo thư mục làm việc (mini.sessions), lưu ở stdpath("data")/session
-- Tự ghi lại session khi thoát nếu đã lưu/mở session đó trước.
local M = {}

local function name() return (vim.fn.getcwd():gsub("[/\\:]", "_")) .. ".vim" end

function M.setup()
	if not _G.MiniSessions then
		vim.fn.mkdir(vim.fn.stdpath("data") .. "/session", "p")
		require("mini.sessions").setup({ autoread = false, autowrite = true, verbose = { write = false } })
	end
end

function M.save()
	M.setup()
	MiniSessions.write(name())
	vim.notify("Đã lưu session: " .. vim.fn.fnamemodify(vim.fn.getcwd(), ":~"))
end

function M.load()
	M.setup()
	if MiniSessions.detected[name()] then
		MiniSessions.read(name())
	else
		vim.notify("Chưa có session cho " .. vim.fn.fnamemodify(vim.fn.getcwd(), ":~"), vim.log.levels.WARN)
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
		vim.notify("Đã xoá session")
	end
end

return M
