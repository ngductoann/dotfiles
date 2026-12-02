-- Breadcrumb symbol LSP (documentSymbol) cho winbar: config/winbar.lua tự dựng từ get_data ở split đang focus
-- (không dùng get_location => separator/highlight/safe_output của navic không cần).
-- auto_attach: tự attach qua LspAttach (cả jdtls), mỗi buffer một client có documentSymbol.
-- Icon lspkind của NvChad (util.kind_icons, chung với blink). Màu WinBarKind* (= BlinkCmpKind* của base46) ở
-- theme/highlights.lua.
vim.pack.add({ "https://github.com/SmiteshP/nvim-navic" })

-- Một khoảng trắng sau icon (gọn; font không Mono vẽ icon rộng 2 ô nên sát chữ hơn)
local icons = {}
for kind, icon in pairs(require("config.util").kind_icons()) do
	icons[kind] = icon .. " "
end

require("nvim-navic").setup({
	lsp = { auto_attach = true },
	icons = icons,
})
