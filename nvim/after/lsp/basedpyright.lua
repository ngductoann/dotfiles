-- basedpyright: kiểu, hover, goto. ruff (after/lsp/ruff.lua): lint, organize imports, format (conform).
-- Cấu hình theo project: pyproject.toml [tool.basedpyright] / pyrightconfig.json thắng settings ở đây.
local function venv_python(root)
	if vim.env.VIRTUAL_ENV then
		return vim.fs.joinpath(vim.env.VIRTUAL_ENV, "bin", "python")
	end
	for _, dir in ipairs({ ".venv", "venv" }) do
		local py = root and vim.fs.joinpath(root, dir, "bin", "python")
		if py and vim.uv.fs_stat(py) then
			return py
		end
	end
end

return {
	-- venv của project (uv / poetry in-project / python -m venv .venv) mà không cần activate trước khi mở nvim
	before_init = function(_, config)
		local py = venv_python(config.root_dir)
		if py then
			config.settings.python = vim.tbl_deep_extend("force", config.settings.python or {}, { pythonPath = py })
		end
	end,
	settings = {
		basedpyright = {
			-- organize imports để ruff làm (một action duy nhất => <leader>co áp luôn, không phải chọn)
			disableOrganizeImports = true,
			-- "standard" để bớt ồn (mặc định của basedpyright là "recommended", rất gắt)
			analysis = { typeCheckingMode = "standard" },
		},
	},
}
