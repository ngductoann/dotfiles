-- Text object a/i mở rộng: f hàm / c class theo treesitter (query của nvim-treesitter-textobjects,
-- plugins/treesitter-textobjects.lua), F lời gọi hàm (f mặc định của mini.ai), còn lại mặc định (b ngoặc, q nháy,
-- a tham số, t thẻ…). an / in để trống: trả lại cho chọn node treesitter có sẵn của nvim 0.12 (visual an / in)
local ai = require("mini.ai")
ai.setup({
	n_lines = 500,
	mappings = { around_next = "", inside_next = "" },
	custom_textobjects = {
		f = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }),
		c = ai.gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }),
		F = ai.gen_spec.function_call(),
	},
})
