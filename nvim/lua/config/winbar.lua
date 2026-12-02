-- Winbar ở mọi cửa sổ file thường, kiểu "viên thuốc" như statusline (plugins/mini-statusline.lua):
--   focus:    (<icon> tên file ●)                  (viên nhạt bar_soft chữ màu nhấn = tab tmux)
--   khác:     (<icon> tên file ●)    <E> 2 <W> 1   (viên bg_raised chữ mờ; mép phải = diagnostic của split đó,
--                                                 vì statusline toàn cục chỉ nói về cửa sổ focus)
-- Hai dạng cùng bề rộng phần tên => đổi focus không làm chữ nhảy.
-- Tên file: basename, thêm thư mục cha khi 2 split trong tab trùng tên (thư mục cha rút gọn kiểu pathshorten,
-- giữ đủ chỗ cần để không trùng: src/f/a.lua · spec/f/a.lua); ● (util.ICONS.modified) khi đã sửa. Split hẹp: tên dài cắt đầu thành …/x.lua.
-- Split focus: sau viên tên là breadcrumb symbol (nvim-navic, plugins/navic.lua):  › <icon> symbol › <icon> symbol
--   (symbol trong cùng sáng đậm); hẹp thì %< cắt phần breadcrumb. Xem toàn bộ symbol: picker <leader>ss.
-- Màu WinBar* ở lua/theme/highlights.lua (split khác: namespace user_inactive).
-- Chỉ đụng cửa sổ file thường (buftype ""): qf, explorer, dashboard, help... giữ winbar riêng của chúng.
-- Nhận winbar của mình theo giá trị, không theo biến w:: split/tab mới chép option của cửa sổ cũ nhưng không
-- chép biến w: (=> :tabnew từ split có winbar từng bị kẹt winbar dù tab chỉ có 1 cửa sổ).
local api = vim.api
local util = require("config.util")
local M = {}
-- render() luôn mở đầu bằng %#..#: kết quả %{} bị bỏ khoảng trắng ở đầu
local WINBAR = "%{%v:lua.require'config.winbar'.render()%}"
local ROUND, ICONS = util.ROUND, util.ICONS
local escape, is_file_buffer = util.stl_escape, util.is_file_buffer
local strwidth = vim.fn.strdisplaywidth

-- Diagnostic của buffer trong split không focus, dạng "<glyph> 2 <glyph> 1" màu dịu, sát mép phải
local function diagnostics()
	local text = util.diag_counts(0, "WinBarDiag")
	return text ~= "" and "%=" .. text .. " " or ""
end

-- Giữ phần cuối (tên file), cắt đầu: "lua/config/winbar.lua" => "…fig/winbar.lua"
-- navic nạp cùng LSP (file_plugins trong init.lua) => chưa có thì chỉ tên file
local CRUMB_SEP = "%#WinBarCrumbSep# › "
local function breadcrumbs()
	local navic = package.loaded["nvim-navic"]
	if not (navic and navic.is_available()) then
		return ""
	end
	local data, out = navic.get_data() or {}, {}
	for i, item in ipairs(data) do
		local text_hl = i == #data and "WinBarSymbol" or "WinBarCrumb"
		out[i] = CRUMB_SEP .. "%#WinBarKind" .. item.type .. "#" .. item.icon .. "%#" .. text_hl .. "#" .. escape(item.name)
	end
	return table.concat(out)
end

local function truncate(s, max)
	if strwidth(s) <= max then
		return s
	end
	local i = 0
	repeat
		i = i + 1
		local rest = vim.fn.strcharpart(s, i)
		if strwidth(rest) <= max - 1 then
			return "…" .. rest
		end
	until rest == ""
	return "…"
end

function M.render()
	-- Tên tối đa nửa bề rộng split (chừa chỗ diagnostic); cùng giới hạn ở hai dạng => không nhảy chữ
	local max = math.max(8, math.floor(api.nvim_win_get_width(0) / 2))
	local name = escape(truncate(vim.w.user_winbar_name or "", max))
	local file = vim.fn.expand("%:t")
	-- Icon cùng màu chữ của khối (icon màu trên nền accent khó đọc); hai dạng cùng bề rộng
	local icon = _G.MiniIcons and file ~= "" and MiniIcons.get("file", file) .. " " or ""
	-- Trong %{}, cửa sổ hiện tại tạm là cửa sổ đang vẽ; g:actual_curwin là cửa sổ focus thật.
	if api.nvim_get_current_win() ~= tonumber(vim.g.actual_curwin) then
		-- Split khác: viên bg_raised (nền quanh viên = bg_inactive ở namespace riêng)
		local modified = vim.bo.modified and " %#WinBarModified#" .. ICONS.modified .. "%#WinBarNCChip#" or ""
		return "%#WinBarNCCap#"
			.. ROUND.left
			.. "%#WinBarNCChip#"
			.. icon
			.. name
			.. modified
			.. "%#WinBarNCCap#"
			.. ROUND.right
			.. "%#WinBarNC#"
			.. diagnostics()
	end
	local modified = vim.bo.modified and " %#WinBarFileModified#" .. ICONS.modified .. "%#WinBarFile#" or ""
	return "%#WinBarFileCap#"
		.. ROUND.left
		.. "%#WinBarFile#"
		.. icon
		.. name
		.. modified
		.. "%#WinBarFileCap#"
		.. ROUND.right
		.. "%#WinBar#%<"
		.. breadcrumbs()
		.. "%#WinBar# "
end

local function disambiguate(label, path, siblings)
	local parent = vim.fs.dirname(path)
	while vim.iter(siblings):any(function(other) return other ~= path and vim.endswith(other, "/" .. label) end) do
		local next_parent = vim.fs.dirname(parent)
		if next_parent == parent then
			return path
		end
		label, parent = vim.fs.basename(parent) .. "/" .. label, next_parent
	end
	return label
end

local function file_labels(paths)
	local labels, by_name = { [""] = "[No Name]" }, {}
	for _, path in pairs(paths) do
		if not labels[path] then
			local base = vim.fs.basename(path)
			labels[path] = base
			by_name[base] = by_name[base] or {}
			table.insert(by_name[base], path)
		end
	end
	for base, siblings in pairs(by_name) do
		if #siblings > 1 then
			-- Rút gọn thư mục cha về 1 ký tự theo từng tầng (tính từ tên file), đồng loạt mọi nhãn trùng tên,
			-- chỉ khi các nhãn vẫn khác nhau: src/foo/a.lua + spec/foo/a.lua => src/f/a.lua + spec/f/a.lua
			local parts = {}
			for _, path in ipairs(siblings) do
				parts[path] = vim.split(disambiguate(base, path, siblings), "/", { plain = true })
			end
			for depth = 1, math.huge do
				local changed, seen, unique = {}, {}, true
				for _, path in ipairs(siblings) do
					local p, j = parts[path], #parts[path] - depth
					if j >= 1 then
						changed[path] = p[j]
						p[j] = vim.fn.strcharpart(p[j], 0, p[j]:sub(1, 1) == "." and 2 or 1)
					end
					local label = table.concat(p, "/")
					unique = unique and not seen[label]
					seen[label] = true
				end
				if next(changed) == nil then
					break
				end
				if not unique then
					for path, full in pairs(changed) do
						parts[path][#parts[path] - depth] = full
					end
				end
			end
			for _, path in ipairs(siblings) do
				labels[path] = table.concat(parts[path], "/")
			end
		end
	end
	return labels
end

-- closing: cửa sổ đang đóng (WinClosed chạy khi nó vẫn còn trong danh sách)
local function update(closing)
	local wins, paths, n = {}, {}, 0
	for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
		if win ~= closing and api.nvim_win_is_valid(win) then
			wins[#wins + 1] = win
			local buf = api.nvim_win_get_buf(win)
			if api.nvim_win_get_config(win).relative == "" and is_file_buffer(buf) then
				paths[win] = api.nvim_buf_get_name(buf)
				n = n + 1
			end
		end
	end
	-- Tab chỉ có 1 buffer chưa đặt tên (:enew, :tabnew) => khỏi winbar "[No Name]"
	local lone_unnamed = n == 1 and select(2, next(paths)) == ""
	local labels = n > 0 and not lone_unnamed and file_labels(paths)
	for _, win in ipairs(wins) do
		local wo, label = vim.wo[win], labels and labels[paths[win]]
		if label then
			if vim.w[win].user_winbar_name ~= label then
				vim.w[win].user_winbar_name = label
			end
			if wo.winbar ~= WINBAR then
				wo.winbar = WINBAR
			end
		elseif wo.winbar == WINBAR then
			wo.winbar = ""
		end
	end
end

-- Một lượt schedule cho cả loạt event (session load, :tabnew... tạo nhiều cửa sổ một lúc)
local update_later = util.batch(update)

local group = api.nvim_create_augroup("user_winbar", { clear = true })
-- Cập nhật ngay (layout không nhảy 1 frame) + lượt schedule: lúc WinNew/BufWinEnter buftype/float có thể chưa đặt xong
api.nvim_create_autocmd({ "WinNew", "WinClosed", "BufWinEnter", "BufFilePost", "FileType", "TabEnter", "SessionLoadPost", "VimEnter" }, {
	group = group,
	callback = function(ev)
		local closing = ev.event == "WinClosed" and tonumber(ev.match) or nil
		update(closing)
		update_later()
	end,
})

-- Số diagnostic ở winbar split khác: vẽ lại mọi winbar khi diagnostic đổi (gộp loạt event thành một lần)
api.nvim_create_autocmd("DiagnosticChanged", {
	group = group,
	callback = util.batch(function() vim.cmd("redrawstatus!") end),
})

return M
