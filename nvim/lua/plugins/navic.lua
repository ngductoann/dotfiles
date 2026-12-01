-- Breadcrumb symbol LSP (documentSymbol) cho winbar: config/winbar.lua tự dựng từ get_data ở split đang focus
-- (không dùng get_location => separator/highlight/safe_output của navic không cần).
-- auto_attach: tự attach qua LspAttach (cả jdtls), mỗi buffer một client có documentSymbol.
-- Icon codicons như VSCode (config/util.lua, chung với blink). Màu NavicIcons* = BlinkCmpKind*, ở theme/highlights.lua.
vim.pack.add({ "https://github.com/SmiteshP/nvim-navic" })

-- Một khoảng trắng sau icon (gọn; font không Mono vẽ icon rộng 2 ô nên sát chữ hơn)
local icons = {}
for kind, icon in pairs(require("config.util").KIND_ICONS) do
	icons[kind] = icon .. " "
end

require("nvim-navic").setup({
	lsp = { auto_attach = true },
	icons = icons,
})

-- Điều hướng symbol kiểu navbuddy (config/navbuddy.lua), dùng chung cây symbol của navic
vim.keymap.set("n", "<leader>cs", function() require("config.navbuddy").open() end, { desc = "Symbol navigator" })
vim.api.nvim_create_user_command("Navbuddy", function() require("config.navbuddy").open() end, { desc = "Symbol navigator" })
