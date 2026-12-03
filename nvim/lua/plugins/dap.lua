-- Debug theo mẫu LazyVim extras dap.core + dap.nlua: nvim-dap + nvim-dap-ui + nvim-dap-virtual-text,
-- Lua (config Neovim / plugin) qua one-small-step-for-vimkind (osv). Chỉ nạp ở lần bấm phím debug đầu tiên.
-- Adapter (mason, :MasonInstallAll, danh sách ở config/tools.lua): delve (Go), debugpy (Python),
-- js-debug-adapter (JS/TS), codelldb (C/C++/Rust); Java: java-debug-adapter + java-test qua nvim-jdtls (plugins/jdtls.lua). .vscode/launch.json của project: nvim-dap tự đọc.
-- Màu: integration "dap" của base46 (lua/chadrc.lua).
-- Lua:
--   "Run this file"     <leader>dc trong file .lua: osv mở nvim headless chạy file đó, dừng ở breakpoint
--   "Attach … 8086"     debug chính nvim đang chạy: ở nvim cần debug bấm <leader>dL (mở server osv cổng 8086),
--                       rồi ở nvim khác (mở cùng file .lua) <leader>dc chọn config attach
local util = require("config.util")

local function setup_adapters(dap)
	local mason_pkg = (vim.env.MASON or (vim.fn.stdpath("data") .. "/mason")) .. "/packages"

	-- Go (delve)
	dap.adapters.delve = {
		type = "server",
		port = "${port}",
		executable = { command = "dlv", args = { "dap", "-l", "127.0.0.1:${port}" } },
	}
	dap.configurations.go = {
		{ type = "delve", name = "Debug file", request = "launch", program = "${file}" },
		{ type = "delve", name = "Debug package", request = "launch", program = "${fileDirname}" },
		{ type = "delve", name = "Debug test (package)", request = "launch", mode = "test", program = "${fileDirname}" },
	}

	-- Python (debugpy của mason; chạy code bằng venv của project nếu có)
	dap.adapters.python = {
		type = "executable",
		command = mason_pkg .. "/debugpy/venv/bin/python",
		args = { "-m", "debugpy.adapter" },
	}
	dap.configurations.python = {
		{
			type = "python",
			request = "launch",
			name = "Launch file",
			program = "${file}",
			pythonPath = function()
				local venv = vim.env.VIRTUAL_ENV
				for _, p in ipairs({ venv and (venv .. "/bin/python"), ".venv/bin/python", "venv/bin/python" }) do
					if p and vim.fn.executable(p) == 1 then
						return p
					end
				end
				return "python3"
			end,
		},
	}

	-- C / C++ / Rust (codelldb)
	dap.adapters.codelldb = {
		type = "server",
		port = "${port}",
		executable = { command = "codelldb", args = { "--port", "${port}" } },
	}
	local lldb = {
		{
			type = "codelldb",
			request = "launch",
			name = "Launch executable",
			program = function() return vim.fn.input("Executable: ", vim.fn.getcwd() .. "/", "file") end,
			cwd = "${workspaceFolder}",
		},
	}
	dap.configurations.c, dap.configurations.cpp, dap.configurations.rust = lldb, lldb, lldb

	-- JavaScript / TypeScript (js-debug-adapter, Node)
	dap.adapters["pwa-node"] = {
		type = "server",
		host = "localhost",
		port = "${port}",
		executable = { command = "js-debug-adapter", args = { "${port}" } },
	}
	local js = {
		{ type = "pwa-node", request = "launch", name = "Launch file", program = "${file}", cwd = "${workspaceFolder}" },
		{
			type = "pwa-node",
			request = "attach",
			name = "Attach (node --inspect)",
			processId = function() return require("dap.utils").pick_process() end,
			cwd = "${workspaceFolder}",
		},
	}
	for _, ft in ipairs({ "javascript", "typescript", "javascriptreact", "typescriptreact" }) do
		dap.configurations[ft] = js
	end

	-- Lua / Neovim (osv), như LazyVim dap.nlua. LazyVim dùng osv.run_this() nhưng osv đã bỏ hàm đó
	-- => tự làm: nvim con (-u NONE, rtp như nvim này) chạy osv.launch, attach vào, gửi breakpoint xong
	-- (configurationDone) mới luafile rồi thoát => phiên debug tự kết thúc.
	dap.adapters.nlua = function(callback, conf)
		if not conf.start_neovim then
			return callback({ type = "server", host = conf.host or "127.0.0.1", port = conf.port or 8086 })
		end
		local file = vim.api.nvim_buf_get_name(0)
		local chan = vim.fn.jobstart({ vim.v.progpath, "-u", "NONE", "-i", "NONE", "-n", "--embed", "--headless" }, { rpc = true })
		vim.rpcrequest(chan, "nvim_exec_lua", "vim.o.runtimepath, vim.o.packpath = ...", { vim.o.runtimepath, vim.o.packpath })
		local server = vim.rpcrequest(chan, "nvim_exec_lua", 'return require("osv").launch({ port = 0 })', {})
		if server == vim.NIL then
			vim.fn.jobstop(chan)
			return vim.notify("osv: không mở được server", vim.log.levels.ERROR)
		end
		dap.listeners.after.configurationDone.nlua_run = function()
			dap.listeners.after.configurationDone.nlua_run = nil
			-- Chạy xong: osv.stop() gửi terminated/exited => dap-ui tự đóng
			vim.rpcnotify(chan, "nvim_exec_lua", 'vim.cmd.luafile(vim.fn.fnameescape(...)) require("osv").stop()', { file })
		end
		-- Phiên kết thúc (chạy hết, <leader>dt…) => tắt nvim con
		local function cleanup()
			for _, ev in ipairs({ "event_exited", "event_terminated", "disconnect" }) do
				dap.listeners.after[ev].nlua_run = nil
			end
			vim.fn.jobstop(chan)
		end
		for _, ev in ipairs({ "event_exited", "event_terminated", "disconnect" }) do
			dap.listeners.after[ev].nlua_run = cleanup
		end
		callback({ type = "server", host = server.host, port = server.port })
	end
	dap.configurations.lua = {
		{ type = "nlua", request = "attach", name = "Run this file", start_neovim = {} },
		{ type = "nlua", request = "attach", name = "Attach to running Neovim instance (port = 8086)", port = 8086 },
	}
end

local dap = require("config.lazy").add({
	"https://github.com/mfussenegger/nvim-dap",
	"https://github.com/nvim-neotest/nvim-nio",
	"https://github.com/rcarriga/nvim-dap-ui",
	"https://github.com/theHamsta/nvim-dap-virtual-text",
	"https://github.com/jbyuki/one-small-step-for-vimkind",
}, {
	config = function()
		local d = require("dap")
		local dapui = require("dapui")

		-- Sign (icon như LazyVim, màu Dap* của base46)
		local signs = {
			Breakpoint = { "\u{f111} ", "DapBreakpoint" },
			BreakpointCondition = { "\u{f059} ", "DapBreakpointCondition" },
			BreakpointRejected = { "\u{ea87} ", "DapBreakPointRejected" },
			LogPoint = { ".>", "DapLogPoint" },
			Stopped = { "\u{f0055} ", "DapStopped", "DapStoppedLine" },
		}
		for name, s in pairs(signs) do
			vim.fn.sign_define("Dap" .. name, { text = s[1], texthl = s[2], linehl = s[3], numhl = s[3] })
		end

		dapui.setup({ floating = { border = util.BORDER } })
		require("nvim-dap-virtual-text").setup({})

		-- Tự mở / đóng dap-ui theo phiên debug
		d.listeners.after.event_initialized.dapui_config = function() dapui.open({}) end
		d.listeners.before.event_terminated.dapui_config = function() dapui.close({}) end
		d.listeners.before.event_exited.dapui_config = function() dapui.close({}) end

		setup_adapters(d)
		return d
	end,
})

-- <leader>da: hỏi tham số chương trình trước khi chạy (giữ args sẵn có của config làm mặc định)
local function get_args(config)
	local args = type(config.args) == "function" and (config.args() or {}) or config.args or {}
	local args_str = type(args) == "table" and table.concat(args, " ") or args
	config = vim.deepcopy(config)
	config.args = function()
		local new_args = vim.fn.expand(vim.fn.input("Run with args: ", args_str))
		return require("dap.utils").splitstr(new_args)
	end
	return config
end

local function ui()
	dap()
	return require("dapui")
end

local map = vim.keymap.set
-- nvim-dap
map("n", "<leader>dB", function() dap().set_breakpoint(vim.fn.input("Breakpoint condition: ")) end, { desc = "Breakpoint Condition" })
map("n", "<leader>db", function() dap().toggle_breakpoint() end, { desc = "Toggle Breakpoint" })
map("n", "<leader>dc", function() dap().continue() end, { desc = "Run/Continue" })
map("n", "<leader>da", function() dap().continue({ before = get_args }) end, { desc = "Run with Args" })
map("n", "<leader>dC", function() dap().run_to_cursor() end, { desc = "Run to Cursor" })
map("n", "<leader>dg", function() dap().goto_() end, { desc = "Go to Line (No Execute)" })
map("n", "<leader>di", function() dap().step_into() end, { desc = "Step Into" })
map("n", "<leader>dj", function() dap().down() end, { desc = "Down" })
map("n", "<leader>dk", function() dap().up() end, { desc = "Up" })
map("n", "<leader>dl", function() dap().run_last() end, { desc = "Run Last" })
map("n", "<leader>do", function() dap().step_out() end, { desc = "Step Out" })
map("n", "<leader>dO", function() dap().step_over() end, { desc = "Step Over" })
map("n", "<leader>dP", function() dap().pause() end, { desc = "Pause" })
map("n", "<leader>dr", function() dap().repl.toggle() end, { desc = "Toggle REPL" })
map("n", "<leader>ds", function() dap().session() end, { desc = "Session" })
map("n", "<leader>dt", function() dap().terminate() end, { desc = "Terminate" })
map("n", "<leader>dw", function()
	dap()
	require("dap.ui.widgets").hover()
end, { desc = "Widgets" })
-- nvim-dap-ui
map("n", "<leader>du", function() ui().toggle({}) end, { desc = "Dap UI" })
map({ "n", "x" }, "<leader>de", function() ui().eval() end, { desc = "Eval" })
-- osv: mở server debug ngay trong nvim này (cho config "Attach to running Neovim instance")
map("n", "<leader>dL", function()
	dap()
	require("osv").launch({ port = 8086 })
end, { desc = "Lua: Debug Server (osv :8086)" })

-- require("plugins.dap")() nạp nvim-dap + adapter (dùng ở plugins/neotest.lua, plugins/jdtls.lua)
return dap
