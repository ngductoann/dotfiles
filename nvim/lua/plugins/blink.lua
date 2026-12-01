vim.pack.add({
	"https://github.com/rafamadriz/friendly-snippets",
	{ src = "https://github.com/saghen/blink.cmp", version = vim.version.range("1.*") },
})

local is_file_buffer = require("config.util").is_file_buffer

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
		-- <C-y>: nhận luôn mục đầu khi chưa chọn gì (Enter thì chỉ nhận mục đã chọn)
		["<C-y>"] = { "select_and_accept", "fallback" },
		-- preset đã có: <S-Tab> snippet lùi, <C-b>/<C-f> cuộn doc (giữ <C-u>/<C-d> insert như gốc)
	},
	appearance = {
		nerd_font_variant = "normal", -- font Nerd Font thường (không Mono): icon cần thêm 1 ô
		-- Codicons (nf-cod-*) theo đúng bảng kind -> icon của VSCode (dùng chung với navic ở winbar)
		kind_icons = require("config.util").KIND_ICONS,
	},
	completion = {
		menu = {
			border = "single",
			min_width = 24,
			max_height = 10,
			scrollbar = false,
			draw = {
				padding = { 1, 2 },
				gap = 2,
				snippet_indicator = "",
				columns = {
					{ "kind_icon" },
					{ "label" },
					{ "label_description" },
				},
				components = {
					kind_icon = { text = function(ctx) return ctx.kind_icon end },
					label = { width = { min = 16, max = 48 } },
					label_description = { width = { max = 24 } },
				},
			},
		},
		documentation = {
			auto_show = true,
			auto_show_delay_ms = 300,
			window = { border = "single", desired_min_width = 40, max_width = 72, max_height = 16, scrollbar = false },
		},
		-- preselect=false: Enter chỉ nhận gợi ý khi đã chọn (<C-n>/<C-p>/<Up>/<Down>), không thì xuống dòng.
		-- max_items: giới hạn số mục sau khi lọc + xếp hạng.
		list = { max_items = 50, selection = { preselect = false, auto_insert = false } },
	},
	sources = {
		per_filetype = { lua = { inherit_defaults = true, "lazydev" } },
		providers = {
			-- Chờ LSP tối đa 400ms rồi hiện nguồn khác trước (mặc định 2s). 100ms quá gắt: menu hay hiện
			-- snippet/buffer rồi nhảy lại khi LSP về => giật và sai mục đang nhắm.
			lsp = { timeout_ms = 400 },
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
	signature = { enabled = true, window = { border = "single", max_width = 64 } },
})
