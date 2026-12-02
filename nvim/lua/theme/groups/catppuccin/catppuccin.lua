-- Chép từ catppuccin/nvim (MIT) lua/catppuccin/init.lua @ edefef7: chỉ phần bảng M (default_options, flavours) và
-- M.options; bỏ load/setup/compile/user command (lua/theme làm thay, xem groups/catppuccin.lua). Đừng sửa tay.
---@type Catppuccin
local M = {
	default_options = {
		flavour = "auto",
		background = {
			light = "latte",
			dark = "mocha",
		},
		compile_path = vim.fn.stdpath("cache") .. "/catppuccin",
		transparent_background = false,
		float = {
			transparent = false,
			solid = false,
		},
		term_colors = false,
		kitty = vim.env.KITTY_WINDOW_ID and true or false,
		dim_inactive = {
			enabled = false,
			shade = "dark",
			percentage = 0.15,
		},
		no_italic = false,
		no_bold = false,
		no_underline = false,
		styles = {
			comments = { "italic" },
			conditionals = { "italic" },
			loops = {},
			functions = {},
			keywords = {},
			strings = {},
			variables = {},
			numbers = {},
			booleans = {},
			properties = {},
			types = {},
			operators = {},
		},
		lsp_styles = {
			virtual_text = {
				errors = { "italic" },
				hints = { "italic" },
				warnings = { "italic" },
				information = { "italic" },
				ok = { "italic" },
			},
			underlines = {
				errors = { "underline" },
				hints = { "underline" },
				warnings = { "underline" },
				information = { "underline" },
				ok = { "underline" },
			},
			inlay_hints = {
				background = true,
			},
		},
		auto_integrations = true,
		integrations = {
			blink_cmp = { style = "bordered" },
			barbecue = {
				dim_dirname = true,
				bold_basename = true,
				dim_context = false,
				alt_background = false,
			},
			illuminate = {
				lsp = false,
			},
			indent_blankline = {
				scope_color = "",
				colored_indent_levels = false,
			},
			navic = {
				custom_bg = "NONE",
			},
			dropbar = {
				color_mode = false,
			},
			colorful_winsep = {
				color = "red",
			},
			mini = {
				indentscope_color = "overlay2",
			},
			lir = {
				git_status = false,
			},
		},
		color_overrides = {},
		highlight_overrides = {},
	},
	flavours = { latte = 1, frappe = 2, macchiato = 3, mocha = 4 },
	path_sep = jit and (jit.os == "Windows" and "\\" or "/") or package.config:sub(1, 1),
}

M.options = M.default_options

return M
