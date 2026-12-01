-- ]f [f: hàm, ]c [c: class (khi đang diff, ]c [c giữ nghĩa gốc: nhảy tới thay đổi)
-- Text object af/if/ac/ic: plugins/mini-ai.lua (dùng query của plugin này, chỉ cần có trên rtp)
-- Lazy: setup + require module move lần đầu bấm phím
vim.pack.add({ { src = "https://github.com/nvim-treesitter/nvim-treesitter-textobjects", version = "main" } })

local move
local function get_move()
	if not move then
		require("nvim-treesitter-textobjects").setup({ move = { set_jumps = true } })
		move = require("nvim-treesitter-textobjects.move")
	end
	return move
end

for key, t in pairs({ f = { "@function.outer", "function" }, c = { "@class.outer", "class" } }) do
	local q, name = t[1], t[2]
	for dir, fn in pairs({ ["]"] = "goto_next_start", ["["] = "goto_previous_start" }) do
		vim.keymap.set({ "n", "x", "o" }, dir .. key, function()
			if key == "c" and vim.wo.diff then
				vim.cmd.normal({ vim.v.count1 .. dir .. "c", bang = true })
				return
			end
			get_move()[fn](q, "textobjects")
		end, { desc = (dir == "]" and "Next " or "Prev ") .. name })
	end
end
