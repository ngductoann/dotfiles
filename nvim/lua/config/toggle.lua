-- Phím bật/tắt <leader>u*: toggle(lhs, tên, get, set). Báo trạng thái mới bằng echo (không vào lịch sử thông báo).
-- Phím nằm cạnh thứ nó bật/tắt: config/keymaps.lua (option), config/lsp.lua, plugins/conform.lua, plugins/mini*.lua
return function(lhs, name, get, set)
	vim.keymap.set("n", lhs, function()
		local on = not get()
		set(on)
		vim.api.nvim_echo({ { name .. ": " }, { on and "bật" or "tắt", on and "DiagnosticOk" or "Comment" } }, false, {})
	end, { desc = "Toggle " .. name })
end
