-- Winbar tên file, chỉ khi tab có >= 2 split file (laststatus=3: statusline chỉ nói file của split đang focus).
-- Căn phải, "+" khi đã sửa. Màu WinBar / WinBarNC ở lua/theme/highlights.lua (split khác: namespace user_inactive).
-- Chỉ đụng cửa sổ file thường (buftype ""): qf, oil, starter, help... giữ winbar riêng của chúng.
-- Nhận winbar của mình theo giá trị, không theo biến w:: split/tab mới chép option của cửa sổ cũ nhưng không
-- chép biến w: (=> :tabnew từ split có winbar từng bị kẹt winbar dù tab chỉ có 1 cửa sổ).
local api = vim.api
local WINBAR = "%=%<%{&modified ? '+ ' : ''}%{get(w:, 'user_winbar_name', '')} "

local is_file_buffer = require("config.buffer").is_file_buffer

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
	local labels = n >= 2 and file_labels(paths)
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
local pending = false
local function update_later()
	if pending then
		return
	end
	pending = true
	vim.schedule(function()
		pending = false
		update()
	end)
end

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
