-- Tabline buffer (mini.tabline): tên trùng tự thêm thư mục cha, tràn thì cuộn, click để chuyển.
-- Chỉ hiện khi >= 2 buffer listed hoặc >= 2 tab (1 file / starter => lấy lại 1 dòng).
-- Buffer hiện tại là khối nền sáng hơn + đậm (= window hiện tại của tmux), màu ở theme/highlights.lua (M.custom).
require("mini.tabline").setup({ tabpage_section = "right" })

local function should_show()
	if #vim.api.nvim_list_tabpages() > 1 then
		return true
	end
	local found = false
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if vim.bo[buf].buflisted then
			if found then
				return true
			end
			found = true
		end
	end
	return false
end

local function update()
	local value = should_show() and 2 or 0
	if vim.o.showtabline ~= value then
		vim.o.showtabline = value
	end
end
update()
local group = vim.api.nvim_create_augroup("user_tabline", { clear = true })
-- Lúc BufDelete buffer vẫn còn listed; gom các event liên tiếp rồi đếm một lần.
local pending = false
local function update_later()
	if pending then
		return
	end
	pending = true
	vim.schedule(function()
		pending = false
		update()
	end)
end
vim.api.nvim_create_autocmd({ "BufAdd", "BufDelete", "TabNew", "TabClosed", "SessionLoadPost", "VimEnter" }, {
	group = group,
	callback = update_later,
})
vim.api.nvim_create_autocmd("OptionSet", { group = group, pattern = "buflisted", callback = update_later })
