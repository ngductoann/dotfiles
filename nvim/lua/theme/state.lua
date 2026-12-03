-- Lựa chọn hiện tại của máy này (theme, độ đục), NGOÀI repo => đổi theme / opacity không tạo git diff:
--   ${XDG_STATE_HOME:-~/.local/state}/dotfiles/theme     tên theme base46 (scripts/themes.lua <tên> ghi)
--   ${XDG_STATE_HOME:-~/.local/state}/dotfiles/opacity   1.0 = đục, < 1 = trong suốt (scripts/opacity.sh ghi)
-- Lua thuần (không cần nvconfig): lua/chadrc.lua và scripts/themes.lua cùng dùng. Shell đọc thẳng file.
local M = {}

M.DEFAULT_THEME = "kanagawa"

M.dir = (vim.env.XDG_STATE_HOME or vim.fn.expand("~/.local/state")) .. "/dotfiles"

local function read(name)
	local f = io.open(M.dir .. "/" .. name)
	if not f then
		return nil
	end
	local s = vim.trim(f:read("a"))
	f:close()
	return s ~= "" and s or nil
end

function M.write(name, value)
	vim.fn.mkdir(M.dir, "p")
	local f = assert(io.open(M.dir .. "/" .. name, "w"))
	f:write(value, "\n")
	f:close()
end

function M.theme() return read("theme") or M.DEFAULT_THEME end

function M.opacity() return tonumber(read("opacity")) or 1 end

function M.transparent() return M.opacity() < 1 end

return M
