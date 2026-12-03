-- Neovim config: nhẹ, đơn giản, tập trung coding (Ghostty + tmux)
--
-- Bố cục:
--   init.lua                 thứ tự nạp: config/* rồi danh sách plugins bên dưới
--   lua/config/              native + module tự viết (không cài plugin): options, keymaps, autocmds, diagnostic, lsp,
--                            winbar, nvdash, picker layout (pick), lazy-loader (lazy), helper dùng chung (util)…
--   lua/plugins/<tên>.lua    mỗi file một plugin: vim.pack.add (hoặc config.lazy.add) + setup + phím của nó
--   lua/chadrc.lua           cấu hình NvChad/ui + base46 · lua/theme/: màu (nguồn chung cho cả rice)
--   after/lsp/<tên>.lua      override cấu hình server của nvim-lspconfig · lua/overseer/: template task tự viết
--   queries/                 bản rút gọn injections ecma/typescript (bỏ pattern của parser chưa cài, mở file nhanh hơn)
--
-- Dễ vỡ khi update (nvim nightly / vim.pack.update) => dò ở đây trước, rồi chạy scripts/check.sh.
--   API nightly / nội bộ của nvim:
--     vim._core.ui2 (+ vá check_targets)        config/options.lua    (đã pcall)
--     TextPutPost, vim.hl.hl_op                 config/autocmds.lua   (0.13+, có nhánh fallback)
--     vim.lsp.inline_completion                 plugins/copilot.lua, plugins/blink.lua
--     vim.lsp.linked_editing_range, codelens    config/lsp.lua
--     vim.pack (*)                              mọi plugins/*.lua     (0.12+)
--   Vá vào nội bộ plugin (upstream đổi tên / xoá là hỏng):
--     snacks.statuscolumn._get                  plugins/snacks.lua
--     project_nvim.project.is_file              plugins/project.lua   (plugin đã ngừng cập nhật)
--     TbToggle_theme, nvchad.themes.state, volt.highlights, :MasonInstallAll    plugins/nvchad.lua
--     vim.api.nvim_get_keymap (thay tạm lúc setup)   plugins/mini-surround.lua
--     vim.lsp.buf.hover (bọc thêm tiêu đề)      config/ui.lua
--     vim.uri_from_bufnr / uri_to_fname (shim)  plugins/lazydev.lua   (xoá khi lazydev dùng vim.uri.*)
vim.g.user_start_ns = vim.uv.hrtime() -- footer nvdash (lua/config/nvdash.lua)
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

-- Thêm plugin: tạo lua/plugins/<tên>.lua rồi thêm tên vào một trong hai danh sách dưới (thứ tự = thứ tự nạp).
-- Lazy-load (event / ft / cmd / keys): require("config.lazy").add(...) thay cho vim.pack.add (xem config/lazy.lua).
-- Ba file đầu phải đi trước: mini-icons (mock devicons cho NvChad) → nvchad (highlight base46 có trước mọi plugin,
-- icon lspkind cho picker) → snacks (Snacks.toggle / notify mà các file sau gọi ngay lúc nạp).
-- Theme / nền trong suốt đang dùng = state ngoài repo (lua/theme/state.lua); <leader>th đổi theme cho cả rice.
local plugins = {
	-- UI: icon, theme + statusline + tabufline + nvdash (NvChad/ui), notify / indent / picker (snacks.nvim), which-key thu gọn (mini.clue), oil (file explorer, sửa thư mục như buffer),
	-- menu chuột phải + chọn màu (nvzone/menu, minty: volt của NvChad)
	"mini-icons",
	"nvchad",
	"snacks",
	"mini-clue",
	"oil",
	"menu",
	-- Editor
	"mini-pairs",
	"mini-surround",
	"mini-ai",
	"mini-splitjoin",
	"todo-comments",
	"trouble",
	"harpoon",
	"snacks-picker",
	"project",
	"mini-sessions",
	"tmux-navigator",
	"gitsigns",
	-- Treesitter
	"treesitter",
	"treesitter-textobjects",
	"ts-autotag",
	"render-markdown",
	-- Ngôn ngữ riêng / test (chỉ keymap + autocmd FileType, nạp thật khi dùng)
	"jdtls",
	"neotest",
	-- Debug (nvim-dap + dap-ui, nạp khi bấm <leader>d…)
	"dap",
	-- Task runner (build / run / test theo ngôn ngữ, nạp khi bấm <leader>o…)
	"overseer",
	-- Mason: chỉ thêm bin vào PATH, nạp thật khi gõ :Mason / :MasonInstallAll / :MasonUpdateAll
	"mason",
}
-- LSP / completion / format / lint: chỉ cần khi có file => nạp ở file đầu tiên, hoặc khi vào
-- buffer thường (:enew) sau startup. Mở nvim trống / nvdash nhanh gấp đôi (~18ms thay vì ~38ms).
-- BufReadPre: kịp FileType của buffer đó. Không dùng InsertEnter: blink nạp giữa event thì
-- lượt gõ đầu không có gợi ý. (Indent guide: snacks tự nạp ở BufReadPost đầu tiên.)
local file_plugins = { "lazydev", "blink", "navic", "lspconfig", "copilot", "conform" }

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
