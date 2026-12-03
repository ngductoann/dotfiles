local group = vim.api.nvim_create_augroup("user", { clear = true })
local function au(event, opts)
	opts.group = group
	vim.api.nvim_create_autocmd(event, opts)
end

-- vim.hl.hl_op: nvim 0.13+ (on_yank deprecated, xoá ở 0.14); bản cũ dùng on_yank
---@diagnostic disable-next-line: deprecated
local hl_op = vim.hl.hl_op or vim.hl.on_yank
au("TextYankPost", {
	callback = function() hl_op({ higroup = "Visual" }) end,
})

-- Nhớ vị trí con trỏ (trừ commit / rebase)
au("BufReadPost", {
	callback = function(ev)
		if vim.bo[ev.buf].filetype:match("^git") then
			return
		end
		local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
		if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(ev.buf) then
			pcall(vim.api.nvim_win_set_cursor, 0, mark)
		end
	end,
})

au("FocusGained", {
	callback = function()
		if vim.fn.getcmdwintype() == "" then
			vim.cmd.checktime()
		end
	end,
})
au("VimResized", { command = "tabdo wincmd =" })

au("FileType", {
	pattern = { "help", "qf", "checkhealth", "man", "nvim-pack" },
	callback = function(ev)
		vim.bo[ev.buf].buflisted = false
		vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = ev.buf })
	end,
})

-- vim.wo[0][0] = :setlocal (vim.wo.x = :set => mở file khác trong cùng cửa sổ vẫn bị wrap)
au("FileType", {
	pattern = { "markdown", "text", "gitcommit" },
	callback = function() vim.wo[0][0].wrap = true end,
})

-- ftplugin hay bật lại "o" (o/O trên dòng comment tự thêm ký tự comment)
-- Kiểu của nvim khai báo remove(string), nhưng ở 0.13 chỉ dạng bảng mới bỏ được từng cờ (string "to" = chuỗi con)
au("FileType", {
	---@diagnostic disable-next-line: param-type-mismatch
	callback = function() vim.opt_local.formatoptions:remove({ "t", "o" }) end,
})
