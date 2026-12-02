-- Task runner: overseer.nvim. Chỉ nạp ở lần dùng đầu (<leader>o… hoặc :Overseer…).
-- Template có sẵn của overseer: cargo (Rust), npm/pnpm/yarn/bun (JS/TS), make, just, task, tox, deno, .vscode/tasks.json.
-- Tự viết (lua/overseer/template/user/, helper ở config/tasks.lua):
--   run_file    chạy file đang mở: c/cpp, rust, go, python, js/ts, java
--   cmake       configure (compile_commands.json) / build / ctest / clean
--   go          build / run / test / vet / mod tidy / golangci-lint
--   java        maven (mvnw) / gradle (gradlew), spring-boot:run / bootRun
--   python      pytest / ruff / mypy qua python của .venv / uv
--   typescript  tsc --noEmit (+ watch)
-- Lỗi compile / test theo errorformat từng ngôn ngữ => quickfix (mở khi task lỗi, duyệt bằng [q ]q / Trouble).
-- Màu: hl_add trong lua/chadrc.lua (base46 không có integration overseer).
local util = require("config.util")

local overseer = require("config.lazy").add({ "https://github.com/stevearc/overseer.nvim" }, {
	cmd = { "OverseerOpen", "OverseerClose", "OverseerToggle", "OverseerRun", "OverseerShell", "OverseerTaskAction" },
	config = function()
		local o = require("overseer")
		o.setup({
			-- nvim-dap nạp lười (plugins/dap.lua): preLaunchTask / postDebugTask của launch.json không cần
			dap = false,
			task_list = {
				direction = "bottom",
				min_height = 10,
				max_height = { 20, 0.3 },
				separator = string.rep("─", 40),
				child_indent = { "│ ", "├─", "└─" },
				keymaps = {
					-- <C-j>/<C-k>: giữ cho tmux-navigator; cuộn output bằng <C-d>/<C-u>
					["<C-j>"] = false,
					["<C-k>"] = false,
					["<C-d>"] = "keymap.scroll_output_down",
					["<C-u>"] = "keymap.scroll_output_up",
					-- <C-s>/<C-v> như picker; r = chạy lại
					["r"] = { "keymap.run_action", opts = { action = "restart" }, desc = "Restart task" },
				},
			},
			-- Action có sẵn đọc buffer terminal (ngắt dòng) => dùng output gốc component user.quickfix đã gom
			actions = {
				["open output in quickfix"] = {
					desc = "Errors from output → quickfix",
					condition = function(task) return task:has_component("user.quickfix") end,
					run = function(task)
						if task:get_component("user.quickfix"):set(task, true) == 0 then
							vim.notify("Không có lỗi khớp errorformat", vim.log.levels.INFO, { title = task.name })
						end
					end,
				},
			},
			form = { border = util.BORDER },
			task_win = { border = util.BORDER, padding = 2 },
			component_aliases = {
				default = {
					-- Output dock dưới cạnh task list khi task chạy (chương trình đọc stdin: vào cửa sổ, gõ i)
					{ "open_output", direction = "dock", on_start = "always", focus = false },
					-- Lỗi khớp errorformat => quickfix, mở khi task fail (lua/overseer/component/user/quickfix.lua,
					-- thay on_output_quickfix: cái đó parse buffer terminal đã bị ngắt dòng)
					"user.quickfix",
					"on_exit_set_status",
					{ "on_complete_notify", system = "unfocused" },
					{ "on_complete_dispose", require_view = { "SUCCESS", "FAILURE" } },
				},
			},
		})
		-- Mọi task từ template: tắt thanh tiến trình của cargo (vẽ đè cùng dòng với "error[E…]" => errorformat trượt)
		o.add_template_hook(
			nil,
			function(defn) defn.env = vim.tbl_extend("keep", defn.env or {}, { CARGO_TERM_PROGRESS_WHEN = "never" }) end
		)
		return o
	end,
})

-- Task mới nhất (id tăng dần)
local function last_task()
	local list = overseer().list_tasks({ include_ephemeral = false })
	table.sort(list, function(a, b) return a.id > b.id end)
	return list[1]
end

local function run(opts)
	return function() overseer().run_task(opts) end
end

local map = vim.keymap.set
map("n", "<leader>oo", function() overseer().toggle({ enter = false }) end, { desc = "Task list" })
map("n", "<leader>or", run({}), { desc = "Run task…" })
map("n", "<leader>of", run({ name = "run file" }), { desc = "Run file" })
map("n", "<leader>oF", run({ name = "run file (args)" }), { desc = "Run file with args" })
map("n", "<leader>ob", run({ tags = { "BUILD" }, first = false }), { desc = "Build" })
map("n", "<leader>ot", run({ tags = { "TEST" }, first = false }), { desc = "Test (project)" })
map("n", "<leader>ox", run({ tags = { "RUN" }, first = false }), { desc = "Run (project)" })
map("n", "<leader>os", function()
	overseer()
	vim.cmd("OverseerShell")
end, { desc = "Shell command" })
map("n", "<leader>oa", function()
	overseer()
	vim.cmd("OverseerTaskAction")
end, { desc = "Task action" })
map("n", "<leader>ol", function()
	local task = last_task()
	if task then
		overseer().run_action(task, "restart")
	else
		vim.notify("Chưa có task nào", vim.log.levels.WARN, { title = "Overseer" })
	end
end, { desc = "Restart last task" })
map("n", "<leader>oq", function()
	local task = last_task()
	if task then
		overseer().run_action(task, "open output in quickfix")
	end
end, { desc = "Last task errors → quickfix" })
map("n", "<leader>ow", function()
	local task = last_task()
	if task then
		overseer().run_action(task, "watch")
	end
end, { desc = "Watch last task (rerun on save)" })
