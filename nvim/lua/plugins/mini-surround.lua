-- sa / sd / sr. Chạy ngay sau khi UI vẽ xong, không chặn startup.
-- Setup gốc ~8ms: mỗi mapping (~30 cái) gọi nvim_get_keymap() để dò map "s" toàn cục (≈230 map normal) rồi
-- map "s" => <Nop>. Tự map "s" => <Nop> trước (đúng các mode mini.surround đụng: n x o) và cho nó thấy "s" đã
-- có => bỏ ~30 lần quét keymap, còn ~0.5ms.
require("config.lazy").very_lazy(function()
	vim.keymap.set({ "n", "x", "o" }, "s", "<Nop>")
	local get_keymap = vim.api.nvim_get_keymap
	vim.api.nvim_get_keymap = function() return { { lhs = "s" } } end
	local ok, err = pcall(function() require("mini.surround").setup() end)
	vim.api.nvim_get_keymap = get_keymap
	if not ok then
		error(err)
	end
end)
