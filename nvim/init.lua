-- Neovim config: nhẹ, đơn giản, tập trung coding (Ghostty + tmux)
--
-- API experimental / nightly đang dùng (dễ vỡ nhất khi update nvim nightly => dò ở đây trước):
--   vim._core.ui2.enable           config/options.lua   (module nội bộ, đã pcall)
--   TextPutPost, vim.hl.hl_op      config/autocmds.lua  (0.13+, có nhánh fallback)
--   vim.lsp.codelens.enable        config/lsp.lua         (mặc định tắt)
--   vim.lsp.inline_completion      plugins/copilot.lua, plugins/blink.lua
--   vim.lsp.linked_editing_range   config/lsp.lua
--   vim.pack (*)                   mọi plugins/*.lua    (0.12+)
-- Kiểm tra nhanh sau khi update: scripts/check.sh
-- queries/{ecma,typescript}/injections.scm: bỏ pattern của các parser chưa cài để giảm thời gian compile.
vim.g.user_start_ns = vim.uv.hrtime() -- footer dashboard (config/dashboard.lua)
vim.loader.enable() -- cache bytecode Lua, giảm thời gian require

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- Tắt plugin runtime không dùng (thư mục do snacks explorer lo)
for _, p in ipairs({
	"gzip",
	"tarPlugin",
	"zipPlugin",
	"nvim_zip_plugin",
	"tutor_mode_plugin",
	"netrw",
	"netrwPlugin",
	"remote_plugins",
}) do
	vim.g["loaded_" .. p] = 1
end
-- Không dùng remote plugin => tắt provider (khỏi dò node/perl/python/ruby, sạch :checkhealth)
for _, p in ipairs({ "node", "perl", "python3", "ruby" }) do
	vim.g["loaded_" .. p .. "_provider"] = 0
end

require("config.options")
require("config.diagnostic")
require("config.keymaps")
require("config.autocmds")
require("config.winbar")
require("config.ui")

-- nvim < 0.12 (vd server qua SSH): chưa có vim.pack => chỉ dùng phần native ở trên
if vim.fn.has("nvim-0.12") == 0 then
	pcall(vim.cmd.colorscheme, "habamax")
	vim.notify("nvim < 0.12: chỉ load options/keymaps/autocmds, bỏ qua plugin", vim.log.levels.WARN)
	return
end

-- Colorscheme (port tĩnh từ theme gốc, lua/theme/): `:colorscheme <tên>`, danh sách ở colors/ (gruvbox, kanagawa-*,
--   everforest-*, catppuccin-*, tokyonight-*, *fox).
--   require("theme").setup({ colors = { accent = "#e5c07b" }, highlights = { Comment = { fg = "#7f848e" } } })
-- transparent: nền trong suốt theo Ghostty => đọc background-opacity ở ghostty/config (< 1 là trong suốt).
--   Bật/tắt cho cả Ghostty + nvim đang mở: $mod+o trong sway (scripts/opacity.sh)
local function ghostty_transparent()
	local f = io.open(vim.fn.expand("~/.config/ghostty/config"))
	if not f then
		return false
	end
	local opacity = f:read("a"):match("\nbackground%-opacity%s*=%s*([%d.]+)")
	f:close()
	return (tonumber(opacity) or 1) < 1
end
require("theme").setup({ transparent = ghostty_transparent() })
vim.cmd.colorscheme("kanagawa-wave")

-- Mỗi file lua/plugins/<tên>.lua cấu hình một plugin hoặc module mini.nvim / snacks.nvim.
-- Nạp mini.icons và snacks (notifier) trước để các plugin sau dùng được.
-- Thêm plugin mới: tạo file rồi thêm tên vào đây.
local plugins = {
	-- UI: icon, notify / dashboard / indent / picker / explorer (snacks.nvim), statusline + which-key thu gọn (mini.nvim)
	"mini-icons",
	"snacks",
	"mini-statusline",
	"mini-clue",
	-- Editor
	"mini-pairs",
	"mini-surround",
	"mini-ai",
	"mini-splitjoin",
	"mini-hipatterns",
	"todo-comments",
	"snacks-picker",
	"mini-sessions",
	"tmux-navigator",
	"gitsigns",
	-- Treesitter
	"treesitter",
	"treesitter-textobjects",
	"ts-autotag",
	"render-markdown",
	-- Debug / ngôn ngữ riêng (chỉ keymap + autocmd FileType, nạp thật khi dùng)
	"dap",
	"jdtls",
	"neotest",
}
-- LSP / completion / format / lint: chỉ cần khi có file => nạp ở file đầu tiên, hoặc khi vào
-- buffer thường (:enew) sau startup. Mở nvim trống / dashboard nhanh gấp đôi (~18ms thay vì ~38ms).
-- BufReadPre: kịp FileType của buffer đó. Không dùng InsertEnter: blink nạp giữa event thì
-- lượt gõ đầu không có gợi ý. (Indent guide: snacks tự nạp ở BufReadPost đầu tiên.)
local file_plugins = { "mason", "lazydev", "blink", "navic", "lspconfig", "copilot", "conform" }

local function load(list, prefix)
	prefix = prefix or "plugins."
	for _, mod in ipairs(list) do
		local ok, err = pcall(require, prefix .. mod)
		if not ok then
			vim.notify("Lỗi load " .. prefix .. mod .. ":\n" .. err, vim.log.levels.ERROR)
		end
	end
end
load(plugins)
vim.api.nvim_create_autocmd({ "BufReadPre", "BufNewFile", "BufEnter" }, {
	group = vim.api.nvim_create_augroup("user_file_plugins", { clear = true }),
	callback = function(ev)
		-- BufEnter: chỉ buffer thường sau startup (bỏ qua dashboard, picker, explorer...)
		if ev.event == "BufEnter" and (vim.v.vim_did_enter == 0 or vim.bo[ev.buf].buftype ~= "") then
			return
		end
		load(file_plugins)
		-- LSP: mason cài binary, lspconfig cấp cấu hình (lsp/*.lua), native vim.lsp vận hành (config/lsp.lua)
		load({ "lsp" }, "config.")
		return true -- xoá autocmd
	end,
})
