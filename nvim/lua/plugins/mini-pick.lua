local map = vim.keymap.set

-- Picker (mini.pick): lazy-load lần đầu dùng, xem config/pick.lua
local P = require("config.pick")
vim.ui.select = P.ui_select
local pick, extra = P.builtin, P.extra
local function p(f, ...)
	local args = { ... }
	return function() f(unpack(args)) end
end

-- Thường dùng
map("n", "<leader><space>", pick.files, { desc = "Find files" })
map("n", "<leader>/", P.grep_live, { desc = "Grep" })
map("n", "<leader>,", pick.buffers, { desc = "Buffers" })
map("n", "<leader>:", extra.history, { desc = "Command history" })

-- Find
map("n", "<leader>fg", extra.git_files, { desc = "Git files" })
map("n", "<leader>fr", extra.oldfiles, { desc = "Recent files" })
map("n", "<leader>fR", p(extra.oldfiles, { current_dir = true }), { desc = "Recent files (cwd)" })
map("n", "<leader>fc", p(pick.files, {}, { source = { cwd = vim.fn.stdpath("config") } }), { desc = "Config files" })

-- Search
map("n", "<leader>sG", p(pick.grep, { pattern = "" }), { desc = "Grep (fuzzy all lines)" })
local function grep_literal(pattern)
	-- Fallback nội bộ của mini.pick dùng Lua pattern.
	if vim.fn.executable("rg") == 0 and vim.fn.executable("git") == 0 then
		pattern = vim.pesc(pattern)
	end
	pick.grep({ pattern = pattern, method = "plain" })
end
map("n", "<leader>sw", function() grep_literal(vim.fn.expand("<cword>")) end, { desc = "Grep word" })
map("x", "<leader>sw", function()
	local t = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() })
	vim.cmd("normal! \27")
	-- rg không khớp qua nhiều dòng (không -U): chỉ lấy dòng đầu của vùng chọn
	grep_literal(t[1] or "")
end, { desc = "Grep selection" })
map("n", "<leader>sb", p(extra.buf_lines, { scope = "current" }), { desc = "Buffer lines" })
map("n", "<leader>sB", extra.buf_lines, { desc = "Lines (all buffers)" })
map("n", "<leader>sd", p(extra.diagnostic, { scope = "current" }), { desc = "Diagnostics (buffer)" })
map("n", "<leader>sD", p(extra.diagnostic, { scope = "all" }), { desc = "Diagnostics (all)" })
map("n", "<leader>ss", p(extra.lsp, { scope = "document_symbol" }), { desc = "Symbols" })
map("n", "<leader>sS", p(extra.lsp, { scope = "workspace_symbol" }), { desc = "Workspace symbols" })
map("n", "<leader>st", extra.treesitter, { desc = "Treesitter nodes" })
map("n", "<leader>sk", extra.keymaps, { desc = "Keymaps" })
map("n", "<leader>sc", extra.commands, { desc = "Commands" })
map("n", "<leader>sh", pick.help, { desc = "Help" })
map("n", "<leader>sH", extra.hl_groups, { desc = "Highlight groups" })
map("n", "<leader>sm", extra.marks, { desc = "Marks" })
map("n", "<leader>sr", extra.registers, { desc = "Registers" })
map("n", "<leader>sj", p(extra.list, { scope = "jump" }), { desc = "Jumplist" })
map("n", "<leader>sq", p(extra.list, { scope = "quickfix" }), { desc = "Quickfix list" })
map("n", "<leader>sl", p(extra.list, { scope = "location" }), { desc = "Location list" })
map("n", "<leader>so", extra.options, { desc = "Options" })
map("n", "<leader>sM", extra.manpages, { desc = "Man pages" })
map("n", "<leader>s/", p(extra.history, { scope = "/" }), { desc = "Search history" })
map("n", "<leader>sR", pick.resume, { desc = "Resume picker" })
map("n", "z=", extra.spellsuggest, { desc = "Spell suggest" })

-- Git
map("n", "<leader>gc", extra.git_commits, { desc = "Commits" })
map("n", "<leader>gC", function() extra.git_commits({ path = vim.fn.expand("%:p") }) end, { desc = "Commits (file)" })
map("n", "<leader>gB", extra.git_branches, { desc = "Branches" })
map("n", "<leader>gh", extra.git_hunks, { desc = "Hunks" })
