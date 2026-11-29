-- Copilot (native inline completion, nvim 0.12+, server copilot-language-server của mason).
-- Mặc định TẮT, <leader>ue bật/tắt. Tab nhận gợi ý: plugins/blink.lua; ghost text ẩn khi menu blink mở (cuối file)
local is_file_buffer = require("config.util").is_file_buffer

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

-- Menu blink mở => tạm tắt inline completion ở buffer (xoá ghost text, ngừng request), đóng menu thì trả lại.
-- Bật/tắt theo buffer: enable(true) khớp global => xoá cờ buffer, không đè lên <leader>ue.
local ic = vim.lsp.inline_completion
local paused -- buffer đang bị tạm tắt
local group = vim.api.nvim_create_augroup("copilot_blink", { clear = true })
vim.api.nvim_create_autocmd("User", {
	group = group,
	pattern = "BlinkCmpMenuOpen",
	callback = function()
		local buf = vim.api.nvim_get_current_buf()
		if paused or not vim.api.nvim_get_mode().mode:match("^i") then
			return
		end
		if not ic.is_enabled({ bufnr = buf }) or #vim.lsp.get_clients({ bufnr = buf, name = "copilot" }) == 0 then
			return
		end
		paused = buf
		ic.enable(false, { bufnr = buf })
	end,
})
vim.api.nvim_create_autocmd("User", {
	group = group,
	pattern = "BlinkCmpMenuClose",
	callback = function()
		local buf = paused
		paused = nil
		-- chỉ trả lại khi Copilot vẫn đang bật toàn cục (có thể vừa <leader>ue tắt lúc menu mở)
		if buf and vim.api.nvim_buf_is_valid(buf) and ic.is_enabled() then
			ic.enable(true, { bufnr = buf })
		end
	end,
})
