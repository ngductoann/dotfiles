-- Java: nvim-jdtls (thay cho jdtls qua lspconfig). Chỉ load khi mở file java.
-- jdtls do mason tự cài (plugins/mason.lua); cài xong thì khởi động cho buffer Java đang mở (cuối file)
vim.pack.add({ "https://github.com/mfussenegger/nvim-jdtls" }, { load = function() end }) -- lazy thật: không source plugin/ lúc startup

local util = require("config.util")
local is_file_buffer = util.is_file_buffer

-- Ưu tiên theo nhóm (nvim 0.12+): root thật của build trước, rồi .git, cuối cùng mới tới
-- pom.xml / build.gradle gần nhất => project nhiều module dùng chung 1 jdtls
local root_markers = {
	{ "mvnw", "gradlew", "settings.gradle", "settings.gradle.kts" },
	{ ".git" },
	{ "pom.xml", "build.gradle", "build.gradle.kts" },
}

-- Bundle debug/test (mason: java-debug-adapter, java-test). Thiếu thì jdtls vẫn chạy, chỉ không debug.
local function bundles()
	local mason_pkg = (vim.env.MASON or (vim.fn.stdpath("data") .. "/mason")) .. "/packages"
	local out = vim.fn.glob(mason_pkg .. "/java-debug-adapter/extension/server/com.microsoft.java.debug.plugin-*.jar", true, true)
	-- 2 jar này không phải plugin của jdtls (README nvim-jdtls)
	local skip = { ["com.microsoft.java.test.runner-jar-with-dependencies.jar"] = true, ["jacocoagent.jar"] = true }
	for _, jar in ipairs(vim.fn.glob(mason_pkg .. "/java-test/extension/server/*.jar", true, true)) do
		if not skip[vim.fn.fnamemodify(jar, ":t")] then
			out[#out + 1] = jar
		end
	end
	return out
end

-- Debug (như LazyVim lang.java): adapter "java" + config main class tự dò (<leader>dc), test qua jdtls.
-- Test Java chạy qua nvim-dap nên breakpoint luôn có hiệu lực => <leader>td = <leader>tt.
local function on_attach(_, buf)
	require("plugins.dap")() -- nạp nvim-dap + dap-ui trước setup_dap
	local jdtls = require("jdtls")
	jdtls.setup_dap({ hotcodereplace = "auto" })
	local function m(lhs, fn, desc) vim.keymap.set("n", lhs, fn, { buffer = buf, desc = desc }) end
	m("<leader>tt", function() require("jdtls.dap").test_nearest_method() end, "Run nearest test (jdtls)")
	m("<leader>td", function() require("jdtls.dap").test_nearest_method() end, "Debug nearest test (jdtls)")
	m("<leader>tf", function() require("jdtls.dap").test_class() end, "Run test class (jdtls)")
	m("<leader>tT", function() require("jdtls.dap").pick_test() end, "Pick test (jdtls)")
end

-- vim.uri_from_fname: deprecated từ 0.13 (đổi tên thành vim.uri.from_fname), 0.12 chưa có tên mới.
-- Tra lúc gọi: chạm vim.uri lúc khởi động sẽ nạp module dù chưa mở file Java.
local function from_fname(path) return (vim.uri and vim.uri.from_fname or vim.uri_from_fname)(path) end

-- Trạng thái khởi động jdtls ("Starting Java Language Server" ...): mặc định nvim-jdtls in ở
-- vùng message dưới cùng => gom vào 1 thông báo Snacks.notify (góc phải), cập nhật tại chỗ (cùng id),
-- tự ẩn khi server sẵn sàng. Không ghi vào lịch sử notify (mỗi bước một mục => rác).
local function status_handler(_, result)
	if not result or not _G.Snacks then
		return
	end
	local done = result.type == "ServiceReady" or result.type == "Error"
	Snacks.notify(result.message or result.type or "", {
		title = "jdtls",
		level = result.type == "Error" and vim.log.levels.ERROR or vim.log.levels.INFO,
		id = "jdtls_status",
		history = result.type == "Error",
		timeout = done and (result.type == "Error" and 5000 or 1500) or false,
	})
end

-- Refactor của jdtls: Snacks.keymap theo tên client => buffer nào jdtls attach là có (plugins/snacks.lua).
-- Đăng ký ở file Java đầu tiên (trước khi jdtls attach): keymap có `lsp` nạp vim.lsp (~1.5ms) => không làm lúc startup
local keymaps_set = false
local function set_keymaps()
	if keymaps_set then
		return
	end
	keymaps_set = true
	local function jmap(mode, lhs, fn, desc)
		Snacks.keymap.set(mode, lhs, function() fn(require("jdtls")) end, { desc = desc, lsp = { name = "jdtls" } })
	end
	jmap("n", "<leader>co", function(j) j.organize_imports() end, "Organize imports")
	jmap({ "n", "x" }, "<leader>cv", function(j) j.extract_variable(vim.fn.mode() ~= "n") end, "Extract variable")
	jmap({ "n", "x" }, "<leader>cC", function(j) j.extract_constant(vim.fn.mode() ~= "n") end, "Extract constant")
	jmap("x", "<leader>cM", function(j) j.extract_method(true) end, "Extract method")
end

vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("user_java", { clear = true }),
	pattern = "java",
	callback = function(ev)
		if not is_file_buffer(ev.buf) then
			return
		end
		set_keymaps()
		if vim.fn.executable("jdtls") == 0 then
			Snacks.notify.warn("Chưa cài jdtls (:MasonInstallAll rồi mở lại file)", { title = "jdtls", once = true })
			return
		end
		vim.cmd.packadd("nvim-jdtls")
		local root = vim.fs.root(ev.buf, root_markers) or vim.fn.getcwd()
		-- Mỗi project 1 workspace riêng (jdtls lưu index ở đây)
		local workspace = vim.fn.stdpath("cache") .. "/jdtls/" .. vim.fn.fnamemodify(root, ":p:h"):gsub("[/\\:]", "_")
		-- Style format của project (Eclipse formatter XML) nếu có; .settings/org.eclipse.jdt.core.prefs
		-- thì jdtls tự đọc. Autoformat khi lưu chỉ bật khi có 1 trong 2 (plugins/conform.lua)
		local fmt = root .. "/eclipse-formatter.xml"
		local b = bundles()
		local settings = vim.uv.fs_stat(fmt) and { java = { format = { settings = { url = from_fname(fmt) } } } } or nil
		require("jdtls").start_or_attach({
			cmd = { "jdtls", "-data", workspace },
			root_dir = root,
			settings = settings,
			-- start_or_attach không đọc vim.lsp.config("*") => tự lấy capabilities của blink
			capabilities = require("blink.cmp").get_lsp_capabilities(),
			handlers = { ["language/status"] = status_handler },
			init_options = { bundles = b },
			on_attach = #b > 0 and on_attach or nil,
		})
	end,
})

vim.api.nvim_create_autocmd("User", {
	group = vim.api.nvim_create_augroup("user_java_mason", { clear = true }),
	pattern = "MasonPackageInstalled",
	callback = function(ev)
		if ev.data.name ~= "jdtls" then
			return
		end
		for _, buf in ipairs(vim.api.nvim_list_bufs()) do
			if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == "java" then
				vim.api.nvim_buf_call(buf, function() vim.cmd("doautocmd <nomodeline> user_java FileType java") end)
			end
		end
	end,
})
