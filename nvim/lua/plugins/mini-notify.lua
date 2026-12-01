-- Tắt LSP progress của mini.notify: basedpyright/jdtls/lua_ls gửi progress sau mỗi lần sửa
-- => spam thông báo. Tiến trình LSP hiện bằng ⟳ cạnh tên server ở statusline (plugins/mini-statusline.lua).
require("mini.notify").setup({ lsp_progress = { enable = false } })
vim.notify = MiniNotify.make_notify()

vim.keymap.set("n", "<leader>nh", MiniNotify.show_history, { desc = "Notification history" })
vim.keymap.set("n", "<leader>nc", MiniNotify.clear, { desc = "Clear notifications" })
