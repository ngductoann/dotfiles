-- Neovim: ít config, ít plugin, phần còn lại dùng API có sẵn của nvim (0.12+).
--
--   lua/config/<chức năng>.lua   phần native, không cần plugin:
--     options · keymaps · autocmds · indent (vạch thụt lề) · diagnostic · quickfix · statuscolumn · lsp (vim.lsp) · tools (danh sách mason)
--     · tasks (build / test / chạy file → quickfix) · toggle (helper phím <leader>u*) · lazy (lazy-load cho vim.pack) · pack (hook build, phím <leader>p*)
--   lua/plugins/<plugin>.lua     mỗi file một plugin: vim.pack.add + setup + phím của nó
--                                (lazy: oil khi mở, mason khi :Mason*, blink/LuaSnip/gitsigns/conform sau màn hình đầu)
--                                (mini.nvim: plugins/mini.lua + mini-<module>.lua cho module có cấu hình riêng)
--   lua/theme/                   scheme base16/base24 (tinted-theming), dùng chung với rice; groups/ = highlight
--   after/lsp/<tên>.lua          override cấu hình server của nvim-lspconfig
--   after/syntax/qf.vim          xoá syntax qf gốc (config/quickfix.lua tô bằng extmark)
vim.g.start_ns = vim.uv.hrtime() -- footer của starter (thời gian khởi động)
vim.loader.enable()

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- nvim_dir_plugin: oil làm trình duyệt thư mục
for _, p in ipairs({ "gzip", "tarPlugin", "zipPlugin", "tutor_mode_plugin", "netrw", "netrwPlugin", "nvim_dir_plugin" }) do
	vim.g["loaded_" .. p] = 1
end
for _, p in ipairs({ "node", "perl", "python3", "ruby" }) do
	vim.g["loaded_" .. p .. "_provider"] = 0
end

require("config.options")
require("config.keymaps")
require("config.autocmds")
require("config.indent")

if vim.fn.has("nvim-0.12") == 0 then
	vim.cmd.colorscheme("habamax")
	vim.notify("nvim < 0.12: bỏ qua plugin (cần vim.pack)", vim.log.levels.WARN)
	return
end

-- Hook build của vim.pack: trước vim.pack.add đầu tiên (theme) để bắt cả lần cài từ lockfile
require("config.pack")
-- Màu trước plugin (scheme tinted-theming, cần vim.pack để tải repo schemes)
require("theme").apply()

-- Thứ tự có ý nghĩa: mason trước config.lsp (PATH tới binary)
for _, name in ipairs({
	"mini",
	"mini-icons",
	"mini-notify",
	"mini-statusline",
	"mini-starter",
	"mini-pick",
	"mini-clue",
	"mini-indentscope",
	"mini-ai",
	"mini-hipatterns",
	"mini-sessions",
	"treesitter",
	"treesitter-textobjects",
	"luasnip",
	"blink",
	"gitsigns",
	"conform",
	"oil",
	"mason",
	"schemastore",
	"lspconfig",
}) do
	require("plugins." .. name)
end

require("config.diagnostic")
require("config.quickfix")
require("config.statuscolumn")
require("config.lsp")
require("config.tasks")
