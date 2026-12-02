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

-- Ký hiệu + hậu tố group màu theo vim.diagnostic.severity (ERROR = 1 ... HINT = 4).
-- Dùng chung: diagnostic (sign, virtual text, float), picker, statusline.
M.SEV = { "E", "W", "I", "H" }
M.SEV_HL = { "Error", "Warn", "Info", "Hint" }
-- Glyph hiển thị cho từng mức (codicons). SEV giữ chữ cái vì là khoá tên group màu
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
-- không viền nét: "solid" = dải đệm 1 ô cùng nền float (tách khỏi editor nhờ nền NormalFloat của base46),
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

-- Màu tên file theo loại, cùng ý với yazi / dircolors (scripts/themes.lua): ảnh yellow, audio/video purple, nén red,
-- tài liệu (pdf…) cyan. Group UserFile* ở lua/theme/highlights.lua. Dùng ở oil. Không khớp => nil.
local file_kinds
function M.file_kind_hl(name)
	if not file_kinds then
		file_kinds = {}
		for kind, exts in pairs({
			Image = "png jpg jpeg gif webp svg bmp ico avif tiff heic",
			Media = "mp4 mkv webm mov avi mp3 flac ogg opus wav m4a aac",
			Archive = "tar tgz gz xz zst bz2 lz4 7z zip rar deb rpm jar apk iso",
			Doc = "pdf doc docx odt rtf epub",
		}) do
			for ext in exts:gmatch("%S+") do
				file_kinds[ext] = "UserFile" .. kind
			end
		end
	end
	local ext = name:match("%.([^.]+)$")
	return ext and file_kinds[ext:lower()]
end

-- Hai đầu "viên" (khối đặc █ => mép vuông) cho kiểu góc vuông chung với tmux/waybar/yazi:
--   left = đầu trái (khối nằm bên phải glyph) · right = đầu phải (khối nằm bên trái glyph). Glyph tô màu = nền khối,
--   nền glyph = nền bên ngoài.
M.ROUND = { left = "\u{2588}", right = "\u{2588}" }

-- Ô màu đặt trước mã màu: hex và LSP documentColor (colorify, lua/chadrc.lua)
M.COLOR_SWATCH = "\u{f14fb} "

-- Tiêu đề float trên viền: viên thuốc ( tên ). chunks: chuỗi hoặc list chunk {text, hl} (nền khối = nền của hl);
-- cap = group của 2 đầu tròn (fg = nền khối, bg = nền float). Mặc định FloatTitle / FloatTitleCap (FloatTitle của
-- base46: chữ white trên nền grey).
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

-- Icon kind LSP = bộ lspkind của NvChad/ui (nvchad.icons.lspkind), cùng icon với menu blink kiểu NvChad. Dùng chung:
-- blink (completion), snacks picker (symbols), navic (winbar). Màu theo kind = BlinkCmpKind* của base46.
-- Hàm (không phải bảng): NvChad/ui chỉ vào rtp sau vim.pack.add ở plugins/nvchad.lua. Thiếu NvChad/ui => {} (blink /
-- snacks / navic dùng icon mặc định của chúng). Key: chỉ có ở documentSymbol, lspkind không có.
local kind_icons
function M.kind_icons()
	if not kind_icons then
		local ok, icons = pcall(require, "nvchad.icons.lspkind")
		if not ok then
			return {}
		end
		kind_icons = vim.tbl_extend("keep", { Key = "\u{f0306}" }, icons)
	end
	return kind_icons
end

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
