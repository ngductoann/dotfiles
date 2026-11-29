-- Winbar tên file, chỉ khi tab có >= 2 split file (laststatus=3: statusline chỉ nói file của split đang focus).
-- Căn phải, "+" khi đã sửa. Màu WinBar / WinBarNC ở lua/theme/highlights.lua (split khác: namespace user_inactive).
-- Chỉ đụng cửa sổ file thường (buftype ""): qf, oil, starter, help... giữ winbar riêng của chúng.
-- Nhận winbar của mình theo giá trị, không theo biến w:: split/tab mới chép option của cửa sổ cũ nhưng không
-- chép biến w: (=> :tabnew từ split có winbar từng bị kẹt winbar dù tab chỉ có 1 cửa sổ).
local api = vim.api
local WINBAR = "%=%{&modified ? '+ ' : ''}%{expand('%:~:.')} "

local is_file_buffer = require("config.buffer").is_file_buffer

-- closing: cửa sổ đang đóng (WinClosed chạy khi nó vẫn còn trong danh sách)
local function update(closing)
	local wins, is_file, n = {}, {}, 0
	for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
		if win ~= closing and api.nvim_win_is_valid(win) then
			wins[#wins + 1] = win
			local file = api.nvim_win_get_config(win).relative == "" and is_file_buffer(api.nvim_win_get_buf(win))
			is_file[win] = file
			n = n + (file and 1 or 0)
		end
	end
	for _, win in ipairs(wins) do
		local want = n >= 2 and is_file[win]
		local wo = vim.wo[win]
		if want and wo.winbar ~= WINBAR then
			wo.winbar = WINBAR
		elseif not want and wo.winbar == WINBAR then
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
api.nvim_create_autocmd({ "WinNew", "WinClosed", "BufWinEnter", "TabEnter", "SessionLoadPost", "VimEnter" }, {
	group = group,
	callback = function(ev)
		local closing = ev.event == "WinClosed" and tonumber(ev.match) or nil
		update(closing)
		update_later()
	end,
})
