-- ── Tasks: build / test / chạy file, không plugin ───────────────────────────
-- Task project: <leader>ob build · ot test · ox run · or chọn task · os lệnh shell · ol chạy lại · oS dừng
--   Chạy nền (lưu mọi buffer trước), xong thì output vào quickfix theo errorformat (dòng không khớp giữ làm chữ):
--   thành công => báo 1 dòng + đóng quickfix (trừ khi có cảnh báo); lỗi => mở quickfix, [q ]q nhảy tới lỗi.
--   Đang chạy: hiện ở statusline. Chạy task mới => dừng task cũ.
-- Lệnh lấy theo marker gần nhất (PROJECTS). Project khác / muốn đổi: .nvim.lua ở gốc project (exrc):
--   vim.g.tasks = { build = "make -j8", test = "make check", run = "./app", efm = "gcc" }
--   (efm: tên trong EFM hoặc chuỗi errorformat; khoá khác => thêm task trong <leader>or)
-- Run file (<leader>of, <leader>oF hỏi tham số): terminal ở split dưới (đọc stdin: vào cửa sổ, gõ i), q đóng.
-- :Make [args]: :make chạy nền, dùng makeprg / errorformat của buffer (vd sau :compiler tsc).
local M = {}

local function sh(s) return vim.fn.shellescape(s) end
local function has(root, name) return vim.uv.fs_stat(vim.fs.joinpath(root, name)) ~= nil end

-- errorformat theo công cụ
local EFM = {
	-- gcc / clang / ld: "file:12:5: error: msg"; bỏ dòng "make[2]: *** [x.o] Error 1"
	gcc = table.concat({
		[[%-G%.%#make%.%#: *** %.%#]],
		[[%f:%l:%c: fatal %trror: %m]],
		[[%f:%l:%c: %trror: %m]],
		[[%f:%l:%c: %tarning: %m]],
		[[%f:%l:%c: %tote: %m]],
		[[%f:%l: %trror: %m]],
		[[%f:%l: %m]],
	}, ","),
	-- rustc / cargo
	rust = [[%Eerror: %\%%(aborting %\|could not compile%\)%\@!%m,]]
		.. [[%Eerror[E%n]: %m,]]
		.. [[%Inote: %m,]]
		.. [[%Wwarning: %\%%(%.%# warning%\)%\@!%m,]]
		.. [[%C %#--> %f:%l:%c,]]
		.. [[%E  left:%m,%C right:%m %f:%l:%c,%Z,]]
		.. [[%.%#panicked at \'%m\'\, %f:%l:%c]],
	-- go build / vet / test ("    foo_test.go:12: got 1 want 2"), golangci-lint
	go = [[%\s%#%f:%l:%c: %m,%\s%#%f:%l: %m]],
	-- javac (gradle) + maven "[ERROR] /x/A.java:[12,5] msg"
	java = [[[%tRROR] %f:[%l\,%c] %m,[%tARNING] %f:[%l\,%c] %m,%f:%l: %trror: %m,%f:%l: %tarning: %m]],
	-- traceback, pytest --tb=short ("x.py:12: AssertionError"), ruff
	python = [[%\s%#File "%f"\, line %l\, %m,%\s%#File "%f"\, line %l,%f:%l:%c: %m,%f:%l: %m]],
	-- tsc khi không có TTY: "src/a.ts(12,5): error TS2322: msg"
	tsc = [[%f(%l\,%c): %trror TS%n: %m,%f(%l\,%c): %tarning TS%n: %m]],
}

-- Lệnh trong venv của project (.venv / venv), uv run nếu có uv.lock, không thì trên PATH
local function py(root, bin, fallback)
	for _, v in ipairs({ ".venv", "venv" }) do
		local p = vim.fs.joinpath(root, v, "bin", bin)
		if vim.fn.executable(p) == 1 then
			return sh(p)
		end
	end
	return (has(root, "uv.lock") and vim.fn.executable("uv") == 1) and ("uv run " .. bin) or (fallback or bin)
end

-- { marker, function(root) => task }: marker đầu tiên tìm thấy (đi lên từ thư mục file hiện tại) thắng
---@type { [1]: string|string[], [2]: fun(root: string): table<string, string> }[]
local PROJECTS = {
	{
		"go.mod",
		function()
			return {
				efm = "go",
				build = "go build ./...",
				test = "go test ./...",
				run = "go run .",
				vet = "go vet ./...",
				["test -race"] = "go test -race ./...",
			}
		end,
	},
	{
		"Cargo.toml",
		function() return { efm = "rust", build = "cargo build", test = "cargo test", run = "cargo run", clippy = "cargo clippy" } end,
	},
	{
		"CMakeLists.txt",
		function()
			return {
				efm = "gcc",
				build = "cmake -S . -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON && cmake --build build -j",
				test = "ctest --test-dir build --output-on-failure",
			}
		end,
	},
	{
		"pom.xml",
		function(root)
			local mvn = has(root, "mvnw") and "./mvnw -q" or "mvn -q"
			return { efm = "java", build = mvn .. " compile", test = mvn .. " test" }
		end,
	},
	{
		{ "build.gradle", "build.gradle.kts" },
		function(root)
			local gradle = has(root, "gradlew") and "./gradlew -q" or "gradle -q"
			return { efm = "java", build = gradle .. " build", test = gradle .. " test", run = gradle .. " run" }
		end,
	},
	{
		{ "pyproject.toml", "setup.py", "pytest.ini" },
		function(root)
			return {
				efm = "python",
				test = py(root, "pytest") .. " -q --tb=short",
				lint = py(root, "ruff") .. " check --output-format concise .",
			}
		end,
	},
	{
		"package.json",
		function(root)
			local pm = has(root, "pnpm-lock.yaml") and "pnpm"
				or has(root, "yarn.lock") and "yarn"
				or (has(root, "bun.lock") or has(root, "bun.lockb")) and "bun"
				or "npm"
			local ok, pkg = pcall(vim.json.decode, table.concat(vim.fn.readfile(vim.fs.joinpath(root, "package.json")), "\n"))
			local t = { efm = "tsc" }
			for name in pairs(ok and type(pkg) == "table" and type(pkg.scripts) == "table" and pkg.scripts or {}) do
				t[name] = pm .. " run " .. name -- mỗi script một task; build / test trùng tên script
			end
			t.run = t.dev or t.start
			return t
		end,
	},
	{ "Makefile", function() return { efm = "gcc", build = "make", test = "make test" } end },
}

-- Task của project chứa buffer hiện tại (+ vim.g.tasks đè lên)
local function project()
	local name = vim.api.nvim_buf_get_name(0)
	local from = (vim.bo.buftype == "" and name ~= "") and vim.fs.dirname(name) or vim.fn.getcwd()
	local t = { root = vim.fn.getcwd() }
	for _, p in ipairs(PROJECTS) do
		local root = vim.fs.root(from, p[1])
		if root then
			t = p[2](root)
			t.root = root
			break
		end
	end
	return vim.tbl_extend("force", t, vim.g.tasks or {})
end

-- ── Chạy nền → quickfix ─────────────────────────────────────────────────────
local job ---@type vim.SystemObj?
local last ---@type function? task chạy gần nhất (<leader>ol)

function M.stop(silent)
	if not job then
		return not silent and vim.notify("Không có task đang chạy")
	end
	pcall(vim.uv.kill, -job.pid, "sigterm") -- cả nhóm tiến trình (detach => sh là trưởng nhóm)
	job, vim.g.task_running = nil, nil
	vim.cmd.redrawstatus()
	if not silent then
		vim.notify("Đã dừng task")
	end
end

local function open_qf()
	local win = vim.api.nvim_get_current_win()
	vim.cmd("botright copen")
	pcall(vim.api.nvim_set_current_win, win) -- không lấy focus
end

---@param cmd string lệnh shell (cũng là tiêu đề quickfix / statusline)
---@param efm string? tên trong EFM hoặc chuỗi errorformat
function M.run(cmd, cwd, efm)
	M.stop(true)
	last = function() M.run(cmd, cwd, efm) end
	vim.cmd("silent! wall")
	local start = vim.uv.hrtime()
	local this
	-- exec 2>&1: stderr chung luồng stdout => thứ tự dòng đúng như ở terminal
	this = vim.system(
		{ "sh", "-c", "exec 2>&1; " .. cmd },
		{ cwd = cwd, text = true, detach = true },
		vim.schedule_wrap(function(res)
			if job ~= this then
				return -- đã dừng hoặc bị task mới thay
			end
			job, vim.g.task_running = nil, nil
			vim.cmd.redrawstatus()
			local out = (res.stdout or ""):gsub("\27%[[%d;]*m", "") -- bỏ mã màu ANSI
			vim.fn.setqflist({}, " ", {
				title = cmd,
				lines = vim.split(out, "\n", { trimempty = true }),
				efm = EFM[efm] or efm or vim.o.errorformat,
			})
			local found = #vim.tbl_filter(function(it) return it.valid == 1 end, vim.fn.getqflist())
			local msg = ("%s (%.1fs)"):format(cmd, (vim.uv.hrtime() - start) / 1e9)
			if res.code == 0 then
				vim.notify("✓ " .. msg)
				if found > 0 then
					open_qf()
				else
					vim.cmd.cclose()
				end
			else
				local detail = found > 0 and (", %d mục"):format(found) or ""
				vim.notify(("✗ %s: exit %d%s"):format(msg, res.code, detail), vim.log.levels.WARN)
				open_qf()
			end
		end)
	)
	job, vim.g.task_running = this, cmd
	vim.cmd.redrawstatus()
end

local function run_task(key)
	return function()
		local t = project()
		if type(t[key]) ~= "string" then
			local msg = "Không có task '%s' cho %s (đặt vim.g.tasks trong .nvim.lua)"
			return vim.notify(msg:format(key, vim.fn.fnamemodify(t.root, ":~")), vim.log.levels.WARN)
		end
		M.run(t[key], t.root, t.efm)
	end
end

local function pick_task()
	local t = project()
	local order = { build = 1, test = 2, run = 3 }
	local keys = vim.tbl_filter(function(k) return k ~= "root" and k ~= "efm" and type(t[k]) == "string" end, vim.tbl_keys(t))
	table.sort(keys, function(a, b) return (order[a] or 9) .. a < (order[b] or 9) .. b end)
	local items, seen = {}, {}
	for _, k in ipairs(keys) do
		if not seen[t[k]] then -- vd run = script dev: chỉ hiện một lần
			seen[t[k]] = true
			items[#items + 1] = k
		end
	end
	if #items == 0 then
		return vim.notify("Không tìm thấy task (đặt vim.g.tasks trong .nvim.lua)", vim.log.levels.WARN)
	end
	vim.ui.select(items, { prompt = "Task", format_item = function(k) return ("%-12s %s"):format(k, t[k]) end }, function(k)
		if k then
			M.run(t[k], t.root, t.efm)
		end
	end)
end

-- ── Run file: terminal ở split dưới ─────────────────────────────────────────
local term_buf
local function term(cmd, cwd)
	vim.cmd("silent! wall")
	if term_buf and vim.api.nvim_buf_is_valid(term_buf) then
		vim.api.nvim_buf_delete(term_buf, { force = true }) -- dừng lần chạy trước, đóng cửa sổ của nó
	end
	local win = vim.api.nvim_get_current_win()
	vim.cmd("botright 12new")
	term_buf = vim.api.nvim_get_current_buf()
	vim.fn.jobstart(cmd, { term = true, cwd = cwd })
	vim.bo[term_buf].bufhidden = "wipe"
	vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = term_buf, desc = "Close" })
	vim.api.nvim_set_current_win(win)
end

-- Biên dịch ra stdpath("cache")/run/<tên> rồi chạy
local function compiled(compiler)
	return function(file, dir, args)
		local out = vim.fs.joinpath(vim.fn.stdpath("cache"), "run", vim.fn.fnamemodify(file, ":t:r"))
		vim.fn.mkdir(vim.fs.dirname(out), "p")
		return ("%s %s -o %s && %s%s"):format(compiler, sh(file), sh(out), sh(out), args), dir
	end
end
local function interpreter(bin)
	return function(file, dir, args) return bin .. " " .. sh(file) .. args, dir end
end
local function node(file, dir, args) return "node " .. sh(file) .. args, vim.fs.root(dir, "package.json") or dir end

-- filetype => function(file, dir, args) => lệnh, cwd. args: "" hoặc " a b"
local RUN = {
	c = compiled((vim.env.CC or "gcc") .. " -std=c17 -g -O0 -Wall -Wextra"),
	cpp = compiled((vim.env.CXX or "g++") .. " -std=c++20 -g -O0 -Wall -Wextra"),
	rust = function(file, dir, args)
		local crate = vim.fs.root(dir, "Cargo.toml")
		if not crate then
			return compiled("rustc -g")(file, dir, args)
		end
		local kind, name = file:match("/src/(bin)/([^/]+)%.rs$")
		if not kind then
			kind, name = file:match("/(example)s/([^/]+)%.rs$")
		end
		local target = kind and (" --%s %s"):format(kind, sh(name)) or ""
		return "cargo run -q" .. target .. (args ~= "" and " --" .. args or ""), crate
	end,
	go = function(_, dir, args) return "go run ." .. args, dir end, -- cả package main
	python = function(file, dir, args)
		local root = vim.fs.root(dir, { ".venv", "venv", "uv.lock" }) or dir
		return py(root, "python", "python3") .. " " .. sh(file) .. args, root
	end,
	javascript = node,
	typescript = node, -- node >= 23 tự bỏ type
	java = interpreter("java"), -- single-file source launch
	lua = interpreter("nvim -l"),
	sh = interpreter("bash"),
	zsh = interpreter("zsh"),
}

local function run_file(ask)
	local file, ft = vim.api.nvim_buf_get_name(0), vim.bo.filetype
	local fn = RUN[ft]
	if not fn or vim.bo.buftype ~= "" or file == "" then
		return vim.notify(("Run file: chưa hỗ trợ '%s'"):format(ft), vim.log.levels.WARN)
	end
	local function start(args)
		local cmd, cwd = fn(file, vim.fs.dirname(file), args ~= "" and (" " .. args) or "")
		last = function() term(cmd, cwd) end
		term(cmd, cwd)
	end
	if ask then
		vim.ui.input({ prompt = "Tham số: " }, function(args)
			if args then
				start(args)
			end
		end)
	else
		start("")
	end
end

-- ── Lệnh + phím (giống bản main) ────────────────────────────────────────────
vim.api.nvim_create_user_command("Make", function(o)
	local prg = vim.o.makeprg -- giá trị của buffer nếu có (:compiler / ftplugin)
	local cmd = prg:find("$*", 1, true) and prg:gsub("%$%*", function() return o.args end) or (prg .. " " .. o.args)
	M.run(vim.trim(vim.fn.expandcmd(cmd)), vim.fn.getcwd(), vim.o.errorformat)
end, { nargs = "*", complete = "file", desc = "make chạy nền → quickfix" })

local map = vim.keymap.set
map("n", "<leader>ob", run_task("build"), { desc = "Build" })
map("n", "<leader>ot", run_task("test"), { desc = "Test (project)" })
map("n", "<leader>ox", run_task("run"), { desc = "Run (project)" })
map("n", "<leader>or", pick_task, { desc = "Run task…" })
map("n", "<leader>of", function() run_file(false) end, { desc = "Run file" })
map("n", "<leader>oF", function() run_file(true) end, { desc = "Run file with args" })
map("n", "<leader>os", function()
	local t = project()
	vim.ui.input({ prompt = "$ ", completion = "shellcmd" }, function(cmd)
		if cmd and cmd ~= "" then
			M.run(cmd, t.root, t.efm)
		end
	end)
end, { desc = "Shell command" })
map("n", "<leader>ol", function()
	if last then
		last()
	else
		vim.notify("Chưa chạy task nào")
	end
end, { desc = "Restart last task" })
map("n", "<leader>oS", function() M.stop() end, { desc = "Stop task" })

vim.api.nvim_create_autocmd("VimLeavePre", { callback = function() M.stop(true) end })

return M
