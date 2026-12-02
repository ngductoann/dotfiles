-- "run file": chạy / build + chạy file đang mở (<leader>of), "run file (args)": hỏi thêm tham số (<leader>oF).
--   c / cpp     $CC / $CXX (mặc định gcc / g++) -g -Wall -Wextra => stdpath("cache")/overseer/<tên> rồi chạy
--   rust        trong crate: cargo run [--bin / --example tên]; file lẻ: rustc -g
--   go          go run . (cwd = thư mục file: chạy cả package main)
--   python      python của .venv / uv run / python3 (config/tasks.lua)
--   js / ts     node (node >= 23 tự bỏ type của .ts)
--   java        java File.java (single-file source launch, JDK 11+)
-- Output ở terminal của task (dock dưới): chương trình đọc stdin thì vào cửa sổ output rồi gõ (i).
local tasks = require("config.tasks")

local FT = { "c", "cpp", "rust", "go", "python", "javascript", "typescript", "java" }

local function sh(s) return vim.fn.shellescape(s) end

---@param file string
---@param args string
---@return string|string[] cmd, string cwd, string? efm
local function command(file, args)
	local ft, dir = vim.bo.filetype, vim.fs.dirname(file)
	local stem = vim.fn.fnamemodify(file, ":t:r")
	local tail = args ~= "" and " " .. args or ""

	if ft == "c" or ft == "cpp" then
		local out_dir = vim.fs.joinpath(vim.fn.stdpath("cache"), "overseer")
		vim.fn.mkdir(out_dir, "p")
		local out = vim.fs.joinpath(out_dir, stem)
		local cc = ft == "c" and (vim.env.CC or "gcc") .. " -std=c17" or (vim.env.CXX or "g++") .. " -std=c++20"
		return ("%s -g -O0 -Wall -Wextra %s -o %s && %s%s"):format(cc, sh(file), sh(out), sh(out), tail), dir, tasks.efm.gcc
	elseif ft == "rust" then
		local crate = tasks.root(dir, { "Cargo.toml" })
		if crate then
			local kind, name = file:match("/src/(bin)/([^/]+)%.rs$")
			if not kind then
				kind, name = file:match("/(example)s/([^/]+)%.rs$")
			end
			local target = kind and (" --%s %s"):format(kind, sh(name)) or ""
			return ("cargo run%s%s"):format(target, args ~= "" and " --" .. tail or ""), crate, tasks.efm.rust
		end
		local out = vim.fs.joinpath(vim.fn.stdpath("cache"), "overseer", stem)
		vim.fn.mkdir(vim.fs.dirname(out), "p")
		return ("rustc -g %s -o %s && %s%s"):format(sh(file), sh(out), sh(out), tail), dir, tasks.efm.rust
	elseif ft == "go" then
		return "go run ." .. tail, dir, tasks.efm.go
	elseif ft == "python" then
		local py, root = tasks.python(dir)
		local cmd = table.concat(vim.tbl_map(sh, py), " ")
		return ("%s %s%s"):format(cmd, sh(file), tail), root or dir, tasks.efm.python
	elseif ft == "javascript" or ft == "typescript" then
		return ("node %s%s"):format(sh(file), tail), tasks.root(dir, { "package.json", ".git" }) or dir
	elseif ft == "java" then
		return ("java %s%s"):format(sh(file), tail), dir, tasks.efm.java
	end
	error("run file: không hỗ trợ filetype " .. ft)
end

local function template(name, params)
	return {
		name = name,
		tags = { "RUN" },
		params = params,
		condition = { filetype = FT },
		builder = function(p)
			local file = vim.api.nvim_buf_get_name(0)
			local cmd, cwd, efm = command(file, p.args or "")
			return {
				name = ("%s %s"):format(name, vim.fs.basename(file)),
				cmd = cmd,
				cwd = cwd,
				default_component_params = { errorformat = efm },
			}
		end,
	}
end

---@type overseer.TemplateFileProvider
return {
	condition = { filetype = FT },
	generator = function()
		return {
			template("run file"),
			template("run file (args)", { args = { type = "string", desc = "Tham số cho chương trình" } }),
		}
	end,
}
