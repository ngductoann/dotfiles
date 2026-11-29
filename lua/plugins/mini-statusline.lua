-- Statusline: các section có sẵn của mini.statusline (màu ở lua/theme/highlights.lua).
-- Chỉ chữ, trừ icon branch . Hai đầu đậm, nhạt dần vào giữa: [mode][git] tên file ... diagnostic lsp [fileinfo][vị trí].
--   khối màu mode -> khối nền nhạt (bg_raised) -> chữ phẳng trên nền editor. Khối chữ nhật, không cạnh chéo.
-- Tên file / fileinfo luôn dạng ngắn (%f tương đối cwd; chỉ filetype). Thêm:
--   REC @q khi ghi macro (cmdheight=0 => không thấy "recording @q")
--   tên LSP server, ⟳ khi đang chạy progress (mini.notify đã tắt lsp_progress)
--   diff gitsigns +3 ~1 -2 (chỉ khi có thay đổi; branch luôn hiện) và diagnostic E2 W1, mỗi loại một màu (section có sẵn chỉ một màu)
local MS = require("mini.statusline")

local diff_parts = { { "added", "+", "StlAdd" }, { "changed", "~", "StlChange" }, { "removed", "-", "StlDelete" } }
local function diff()
	local d = vim.b.gitsigns_status_dict
	if not d or MS.is_truncated(75) then
		return ""
	end
	local out = {}
	for _, p in ipairs(diff_parts) do
		local n = d[p[1]] or 0
		if n > 0 then
			out[#out + 1] = "%#" .. p[3] .. "#" .. p[2] .. n
		end
	end
	return table.concat(out, " ")
end

-- E2 W1, mỗi mức một màu (thay section_diagnostics). mini.statusline tự redraw khi DiagnosticChanged.
local diag_parts = { { "ERROR", "E", "StlDiagE" }, { "WARN", "W", "StlDiagW" }, { "INFO", "I", "StlDiagI" }, { "HINT", "H", "StlDiagH" } }
local function diagnostics()
	if MS.is_truncated(75) then
		return ""
	end
	local count, sev, out = vim.diagnostic.count(0), vim.diagnostic.severity, {}
	for _, p in ipairs(diag_parts) do
		local n = count[sev[p[1]]]
		if n and n > 0 then
			out[#out + 1] = "%#" .. p[3] .. "#" .. p[2] .. n
		end
	end
	return table.concat(out, " ")
end

local function lsp()
	if MS.is_truncated(100) then
		return ""
	end
	local names = {}
	for _, c in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
		if c.name ~= "copilot" then
			names[#names + 1] = c.name .. (next(c.progress.pending) and "⟳" or "")
		end
	end
	return table.concat(names, ",")
end

-- Như MS.combine_groups: mỗi group đệm 1 ô hai bên, group rỗng bỏ hẳn.
local function combine(groups)
	local out = {}
	for _, g in ipairs(groups) do
		if type(g) == "string" then
			out[#out + 1] = g
		else
			local str = table.concat(vim.tbl_filter(function(x) return x ~= "" end, g.strings), " ")
			if str ~= "" then
				out[#out + 1] = "%#" .. g.hl .. "# " .. str .. " "
			end
		end
	end
	return table.concat(out)
end

MS.setup({
	use_icons = false,
	content = {
		active = function()
			local mode, mode_hl = MS.section_mode({ trunc_width = 120 })
			local reg = vim.fn.reg_recording()
			return combine({
				{ hl = mode_hl, strings = { mode:upper() } },
				{ hl = "StlRec", strings = { reg ~= "" and ("REC @" .. reg) or "" } },
				{ hl = "MiniStatuslineDevinfo", strings = { MS.section_git({ trunc_width = 40, icon = "" }), diff() } },
				"%<",
				{ hl = "MiniStatuslineFilename", strings = { MS.section_filename({ trunc_width = math.huge }) } },
				"%=",
				{ hl = "MiniStatuslineFilename", strings = { diagnostics() } },
				{ hl = "MiniStatuslineFilename", strings = { lsp() } },
				-- [3/12] khi đang highlight kết quả tìm (shortmess+=S: không lặp lại ở message)
				{ hl = "MiniStatuslineFilename", strings = { MS.section_searchcount({ trunc_width = 75 }) } },
				{ hl = "MiniStatuslineFileinfo", strings = { MS.section_fileinfo({ trunc_width = math.huge }) } },
				{ hl = mode_hl, strings = { "%l:%v" } },
			})
		end,
	},
})

local group = vim.api.nvim_create_augroup("user_statusline", { clear = true })
local redraw = vim.schedule_wrap(function() vim.cmd.redrawstatus() end)
vim.api.nvim_create_autocmd({ "RecordingEnter", "RecordingLeave" }, { group = group, callback = redraw })
vim.api.nvim_create_autocmd("LspProgress", {
	group = group,
	callback = function(ev)
		local kind = vim.tbl_get(ev.data, "params", "value", "kind")
		if kind == "begin" or kind == "end" then
			redraw()
		end
	end,
})
