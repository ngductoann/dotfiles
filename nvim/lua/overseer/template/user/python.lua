-- Python project (pyproject / setup / requirements): pytest, ruff, mypy, pip install, uv sync.
-- Chạy qua python của project (config/tasks.lua: .venv / uv run / python3) => tool cài trong venv vẫn dùng được.
local tasks = require("config.tasks")
local t = tasks.template

local MARKERS = { "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", "uv.lock", "pytest.ini", "tox.ini" }

---@type overseer.TemplateFileProvider
return {
	cache_key = function(opts) return vim.fs.find(MARKERS, { upward = true, path = opts.dir })[1] end,
	generator = function(opts)
		if not tasks.root(opts.dir, MARKERS) then
			return "No Python project found"
		end
		local py, root = tasks.python(opts.dir)
		root = root or tasks.root(opts.dir, MARKERS)
		local efm = tasks.efm.python
		local function mod(name, args, tags)
			return t({ name = name, cmd = vim.list_extend(vim.deepcopy(py), args), cwd = root, efm = efm, tags = tags })
		end
		local ret = {
			mod("pytest", { "-m", "pytest", "--tb=short", "-q" }, { "TEST" }),
			mod("pytest (last failed)", { "-m", "pytest", "--tb=short", "-q", "--lf" }),
			mod("ruff check", { "-m", "ruff", "check", "--output-format=concise", "." }, { "BUILD" }),
			mod("ruff format", { "-m", "ruff", "format", "." }),
			mod("mypy", { "-m", "mypy", "." }),
		}
		if tasks.has(root, "requirements.txt") then
			table.insert(ret, mod("pip install -r requirements.txt", { "-m", "pip", "install", "-r", "requirements.txt" }))
		end
		if tasks.has(root, "uv.lock") and vim.fn.executable("uv") == 1 then
			table.insert(ret, t({ name = "uv sync", cmd = { "uv", "sync" }, cwd = root }))
		end
		return ret
	end,
}
