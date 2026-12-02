local is_file_buffer = require("config.util").is_file_buffer

-- Hook phải tạo TRƯỚC vim.pack.add để bắt cả lần cài đầu tiên
vim.api.nvim_create_autocmd("PackChanged", {
	group = vim.api.nvim_create_augroup("user_ts_pack", { clear = true }),
	callback = function(ev)
		if ev.data.spec.name == "nvim-treesitter" and ev.data.kind ~= "delete" then
			if not ev.data.active then
				vim.cmd.packadd("nvim-treesitter")
			end
			vim.cmd("TSUpdate")
		end
	end,
})

vim.pack.add({ { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" } })

local parsers = {
	"bash",
	"c",
	"cpp",
	"css",
	"diff",
	"dockerfile",
	"git_config",
	"git_rebase",
	"gitcommit",
	"gitignore",
	"go",
	"gomod",
	"groovy", -- build.gradle
	"html",
	"http",
	"java",
	"javascript",
	"jsdoc",
	"json",
	"kotlin", -- build.gradle.kts
	"lua",
	"luadoc",
	"make",
	"markdown",
	"markdown_inline",
	"printf",
	"properties", -- application.properties
	"python",
	"query",
	"regex",
	"rust",
	"sql",
	"toml",
	"tsx",
	"typescript",
	"vim",
	"vimdoc",
	"xml",
	"yaml",
}

local group = vim.api.nvim_create_augroup("user_ts", { clear = true })
local native_indent = { python = true, yaml = true }
local indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
local foldexpr = "v:lua.vim.treesitter.foldexpr()"

-- Kiểm tra runtime path để trì hoãn compile query đến khi thực sự cần.
local function has_query(lang, name) return #vim.api.nvim_get_runtime_file(("queries/%s/%s.scm"):format(lang, name), false) > 0 end

local function apply_fold(win, buf)
	local method = vim.b[buf].user_fold
	local wo = vim.wo[win][0]
	if not method or wo.diff then
		return
	end
	if method == "expr" then
		wo.foldexpr = foldexpr
	end
	wo.foldmethod = method
end

local function attach(buf)
	local ft = vim.bo[buf].filetype
	local lang = vim.treesitter.language.get_lang(ft)
	if not is_file_buffer(buf) or not lang then
		vim.b[buf].user_fold = nil
		if ft == "bigfile" then
			vim.treesitter.stop(buf)
		end
		return
	end

	local hl = vim.treesitter.highlighter.active[buf]
	if hl and hl.tree:lang() ~= lang then
		vim.treesitter.stop(buf)
		hl = nil
	end
	local active = hl ~= nil or pcall(vim.treesitter.start, buf, lang)

	-- Giữ indent có sẵn cho Python/YAML và parser thiếu query indents.
	if active and not native_indent[ft] and has_query(lang, "indents") then
		if not vim.b[buf].undo_indent then
			vim.b[buf].undo_indent = "setlocal indentexpr<"
		end
		vim.bo[buf].indentexpr = indentexpr
	end

	vim.b[buf].user_fold = active and has_query(lang, "folds") and "expr" or "indent"
	for _, win in ipairs(vim.fn.win_findbuf(buf)) do
		apply_fold(win, buf)
	end
end

vim.api.nvim_create_autocmd("FileType", {
	group = group,
	callback = function(ev) attach(ev.buf) end,
})
vim.api.nvim_create_autocmd("BufWinEnter", {
	group = group,
	callback = function(ev) apply_fold(vim.api.nvim_get_current_win(), ev.buf) end,
})

local function install_missing()
	if vim.g.treesitter_auto_install == false then
		return
	end
	local ts = require("nvim-treesitter")
	local installed = ts.get_installed()
	local missing = vim.tbl_filter(function(lang) return not vim.list_contains(installed, lang) end, parsers)
	if #missing == 0 then
		return
	end
	if vim.fn.executable("tree-sitter") == 0 or vim.fn.executable("cc") == 0 then
		Snacks.notify.warn(
			"Thiếu tree-sitter CLI hoặc cc, chưa cài parser: " .. table.concat(missing, ", "),
			{ title = "Tree-sitter" }
		)
		return
	end

	-- Cùng id: thông báo "đang cài" (giữ tới khi xong) được thay bằng kết quả
	local notif = { id = "treesitter_install", title = "Tree-sitter" }
	Snacks.notify.info("Đang cài parser: " .. table.concat(missing, ", "), vim.tbl_extend("force", notif, { timeout = false }))
	ts.install(missing):await(vim.schedule_wrap(function(err)
		if err then
			Snacks.notify.error("Lỗi cài parser: " .. tostring(err), notif)
			return
		end
		Snacks.notify.info("Đã cài parser: " .. table.concat(missing, ", "), notif)
		for _, buf in ipairs(vim.api.nvim_list_bufs()) do
			if vim.api.nvim_buf_is_loaded(buf) and is_file_buffer(buf) then
				local lang = vim.treesitter.language.get_lang(vim.bo[buf].filetype)
				if lang and vim.list_contains(missing, lang) then
					attach(buf)
				end
			end
		end
	end))
end

vim.api.nvim_create_autocmd("UIEnter", {
	group = group,
	once = true,
	callback = function() vim.schedule(install_missing) end,
})
