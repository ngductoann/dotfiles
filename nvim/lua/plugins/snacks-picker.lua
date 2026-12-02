-- Phím picker (snacks.picker; layout + config ở config/pick.lua, setup ở plugins/snacks.lua).
-- Trong picker: <C-j>/<C-k> hoặc <C-n>/<C-p> di chuyển, <Tab> chọn nhiều, <C-q> → quickfix, <C-s>/<C-v> mở split,
-- <a-p> preview, <a-h>/<a-i> file ẩn / bị ignore, <a-r> regex (grep), <Esc> đóng, ? xem mọi phím.
local map = vim.keymap.set
local P = require("config.pick")
vim.ui.select = P.ui_select

local root = require("config.util").root

-- opts copy mỗi lần gọi: snacks ghi thêm vào bảng opts
local function pick(source, opts)
	return function() Snacks.picker.pick(source, opts and vim.deepcopy(opts)) end
end
-- Như pick nhưng chạy ở root dir của buffer (LSP root > .git > cwd, config/util.lua), giống "(Root Dir)" của LazyVim
local function pick_root(source, opts)
	return function()
		local o = opts and vim.deepcopy(opts) or {}
		o.cwd = root()
		Snacks.picker.pick(source, o)
	end
end

-- Bộ phím theo extras.editor.snacks_picker / snacks_explorer của LazyVim (+ vài phím riêng ở cuối mỗi nhóm)
-- Thường dùng
map("n", "<leader><space>", pick_root("files"), { desc = "Find files (root)" })
map("n", "<leader>,", pick("buffers"), { desc = "Buffers" })
map("n", "<leader>/", pick_root("grep"), { desc = "Grep (root)" })
map("n", "<leader>:", pick("command_history"), { desc = "Command history" })
map("n", "<leader>n", pick("notifications"), { desc = "Notification history" })

-- Explorer (sidebar trái); mở thư mục (nvim .) cũng vào explorer (plugins/snacks.lua)
local function explorer(cwd)
	return function() Snacks.explorer({ cwd = cwd and vim.uv.cwd() or root() }) end
end
map("n", "<leader>e", explorer(false), { desc = "Explorer (root)" })
map("n", "<leader>E", explorer(true), { desc = "Explorer (cwd)" })
map("n", "<leader>fe", explorer(false), { desc = "Explorer (root)" })
map("n", "<leader>fE", explorer(true), { desc = "Explorer (cwd)" })

-- Find
map("n", "<leader>fb", pick("buffers"), { desc = "Buffers" })
map("n", "<leader>fB", pick("buffers", { hidden = true, nofile = true }), { desc = "Buffers (all)" })
map("n", "<leader>fc", pick("files", { cwd = vim.fn.stdpath("config") }), { desc = "Config files" })
map("n", "<leader>ff", pick_root("files"), { desc = "Find files (root)" })
map("n", "<leader>fF", pick("files"), { desc = "Find files (cwd)" })
map("n", "<leader>fg", pick("git_files"), { desc = "Git files" })
map("n", "<leader>fp", pick("projects"), { desc = "Projects" })
map("n", "<leader>fr", pick("recent"), { desc = "Recent files" })
map("n", "<leader>fR", pick("recent", { filter = { cwd = true } }), { desc = "Recent files (cwd)" })

-- Git (hunk của gitsigns: <leader>gh*, plugins/gitsigns.lua)
map("n", "<leader>gd", pick("git_diff"), { desc = "Git diff (hunks)" })
map("n", "<leader>gD", pick("git_diff", { base = "origin", group = true }), { desc = "Git diff (origin)" })
map("n", "<leader>gs", pick("git_status"), { desc = "Git status" })
map("n", "<leader>gS", pick("git_stash"), { desc = "Git stash" })
map("n", "<leader>gi", pick("gh_issue"), { desc = "GitHub issues (open)" })
map("n", "<leader>gI", pick("gh_issue", { state = "all" }), { desc = "GitHub issues (all)" })
map("n", "<leader>gp", pick("gh_pr"), { desc = "GitHub PRs (open)" })
map("n", "<leader>gP", pick("gh_pr", { state = "all" }), { desc = "GitHub PRs (all)" })
map("n", "<leader>gc", pick("git_log"), { desc = "Commits" })
map("n", "<leader>gC", pick("git_log_file"), { desc = "Commits (file)" })
-- Lịch sử commit của dòng con trỏ (khác <leader>ghb: chỉ commit cuối của dòng)
map("n", "<leader>gb", pick("git_log_line"), { desc = "Commits (line)" })
map("n", "<leader>gB", pick("git_branches"), { desc = "Branches" })
-- Link remote (GitHub/GitLab/...) tới file + dòng / vùng chọn (snacks.gitbrowse). Qua SSH không mở được trình duyệt
-- => dùng <leader>gY (copy vào "+, OSC52 / tmux buffer ở config/options.lua)
map({ "n", "x" }, "<leader>go", function() Snacks.gitbrowse() end, { desc = "Git browse (open)" })
map({ "n", "x" }, "<leader>gY", function()
	Snacks.gitbrowse({
		open = function(url)
			vim.fn.setreg("+", url)
			Snacks.notify.info("Đã copy: " .. url, { title = "Git Browse" })
		end,
		notify = false,
	})
end, { desc = "Git browse (copy URL)" })

-- Search
map("n", '<leader>s"', pick("registers"), { desc = "Registers" })
map("n", "<leader>s/", pick("search_history"), { desc = "Search history" })
map("n", "<leader>sa", pick("autocmds"), { desc = "Autocmds" })
map("n", "<leader>sb", pick("lines"), { desc = "Buffer lines" })
map("n", "<leader>sB", pick("grep_buffers"), { desc = "Grep open buffers" })
map("n", "<leader>sc", pick("command_history"), { desc = "Command history" })
map("n", "<leader>sC", pick("commands"), { desc = "Commands" })
map("n", "<leader>sd", pick("diagnostics"), { desc = "Diagnostics" })
map("n", "<leader>sD", pick("diagnostics_buffer"), { desc = "Buffer diagnostics" })
map("n", "<leader>sg", pick_root("grep"), { desc = "Grep (root)" })
map("n", "<leader>sG", pick("grep"), { desc = "Grep (cwd)" })
map("n", "<leader>sh", pick("help"), { desc = "Help pages" })
map("n", "<leader>sH", pick("highlights"), { desc = "Highlights" })
map("n", "<leader>si", pick("icons"), { desc = "Icons" })
map("n", "<leader>sj", pick("jumps"), { desc = "Jumps" })
map("n", "<leader>sk", pick("keymaps"), { desc = "Keymaps" })
map("n", "<leader>sl", pick("loclist"), { desc = "Location list" })
map("n", "<leader>sm", pick("marks"), { desc = "Marks" })
map("n", "<leader>sM", pick("man"), { desc = "Man pages" })
-- Không có lazy.nvim: thay "plugin spec" bằng file cấu hình plugin (lua/plugins/)
map(
	"n",
	"<leader>sp",
	pick("files", { cwd = vim.fn.stdpath("config") .. "/lua/plugins", title = "Plugin configs" }),
	{ desc = "Plugin configs" }
)
map("n", "<leader>sq", pick("qflist"), { desc = "Quickfix list" })
map("n", "<leader>sR", pick("resume"), { desc = "Resume" })
map("n", "<leader>su", pick("undo"), { desc = "Undotree" })
-- Từ dưới con trỏ / vùng chọn (snacks tự đọc vùng chọn khi gọi từ visual)
map({ "n", "x" }, "<leader>sw", pick_root("grep_word"), { desc = "Word / selection (root)" })
map({ "n", "x" }, "<leader>sW", pick("grep_word"), { desc = "Word / selection (cwd)" })
-- Riêng: symbol, option, grep mọi dòng (rg pattern rỗng rồi lọc fuzzy), todo ở <leader>st / sT (todo-comments.lua)
map("n", "<leader>ss", pick("lsp_symbols"), { desc = "Symbols" })
map("n", "<leader>sS", pick("lsp_workspace_symbols"), { desc = "Workspace symbols" })
map("n", "<leader>sy", pick("treesitter"), { desc = "Treesitter symbols" })
map("n", "<leader>so", P.options, { desc = "Options" })
map(
	"n",
	"<leader>sF",
	pick_root("grep", { search = "", need_search = false, live = false, title = "Grep (all lines)" }),
	{ desc = "Grep (fuzzy all lines)" }
)
map("n", "z=", pick("spelling"), { desc = "Spell suggest" })

-- UI
map("n", "<leader>uC", pick("colorschemes"), { desc = "Colorschemes" })
