-- Vận hành LSP: native vim.lsp (bật server, keymap, codelens, linked editing...).
--   Cài binary:          plugins/mason.lua (mason chỉ thêm bin vào PATH)
--   Cấu hình kết nối:    nvim-lspconfig (lsp/<tên>.lua, plugins/lspconfig.lua) + override ở after/lsp/<tên>.lua
--   Giao diện diagnostic: config/diagnostic.lua
--   Capabilities của blink: plugins/blink.lua tự gộp vào vim.lsp.config("*") (jdtls tự lấy riêng)
-- Nạp ở init.lua sau plugins/lspconfig.lua (cần lsp/*.lua trên runtimepath).

-- Log LSP chỉ ghi lỗi (mặc định WARN => lsp.log phình rất nhanh với vài server ồn)
vim.lsp.log.set_level(vim.log.levels.ERROR)

-- Server được bật: key của servers ở config/tools.lua (dùng chung với plugins/mason.lua). Chưa cài thì native
-- bỏ qua (:checkhealth vim.lsp báo "not executable"); mason cài xong => bật cho buffer đang mở (autocmd
-- MasonPackageInstalled bên dưới). Java: nvim-jdtls (plugins/jdtls.lua). Copilot: <leader>ue (plugins/copilot.lua).
local servers = vim.tbl_keys(require("config.tools").servers)
table.sort(servers)

-- LspAttach diễn ra sau didOpen, nên lọc buffer ảo (bigfile, gitsigns://, fugitive://...) ngay lúc tìm root.
local is_file_buffer = require("config.util").is_file_buffer
for _, name in ipairs(servers) do
	local resolved = vim.lsp.config[name]
	local root_dir, root_markers = resolved.root_dir, resolved.root_markers
	vim.lsp.config(name, {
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
end

vim.lsp.enable(servers)

-- Mason vừa cài xong binary => chạy lại FileType của vim.lsp.enable cho buffer đang mở (server nào giờ đã
-- executable sẽ attach, client đang chạy được dùng lại).
vim.api.nvim_create_autocmd("User", {
	group = vim.api.nvim_create_augroup("user_lsp_mason", { clear = true }),
	pattern = "MasonPackageInstalled",
	callback = function() vim.cmd.doautoall("<nomodeline> nvim.lsp.enable FileType") end,
})

-- Nhảy qua LSP bằng picker LSP của snacks (thay quickfix mặc định): 1 kết quả => nhảy thẳng (auto_confirm),
-- nhiều => picker layout "results" kèm preview, 0 => snacks báo không có kết quả. Nhảy ở cửa sổ hiện tại + ghi
-- tagstack (<C-t> quay lại): config/pick.lua
local function lsp_jump(source)
	return function() Snacks.picker.pick(source) end
end

-- Keymaps LSP: Snacks.keymap.set với filter `lsp` => chỉ map vào buffer có client hỗ trợ method đó (tự áp lên
-- buffer đã attach / attach sau, kể cả dynamic registration). Không server nào hỗ trợ thì phím gốc của vim vẫn còn
-- (vd copilot chỉ có inline completion => txt/gitcommit giữ gd/gD gốc; server không có declaration => gD gốc).
-- `gr` = references (nowait) => các phím mặc định gr* của nvim 0.12 (grr/gri/grn/gra/grt/grx) không còn dùng được ở
-- buffer có LSP; thay bằng gr/gI/gy/<leader>cr/<leader>ca/<leader>cc.
-- <C-k> insert = signature help: preset blink.cmp đã có (show/hide_signature), không map đè.
-- <leader>ss / <leader>sS (symbols): plugins/snacks-picker.lua
local function map(lhs, rhs, desc, lsp, mode, opts)
	Snacks.keymap.set(mode or "n", lhs, rhs, vim.tbl_extend("force", { desc = desc, lsp = lsp }, opts or {}))
end
local function method(m) return { method = "textDocument/" .. m } end
-- File này nạp sau jdtls => keymap ở đây mới hơn, sẽ thắng. Bỏ qua buffer có jdtls để giữ <leader>co/<leader>cC
-- của plugins/jdtls.lua (organize imports / extract constant)
local not_jdtls = {
	enabled = function(buf) return #vim.lsp.get_clients({ bufnr = buf, name = "jdtls" }) == 0 end,
}

map("<leader>cl", "<cmd>checkhealth vim.lsp<cr>", "Lsp info", {})
map("gd", lsp_jump("lsp_definitions"), "Goto definition", method("definition"))
map("gr", lsp_jump("lsp_references"), "References", method("references"), nil, { nowait = true })
map("gI", lsp_jump("lsp_implementations"), "Goto implementation", method("implementation"))
map("gy", lsp_jump("lsp_type_definitions"), "Goto t[y]pe definition", method("typeDefinition"))
map("gD", function() vim.lsp.buf.declaration() end, "Goto declaration", method("declaration"))
map("K", function() vim.lsp.buf.hover() end, "Hover", method("hover"))
map("gK", function() vim.lsp.buf.signature_help() end, "Signature help", method("signatureHelp"))
map("<leader>ca", function() vim.lsp.buf.code_action() end, "Code action", method("codeAction"), { "n", "x" })
map("<leader>cc", function() vim.lsp.codelens.run() end, "Run codelens", method("codeLens"), { "n", "x" })
map(
	"<leader>cC",
	function() vim.lsp.codelens.enable(true, { bufnr = 0 }) end,
	"Refresh & display codelens",
	method("codeLens"),
	nil,
	not_jdtls
)
local function rename_file() Snacks.rename.rename_file() end
map("<leader>cR", rename_file, "Rename file", { method = "workspace/didRenameFiles" })
map("<leader>cR", rename_file, "Rename file", { method = "workspace/willRenameFiles" })
-- Rename: tên mới nhập ở ô snacks.input (vim.ui.input) cạnh con trỏ
map("<leader>cr", function() vim.lsp.buf.rename() end, "Rename", method("rename"))
local function code_action_only(kind, apply)
	return function() vim.lsp.buf.code_action({ apply = apply, context = { only = { kind }, diagnostics = {} } }) end
end
map("<leader>cA", code_action_only("source"), "Source action", method("codeAction"))
map("<leader>co", code_action_only("source.organizeImports", true), "Organize imports", method("codeAction"), nil, not_jdtls)
-- Nhảy giữa các chỗ dùng symbol dưới con trỏ (snacks.words); words tắt (<leader>uW) thì không map
local words = { enabled = function(buf) return Snacks.words.is_enabled(buf) end }
local function words_jump(dir)
	return function() Snacks.words.jump(dir * vim.v.count1, true) end
end
for lhs, dir in pairs({ ["]]"] = 1, ["[["] = -1, ["<a-n>"] = 1, ["<a-p>"] = -1 }) do
	local desc = (dir > 0 and "Next" or "Prev") .. " reference"
	map(lhs, words_jump(dir), desc, method("documentHighlight"), nil, words)
end
map("gai", lsp_jump("lsp_incoming_calls"), "C[a]lls incoming", method("prepareCallHierarchy"))
map("gao", lsp_jump("lsp_outgoing_calls"), "C[a]lls outgoing", method("prepareCallHierarchy"))
-- Sửa mọi lỗi lint tự sửa được (lệnh do on_attach trong lsp/<tên>.lua của lspconfig tạo); có cả 2 thì chạy cả 2
local function fix_all()
	local buf = vim.api.nvim_get_current_buf()
	local commands = vim.api.nvim_buf_get_commands(buf, {})
	for _, name in ipairs({ "eslint", "oxlint" }) do
		local cmd = name == "eslint" and "LspEslintFixAll" or "LspOxlintFixAll"
		if commands[cmd] and #vim.lsp.get_clients({ bufnr = buf, name = name }) > 0 then
			vim.cmd[cmd]()
		end
	end
end
map("<leader>cx", fix_all, "Fix all (eslint/oxlint)", { name = "eslint" })
map("<leader>cx", fix_all, "Fix all (eslint/oxlint)", { name = "oxlint" })
map("<leader>ch", "<cmd>LspClangdSwitchSourceHeader<cr>", "Switch source/header", { name = "clangd" })
-- Tô các chỗ dùng symbol dưới cursor (màu LspReference* của theme gốc): snacks.words (plugins/snacks.lua)

-- Giữ gq của ftplugin hoặc người dùng. Format mã nguồn dùng <leader>cf.
vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("user_lsp", { clear = true }),
	callback = function(ev)
		if vim.bo[ev.buf].formatexpr == "v:lua.vim.lsp.formatexpr()" then
			vim.bo[ev.buf].formatexpr = ""
		end
	end,
})

-- Sửa thẻ mở/đóng (html, jsx...) cùng lúc nếu server hỗ trợ linkedEditingRange.
vim.lsp.linked_editing_range.enable(true)

-- Màu từ LSP (documentColor: cssls, tailwindcss...): bật sẵn từ nvim 0.12; đổi kiểu thành ô màu trước mã màu, như
-- màu hex của plugins/mini-hipatterns.lua (buffer có server documentColor thì mini.hipatterns nhường).
vim.lsp.document_color.enable(true, nil, { style = require("config.util").COLOR_SWATCH })

-- Codelens (run test, số references... ngay trên hàm: jdtls, gopls, rust-analyzer).
-- Mặc định TẮT (dòng ảo chèn giữa code => rối, màn hình nhảy khi lens về muộn).
-- Cần thì <leader>uc bật tạm, <leader>cc chạy lens ở dòng hiện tại
vim.lsp.codelens.enable(false)
Snacks.toggle({
	name = "Codelens",
	get = function() return vim.lsp.codelens.is_enabled() end,
	set = function(state) vim.lsp.codelens.enable(state) end,
}):map("<leader>uc")

-- Inlay hint: mặc định tắt (gopls/vtsls hiện rất nhiều), <leader>uh bật/tắt global (config/keymaps.lua)
