local ai = require("mini.ai")
ai.setup({
	n_lines = 500,
	-- Trả an/in cho incremental selection có sẵn của nvim 0.12 (treesitter / LSP selectionRange)
	mappings = { around_next = "", inside_next = "" },
	custom_textobjects = {
		f = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }),
		c = ai.gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }),
		F = ai.gen_spec.function_call(), -- lời gọi hàm (f mặc định của mini.ai, bị f ở trên đè)
	},
})
