-- Comment tag "TODO:" "FIXME:"… (có dấu ":" như todo-comments): tô màu (mini.hipatterns, màu ở lua/theme),
-- ]t [t nhảy giữa các tag. Chỉ tính tag nằm trong comment (treesitter, không có parser thì dùng syntax).
-- Tìm trong project: <leader>st / <leader>sT (plugins/mini-pick.lua)
local GROUPS = {
	MiniHipatternsFixme = { "FIXME", "FIX", "FIXIT", "BUG", "ISSUE" },
	MiniHipatternsHack = { "HACK", "WARN", "WARNING", "XXX" },
	MiniHipatternsTodo = { "TODO", "PERF", "OPTIM", "OPTIMIZE", "PERFORMANCE", "TEST", "TESTING" },
	MiniHipatternsNote = { "NOTE", "INFO" },
}

-- get_captures: nvim 0.13+ (get_captures_at_pos deprecated, xoá ở 0.15)
---@diagnostic disable-next-line: deprecated
local get_captures = vim.treesitter.get_captures or function(buf, pos) return vim.treesitter.get_captures_at_pos(buf, pos[1], pos[2]) end

-- row, col: 0-indexed
local function in_comment(buf, row, col)
	if vim.treesitter.highlighter.active[buf] then
		for _, c in ipairs(get_captures(buf, { row, col })) do
			if c.capture:find("^comment") then
				return true
			end
		end
		return false
	end
	return vim.api.nvim_buf_call(buf, function()
		local id = vim.fn.synIDtrans(vim.fn.synID(row + 1, col + 1, 1))
		return vim.fn.synIDattr(id, "name") == "Comment"
	end)
end

local highlighters, words = {}, {}
for group, list in pairs(GROUPS) do
	highlighters[group] = {
		pattern = vim.tbl_map(function(w) return "%f[%w]()" .. w .. "()%s*:" end, list),
		group = function(buf, _, data)
			if in_comment(buf, data.line - 1, data.from_col - 1) then
				return group
			end
		end,
	}
	vim.list_extend(words, list)
end
require("mini.hipatterns").setup({ highlighters = highlighters })

local tag = [[\v<(]] .. table.concat(words, "|") .. [[)>\s*:]]
local function jump(flags)
	return function()
		local buf, start = vim.api.nvim_get_current_buf(), vim.api.nvim_win_get_cursor(0)
		for _ = 1, vim.v.count1 do
			local first
			repeat
				local l = vim.fn.search(tag, flags)
				if l == 0 or (first and l == first[1] and vim.fn.col(".") == first[2]) then
					vim.api.nvim_win_set_cursor(0, start) -- không còn tag trong comment
					return
				end
				first = first or { l, vim.fn.col(".") }
			until in_comment(buf, l - 1, vim.fn.col(".") - 1)
		end
	end
end
vim.keymap.set("n", "]t", jump("w"), { desc = "Next Todo Comment" })
vim.keymap.set("n", "[t", jump("bw"), { desc = "Previous Todo Comment" })

-- Mọi tag: <leader>st của mini-pick tìm theo danh sách này
return { words = words }
