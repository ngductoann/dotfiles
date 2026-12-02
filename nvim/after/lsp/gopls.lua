return {
	settings = {
		gopls = {
			staticcheck = true,
			usePlaceholders = true,
			-- Bỏ qua thư mục không phải Go => load workspace nhanh, ít RAM
			directoryFilters = { "-.git", "-node_modules", "-.venv", "-vendor" },
			hints = {
				assignVariableTypes = true,
				compositeLiteralFields = true,
				constantValues = true,
				functionTypeParameters = true,
				parameterNames = true,
				rangeVariableTypes = true,
			},
		},
	},
}
