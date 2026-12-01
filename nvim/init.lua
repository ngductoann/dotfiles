-- Neovim config: nhẹ, đơn giản, tập trung coding (Alacritty + tmux)
--
-- API experimental / nightly đang dùng (dễ vỡ nhất khi update nvim nightly => dò ở đây trước):
--   vim._core.ui2.enable           config/options.lua   (module nội bộ, đã pcall)
--   TextPutPost, vim.hl.hl_op      config/autocmds.lua  (0.13+, có nhánh fallback)
--   vim.lsp.codelens.enable        plugins/lspconfig.lua  (mặc định tắt)
--   vim.lsp.inline_completion      plugins/copilot.lua, plugins/blink.lua
--   vim.lsp.linked_editing_range   plugins/lspconfig.lua
--   vim.pack (*)                   mọi plugins/*.lua    (0.12+)
-- Kiểm tra nhanh sau khi update: scripts/check.sh
-- queries/{ecma,typescript}/injections.scm: bỏ pattern của các parser chưa cài để giảm thời gian compile.
vim.g.user_start_ns = vim.uv.hrtime() -- footer starter (plugins/mini-starter.lua)
vim.loader.enable() -- cache bytecode Lua, giảm thời gian require

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- Tắt plugin runtime không dùng (thư mục do oil lo)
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

-- Nạp preset tự viết với cùng thứ bậc nhấn cho cú pháp và giao diện.
--   require("theme").setup({ colors = { accent = "#e5c07b" }, highlights = { Comment = { fg = "#7f848e" } } })
-- transparent: nền trong suốt theo Alacritty => đọc opacity ở alacritty/alacritty.toml (< 1 là trong suốt).
--   Bật/tắt cho cả Alacritty + nvim đang mở: ctrl+shift+o trong Alacritty (scripts/opacity.sh)
require("theme").setup({
	transparent = (function()
		local f = io.open(vim.fn.expand("~/.config/alacritty/alacritty.toml"))
		local opacity = f and f:read("a"):match("\nopacity%s*=%s*([%d.]+)")
		if f then
			f:close()
		end
		return (tonumber(opacity) or 1) < 1
	end)(),
})
vim.cmd.colorscheme("onedark")

-- Mỗi file lua/plugins/<tên>.lua cấu hình một plugin hoặc module mini.nvim.
-- Nạp mini.icons và mini.notify trước để các plugin sau dùng được.
-- Thêm plugin mới: tạo file rồi thêm tên vào đây.
local plugins = {
	-- UI (mini.nvim)
	"mini-icons",
	"mini-notify",
	"mini-statusline",
	"mini-clue",
	"mini-starter",
	-- Editor
	"mini-pairs",
	"mini-surround",
	"mini-ai",
	"mini-bufremove",
	"mini-splitjoin",
	"mini-hipatterns",
	"mini-pick",
	"mini-sessions",
	"tmux-navigator",
	"oil",
	"gitsigns",
	-- Treesitter
	"treesitter",
	"treesitter-textobjects",
	"ts-autotag",
	"indent-blankline",
	"render-markdown",
	-- Debug / ngôn ngữ riêng (chỉ keymap + autocmd FileType, nạp thật khi dùng)
	"dap",
	"jdtls",
	"neotest",
}
-- LSP / completion / format / lint: chỉ cần khi có file => nạp ở file đầu tiên, hoặc khi vào
-- buffer thường (:enew) sau startup. Mở nvim trống / starter nhanh gấp đôi (~18ms thay vì ~38ms).
-- BufReadPre: kịp FileType của buffer đó. Không dùng InsertEnter: blink nạp giữa event thì
-- lượt gõ đầu không có gợi ý.
local file_plugins = { "mason", "lazydev", "blink", "navic", "lspconfig", "copilot", "conform", "nvim-lint" }

local function load(list)
	for _, mod in ipairs(list) do
		local ok, err = pcall(require, "plugins." .. mod)
		if not ok then
			vim.notify("Lỗi load plugins." .. mod .. ":\n" .. err, vim.log.levels.ERROR)
		end
	end
end
load(plugins)
vim.api.nvim_create_autocmd({ "BufReadPre", "BufNewFile", "BufEnter" }, {
	group = vim.api.nvim_create_augroup("user_file_plugins", { clear = true }),
	callback = function(ev)
		-- BufEnter: chỉ buffer thường sau startup (bỏ qua starter, picker, oil...)
		if ev.event == "BufEnter" and (vim.v.vim_did_enter == 0 or vim.bo[ev.buf].buftype ~= "") then
			return
		end
		load(file_plugins)
		return true -- xoá autocmd
	end,
})
