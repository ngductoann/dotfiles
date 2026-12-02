-- Tiện ích dùng chung, không side effect (require lúc nào cũng được).
local M = {}

function M.is_file_buffer(buf)
	local bo = vim.bo[buf]
	return bo.buftype == "" and bo.filetype ~= "bigfile" and not vim.api.nvim_buf_get_name(buf):match("^%a[%w+.-]*://")
end

-- Root dir của buffer (như LazyVim.root, root_spec mặc định { "lsp", { ".git", "lua" }, "cwd" }):
-- workspace/root_dir dài nhất của LSP chứa file (bỏ copilot) > thư mục có .git / lua > cwd.
-- Buffer không phải file (picker, explorer, dashboard...) => cwd.
function M.root(buf)
	buf = (buf == nil or buf == 0) and vim.api.nvim_get_current_buf() or buf
	local name = vim.api.nvim_buf_get_name(buf)
	local path = name ~= "" and M.is_file_buffer(buf) and vim.fs.normalize(vim.uv.fs_realpath(name) or name) or nil
	if not path then
		return vim.uv.cwd()
	end
	local best
	for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
		if client.name ~= "copilot" then
			local dirs = vim.tbl_map(function(w) return vim.uri_to_fname(w.uri) end, client.workspace_folders or {})
			dirs[#dirs + 1] = client.root_dir
			for _, dir in ipairs(dirs) do
				dir = vim.fs.normalize(dir)
				if vim.fs.relpath(dir, path) and (not best or #dir > #best) then
					best = dir
				end
			end
		end
	end
	return best or vim.fs.root(path, { { ".git", "lua" } }) or vim.uv.cwd()
end

-- Chữ tự do (tên file, branch, tiêu đề list...) chèn vào 'statusline' / 'winbar': "%" phải nhân đôi.
function M.stl_escape(s) return (s:gsub("%%", "%%%%")) end

-- Gói Mason đã cài (adapter DAP, bundle jdtls...): <MASON>/<tên gói>/...
M.MASON = vim.fn.stdpath("data") .. "/mason/packages"

-- Ký hiệu + hậu tố group màu theo vim.diagnostic.severity (ERROR = 1 ... HINT = 4).
-- Dùng chung: diagnostic (sign, virtual text, float), picker, statusline.
M.SEV = { "E", "W", "I", "H" }
M.SEV_HL = { "Error", "Warn", "Info", "Hint" }
-- Glyph hiển thị cho từng mức (codicons, cùng bộ với KIND_ICONS). SEV giữ chữ cái vì là khoá tên group màu
-- (StlDiagE, WinBarDiagW...).
M.SEV_ICON = { "\u{ea87}", "\u{ea6c}", "\u{ea74}", "\u{ea61}" } -- error, warning, info, lightbulb

-- Số diagnostic của buffer theo mức cho 'statusline'/'winbar': "%#<prefix>E#<glyph> 2 %#<prefix>W#<glyph> 1"
-- (group màu = prefix .. SEV, vd StlDiagE, WinBarDiagW). Không có diagnostic => "".
function M.diag_counts(buf, prefix)
	local counts, out = vim.diagnostic.count(buf), {}
	for severity, label in ipairs(M.SEV) do
		local n = counts[severity]
		if n and n > 0 then
			out[#out + 1] = "%#" .. prefix .. label .. "#" .. M.SEV_ICON[severity] .. " " .. n
		end
	end
	return table.concat(out, " ")
end

-- Khung float dùng chung (completion, doc, signature, hover, diagnostic, picker, neotest...):
-- không viền nét: "solid" = dải đệm 1 ô cùng nền float (tách khỏi editor nhờ nền NormalFloat của theme gốc),
-- vẫn giữ chỗ cho tiêu đề/footer trên viền (tiêu đề picker, util.title).
-- Chữ tài liệu tối đa FLOAT.max_width cột × FLOAT.max_height dòng.
M.BORDER = "solid"
M.FLOAT = { max_width = 72, max_height = 16 }

-- Dòng màn hình float được phủ (0-based, [top, bottom)): chừa tabline ở trên, statusline + cmdline ở dưới.
-- Dùng cho picker (config/pick.lua).
function M.editor_rows()
	local o = vim.o
	local tabline = o.showtabline == 2 or (o.showtabline == 1 and #vim.api.nvim_list_tabpages() > 1)
	return tabline and 1 or 0, o.lines - o.cmdheight - (o.laststatus > 0 and 1 or 0)
end

-- Glyph UI dùng chung (statusline, winbar...). Nerd Font: codicons (nf-cod-*), md (nf-md-*).
M.ICONS = {
	vim = "\u{e62b}", -- nf-custom-vim
	branch = "\u{e725}", -- nf-dev-git_branch
	added = "\u{eadc}", -- nf-cod-diff_added
	changed = "\u{eade}", -- nf-cod-diff_modified
	removed = "\u{eadf}", -- nf-cod-diff_removed
	modified = "\u{f111}", -- nf-fa-circle (●, đã sửa)
	readonly = "\u{ea75}", -- nf-cod-lock
	lsp = "\u{eaf8}", -- nf-cod-gear
	loading = "\u{f0450}", -- nf-md-refresh
	search = "\u{ea6d}", -- nf-cod-search
	record = "\u{f044a}", -- nf-md-record
	position = "\u{e0a1}", -- nf-pl-line_number
	help = "\u{f0625}", -- nf-md-help_circle_outline
	quickfix = "\u{eb17}", -- nf-cod-list_unordered
	loclist = "\u{eb84}", -- nf-cod-list_flat
	pick = "\u{ea6d}", -- nf-cod-search
	terminal = "\u{ea85}", -- nf-cod-terminal
}

-- Hai đầu "viên thuốc" (nửa hình tròn, Nerd Font powerline extra) cho kiểu bo tròn chung với tmux/waybar/yazi:
--   left = đầu trái (khối nằm bên phải glyph) · right = đầu phải (khối nằm bên trái glyph). Glyph tô màu = nền khối,
--   nền glyph = nền bên ngoài.
M.ROUND = { left = "\u{e0b6}", right = "\u{e0b4}" }

-- Ô màu đặt trước mã màu: hex (plugins/mini-hipatterns.lua) và LSP documentColor (config/lsp.lua)
M.COLOR_SWATCH = "\u{f14fb} "

-- Tiêu đề float trên viền: viên thuốc ( tên ). chunks: chuỗi hoặc list chunk {text, hl} (nền khối = nền của hl);
-- cap = group của 2 đầu tròn (fg = nền khối, bg = nền float). Mặc định FloatTitle / FloatTitleCap. FloatTitle của
-- theme gốc không có nền riêng => đầu tròn hoà vào nền float, tiêu đề trông như chữ thường trên viền.
function M.title(chunks, cap)
	if type(chunks) == "string" then
		chunks = { { chunks, "FloatTitle" } }
	end
	cap = cap or "FloatTitleCap"
	local out = { { M.ROUND.left, cap } }
	for i, ch in ipairs(chunks) do
		local text = ch[1]
		if i == 1 then
			text = " " .. text
		end
		if i == #chunks then
			text = text .. " "
		end
		out[#out + 1] = { text, ch[2] }
	end
	out[#out + 1] = { M.ROUND.right, cap }
	return out
end

-- Group ghép từ hai group có sẵn: fg = thuộc tính `fg_attr` ("fg"/"bg") của `fg_from`, bg = nền của `bg_from`.
-- Tạo lại khi chưa có hoặc đã bị `:highlight clear` (đổi theme). Trả về "%#group#".
local function derived_hl(group, fg_from, fg_attr, bg_from)
	if vim.tbl_isempty(vim.api.nvim_get_hl(0, { name = group })) then
		local fg = vim.api.nvim_get_hl(0, { name = fg_from, link = false })[fg_attr]
		local bg = vim.api.nvim_get_hl(0, { name = bg_from, link = false }).bg
		vim.api.nvim_set_hl(0, group, { fg = fg, bg = bg })
	end
	return "%#" .. group .. "#"
end

-- Glyph nối giữa hai khối: fg = nền của group `from`, bg = nền của group `to` (statusline, winbar).
function M.sep_hl(from, to) return derived_hl("PlSep_" .. from .. "_" .. to, from, "bg", to) end

-- Icon filetype (mini.icons) cho statusline/winbar: group MiniIcons* chỉ có fg => group "<base>Icon<hl>" = fg của
-- icon + nền của `base`. Trả về chuỗi "%#group#icon ".
function M.file_icon(name, base)
	if not _G.MiniIcons or name == "" then
		return ""
	end
	local icon, hl = MiniIcons.get("file", name)
	return derived_hl(base .. "Icon" .. hl, hl, "fg", base) .. icon .. " "
end

-- Icon kind LSP = codicons (nf-cod-*) như VSCode. Dùng chung: blink (completion), snacks picker (symbols).
-- Các kind cuối chỉ có ở documentSymbol (picker symbols), completion không dùng.
M.KIND_ICONS = {
	Text = "\u{ea93}",
	Method = "\u{ea8c}",
	Function = "\u{ea8c}",
	Constructor = "\u{ea8c}",
	Field = "\u{eb5f}",
	Variable = "\u{ea88}",
	Class = "\u{eb5b}",
	Interface = "\u{eb61}",
	Module = "\u{ea8b}",
	Property = "\u{eb65}",
	Unit = "\u{ea96}",
	Value = "\u{ea95}",
	Enum = "\u{ea95}",
	Keyword = "\u{eb62}",
	Snippet = "\u{eb66}",
	Color = "\u{eb5c}",
	File = "\u{eb60}",
	Reference = "\u{ea94}",
	Folder = "\u{ea83}",
	EnumMember = "\u{eb5e}",
	Constant = "\u{eb5d}",
	Struct = "\u{ea91}",
	Event = "\u{ea86}",
	Operator = "\u{eb64}",
	TypeParameter = "\u{ea92}",
	Namespace = "\u{ea8b}",
	Package = "\u{eb29}",
	String = "\u{eb8d}",
	Number = "\u{ea90}",
	Boolean = "\u{ea8f}",
	Array = "\u{ea8a}",
	Object = "\u{ea8b}",
	Key = "\u{ea93}",
	Null = "\u{eb63}",
}

-- Khởi tạo lazy (packadd + setup plugin lần đầu dùng): chạy fn ở lần gọi đầu, các lần sau trả lại kết quả đã có.
-- fn lỗi => chưa ghi nhận, lần gọi sau chạy lại.
function M.once(fn)
	local done, result = false, nil
	return function()
		if not done then
			result = fn()
			done = true
		end
		return result
	end
end

-- Gom nhiều lần gọi trong cùng một lượt event loop thành một lần chạy fn (đã schedule).
function M.batch(fn)
	local pending = false
	return function()
		if pending then
			return
		end
		pending = true
		vim.schedule(function()
			pending = false
			fn()
		end)
	end
end

return M
