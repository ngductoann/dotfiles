-- Tabline buffer (mini.tabline): tên trùng tự thêm thư mục cha, tràn thì cuộn, click để chuyển.
-- Chỉ hiện khi >= 2 buffer listed hoặc >= 2 tab (1 file / starter => lấy lại 1 dòng).
-- Buffer hiện tại là khối nền sáng hơn + đậm (= window hiện tại của tmux), màu ở theme/highlights.lua (M.custom).
require("mini.tabline").setup({ tabpage_section = "right" })

local function update()
	local show = #vim.api.nvim_list_tabpages() > 1 or #vim.fn.getbufinfo({ buflisted = 1 }) > 1
	vim.o.showtabline = show and 2 or 0
end
update()
local group = vim.api.nvim_create_augroup("user_tabline", { clear = true })
-- schedule: lúc BufDelete buffer vẫn còn listed => đếm sau khi xoá xong
local opts = { group = group, callback = vim.schedule_wrap(update) }
vim.api.nvim_create_autocmd({ "BufAdd", "BufDelete", "TabNew", "TabClosed", "SessionLoadPost", "VimEnter" }, opts)
vim.api.nvim_create_autocmd("OptionSet", vim.tbl_extend("force", opts, { pattern = "buflisted" }))
