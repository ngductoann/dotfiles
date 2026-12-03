-- Session theo thư mục làm việc (mini.sessions), lưu ở stdpath("data")/session. Phím giống bản main:
--   <leader>qs lưu · ql mở lại · qS chọn · qd xoá. Đã lưu / mở session thì tự ghi lại khi thoát.
-- Starter có mục "Restore session" khi cwd đã có session (plugins/mini-starter.lua).
local map = vim.keymap.set

vim.fn.mkdir(vim.fn.stdpath("data") .. "/session", "p")
require("mini.sessions").setup({ autoread = false, autowrite = true, verbose = { write = false } })

local M = {}
function M.name() return (vim.fn.getcwd():gsub("[/\\:]", "_")) .. ".vim" end
function M.exists() return MiniSessions.detected[M.name()] ~= nil end
local function cwd() return vim.fn.fnamemodify(vim.fn.getcwd(), ":~") end

map("n", "<leader>qs", function()
	MiniSessions.write(M.name())
	vim.notify("Đã lưu session: " .. cwd())
end, { desc = "Save session (cwd)" })
map("n", "<leader>ql", function()
	if M.exists() then
		MiniSessions.read(M.name())
	else
		vim.notify("Chưa có session cho " .. cwd(), vim.log.levels.WARN)
	end
end, { desc = "Load session (cwd)" })
map("n", "<leader>qS", function() MiniSessions.select("read") end, { desc = "Select session" })
map("n", "<leader>qd", function()
	if M.exists() then
		MiniSessions.delete(M.name(), { force = true })
		vim.notify("Đã xoá session: " .. cwd())
	end
end, { desc = "Delete session (cwd)" })

return M
