-- Statusline (mini.statusline) nổi khối từ ngoài vào trong (3 lớp, đối xứng 2 bên):
--   [ MODE ][ git +~- ]  file.lua +      …      ▶ task ⋯ lsp_đang_load REC E1 W2  [ lua ][ 12:4 56% ]
--   ngoài: màu mode · giữa: base02 · trong: nền base00 (không nổi khối)
-- Màu: nhóm Stl* trong theme/init.lua

local stl = require("mini.statusline")
local SEV = { "E", "W", "I", "H" }
local SEV_HL = { "StlDiagError", "StlDiagWarn", "StlDiagInfo", "StlDiagHint" }

local function hl(group, s) return "%#" .. group .. "#" .. s end
local function esc(s) return (s:gsub("%%", "%%%%")) end

local function git()
	local head = vim.b.gitsigns_head
	if not head or head == "" or stl.is_truncated(60) then
		return ""
	end
	local s = hl("StlMid", " " .. esc(head))
	local d = vim.b.gitsigns_status_dict or {}
	for _, x in ipairs({ { "added", "+", "StlAdd" }, { "changed", "~", "StlChange" }, { "removed", "-", "StlDelete" } }) do
		if (d[x[1]] or 0) > 0 then
			s = s .. hl(x[3], " " .. x[2] .. d[x[1]])
		end
	end
	return s .. hl("StlMid", " ")
end

local function file()
	if vim.bo.filetype == "qf" then
		local loc = vim.fn.getwininfo(vim.api.nvim_get_current_win())[1].loclist == 1
		local title = vim.w.quickfix_title or ""
		return hl("StlFile", " " .. (loc and "Location" or "Quickfix"))
			.. hl("StlInfo", " " .. esc(title) .. " " .. vim.api.nvim_buf_line_count(0))
	end
	local name = vim.fn.expand("%:~:.")
	name = name == "" and "[No Name]" or esc(name)
	local ro = (vim.bo.readonly or not vim.bo.modifiable) and hl("StlInfo", " -") or ""
	return hl("StlFile", " " .. name) .. (vim.bo.modified and hl("StlModified", " +") or "") .. ro
end

local function diagnostics()
	local count = vim.diagnostic.count(0)
	local s = ""
	for sev = 1, 4 do
		if (count[sev] or 0) > 0 then
			s = s .. hl(SEV_HL[sev], SEV[sev] .. count[sev] .. " ")
		end
	end
	return s
end

-- Việc chạy nền, hiện ở đây thay cho thông báo: task (config/tasks.lua) + server LSP của buffer đang load
-- ($/progress begin chưa end: client.progress.pending do handler gốc của nvim giữ)
local function activity()
	local s = vim.g.task_running and ("▶ " .. esc(vim.g.task_running) .. " ") or ""
	local busy = {}
	for _, c in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
		if next(c.progress.pending) then
			busy[#busy + 1] = c.name
		end
	end
	if #busy > 0 then
		s = s .. "⋯ " .. table.concat(busy, " ") .. " "
	end
	return s ~= "" and hl("StlInfo", s) or ""
end

local function fileinfo()
	if stl.is_truncated(100) then
		return ""
	end
	local ft, enc, fmt = vim.bo.filetype, vim.bo.fileencoding, vim.bo.fileformat
	local extra = (enc ~= "" and enc ~= "utf-8" and " " .. enc or "") .. (fmt ~= "unix" and " " .. fmt or "")
	local icon = ft ~= "" and (MiniIcons.get("filetype", ft) .. " ") or ""
	return hl("StlMid", " " .. icon .. (ft ~= "" and ft or "-") .. extra .. " ")
end

stl.setup({
	use_icons = false,
	set_vim_settings = false, -- giữ laststatus=3
	content = {
		active = function()
			local mode, mode_hl = stl.section_mode({ trunc_width = 120 })
			local reg = vim.fn.reg_recording()
			local search = stl.section_searchcount({ trunc_width = 75 })
			return table.concat({
				-- trái: ngoài → trong
				hl(mode_hl, " " .. mode:upper() .. " "),
				git(),
				"%<",
				file(),
				hl("StatusLine", "%="),
				-- phải: trong → ngoài
				activity(),
				reg ~= "" and hl("StlRec", "REC @" .. reg .. " ") or "",
				search ~= "" and hl("StlInfo", search .. " ") or "",
				diagnostics(),
				fileinfo(),
				hl(mode_hl, " %l:%c %P "),
			})
		end,
	},
})
local redraw = vim.schedule_wrap(function() vim.cmd.redrawstatus() end) -- schedule: RecordingLeave vẫn còn reg_recording()
vim.api.nvim_create_autocmd({ "RecordingEnter", "RecordingLeave", "DiagnosticChanged" }, { callback = redraw })
vim.api.nvim_create_autocmd("LspProgress", { pattern = { "begin", "end" }, callback = redraw })
