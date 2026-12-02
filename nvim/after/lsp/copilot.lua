-- Copilot: chỉ file thật, root theo .git. Bật/tắt: <leader>ue (plugins/copilot.lua)
local is_file_buffer = require("config.util").is_file_buffer

return {
	root_dir = function(buf, on_dir)
		if is_file_buffer(buf) and vim.api.nvim_buf_get_name(buf) ~= "" then
			on_dir(vim.fs.root(buf, ".git"))
		end
	end,
}
