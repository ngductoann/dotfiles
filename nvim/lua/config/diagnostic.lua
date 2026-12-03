-- ── Diagnostic ──────────────────────────────────────────────────────────────
local SEV = { "E", "W", "I", "H" }
-- Dấu ở gutter + tô số dòng; chữ ảo chỉ ở dòng con trỏ (>= WARN); float: loại đầu dòng, nguồn + mã cuối dòng (mờ)
local S = vim.diagnostic.severity
local NAME = { "Error", "Warn", "Info", "Hint" }
vim.diagnostic.config({
	severity_sort = true,
	underline = true,
	update_in_insert = false,
	virtual_text = { current_line = true, severity = { min = S.WARN }, prefix = "■", spacing = 2 },
	signs = {
		text = SEV,
		numhl = { [S.ERROR] = "DiagnosticNumError", [S.WARN] = "DiagnosticNumWarn" },
	},
	float = {
		header = "",
		source = false,
		prefix = function(d) return SEV[d.severity] .. " ", "Diagnostic" .. NAME[d.severity] end,
		suffix = function(d)
			local src = (d.source or ""):gsub("%.$", "")
			local code = d.code and ("(" .. d.code .. ")") or ""
			return (src .. code) ~= "" and (" " .. src .. code) or "", "Comment"
		end,
	},
	jump = {
		on_jump = function(_, buf) vim.diagnostic.open_float({ bufnr = buf, scope = "cursor", focus = false }) end,
	},
})
