-- jdtls qua nvim-lspconfig (không dùng nvim-jdtls). Bù 3 chỗ lspconfig thiếu:
--   1. Workspace (-data) theo đường dẫn ĐẦY ĐỦ của root: lspconfig chỉ lấy tên thư mục cuối => ~/a/api và ~/b/api
--      dùng chung một workspace, index lẫn nhau. Xoá cache khi jdtls hỏng: ~/.cache/nvim/jdtls/workspace/<tên>-<hash>
--   2. Lombok: mason có sẵn lombok.jar nhưng wrapper không nạp. Thêm JVM arg khác: $JDTLS_JVM_ARGS
--   3. gd vào class của thư viện / JDK: jdtls trả URI jdt://… => đọc nội dung qua java/classFileContents
local mason_jdtls = vim.fs.joinpath(vim.fn.stdpath("data"), "mason", "packages", "jdtls")

local function read_class(ev)
	local client = vim.lsp.get_clients({ name = "jdtls" })[1]
	if not client then
		return
	end
	local resp = client:request_sync("java/classFileContents", { uri = ev.match }, 5000, ev.buf)
	local text = resp and resp.result or ("// jdtls không trả nội dung: " .. ev.match)
	local bo = vim.bo[ev.buf]
	bo.modifiable = true
	vim.api.nvim_buf_set_lines(ev.buf, 0, -1, false, vim.split(text, "\n", { plain = true }))
	bo.buftype, bo.swapfile, bo.modifiable, bo.filetype = "nofile", false, false, "java"
	vim.lsp.buf_attach_client(ev.buf, client.id) -- buftype nofile => vim.lsp.enable không tự attach
end

return {
	cmd = function(dispatchers, config)
		local root = config.root_dir or vim.fn.getcwd()
		local id = vim.fs.basename(root) .. "-" .. vim.fn.sha256(root):sub(1, 8)
		local cmd = { "jdtls", "-data", vim.fs.joinpath(vim.fn.stdpath("cache"), "jdtls", "workspace", id) }
		local lombok = vim.fs.joinpath(mason_jdtls, "lombok.jar")
		if vim.uv.fs_stat(lombok) then
			cmd[#cmd + 1] = "--jvm-arg=-javaagent:" .. lombok
		end
		for arg in (vim.env.JDTLS_JVM_ARGS or ""):gmatch("%S+") do
			cmd[#cmd + 1] = "--jvm-arg=" .. arg
		end
		return vim.lsp.rpc.start(cmd, dispatchers, { cwd = config.cmd_cwd, env = config.cmd_env, detached = config.detached })
	end,
	init_options = { extendedClientCapabilities = { classFileContentsSupport = true } },
	settings = {
		java = {
			-- Maven / Gradle đổi (thêm dependency…) => tự cập nhật classpath, không hỏi
			configuration = { updateBuildConfiguration = "automatic" },
			eclipse = { downloadSources = true },
			maven = { downloadSources = true },
			signatureHelp = { enabled = true },
			inlayHints = { parameterNames = { enabled = "literals" } },
		},
	},
	on_init = function()
		vim.api.nvim_create_autocmd("BufReadCmd", {
			group = vim.api.nvim_create_augroup("user_jdtls_classfile", { clear = true }),
			pattern = "jdt://*",
			callback = read_class,
		})
	end,
}
