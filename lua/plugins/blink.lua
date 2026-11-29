vim.pack.add({
	"https://github.com/rafamadriz/friendly-snippets",
	{ src = "https://github.com/saghen/blink.cmp", version = vim.version.range("1.*") },
})

local is_file_buffer = require("config.buffer").is_file_buffer

local function visible_buffers()
	local seen, buffers = {}, {}
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		local buf = vim.api.nvim_win_get_buf(win)
		if not seen[buf] then
			seen[buf] = true
			if is_file_buffer(buf) then
				buffers[#buffers + 1] = buf
			end
		end
	end
	return buffers
end

require("blink.cmp").setup({
	-- blink tự chặn buffer prompt và vim.b.completion = false; thêm bigfile
	enabled = function() return vim.bo.filetype ~= "bigfile" end,
	keymap = {
		preset = "enter",
		-- Tab: nhảy snippet -> nhận gợi ý Copilot -> Tab thường
		["<Tab>"] = {
			"snippet_forward",
			function()
				if vim.lsp.is_enabled("copilot") then
					return vim.lsp.inline_completion.get()
				end
			end,
			"fallback",
		},
		["<S-Tab>"] = { "snippet_backward", "fallback" },
		-- cuộn doc: <C-b>/<C-f> của preset (giữ <C-u>/<C-d> insert như gốc)
	},
	appearance = {
		nerd_font_variant = "normal", -- font Nerd Font thường (không Mono): icon cần thêm 1 ô
		-- Codicons (nf-cod-*) theo đúng bảng kind -> icon của VSCode
		kind_icons = {
			Text = "\u{ea93}",
			Method = "\u{ea8c}",
			Function = "\u{ea8c}",
			Constructor = "\u{ea8c}",
			Field = "\u{eb5f}",
			Variable = "\u{ea88}",
			Class = "\u{eb5b}",
			Interface = "\u{eb61}",
			Module = "\u{ea8b}",
			Property = "\u{eb65}",
			Unit = "\u{ea96}",
			Value = "\u{ea95}",
			Enum = "\u{ea95}",
			Keyword = "\u{eb62}",
			Snippet = "\u{eb66}",
			Color = "\u{eb5c}",
			File = "\u{eb60}",
			Reference = "\u{ea94}",
			Folder = "\u{ea83}",
			EnumMember = "\u{eb5e}",
			Constant = "\u{eb5d}",
			Struct = "\u{ea91}",
			Event = "\u{ea86}",
			Operator = "\u{eb64}",
			TypeParameter = "\u{ea92}",
		},
	},
	completion = {
		menu = {
			border = "none",
			max_height = 8,
			scrollbar = false,
			draw = {
				padding = { 1, 2 },
				gap = 1,
				snippet_indicator = "",
				columns = {
					{ "kind_icon" },
					{ "label" },
					{ "label_description" },
				},
				components = {
					kind_icon = { text = function(ctx) return ctx.kind_icon end },
					label = { width = { max = 36 } },
					label_description = { width = { max = 14 } },
				},
			},
		},
		documentation = {
			auto_show = true,
			auto_show_delay_ms = 300,
			window = { border = "none", desired_min_width = 36, max_width = 64, max_height = 14, scrollbar = false },
		},
		-- preselect=false: Enter chỉ nhận gợi ý khi đã chọn (<C-n>/<C-p>/<Up>/<Down>), không thì xuống dòng
		-- Giới hạn danh sách có thể duyệt sau khi lọc và xếp hạng.
		list = { max_items = 50, selection = { preselect = false, auto_insert = false } },
	},
	sources = {
		per_filetype = { lua = { inherit_defaults = true, "lazydev" } },
		providers = {
			-- Hiện nguồn nhanh trước khi LSP chậm trả kết quả; Blink sẽ cập nhật menu sau.
			lsp = { timeout_ms = 100 },
			lazydev = { name = "LazyDev", module = "lazydev.integrations.blink", score_offset = 100 },
			-- Ẩn snippet khi phiên completion bắt đầu từ ký tự trigger của nguồn.
			snippets = {
				should_show_items = function(ctx) return ctx.trigger.initial_kind ~= "trigger_character" end,
			},
			-- Blink giới hạn theo dung lượng văn bản; chỉ lấy buffer đang hiện trong tab.
			buffer = {
				min_keyword_length = 3,
				max_items = 30,
				opts = {
					get_bufnrs = visible_buffers,
					get_search_bufnrs = function()
						local buf = vim.api.nvim_get_current_buf()
						return is_file_buffer(buf) and { buf } or {}
					end,
				},
			},
		},
	},
	-- Rust (binary tải sẵn theo tag 1.*) nhanh hơn; thiếu binary (offline) thì tự dùng Lua.
	-- Đặt g:blink_fuzzy = "lua" để ép dùng Lua.
	fuzzy = { implementation = vim.g.blink_fuzzy or "prefer_rust", sorts = { "exact", "score", "sort_text" } },
	signature = { enabled = true, window = { border = "none", max_width = 64 } },
})
