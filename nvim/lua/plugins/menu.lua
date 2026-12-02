-- Menu của NvChad (nvzone/menu, vẽ bằng volt như theme picker / cheatsheet) + minty (chọn màu Huefy, dải màu Shades).
--   chuột phải       menu tại chỗ con trỏ chuột (trong nvim-tree: menu của cây: tạo, đổi tên, cắt/chép…)
--   <leader>m        menu tại con trỏ, dùng phím: j/k + <CR>, hoặc gõ thẳng phím ghi bên phải mục; h/l qua lại menu con
-- Mục menu = phím thật của config (mục chạy đúng mapping đó, rtxt ghi phím) => menu là bảng tra phím biết bấm.
-- Không dùng menu "default" của nvzone: mục "Open in terminal" của nó cần nvchad.term (config không mở terminal
-- trong nvim, dùng popup tmux). Màu: Ex* của volt (lấy từ base46, nạp lại khi đổi theme ở plugins/nvchad.lua).
-- Lazy: nạp ở lần mở menu đầu tiên hoặc :Huefy / :Shades
local load = require("config.lazy").add({ "https://github.com/nvzone/menu", "https://github.com/nvzone/minty" }, {
	cmd = { "Huefy", "Shades" },
})

local M = {}

-- Chạy mapping `lhs` như khi gõ (remap): mapping buffer-local (LSP, gitsigns) ăn ở buffer vừa mở menu, vì menu
-- đóng xong mới tới lượt phím được xử lý
local function keys(lhs)
	return function() vim.api.nvim_feedkeys(vim.keycode(lhs), "m", false) end
end
-- Mục chạy phím `lhs`, ghi phím ở cột phải (nvzone/menu map luôn rtxt trong buffer menu: gõ phím = chọn mục)
local function item(name, lhs, hl) return { name = name, cmd = keys(lhs), rtxt = lhs, hl = hl } end
local SEP = { name = "separator" }

M.lsp = {
	item("Goto definition", "gd"),
	item("Goto declaration", "gD"),
	item("Goto implementation", "gI"),
	item("Goto type definition", "gy"),
	item("References", "gr"),
	SEP,
	item("Hover", "K"),
	item("Signature help", "gK"),
	item("Line diagnostics", "<leader>cd"),
	SEP,
	item("Rename symbol", "<leader>cr"),
	item("Rename file", "<leader>cR"),
	item("Organize imports", "<leader>co"),
	item("Source action", "<leader>cA"),
	SEP,
	item("Document symbols", "<leader>ss"),
	item("Workspace symbols", "<leader>sS"),
	item("Lsp info", "<leader>cl"),
}

M.git = {
	item("Next hunk", "]h"),
	item("Prev hunk", "[h"),
	SEP,
	item("Stage hunk", "<leader>ghs"),
	item("Reset hunk", "<leader>ghr"),
	item("Preview hunk", "<leader>ghp"),
	item("Stage buffer", "<leader>ghS"),
	item("Reset buffer", "<leader>ghR"),
	SEP,
	item("Blame line", "<leader>ghb"),
	item("Blame buffer", "<leader>ghB"),
	item("Diff this", "<leader>ghd"),
	SEP,
	item("Status", "<leader>gs"),
	item("Commits (file)", "<leader>gC"),
	item("Browse remote", "<leader>go"),
}

M.toggle = {
	item("Zen", "<leader>uz"),
	item("Zoom window", "<leader>uZ"),
	item("Transparent background", "<leader>ub"),
	item("Tabline", "<leader>uA"),
	SEP,
	item("Wrap", "<leader>uw"),
	item("Relative number", "<leader>uL"),
	item("Inlay hints", "<leader>uh"),
	item("Diagnostics", "<leader>ud"),
	item("Indent guides", "<leader>ug"),
	item("Auto format", "<leader>uf"),
}

M.default = {
	item("\u{f0262}  Format buffer", "<leader>cf"),
	item("\u{f0336}  Code actions", "<leader>ca"),
	SEP,
	{ name = "\u{f0169}  Lsp", hl = "ExBlue", items = M.lsp, keybind = "L" },
	{ name = "\u{f02a2}  Git", hl = "ExGreen", items = M.git, keybind = "G" },
	{ name = "\u{f0521}  Toggle", hl = "ExYellow", items = M.toggle, keybind = "T" },
	SEP,
	item("\u{f021e}  Find files", "<leader>ff"),
	item("\u{f022d}  Grep", "<leader>/"),
	item("\u{f04e9}  Buffers", "<leader>,"),
	item("\u{f0645}  Explorer", "<leader>e"),
	SEP,
	{ name = "\u{f018f}  Copy buffer", cmd = "%y+" },
	{ name = "\u{f0486}  Select all", cmd = "normal! ggVG" },
	SEP,
	item("\u{f195a}  Themes", "<leader>th", "ExRed"),
	{ name = "\u{f020a}  Color picker", hl = "ExRed", cmd = function() require("minty.huefy").open() end },
	{ name = "\u{f03d8}  Shades", hl = "ExRed", cmd = function() require("minty.shades").open() end },
	item("\u{f030c}  Cheatsheet", "<leader>?"),
}

function M.open(mouse)
	load()
	require("menu.utils").delete_old_menus()
	local items = M.default
	if mouse then
		vim.cmd.exec('"normal! \\<RightMouse>"') -- đặt con trỏ chỗ bấm như chuột phải gốc
		local buf = vim.api.nvim_win_get_buf(vim.fn.getmousepos().winid)
		items = vim.bo[buf].filetype == "NvimTree" and "nvimtree" or items
	end
	require("menu").open(items, { mouse = mouse, border = false })
end

vim.keymap.set("n", "<leader>m", function() M.open(false) end, { desc = "Menu (NvChad)" })
vim.keymap.set({ "n", "v" }, "<RightMouse>", function() M.open(true) end, { desc = "Menu (NvChad)" })

return M
