-- nvim-dap: packadd + adapter/configuration cho mọi ngôn ngữ, chạy 1 lần ở lần đầu gọi.
-- require("config.dap")() trả về module dap. Dùng ở plugins/dap.lua (keymap) và plugins/neotest.lua (debug test).
local mason_pkg = vim.fn.stdpath("data") .. "/mason/packages"

local function configure()
	vim.cmd.packadd("nvim-dap")
	vim.cmd.packadd("nvim-dap-view")
	local dap = require("dap")
	require("dap-view").setup({ auto_toggle = true })

	vim.fn.sign_define("DapBreakpoint", { text = "B", texthl = "DiagnosticError" })
	vim.fn.sign_define("DapBreakpointCondition", { text = "C", texthl = "DiagnosticWarn" })
	vim.fn.sign_define("DapLogPoint", { text = "L", texthl = "DiagnosticInfo" })
	vim.fn.sign_define("DapStopped", { text = ">", texthl = "DiagnosticOk", linehl = "Visual" })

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

	-- JavaScript / TypeScript (js-debug-adapter của mason, Node)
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
	return dap
end

local dap_mod
return function()
	dap_mod = dap_mod or configure()
	return dap_mod
end
