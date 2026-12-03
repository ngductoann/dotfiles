-- Vạch thụt lề "│" ở mọi cấp, native (không plugin): 'listchars' leadmultispace = "│" + (shiftwidth - 1) dấu cách,
-- đặt :setlocal theo từng cửa sổ vì shiftwidth là của buffer. Tab đã có vạch sẵn (tab:│ ở options.lua).
-- Giới hạn: dòng trống không có vạch (listchars chỉ vẽ trên ký tự có thật).
-- Scope của khối đang đứng ("╎"): mini.indentscope (plugins/mini-indentscope.lua), vẽ đè lên vạch ở cột của nó.
-- <leader>ug bật/tắt cả hai. Màu: Whitespace (lua/theme/groups/editor.lua).
local M = {}

vim.g.indent_guides = true

local function apply(win)
	local buf = vim.api.nvim_win_get_buf(win)
	local lcs = vim.go.listchars
	if vim.g.indent_guides and vim.bo[buf].buftype == "" then
		local sw = vim.api.nvim_win_call(win, vim.fn.shiftwidth) -- 0 => theo tabstop
		lcs = lcs .. ",leadmultispace:│" .. string.rep(" ", sw - 1)
	end
	vim.wo[win][0].listchars = lcs
end

function M.refresh(buf)
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		if not buf or vim.api.nvim_win_get_buf(win) == buf then
			apply(win)
		end
	end
end

local group = vim.api.nvim_create_augroup("user_indent", { clear = true })
vim.api.nvim_create_autocmd({ "BufWinEnter", "FileType" }, {
	group = group,
	callback = function(ev) M.refresh(ev.buf) end,
})
vim.api.nvim_create_autocmd("OptionSet", {
	group = group,
	pattern = { "shiftwidth", "tabstop", "buftype" },
	callback = function() M.refresh(vim.api.nvim_get_current_buf()) end,
})

return M
