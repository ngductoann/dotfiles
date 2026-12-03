-- Lazy-load cho vim.pack (vim.pack không tự có): plugin chỉ vim.pack.add + setup khi cần lần đầu.
--   once(fn)                hàm chỉ chạy lần đầu (load của plugin, gọi từ nhiều trigger)
--   later(fn)               sau lần vẽ màn hình đầu: thứ cần sớm nhưng không cần để hiện màn hình (gitsigns, conform…)
--   on_event(events, fn)    sự kiện đầu tiên trong events (vd InsertEnter), rồi bỏ autocmd
--   on_cmd(names, fn)       lệnh tạm: gọi (hoặc <Tab>) lần đầu => fn() tạo lệnh thật, chạy lại đúng lệnh đó
-- vim.pack.add gọi sau khi khởi động thì nạp luôn plugin/ + after/plugin/ của plugin.
local M = {}

function M.once(fn)
	local done = false
	return function(...)
		if not done then
			done = true
			return fn(...)
		end
	end
end

M.later = vim.schedule -- callback chạy khi vòng lặp chính bắt đầu, sau khi khởi động xong

local id = 0
function M.on_event(events, fn)
	id = id + 1
	local group = vim.api.nvim_create_augroup("user_lazy_" .. id, {})
	vim.api.nvim_create_autocmd(events, {
		group = group,
		callback = function(ev)
			vim.api.nvim_del_augroup_by_id(group)
			fn(ev)
		end,
	})
end

function M.on_cmd(names, fn)
	local function load()
		for _, name in ipairs(names) do
			pcall(vim.api.nvim_del_user_command, name)
		end
		fn()
	end
	for _, name in ipairs(names) do
		vim.api.nvim_create_user_command(name, function(a)
			load()
			local range = a.range == 2 and (a.line1 .. "," .. a.line2) or a.range == 1 and tostring(a.line2) or ""
			vim.cmd(range .. name .. (a.bang and "!" or "") .. " " .. a.args)
		end, {
			nargs = "*",
			bang = true,
			range = true,
			complete = function(_, line)
				load()
				return vim.fn.getcompletion(line, "cmdline")
			end,
		})
	end
end

return M
