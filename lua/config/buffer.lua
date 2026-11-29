local M = {}

function M.is_file_buffer(buf)
	local bo = vim.bo[buf]
	return bo.buftype == "" and bo.filetype ~= "bigfile" and not vim.api.nvim_buf_get_name(buf):match("^%a[%w+.-]*://")
end

return M
