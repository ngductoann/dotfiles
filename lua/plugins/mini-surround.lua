-- sa / sd / sr. Setup ~3ms (mỗi mapping mini.surround gọi nvim_get_keymap() để dò map "s")
-- => chạy ngay sau khi UI vẽ xong, không chặn startup
vim.api.nvim_create_autocmd("UIEnter", {
	group = vim.api.nvim_create_augroup("user_surround", { clear = true }),
	once = true,
	callback = function()
		vim.schedule(function() require("mini.surround").setup() end)
	end,
})
