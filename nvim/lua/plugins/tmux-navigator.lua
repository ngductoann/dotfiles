-- <C-h/j/k/l>: di chuyển giữa split nvim và pane tmux (plugin tự map, không cần setup)
-- Lazy: phím giả, bấm lần đầu mới nạp plugin (nó tự map lại) rồi gõ lại phím
require("config.lazy").add({ "https://github.com/christoomey/vim-tmux-navigator" }, {
	keys = { "<C-h>", "<C-j>", "<C-k>", "<C-l>", "<C-\\>" },
	cmd = { "TmuxNavigateLeft", "TmuxNavigateDown", "TmuxNavigateUp", "TmuxNavigateRight", "TmuxNavigatePrevious" },
})
