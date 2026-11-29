-- Copilot (native inline completion, nvim 0.12+, server copilot-language-server của mason).
-- Mặc định TẮT, <leader>ue bật/tắt. Tab nhận gợi ý: plugins/blink.lua
local is_file_buffer = require("config.buffer").is_file_buffer

vim.lsp.config("copilot", {
	root_dir = function(buf, on_dir)
		if is_file_buffer(buf) and vim.api.nvim_buf_get_name(buf) ~= "" then
			on_dir(vim.fs.root(buf, ".git"))
		end
	end,
})

vim.keymap.set("n", "<leader>ue", function()
	local on = not vim.lsp.is_enabled("copilot")
	if on and vim.fn.executable("copilot-language-server") == 0 then
		vim.notify("Chưa cài copilot-language-server (:MasonInstall copilot-language-server)", vim.log.levels.WARN)
		return
	end
	vim.lsp.enable("copilot", on)
	vim.lsp.inline_completion.enable(on)
	vim.notify("Copilot " .. (on and "on" or "off"))
end, { desc = "Toggle Copilot" })
