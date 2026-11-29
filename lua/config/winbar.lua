-- Winbar kiểu breadcrumb VSCode ở mọi cửa sổ file thường, cùng ngôn ngữ khối phẳng với statusline:
--   focus:   ▎<icon>  tên file ●  ›  <icon> symbol  ›  <icon> symbol     (chip nền bg_float + vạch accent)
--   khác:     <icon>  tên file ●                                         (chữ mờ, không nền, không breadcrumb)
-- Hai dạng cùng bề rộng phần tên => đổi focus không làm chữ nhảy.
-- Tên file: basename, thêm thư mục cha khi 2 split trong tab trùng tên; "●" khi đã sửa.
-- Breadcrumb (nvim-navic, plugins/navic.lua): icon màu kind, symbol mờ, symbol trong cùng sáng; hẹp thì %<
-- cắt phần ngoài, giữ symbol trong cùng.
-- Màu WinBar* / Navic* ở lua/theme/highlights.lua (split khác: namespace user_inactive).
-- Chỉ đụng cửa sổ file thường (buftype ""): qf, oil, starter, help... giữ winbar riêng của chúng.
-- Nhận winbar của mình theo giá trị, không theo biến w:: split/tab mới chép option của cửa sổ cũ nhưng không
-- chép biến w: (=> :tabnew từ split có winbar từng bị kẹt winbar dù tab chỉ có 1 cửa sổ).
local api = vim.api
local M = {}
-- render() luôn mở đầu bằng %#..#: kết quả %{} bị bỏ khoảng trắng ở đầu
local WINBAR = "%{%v:lua.require'config.winbar'.render()%}"
local SEPARATOR = "%#NavicSeparator# \u{eab6} " -- codicon chevron-right

local function escape(s) return (s:gsub("%%", "%%%%")) end

local function file_icon(active)
	if not _G.MiniIcons then
		return ""
	end
	local glyph, hl = MiniIcons.get("file", api.nvim_buf_get_name(0))
	-- Font Nerd Font thường: icon rộng 2 ô => 2 khoảng trắng. Chip: icon cùng màu MiniIcons* nhưng nền chip.
	return (active and "%#WinBarIcon" .. hl:gsub("^MiniIcons", "") .. "#" or "") .. glyph .. "  "
end

-- navic nạp cùng LSP (file_plugins trong init.lua) => chưa có thì chỉ tên file
local function breadcrumbs()
	local navic = package.loaded["nvim-navic"]
	if not (navic and navic.is_available()) then
		return ""
	end
	local data, out = navic.get_data() or {}, {}
	for i, item in ipairs(data) do
		local text_hl = i == #data and "WinBarSymbol" or "NavicText"
		out[i] = SEPARATOR .. "%#NavicIcons" .. item.type .. "#" .. item.icon .. "%#" .. text_hl .. "#" .. escape(item.name)
	end
	return table.concat(out)
end

-- Trong %{}, cửa sổ hiện tại tạm là cửa sổ đang vẽ; g:actual_curwin là cửa sổ focus thật.
function M.render()
	local name = escape(vim.w.user_winbar_name or "")
	if api.nvim_get_current_win() ~= tonumber(vim.g.actual_curwin) then
		local modified = vim.bo.modified and " %#WinBarModified#●" or ""
		return "%#WinBarNC# " .. file_icon(false) .. name .. modified
	end
	local modified = vim.bo.modified and " %#WinBarFileModified#●" or ""
	local chip = "%#WinBarAccent#▎%#WinBarFile#" .. file_icon(true) .. "%#WinBarFile#" .. name .. modified
	return chip .. "%#WinBar#%<" .. breadcrumbs() .. "%#WinBar# "
end

local util = require("config.util")
local is_file_buffer = util.is_file_buffer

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
			for _, path in ipairs(siblings) do
				labels[path] = disambiguate(base, path, siblings)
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

return M
