-- Picker (mini.pick + mini.extra). Phím giống bản main (snacks picker): action nào có ở cả hai thì cùng phím
-- Trong picker: <C-j>/<C-k> hoặc <C-n>/<C-p> lên xuống (như main), <C-x> đánh dấu, <C-a> đánh dấu hết,
--   <M-CR> đẩy mục đã đánh dấu vào quickfix
--   => thay hàng loạt: grep → <C-a> <M-CR> → :Cfilter (nếu cần lọc) → :cdo s/cũ/mới/g | update
local map = vim.keymap.set

-- mini.pick chỉ cho một phím mỗi action: <C-n>/<C-p> thêm bằng custom, đẩy lại phím chính vào hàng đợi
local function alias(key)
	return function() vim.api.nvim_feedkeys(vim.keycode(key), "n", false) end
end
require("mini.pick").setup({
	window = { prompt_prefix = "> " },
	mappings = {
		move_down = "<C-j>",
		move_up = "<C-k>",
		move_down_alt = { char = "<C-n>", func = alias("<C-j>") },
		move_up_alt = { char = "<C-p>", func = alias("<C-k>") },
	},
})
-- vim.ui.select: picker mặc định; code action => khung nhỏ ngay dưới con trỏ (không đủ chỗ thì ở trên), vừa nội dung
vim.ui.select = function(items, opts, on_choice)
	if opts.kind ~= "codeaction" then
		return MiniPick.ui_select(items, opts, on_choice)
	end
	local fmt, w = opts.format_item or tostring, #(opts.prompt or "")
	for _, it in ipairs(items) do
		w = math.max(w, vim.fn.strdisplaywidth(fmt(it)))
	end
	local h = math.min(#items, 10)
	local pos = vim.fn.screenpos(0, vim.fn.line("."), vim.fn.col("."))
	local below = pos.row + h + 2 <= vim.o.lines - 1
	local config = {
		relative = "editor",
		anchor = below and "NW" or "SW",
		row = below and pos.row or pos.row - 1,
		col = math.max(pos.col - 2, 0),
		width = math.min(w + 4, 80),
		height = h,
	}
	MiniPick.ui_select(items, opts, on_choice, { window = { config = config } })
end

local pick, extra = MiniPick.builtin, MiniExtra.pickers

-- Chữ đang chọn (visual) hoặc từ dưới con trỏ, tìm nguyên văn
local function grep_word()
	local text = vim.fn.expand("<cword>")
	if vim.fn.mode():find("[vV\22]") then
		text = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() })[1] or ""
		vim.api.nvim_feedkeys(vim.keycode("<esc>"), "nx", false)
	end
	pick.grep({ pattern = text, method = "plain" })
end

-- Comment tag (tô màu + ]t [t: plugins/mini-hipatterns.lua); words = nil => mọi tag
local function grep_todo(words)
	return function()
		words = words or require("plugins.mini-hipatterns").words
		pick.grep({ pattern = [[\b(]] .. table.concat(words, "|") .. [[)\s*:]] })
	end
end

-- find
map("n", "<leader><space>", pick.files, { desc = "Find files" })
map("n", "<leader>ff", pick.files, { desc = "Find files" })
map("n", "<leader>fg", extra.git_files, { desc = "Git files" })
map("n", "<leader>fc", function() pick.files(nil, { source = { cwd = vim.fn.stdpath("config") } }) end, { desc = "Config files" })
map("n", "<leader>fr", extra.oldfiles, { desc = "Recent files" })
map("n", "<leader>fR", function() extra.oldfiles({ current_dir = true }) end, { desc = "Recent files (cwd)" })
map("n", "<leader>,", pick.buffers, { desc = "Buffers" })
map("n", "<leader>fb", pick.buffers, { desc = "Buffers" })

-- git
map("n", "<leader>gc", extra.git_commits, { desc = "Commits" })
map("n", "<leader>gC", function() extra.git_commits({ path = vim.fn.expand("%:p") }) end, { desc = "Commits (file)" })
map("n", "<leader>gB", extra.git_branches, { desc = "Branches" })
map("n", "<leader>gd", extra.git_hunks, { desc = "Git diff (hunks)" })
map("n", "<leader>gs", function() extra.git_files({ scope = "modified" }) end, { desc = "Git status (modified)" })

-- search
map("n", "<leader>/", pick.grep_live, { desc = "Grep" })
map("n", "<leader>sg", pick.grep_live, { desc = "Grep" })
map({ "n", "x" }, "<leader>sw", grep_word, { desc = "Word / selection" })
map("n", "<leader>sb", function() extra.buf_lines({ scope = "current" }) end, { desc = "Buffer lines" })
map("n", "<leader>sB", function() extra.buf_lines({ scope = "all" }) end, { desc = "Lines (open buffers)" })
map("n", "<leader>st", grep_todo(), { desc = "Todo" })
map("n", "<leader>sT", grep_todo({ "TODO", "FIX", "FIXME" }), { desc = "Todo/Fix/Fixme" })
map("n", "<leader>:", function() extra.history({ scope = ":" }) end, { desc = "Command history" })
map("n", "<leader>sc", function() extra.history({ scope = ":" }) end, { desc = "Command history" })
map("n", "<leader>s/", function() extra.history({ scope = "/" }) end, { desc = "Search history" })
map("n", "<leader>sC", extra.commands, { desc = "Commands" })
map("n", "<leader>sd", extra.diagnostic, { desc = "Diagnostics" })
map("n", "<leader>sD", function() extra.diagnostic({ scope = "current" }) end, { desc = "Buffer diagnostics" })
map("n", "<leader>sh", pick.help, { desc = "Help pages" })
map("n", "<leader>sH", extra.hl_groups, { desc = "Highlights" })
map("n", "<leader>sj", function() extra.list({ scope = "jump" }) end, { desc = "Jumps" })
map("n", "<leader>sk", extra.keymaps, { desc = "Keymaps" })
map("n", "<leader>sl", function() extra.list({ scope = "location" }) end, { desc = "Location list" })
map("n", "<leader>sm", extra.marks, { desc = "Marks" })
map("n", "<leader>sM", extra.manpages, { desc = "Man pages" })
map("n", "<leader>so", extra.options, { desc = "Options" })
map("n", "<leader>sq", function() extra.list({ scope = "quickfix" }) end, { desc = "Quickfix list" })
map("n", "<leader>sR", pick.resume, { desc = "Resume" })
map("n", "<leader>ss", function() extra.lsp({ scope = "document_symbol" }) end, { desc = "Symbols" })
map("n", "<leader>sS", function() extra.lsp({ scope = "workspace_symbol" }) end, { desc = "Workspace symbols" })
map("n", "<leader>sy", extra.treesitter, { desc = "Treesitter symbols" })
