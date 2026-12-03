-- nvim-treesitter-textobjects (nhánh main): query @function / @class… cho mini.ai (af/if, ac/ic: plugins/mini-ai.lua)
-- + nhảy ]f [f (hàm), ]c [c (class). Khi đang diff, ]c [c giữ nghĩa gốc (nhảy tới thay đổi).
vim.pack.add({
	{ src = "https://github.com/nvim-treesitter/nvim-treesitter-textobjects", version = "main" },
})

-- Chỉ cần trên runtimepath từ đầu (query cho mini.ai); module move nạp lúc bấm phím lần đầu
require("nvim-treesitter-textobjects").setup({ move = { set_jumps = true } })

for key, t in pairs({ f = { "@function.outer", "function" }, c = { "@class.outer", "class" } }) do
	for dir, fn in pairs({ ["]"] = "goto_next_start", ["["] = "goto_previous_start" }) do
		vim.keymap.set({ "n", "x", "o" }, dir .. key, function()
			if key == "c" and vim.wo.diff then
				return vim.cmd.normal({ vim.v.count1 .. dir .. "c", bang = true })
			end
			require("nvim-treesitter-textobjects.move")[fn](t[1], "textobjects")
		end, { desc = (dir == "]" and "Next " or "Prev ") .. t[2] })
	end
end
