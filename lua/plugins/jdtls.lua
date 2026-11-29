-- Java: nvim-jdtls (thay cho jdtls qua lspconfig). Chỉ load khi mở file java.
-- jdtls do mason tự cài (plugins/mason.lua)
vim.pack.add({ "https://github.com/mfussenegger/nvim-jdtls" }, { load = function() end }) -- lazy thật: không source plugin/ lúc startup

local is_file_buffer = require("config.buffer").is_file_buffer

-- Ưu tiên theo nhóm (nvim 0.12+): root thật của build trước, rồi .git, cuối cùng mới tới
-- pom.xml / build.gradle gần nhất => project nhiều module dùng chung 1 jdtls
local root_markers = {
	{ "mvnw", "gradlew", "settings.gradle", "settings.gradle.kts" },
	{ ".git" },
	{ "pom.xml", "build.gradle", "build.gradle.kts" },
}

-- Bundle debug/test (mason: java-debug-adapter, java-test). Thiếu thì jdtls vẫn chạy, chỉ không debug.
local mason_pkg = vim.fn.stdpath("data") .. "/mason/packages"
local function bundles()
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

-- Trạng thái khởi động jdtls ("Starting Java Language Server" ...): mặc định nvim-jdtls in ở
-- vùng message dưới cùng => gom vào 1 thông báo mini.notify (góc phải), cập nhật tại chỗ,
-- tự ẩn khi server sẵn sàng.
local status_id
local function status_handler(_, result)
	if not result or not _G.MiniNotify then
		return
	end
	local msg = "jdtls: " .. (result.message or result.type or "")
	if status_id and pcall(MiniNotify.update, status_id, { msg = msg }) then
		-- đã cập nhật
	else
		status_id = MiniNotify.add(msg, "INFO", "MiniNotifyNormal")
	end
	if result.type == "ServiceReady" or result.type == "Error" then
		local id = status_id
		status_id = nil
		vim.defer_fn(function() pcall(MiniNotify.remove, id) end, result.type == "Error" and 5000 or 1500)
	end
end

vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("user_java", { clear = true }),
	pattern = "java",
	callback = function(ev)
		if not is_file_buffer(ev.buf) then
			return
		end
		if vim.fn.executable("jdtls") == 0 then
			if not vim.g.user_jdtls_warned then
				vim.g.user_jdtls_warned = true
				vim.notify("jdtls chưa cài xong (mason đang cài, mở lại file sau)", vim.log.levels.WARN)
			end
			return
		end
		vim.cmd.packadd("nvim-jdtls")
		local root = vim.fs.root(ev.buf, root_markers) or vim.fn.getcwd()
		-- Mỗi project 1 workspace riêng (jdtls lưu index ở đây)
		local workspace = vim.fn.stdpath("cache") .. "/jdtls/" .. vim.fn.fnamemodify(root, ":p:h"):gsub("[/\\:]", "_")
		local b = bundles()
		-- Style format của project (Eclipse formatter XML) nếu có; .settings/org.eclipse.jdt.core.prefs
		-- thì jdtls tự đọc. Autoformat khi lưu chỉ bật khi có 1 trong 2 (plugins/conform.lua)
		local fmt = root .. "/eclipse-formatter.xml"
		local settings = vim.uv.fs_stat(fmt) and { java = { format = { settings = { url = vim.uri_from_fname(fmt) } } } } or nil
		require("jdtls").start_or_attach({
			cmd = { "jdtls", "-data", workspace },
			root_dir = root,
			settings = settings,
			-- start_or_attach không đọc vim.lsp.config("*") => tự lấy capabilities của blink
			capabilities = require("blink.cmp").get_lsp_capabilities(),
			init_options = { bundles = b },
			handlers = { ["language/status"] = status_handler },
			on_attach = function(_, buf)
				local jdtls = require("jdtls")
				local function m(mode, lhs, rhs, desc) vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc }) end
				m("n", "<leader>co", jdtls.organize_imports, "Organize imports")
				m({ "n", "x" }, "<leader>cv", jdtls.extract_variable, "Extract variable")
				m({ "n", "x" }, "<leader>cC", jdtls.extract_constant, "Extract constant")
				m("x", "<leader>cM", function() jdtls.extract_method(true) end, "Extract method")
				if #b > 0 then
					-- Đăng ký adapter "java" + tự dò main class cho <leader>dc (plugins/dap.lua)
					vim.cmd.packadd("nvim-dap")
					jdtls.setup_dap({ hotcodereplace = "auto" })
					m("n", "<leader>dm", jdtls.test_nearest_method, "Debug test method")
					m("n", "<leader>dM", jdtls.test_class, "Debug test class")
				end
			end,
		})
	end,
})
