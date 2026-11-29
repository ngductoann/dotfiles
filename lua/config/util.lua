-- Tiện ích dùng chung, không side effect (require lúc nào cũng được).
local M = {}

function M.is_file_buffer(buf)
	local bo = vim.bo[buf]
	return bo.buftype == "" and bo.filetype ~= "bigfile" and not vim.api.nvim_buf_get_name(buf):match("^%a[%w+.-]*://")
end

-- Ký hiệu + hậu tố group màu theo vim.diagnostic.severity (ERROR = 1 ... HINT = 4).
-- Dùng chung: diagnostic (sign, virtual text, float), quickfix, statusline.
M.SEV = { "E", "W", "I", "H" }
M.SEV_HL = { "Error", "Warn", "Info", "Hint" }

-- Gom nhiều lần gọi trong cùng một lượt event loop thành một lần chạy fn (đã schedule).
function M.batch(fn)
	local pending = false
	return function()
		if pending then
			return
		end
		pending = true
		vim.schedule(function()
			pending = false
			fn()
		end)
	end
end

return M
