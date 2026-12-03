-- LSP: native vim.lsp VẬN HÀNH (bật server, keymap, highlight chỗ dùng, thông báo). Mỗi lớp một chỗ:
--   binary        plugins/mason.lua (danh sách: config/tools.lua)
--   cấu hình      nvim-lspconfig lsp/<tên>.lua → after/lsp/<tên>.lua (dotfiles) → project (bên dưới), sau thắng trước
--   capabilities  plugins/blink.lua (vim.lsp.config("*"))     diagnostic: config/diagnostic.lua
--
-- Cấu hình theo project, ưu tiên:
--   1. File cấu hình của chính tool, commit cùng project (ai dùng editor nào cũng được):
--      pyproject.toml [tool.basedpyright] / [tool.ruff] · .clangd + compile_commands.json (CMake:
--      -DCMAKE_EXPORT_COMPILE_COMMANDS=ON, clangd tự tìm trong build/) · .golangci.yml · .luarc.json ·
--      tsconfig.json · eslint.config.* · .oxlintrc.json · rustfmt.toml / clippy.toml
--   2. .nvim.lua ở root project (exrc, nvim hỏi trust lần đầu) cho phần chỉ nvim có, vd:
--        vim.lsp.config("gopls", { settings = { gopls = { buildFlags = { "-tags=integration" } } } })
--        vim.lsp.enable("eslint", false)
local tools = require("config.tools")

vim.lsp.log.set_level(vim.log.levels.ERROR)
local servers = vim.tbl_keys(tools.servers)
table.sort(servers)
vim.lsp.enable(servers)

-- ── Thông báo: chỉ cái quan trọng ───────────────────────────────────────────
-- Tiến trình ($/progress: "Loading workspace", "Indexing"…): không thông báo (mini.notify lsp_progress tắt),
-- chỉ hiện tên server đang bận ở statusline (plugins/mini-statusline.lua).
-- window/showMessage: Error / Warning hiện như cũ; Info / Log không bật popup, chỉ vào lịch sử (<leader>n).
local show_message = vim.lsp.handlers["window/showMessage"]
vim.lsp.handlers["window/showMessage"] = function(err, params, ctx)
	if params.type <= vim.lsp.protocol.MessageType.Warning then
		return show_message(err, params, ctx)
	end
	local client = vim.lsp.get_client_by_id(ctx.client_id)
	local msg = ("LSP[%s] %s"):format(client and client.name or ctx.client_id, params.message)
	MiniNotify.remove(MiniNotify.add(msg, "INFO"))
end

-- ── Chỗ dùng symbol dưới con trỏ (documentHighlight) ───────────────────────
-- Tô sau updatetime (CursorHold); di chuyển TRONG một chỗ đang tô thì giữ nguyên => ]] [[ nhảy liên tiếp được
local REF_NS = vim.api.nvim_create_namespace("nvim.lsp.references") -- namespace của vim.lsp.util

local function refs(buf)
	local out = {}
	for _, m in ipairs(vim.api.nvim_buf_get_extmarks(buf, REF_NS, 0, -1, { details = true })) do
		out[#out + 1] = { m[2], m[3], m[4].end_row or m[2], m[4].end_col or m[3] }
	end
	return out
end

local function before(r1, c1, r2, c2) return r1 < r2 or (r1 == r2 and c1 < c2) end

-- vị trí trong danh sách: chỗ chứa con trỏ (inside = true) hoặc chỗ cuối cùng đứng trước con trỏ
local function ref_index(list)
	local row, col = unpack(vim.api.nvim_win_get_cursor(0))
	row = row - 1
	local idx = 0
	for i, r in ipairs(list) do
		if before(row, col, r[1], r[2]) then
			break
		end
		idx = i
		if before(row, col, r[3], r[4]) then
			return idx, true
		end
	end
	return idx, false
end

local function jump_ref(dir)
	return function()
		local list = refs(0)
		local idx, inside = ref_index(list)
		local target = list[(dir < 0 and not inside) and idx + 1 + dir * vim.v.count1 or idx + dir * vim.v.count1]
		if target then
			vim.cmd("normal! m'")
			vim.api.nvim_win_set_cursor(0, { target[1] + 1, target[2] })
		end
	end
end

local function highlight_refs(buf)
	local g = vim.api.nvim_create_augroup("user_lsp_refs_" .. buf, { clear = true })
	vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
		group = g,
		buffer = buf,
		callback = vim.lsp.buf.document_highlight,
	})
	vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
		group = g,
		buffer = buf,
		callback = function()
			if not select(2, ref_index(refs(buf))) then
				vim.lsp.util.buf_clear_references(buf)
			end
		end,
	})
end

-- ── Đổi tên file kèm sửa import (workspace/willRenameFiles), như rename trong oil ──
local function rename_file()
	local buf = vim.api.nvim_get_current_buf()
	local old = vim.api.nvim_buf_get_name(buf)
	vim.ui.input({ prompt = "Đổi tên: ", default = old, completion = "file" }, function(new)
		if not new or new == "" or new == old then
			return
		end
		new = vim.fs.abspath(new)
		local from_fname = vim.uri and vim.uri.from_fname or vim.uri_from_fname -- 0.13 đổi tên, 0.12 chưa có vim.uri
		local files = { { oldUri = from_fname(old), newUri = from_fname(new) } }
		for _, c in ipairs(vim.lsp.get_clients({ bufnr = buf, method = "workspace/willRenameFiles" })) do
			local resp = c:request_sync("workspace/willRenameFiles", { files = files }, 2000, buf)
			if resp and resp.result then
				vim.lsp.util.apply_workspace_edit(resp.result, c.offset_encoding)
			end
		end
		vim.lsp.util.rename(old, new) -- tự tạo thư mục, đổi tên buffer + undofile
		for _, c in ipairs(vim.lsp.get_clients({ method = "workspace/didRenameFiles" })) do
			c:notify("workspace/didRenameFiles", { files = files })
		end
	end)
end

-- ── Keymap ──────────────────────────────────────────────────────────────────
-- Giống bản main. Phím chỉ map khi có server của buffer hỗ trợ method => buffer không có thì phím gốc của vim
-- vẫn còn (gd/gD local, ]] [[ section…). gr = references (nowait) => che các phím gr* mặc định của nvim
-- (grn, gra…); K hover và gO symbols là mặc định của nvim. Signature trong insert: blink (tự hiện, <C-k>).
local function code_action_only(kind, apply)
	return function() vim.lsp.buf.code_action({ apply = apply, context = { only = { kind }, diagnostics = {} } }) end
end
-- Sửa mọi lỗi lint tự sửa được: lệnh do nvim-lspconfig tạo (lsp/eslint.lua, lsp/oxlint.lua); có cả 2 thì chạy cả 2
local function fix_all()
	local commands = vim.api.nvim_buf_get_commands(0, {})
	for _, cmd in ipairs({ "LspEslintFixAll", "LspOxlintFixAll" }) do
		if commands[cmd] then
			vim.cmd[cmd]()
		end
	end
end

-- { lhs, rhs, desc, method (không có "/" => textDocument/…; bảng = một trong các method), mode?, nowait? }
local KEYS = {
	{ "gd", vim.lsp.buf.definition, "Goto definition", "definition" },
	{ "gD", vim.lsp.buf.declaration, "Goto declaration", "declaration" },
	{ "gr", vim.lsp.buf.references, "References", "references", nowait = true },
	{ "gI", vim.lsp.buf.implementation, "Goto implementation", "implementation" },
	{ "gy", vim.lsp.buf.type_definition, "Goto t[y]pe definition", "typeDefinition" },
	{ "gK", vim.lsp.buf.signature_help, "Signature help", "signatureHelp" },
	{ "gai", vim.lsp.buf.incoming_calls, "C[a]lls incoming", "prepareCallHierarchy" },
	{ "gao", vim.lsp.buf.outgoing_calls, "C[a]lls outgoing", "prepareCallHierarchy" },
	{ "<leader>ca", vim.lsp.buf.code_action, "Code action", "codeAction", mode = { "n", "x" } },
	{ "<leader>cA", code_action_only("source"), "Source action", "codeAction" },
	{ "<leader>co", code_action_only("source.organizeImports", true), "Organize imports", "codeAction" },
	{ "<leader>cr", vim.lsp.buf.rename, "Rename", "rename" },
	{ "<leader>cR", rename_file, "Rename file", { "workspace/willRenameFiles", "workspace/didRenameFiles" } },
	{ "<leader>cc", vim.lsp.codelens.run, "Run codelens", "codeLens", mode = { "n", "x" } },
	{
		"<leader>cC",
		function() vim.lsp.codelens.enable(true, { bufnr = 0 }) end,
		"Refresh & display codelens",
		"codeLens",
	},
	{ "]]", jump_ref(1), "Next reference", "documentHighlight" },
	{ "[[", jump_ref(-1), "Prev reference", "documentHighlight" },
	{ "<a-n>", jump_ref(1), "Next reference", "documentHighlight" },
	{ "<a-p>", jump_ref(-1), "Prev reference", "documentHighlight" },
}

-- Theo tên server
local NAMED = {
	eslint = { { "<leader>cx", fix_all, "Fix all (eslint/oxlint)" } },
	oxlint = { { "<leader>cx", fix_all, "Fix all (eslint/oxlint)" } },
	clangd = { { "<leader>ch", "<cmd>LspClangdSwitchSourceHeader<cr>", "Switch source/header" } },
}

local function supports(client, buf, method)
	for _, m in ipairs(type(method) == "table" and method or { method }) do
		if client:supports_method(m:find("/") and m or "textDocument/" .. m, buf) then
			return true
		end
	end
end

local function map(buf, k) vim.keymap.set(k.mode or "n", k[1], k[2], { buffer = buf, desc = k[3], nowait = k.nowait }) end

-- Chạy lại được (idempotent): lúc attach và lúc server đăng ký thêm method (dynamic registration)
local function setup(client, buf)
	vim.keymap.set("n", "<leader>cl", "<cmd>checkhealth vim.lsp<cr>", { buffer = buf, desc = "LSP info" })
	for _, k in ipairs(KEYS) do
		if supports(client, buf, k[4]) then
			map(buf, k)
		end
	end
	for _, k in ipairs(NAMED[client.name] or {}) do
		map(buf, k)
	end
	if supports(client, buf, "documentHighlight") then
		highlight_refs(buf)
	end
	-- giữ gq gốc (format: <leader>cf / on save qua conform)
	if vim.bo[buf].formatexpr == "v:lua.vim.lsp.formatexpr()" then
		vim.bo[buf].formatexpr = ""
	end
end

local group = vim.api.nvim_create_augroup("user_lsp", { clear = true })
vim.api.nvim_create_autocmd("LspAttach", {
	group = group,
	callback = function(ev) setup(assert(vim.lsp.get_client_by_id(ev.data.client_id)), ev.buf) end,
})

-- Server cuối cùng có documentHighlight rời buffer (:lsp stop / restart) => bỏ autocmd + vệt tô
vim.api.nvim_create_autocmd("LspDetach", {
	group = group,
	callback = function(ev)
		for _, c in ipairs(vim.lsp.get_clients({ bufnr = ev.buf, method = "textDocument/documentHighlight" })) do
			if c.id ~= ev.data.client_id then
				return
			end
		end
		pcall(vim.api.nvim_del_augroup_by_name, "user_lsp_refs_" .. ev.buf)
		vim.lsp.util.buf_clear_references(ev.buf)
	end,
})

local register = vim.lsp.handlers["client/registerCapability"]
vim.lsp.handlers["client/registerCapability"] = function(err, params, ctx)
	local result = register(err, params, ctx)
	local client = vim.lsp.get_client_by_id(ctx.client_id)
	for buf in pairs(client and client.attached_buffers or {}) do
		setup(client, buf)
	end
	return result
end

-- Sửa thẻ mở / đóng (html, jsx…) cùng lúc khi server hỗ trợ linkedEditingRange
vim.lsp.linked_editing_range.enable(true)

-- Mặc định tắt (gopls / vtsls / rust-analyzer chèn rất nhiều chữ ảo), bật / tắt chung mọi buffer như bản main
local toggle = require("config.toggle")
toggle("<leader>uh", "Inlay hints", function() return vim.lsp.inlay_hint.is_enabled() end, function(on) vim.lsp.inlay_hint.enable(on) end)
-- Codelens (run test, số references… ngay trên hàm: gopls, jdtls, rust-analyzer): mặc định tắt
toggle("<leader>uc", "Codelens", function() return vim.lsp.codelens.is_enabled() end, function(on) vim.lsp.codelens.enable(on) end)
