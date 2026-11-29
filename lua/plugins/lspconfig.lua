vim.pack.add({
	"https://github.com/neovim/nvim-lspconfig",
	"https://github.com/b0o/SchemaStore.nvim", -- schema cho jsonls / yamlls (config/servers.lua)
})

vim.diagnostic.config({
	severity_sort = true,
	-- Chỉ hiện chi tiết ở dòng có cursor, các dòng khác chỉ có sign E/W
	-- virtual_lines chèn/xoá dòng ảo mỗi lần di chuyển cursor -> màn hình nhảy, giật.
	-- Dùng virtual_text cuối dòng (chỉ dòng hiện tại), xem đầy đủ bằng <C-w>d
	virtual_text = { current_line = true, spacing = 2, hl_mode = "combine" },
	virtual_lines = false,
	underline = true,
	update_in_insert = false,
	float = { source = "if_many", border = "rounded", header = "" },
	-- Nhảy diagnostic (]d [d ]D [D mặc định + ]e [e ở config/keymaps.lua) => mở float tại cursor
	jump = { on_jump = function(_, buf) vim.diagnostic.open_float({ bufnr = buf, scope = "cursor", focus = false }) end },
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = "E",
			[vim.diagnostic.severity.WARN] = "W",
			[vim.diagnostic.severity.HINT] = "H",
			[vim.diagnostic.severity.INFO] = "I",
		},
	},
})

-- Log LSP chỉ ghi lỗi (mặc định WARN => lsp.log phình rất nhanh với vài server ồn)
vim.lsp.log.set_level(vim.log.levels.ERROR)

-- Capabilities của blink: plugin/blink-cmp.lua tự gộp vào vim.lsp.config("*") (jdtls tự lấy riêng)

local is_file_buffer = require("config.buffer").is_file_buffer
local enabled = {}
for name, server in pairs(require("config.servers").servers) do
	local cfg = vim.tbl_extend("force", {}, server)
	cfg.package = nil
	vim.lsp.config(name, cfg)
	local resolved = vim.lsp.config[name]
	local root_dir, root_markers = resolved.root_dir, resolved.root_markers
	vim.lsp.config(name, {
		-- LspAttach diễn ra sau didOpen, nên lọc buffer ảo ngay lúc tìm root.
		root_dir = function(buf, on_dir)
			if not is_file_buffer(buf) then
				return
			end
			if type(root_dir) == "function" then
				root_dir(buf, on_dir)
			else
				on_dir(root_dir or (root_markers and vim.fs.root(buf, root_markers)))
			end
		end,
	})
	local cmd = resolved.cmd
	if type(cmd) == "function" or (type(cmd) == "table" and vim.fn.executable(cmd[1]) == 1) then
		enabled[#enabled + 1] = name
	end
end

-- Nhiều kết quả => mini.pick với chính items LSP vừa trả (không gửi request lần 2)
local function pick_items(items, title)
	local P = require("config.pick")
	P.load()
	local cwd = vim.fn.getcwd()
	local list = vim.tbl_map(function(it)
		local path = it.filename or vim.api.nvim_buf_get_name(it.bufnr or 0)
		local rel = vim.fs.relpath(cwd, path) or vim.fn.fnamemodify(path, ":~")
		local text = ("%s│%d│%d│ %s"):format(rel, it.lnum, it.col, vim.trim(it.text or ""))
		return { text = text, path = path, lnum = it.lnum, col = it.col }
	end, items)
	-- layout "lsp": khung rộng + preview cạnh bên như các picker LSP khác
	MiniPick.start(P.with_layout("lsp", { source = { name = ("%s (%d)"):format(title, #list), items = list } }))
end

-- Nhảy qua LSP: 1 kết quả => nhảy thẳng, nhiều => mini.pick (thay quickfix mặc định).
-- 0 kết quả: nvim tự báo "No ... found", không gọi on_list
local function lsp_jump(method, title)
	return function()
		local opts = {
			on_list = function(d)
				if #d.items > 1 then
					return pick_items(d.items, d.title or title)
				end
				-- items đã có cột byte theo encoding của client trả kết quả.
				local item = d.items[1]
				local location = item.user_data
				local start = { line = item.lnum - 1, character = item.col - 1 }
				vim.lsp.util.show_document({
					uri = location.uri or location.targetUri,
					range = { start = start, ["end"] = start },
				}, "utf-8", { focus = true })
			end,
		}
		-- references(context, opts): khác chữ ký các hàm còn lại
		if method == "references" then
			vim.lsp.buf.references(nil, opts)
		else
			vim.lsp.buf[method](opts)
		end
	end
end

-- Keymaps khi LSP attach. Mặc định có sẵn của nvim 0.11+:
-- K hover, grn rename, gra code action, gO symbols (grr/gri bị đè bên dưới để dùng picker)
-- (<C-s> insert = save ở config/keymaps.lua; signature do blink.cmp tự hiện)
local lsp_group = vim.api.nvim_create_augroup("user_lsp", { clear = true })
local references_group = vim.api.nvim_create_augroup("user_lsp_references", { clear = true })
vim.api.nvim_create_autocmd("LspAttach", {
	group = lsp_group,
	callback = function(ev)
		local client = vim.lsp.get_client_by_id(ev.data.client_id)
		if not client then
			return
		end
		local function map(lhs, rhs, desc, mode) vim.keymap.set(mode or "n", lhs, rhs, { buffer = ev.buf, desc = desc }) end
		-- Giữ gq của ftplugin hoặc người dùng. Format mã nguồn dùng <leader>cf.
		if vim.bo[ev.buf].formatexpr == "v:lua.vim.lsp.formatexpr()" then
			vim.bo[ev.buf].formatexpr = ""
		end
		map("gd", lsp_jump("definition", "definition"), "Goto definition")
		map("gD", vim.lsp.buf.declaration, "Goto declaration")
		map("gy", lsp_jump("type_definition", "type definition"), "Goto type definition")
		map("grr", lsp_jump("references", "references"), "References")
		map("gri", lsp_jump("implementation", "implementation"), "Implementations")
		map("<leader>cc", vim.lsp.codelens.run, "Run codelens")
		map("<leader>ca", vim.lsp.buf.code_action, "Code action", { "n", "x" })
		map("<leader>cr", vim.lsp.buf.rename, "Rename")
		map("<leader>cl", "<cmd>checkhealth vim.lsp<cr>", "LSP info")
		-- Sửa mọi lỗi lint tự sửa được (lệnh do on_attach của lspconfig tạo); có cả 2 thì chạy cả 2
		if client.name == "eslint" or client.name == "oxlint" then
			map("<leader>cx", function()
				local commands = vim.api.nvim_buf_get_commands(ev.buf, {})
				if commands.LspEslintFixAll and #vim.lsp.get_clients({ bufnr = ev.buf, name = "eslint" }) > 0 then
					vim.cmd.LspEslintFixAll()
				end
				if commands.LspOxlintFixAll and #vim.lsp.get_clients({ bufnr = ev.buf, name = "oxlint" }) > 0 then
					vim.cmd.LspOxlintFixAll()
				end
			end, "Fix all (eslint/oxlint)")
		end
		if client.name == "clangd" then
			map("<leader>ch", "<cmd>LspClangdSwitchSourceHeader<cr>", "Switch source/header")
		end
		-- Tô các chỗ dùng symbol dưới cursor (màu LspReference* ở lua/theme/highlights.lua).
		-- Chỉ ở normal mode: trong insert đã có completion/signature gửi request liên tục
		if client:supports_method("textDocument/documentHighlight", ev.buf) then
			if #vim.api.nvim_get_autocmds({ group = references_group, buffer = ev.buf }) > 0 then
				return
			end
			vim.api.nvim_create_autocmd("CursorHold", {
				group = references_group,
				buffer = ev.buf,
				callback = vim.lsp.buf.document_highlight,
			})
			vim.api.nvim_create_autocmd({ "CursorMoved", "InsertEnter", "BufLeave" }, {
				group = references_group,
				buffer = ev.buf,
				callback = vim.lsp.buf.clear_references,
			})
		end
	end,
})
vim.api.nvim_create_autocmd("LspDetach", {
	group = lsp_group,
	callback = function(ev)
		-- Không còn client nào hỗ trợ documentHighlight => bỏ autocmd của buffer
		for _, c in ipairs(vim.lsp.get_clients({ bufnr = ev.buf })) do
			if c.id ~= ev.data.client_id and c:supports_method("textDocument/documentHighlight", ev.buf) then
				return
			end
		end
		vim.api.nvim_clear_autocmds({ group = references_group, buffer = ev.buf })
		vim.lsp.util.buf_clear_references(ev.buf)
	end,
})

-- Sửa thẻ mở/đóng (html, jsx...) cùng lúc nếu server hỗ trợ linkedEditingRange.
-- Màu từ LSP (documentColor, vd tailwind/css) đã bật mặc định từ nvim 0.12.
vim.lsp.linked_editing_range.enable(true)

-- Codelens (run test, số references... ngay trên hàm: jdtls, gopls, rust-analyzer).
-- Mặc định TẮT (dòng ảo chèn giữa code => rối, màn hình nhảy khi lens về muộn).
-- Cần thì <leader>uc bật tạm, <leader>cc chạy lens ở dòng hiện tại
vim.lsp.codelens.enable(false)
vim.keymap.set("n", "<leader>uc", function()
	local on = not vim.lsp.codelens.is_enabled()
	vim.lsp.codelens.enable(on)
	vim.notify("Codelens " .. (on and "on" or "off"))
end, { desc = "Toggle codelens" })

-- Inlay hint mặc định tắt (gopls/vtsls hiện rất nhiều), <leader>uh bật/tắt global
vim.lsp.enable(enabled)
