-- Start screen: chỉ danh sách việc hay làm, không logo/footer
local starter = require("mini.starter")
local function item(name, action, section) return { name = name, action = action, section = section } end
starter.setup({
	evaluate_single = true,
	header = "",
	footer = "",
	items = {
		item("Find file", "lua require('config.pick').builtin.files()", "Find"),
		item("Recent files", "lua require('config.pick').extra.oldfiles()", "Find"),
		item("Restore session (cwd)", "lua require('config.session').load()", "Session"),
		item("Grep text", "lua require('config.pick').grep_live()", "Find"),
		item("Config", "lua require('config.pick').builtin.files({}, { source = { cwd = vim.fn.stdpath('config') } })", "Config"),
		item("New file", "ene | startinsert", "Built-in"),
		item("Quit", "qa", "Built-in"),
	},
	content_hooks = {
		starter.gen_hook.aligning("center", "center"),
	},
})
vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("user_starter", { clear = true }),
	-- FileType thay cho MiniStarterOpened: event đó bị schedule lúc startup nên
	-- buffer hiện tại có thể không còn là Starter (=> refresh() báo buf_id không hợp lệ)
	pattern = "ministarter",
	callback = function(ev) vim.b[ev.buf].ministatusline_disable = true end,
})
