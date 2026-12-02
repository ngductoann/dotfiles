-- Markdown: render-markdown.nvim vẽ heading/code/bảng/checkbox/callout ngay trong buffer (extmark, không mở trình duyệt).
-- Chỉ nạp khi mở file markdown đầu tiên. Dòng có con trỏ hiện lại markdown gốc (anti_conceal) để sửa;
-- insert mode = markdown thô. <leader>um bật/tắt. Icon: mini.icons. Màu: RenderMarkdown* của theme gốc / mặc định plugin, RenderMarkdownTodo ở lua/theme/highlights.lua
vim.pack.add({ "https://github.com/MeanderingProgrammer/render-markdown.nvim" }, { load = function() end })

local setup = require("config.util").once(function()
	vim.cmd.packadd("render-markdown.nvim")
	require("render-markdown").setup({
		file_types = { "markdown" },
		render_modes = { "n", "c", "t" },
		anti_conceal = { enabled = true },
		-- Cửa sổ nổi (hover LSP, blink docs): giữ markdown thô, tránh vẽ đè lên conceal của nvim
		overrides = { buftype = { nofile = { enabled = false } } },
		heading = {
			sign = false,
			icons = { "󰲡 ", "󰲣 ", "󰲥 ", "󰲧 ", "󰲩 ", "󰲫 " },
			width = "block", -- nền heading chỉ dài bằng chữ, không kéo hết dòng
			left_pad = 1,
			right_pad = 2,
		},
		code = {
			sign = false,
			width = "block",
			left_pad = 2,
			right_pad = 4,
			min_width = 60,
			border = "thin",
			language_border = " ",
		},
		dash = { width = 80 },
		bullet = { icons = { "●", "○", "◆", "◇" } },
		checkbox = {
			unchecked = { icon = "󰄱 " },
			checked = { icon = "󰄵 ", scope_highlight = "@markup.strikethrough" },
			custom = { todo = { raw = "[-]", rendered = "󰥔 ", highlight = "RenderMarkdownTodo" } },
		},
		pipe_table = { preset = "round", cell = "padded" },
		link = { enabled = true },
		sign = { enabled = false },
		latex = { enabled = false }, -- cần latex2text/utftex, không dùng
	})
end)

vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("user_render_markdown", { clear = true }),
	pattern = "markdown",
	callback = setup,
})

-- Theo buffer (LazyVim bật/tắt global)
Snacks.toggle({
	name = "Render Markdown",
	get = function() return package.loaded["render-markdown"] ~= nil and require("render-markdown").get(vim.api.nvim_get_current_buf()) end,
	set = function(state)
		setup()
		require("render-markdown").set_buf(state)
	end,
}):map("<leader>um")
