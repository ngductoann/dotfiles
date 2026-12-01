-- Kiểu "simple retro" chung với tmux/polybar/yazi: khối mode đặc · thông tin = NHÃN mờ + giá trị · ngăn │ mờ · không icon
--    NOR  main +3 ~1  ~/đường/dẫn/file.lua [+]          REC @q │ 3/12 │ E 2 W 1 │ LSP lua_ls │ LN 12:4
--   khối mode = khối session tmux: NOR = nền bg_raised · mode khác = nền màu mode chữ tối · REC = khối đỏ (như SYNC)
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
			out[#out + 1] = "%#" .. p[3] .. "#" .. p[2] .. n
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
			out[#out + 1] = "%#StlDiag" .. label .. "#" .. label .. " " .. n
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

-- Nhãn 3 chữ như khối mode của yazi (NOR/VIS); mode lạ => 3 ký tự đầu của tên mini.statusline
local MODE_LABEL = {
	n = "NOR",
	no = "OP",
	i = "INS",
	ic = "INS",
	ix = "INS",
	v = "VIS",
	V = "V-L",
	["\22"] = "V-B",
	s = "SEL",
	S = "S-L",
	["\19"] = "S-B",
	R = "REP",
	Rv = "REP",
	c = "CMD",
	cv = "EX",
	r = "PRM",
	rm = "MORE",
	["r?"] = "ASK",
	["!"] = "SH",
	t = "TER",
	nt = "NOR",
}

local function label(name, value) return "%#StlLabel#" .. name .. " %#StlValue#" .. value end

-- Ghép phần không rỗng, ngăn bằng │ mờ
local function join(parts)
	local out = vim.tbl_filter(function(p) return p ~= "" end, parts)
	return table.concat(out, "%#StlLabel# │ ")
end

MS.setup({
	use_icons = false,
	content = {
		active = function()
			local _, mode_hl = MS.section_mode({ trunc_width = math.huge })
			local m = vim.api.nvim_get_mode().mode
			local mode = MODE_LABEL[m] or MODE_LABEL[m:sub(1, 1)] or m:upper():sub(1, 3)
			local branch = vim.b.gitsigns_head or vim.g.gitsigns_head or ""
			local git = branch ~= "" and ("%#StlValue#" .. branch:gsub("%%", "%%%%") .. " " .. diff()) or ""
			local reg = vim.fn.reg_recording()
			local lsp_names = lsp()
			local search = MS.section_searchcount({ trunc_width = 75 })
			local narrow = vim.o.columns < 100
			return table.concat({
				"%#" .. mode_hl .. "# " .. mode .. " ",
				"%#StatusLine# ",
				git ~= "" and (git .. "  ") or "",
				"%<%#StlPath#" .. filename(),
				"%=",
				reg ~= "" and ("%#StlRec# REC @" .. reg .. " %#StatusLine# ") or "",
				join({
					search ~= "" and ("%#StlValue#" .. search) or "",
					diagnostics(),
					(lsp_names ~= "" and not narrow) and label("LSP", lsp_names) or "",
					label("LN", "%l:%v"),
				}),
				"%#StatusLine# ",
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
