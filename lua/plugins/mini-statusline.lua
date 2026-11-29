-- Mode, nhánh Git, diff và đường dẫn ở bên trái. Diagnostics, LSP và vị trí ở bên phải.
local MS = require("mini.statusline")

local diff_parts = { { "added", "+", "StlAdd" }, { "changed", "~", "StlChange" }, { "removed", "-", "StlDelete" } }
local function diff()
	local d = vim.b.gitsigns_status_dict
	if not d then
		return ""
	end
	local out = {}
	for _, p in ipairs(diff_parts) do
		local n = d[p[1]] or 0
		if n > 0 then
			out[#out + 1] = "%#" .. p[3] .. "#" .. p[2] .. n .. "%#StlContext#"
		end
	end
	return table.concat(out, " ")
end

local diag_parts = require("config.util").SEV
-- Đếm lại khi DiagnosticChanged, thay vì duyệt diagnostics mỗi lần vẽ statusline.
local diagnostic_text = {}
local function diagnostics()
	local buf = vim.api.nvim_get_current_buf()
	if diagnostic_text[buf] ~= nil then
		return diagnostic_text[buf]
	end
	local counts, out = vim.diagnostic.count(buf), {}
	for severity, label in ipairs(diag_parts) do
		local n = counts[severity]
		if n and n > 0 then
			out[#out + 1] = "%#StlDiag" .. label .. "#" .. label .. n .. "%#StlDiagnostics#"
		end
	end
	local text = table.concat(out, " ")
	diagnostic_text[buf] = text
	return text
end

-- Tối đa LSP_MAX ô: lấy lần lượt các tên còn vừa, phần dư gom thành "+N".
local LSP_MAX = 30
local width = vim.fn.strdisplaywidth
local function lsp()
	local names = {}
	for _, c in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
		if c.name ~= "copilot" then
			names[#names + 1] = c.name .. (next(c.progress.pending) and " ⟳" or "")
		end
	end
	table.sort(names)
	local text = table.concat(names, ", ")
	if width(text) > LSP_MAX then
		local shown, used = {}, 0
		for i, name in ipairs(names) do
			local rest = i < #names and width(" +" .. (#names - i)) or 0
			local add = width(name) + (i > 1 and 2 or 0)
			if used + add + rest > LSP_MAX then
				break
			end
			shown[i], used = name, used + add
		end
		if #shown == 0 then
			-- Tên đầu tiên một mình đã quá dài: cắt bớt.
			shown[1] = vim.fn.strcharpart(names[1], 0, LSP_MAX - 1 - (#names > 1 and width(" +" .. (#names - 1)) or 0)) .. "…"
		end
		text = table.concat(shown, ", ") .. (#shown < #names and " +" .. (#names - #shown) or "")
	end
	return (text:gsub("%%", "%%%%"))
end

-- Oil: "oil:///home/u/x/" => "~/x/" (+ dấu sửa chưa lưu); buffer khác: section có sẵn
local function filename()
	local path = vim.api.nvim_buf_get_name(0):match("^oil://(.*)$")
	if not path then
		return MS.section_filename({ trunc_width = math.huge })
	end
	return vim.fn.fnamemodify(path, ":~"):gsub("%%", "%%%%") .. "%m%r"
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
			local branch = MS.section_git({ icon = "" }):gsub("%%", "%%%%")
			local reg = vim.fn.reg_recording()
			return combine({
				{ hl = mode_hl, strings = { mode:upper() } },
				{ hl = "StlContext", strings = { branch, diff() } },
				"%<",
				{ hl = "MiniStatuslineFilename", strings = { filename() } },
				"%=",
				{ hl = "StlRec", strings = { reg ~= "" and ("REC @" .. reg) or "" } },
				-- [3/12] khi đang highlight kết quả tìm (shortmess+=S: không lặp lại ở message)
				{ hl = "StlMuted", strings = { MS.section_searchcount({ trunc_width = 75 }) } },
				{ hl = "StlDiagnostics", strings = { diagnostics() } },
				{ hl = "StlContext", strings = { lsp() } },
				{ hl = mode_hl, strings = { "%l:%v" } },
			})
		end,
	},
})

local group = vim.api.nvim_create_augroup("user_statusline", { clear = true })
vim.api.nvim_create_autocmd({ "DiagnosticChanged", "BufWipeout" }, {
	group = group,
	callback = function(ev) diagnostic_text[ev.buf] = nil end,
})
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
