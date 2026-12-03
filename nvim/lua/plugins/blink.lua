-- Completion: blink.cmp. Lazy: setup (kèm LuaSnip, plugins/luasnip.lua) sau lần vẽ màn hình đầu. Không đợi tới
-- InsertEnter: setup của blink chờ kiểm tra binary (bất đồng bộ) rồi mới nghe phím => mấy phím gõ đầu sẽ lỡ gợi ý.
-- Riêng việc thêm vào runtimepath làm ngay: plugin/blink-cmp.lua của blink gộp capabilities completion vào mọi
-- LSP server (vim.lsp.config("*")) trước khi server nào chạy (server khởi động ở FileType).
vim.pack.add({
	{ src = "https://github.com/saghen/blink.cmp", version = vim.version.range("1.*") },
})

require("config.lazy").later(function()
	require("plugins.luasnip").load()
	require("blink.cmp").setup({
		keymap = { preset = "default" }, -- <C-y> chọn, <C-n>/<C-p>, <C-space>, <C-e>
		completion = {
			-- Kiểu popup chung: nền base00 + viền mảnh base03 (màu: theme/init.lua)
			-- Gọn: icon kind (bỏ chữ kind) · label · mô tả mờ; tối đa 8 dòng, không scrollbar, cắt label dài
			menu = {
				border = "single",
				max_height = 8,
				scrollbar = false,
				draw = {
					padding = { 0, 1 },
					gap = 1,
					treesitter = { "lsp" }, -- tô label theo cú pháp ngôn ngữ
					columns = { { "kind_icon" }, { "label", "label_description", gap = 1 } },
					components = {
						-- icon + màu kind lấy từ mini.icons
						kind_icon = {
							text = function(ctx) return " " .. MiniIcons.get("lsp", ctx.kind) .. " " end,
							highlight = function(ctx) return select(2, MiniIcons.get("lsp", ctx.kind)) end,
						},
						label = { width = { max = 32 } },
						label_description = { width = { max = 20 } },
					},
				},
			},
			documentation = {
				auto_show = true,
				auto_show_delay_ms = 300,
				window = { border = "single", max_width = 60, max_height = 15, scrollbar = false },
			},
		},
		signature = { enabled = true, window = { border = "single", show_documentation = false, scrollbar = false } },
		snippets = { preset = "luasnip" },
		sources = { default = { "lsp", "path", "snippets", "buffer" } },
		fuzzy = { implementation = "prefer_rust_with_warning" },
	})
end)
