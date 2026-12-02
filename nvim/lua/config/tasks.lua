-- Helper chung cho template overseer tự viết (lua/overseer/template/user/*.lua, overseer tự tìm theo runtimepath).
-- Không đặt ở lua/overseer/template/: mọi file .lua trong đó bị coi là template.
local M = {}

-- errorformat cho component user.quickfix (alias "default" ở plugins/overseer.lua) và action
-- "open output in quickfix" (<C-q> trong task list, <leader>oq)
M.efm = {
	-- gcc / clang / ld: "file:12:5: error: msg", "file:12:5: note: ...", "file:(.text+0x1): undefined reference ..."
	gcc = table.concat({
		[[%-G%.%#make%.%#: *** %.%#]], -- "gmake[2]: *** [build.make:79: x.o] Error 1": không phải lỗi code
		[[%f:%l:%c: fatal %trror: %m]],
		[[%f:%l:%c: %trror: %m]],
		[[%f:%l:%c: %tarning: %m]],
		[[%f:%l:%c: %tote: %m]],
		[[%f:%l: %trror: %m]],
		[[%f:%l: %m]],
		[[%-G%.%#]],
	}, ","),
	-- rustc / cargo (giống template cargo có sẵn của overseer)
	rust = [[%Eerror: %\%%(aborting %\|could not compile%\)%\@!%m,]]
		.. [[%Eerror[E%n]: %m,]]
		.. [[%Inote: %m,]]
		.. [[%Wwarning: %\%%(%.%# warning%\)%\@!%m,]]
		.. [[%C %#--> %f:%l:%c,]]
		.. [[%E  left:%m,%C right:%m %f:%l:%c,%Z,]]
		.. [[%.%#panicked at \'%m\'\, %f:%l:%c]],
	-- go build / vet / test ("    foo_test.go:12: got 1 want 2"), golangci-lint
	go = [[%\s%#%f:%l:%c: %m,%\s%#%f:%l: %m,%-G%.%#]],
	-- javac (gradle) + maven compiler plugin "[ERROR] /x/A.java:[12,5] msg"
	java = table.concat({
		[[[%tRROR] %f:[%l\,%c] %m]],
		[[[%tARNING] %f:[%l\,%c] %m]],
		[[%f:%l: %trror: %m]],
		[[%f:%l: %tarning: %m]],
		[[%-G%.%#]],
	}, ","),
	-- traceback ("  File "x.py", line 3, in f"), pytest -rf / --tb=short ("x.py:12: AssertionError"), ruff, mypy
	python = table.concat({
		[[%\s%#File "%f"\, line %l\, %m]],
		[[%\s%#File "%f"\, line %l]],
		[[%f:%l:%c: %m]],
		[[%f:%l: %m]],
		[[%-G%.%#]],
	}, ","),
	-- tsc --pretty false: "src/a.ts(12,5): error TS2322: msg"
	tsc = [[%f(%l\,%c): %trror TS%n: %m,%f(%l\,%c): %tarning TS%n: %m,%-G%.%#]],
}

-- Thư mục gốc chứa một trong các marker, tính từ thư mục tìm kiếm của overseer (cwd hoặc thư mục file hiện tại)
---@param dir string
---@param markers string[]
---@return string?
function M.root(dir, markers) return vim.fs.root(dir, markers) end

-- File tồn tại trong thư mục dir
---@param dir string
---@param name string
function M.has(dir, name) return vim.uv.fs_stat(vim.fs.joinpath(dir, name)) ~= nil end

-- Lệnh python của project chứa dir: .venv/venv => python của venv; uv.lock + có uv => "uv run python"; còn lại python3
---@param dir string
---@return string[] cmd, string? root
function M.python(dir)
	local venv_root = M.root(dir, { ".venv", "venv" })
	if venv_root then
		for _, v in ipairs({ ".venv", "venv" }) do
			local py = vim.fs.joinpath(venv_root, v, "bin", "python")
			if vim.fn.executable(py) == 1 then
				return { py }, venv_root
			end
		end
	end
	local uv_root = M.root(dir, { "uv.lock" })
	if uv_root and vim.fn.executable("uv") == 1 then
		return { "uv", "run", "python" }, uv_root
	end
	return { "python3" }, M.root(dir, { "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", ".git" })
end

-- Tạo một template: { name, cmd (list = chạy thẳng, string = qua shell), tags?, efm?, cwd, env? }
---@return overseer.TemplateDefinition
function M.template(t)
	return {
		name = t.name,
		desc = t.desc,
		tags = t.tags,
		builder = function()
			return {
				name = t.name,
				cmd = t.cmd,
				cwd = t.cwd,
				env = t.env,
				default_component_params = { errorformat = t.efm },
			}
		end,
	}
end

return M
