-- Highlight: tag comment (FIX/TODO/HACK/WARN/PERF/NOTE/TEST), màu hex (#rrggbb) và class màu Tailwind (bg-red-500, hover:text-sky-400/50...)
local hipatterns = require("mini.hipatterns")

-- Bảng màu Tailwind (v3), mỗi màu 11 sắc độ theo thứ tự dưới
local shades = { "50", "100", "200", "300", "400", "500", "600", "700", "800", "900", "950" }
-- stylua: ignore
local palette = {
	slate   = "f8fafc f1f5f9 e2e8f0 cbd5e1 94a3b8 64748b 475569 334155 1e293b 0f172a 020617",
	gray    = "f9fafb f3f4f6 e5e7eb d1d5db 9ca3af 6b7280 4b5563 374151 1f2937 111827 030712",
	zinc    = "fafafa f4f4f5 e4e4e7 d4d4d8 a1a1aa 71717a 52525b 3f3f46 27272a 18181b 09090b",
	neutral = "fafafa f5f5f5 e5e5e5 d4d4d4 a3a3a3 737373 525252 404040 262626 171717 0a0a0a",
	stone   = "fafaf9 f5f5f4 e7e5e4 d6d3d1 a8a29e 78716c 57534e 44403c 292524 1c1917 0c0a09",
	red     = "fef2f2 fee2e2 fecaca fca5a5 f87171 ef4444 dc2626 b91c1c 991b1b 7f1d1d 450a0a",
	orange  = "fff7ed ffedd5 fed7aa fdba74 fb923c f97316 ea580c c2410c 9a3412 7c2d12 431407",
	amber   = "fffbeb fef3c7 fde68a fcd34d fbbf24 f59e0b d97706 b45309 92400e 78350f 451a03",
	yellow  = "fefce8 fef9c3 fef08a fde047 facc15 eab308 ca8a04 a16207 854d0e 713f12 422006",
	lime    = "f7fee7 ecfccb d9f99d bef264 a3e635 84cc16 65a30d 4d7c0f 3f6212 365314 1a2e05",
	green   = "f0fdf4 dcfce7 bbf7d0 86efac 4ade80 22c55e 16a34a 15803d 166534 14532d 052e16",
	emerald = "ecfdf5 d1fae5 a7f3d0 6ee7b7 34d399 10b981 059669 047857 065f46 064e3b 022c22",
	teal    = "f0fdfa ccfbf1 99f6e4 5eead4 2dd4bf 14b8a6 0d9488 0f766e 115e59 134e4a 042f2e",
	cyan    = "ecfeff cffafe a5f3fc 67e8f9 22d3ee 06b6d4 0891b2 0e7490 155e75 164e63 083344",
	sky     = "f0f9ff e0f2fe bae6fd 7dd3fc 38bdf8 0ea5e9 0284c7 0369a1 075985 0c4a6e 082f49",
	blue    = "eff6ff dbeafe bfdbfe 93c5fd 60a5fa 3b82f6 2563eb 1d4ed8 1e40af 1e3a8a 172554",
	indigo  = "eef2ff e0e7ff c7d2fe a5b4fc 818cf8 6366f1 4f46e5 4338ca 3730a3 312e81 1e1b4b",
	violet  = "f5f3ff ede9fe ddd6fe c4b5fd a78bfa 8b5cf6 7c3aed 6d28d9 5b21b6 4c1d95 2e1065",
	purple  = "faf5ff f3e8ff e9d5ff d8b4fe c084fc a855f7 9333ea 7e22ce 6b21a8 581c87 3b0764",
	fuchsia = "fdf4ff fae8ff f5d0fe f0abfc e879f9 d946ef c026d3 a21caf 86198f 701a75 4a044e",
	pink    = "fdf2f8 fce7f3 fbcfe8 f9a8d4 f472b6 ec4899 db2777 be185d 9d174d 831843 500724",
	rose    = "fff1f2 ffe4e6 fecdd3 fda4af fb7185 f43f5e e11d48 be123c 9f1239 881337 4c0519",
}
-- "red-500" -> "#ef4444" (dựng lần đầu gặp file web, không tốn lúc khởi động)
local tw
local function tw_table()
	if not tw then
		tw = { white = "#ffffff", black = "#000000" }
		for name, hexes in pairs(palette) do
			local i = 1
			for hex in hexes:gmatch("%x+") do
				tw[name .. "-" .. shades[i]] = "#" .. hex
				i = i + 1
			end
		end
	end
	return tw
end

-- Chỉ bật Tailwind ở filetype web
local tw_ft = {
	html = true,
	css = true,
	scss = true,
	less = true,
	postcss = true,
	javascript = true,
	javascriptreact = true,
	typescript = true,
	typescriptreact = true,
	vue = true,
	svelte = true,
	astro = true,
	heex = true,
	templ = true,
	php = true,
	blade = true,
}
local function tw_pattern(pat)
	return function(buf)
		if tw_ft[vim.bo[buf].filetype] then
			return pat
		end
	end
end
local function tw_group(_, match)
	-- match: "hover:bg-red-500" / "text-white" -> lấy phần màu ở cuối
	local key = match:match("%-(%a+%-%d+)$") or match:match("%-(%a+)$")
	local hex = key and tw_table()[key]
	return hex and hipatterns.compute_hex_color_group(hex, "line") or nil
end

-- Tag comment -> nhóm màu (lua/theme/highlights.lua). Dấu ":" là bắt buộc,
-- vd "TODO:", "FIX(toan):" — tránh tô nhầm lời gọi hàm như TEST(...)
local tags = {
	Fixme = { "FIX", "FIXME", "BUG", "ISSUE" },
	Todo = { "TODO" },
	Hack = { "HACK" },
	Warn = { "WARN", "WARNING", "XXX" },
	Perf = { "PERF", "OPTIM", "PERFORMANCE", "OPTIMIZE" },
	Note = { "NOTE", "INFO" },
	Test = { "TEST", "TESTING", "PASSED", "FAILED" },
}

-- Dùng chung pattern cho mọi tag rồi tra bảng màu.
local tag_group = {}
local tag_patterns = { "%f[%w_]()%u+():", "%f[%w_]()%u+()%([^()]*%):" }
for group, words in pairs(tags) do
	for _, w in ipairs(words) do
		tag_group[w] = "MiniHipatterns" .. group
	end
end

hipatterns.setup({
	highlighters = {
		hex_color = hipatterns.gen_highlighter.hex_color({ style = "line" }),
		tag = { pattern = vim.deepcopy(tag_patterns), group = function(_, match) return tag_group[match] end },
		-- (variant:)?utility-màu-sắcđộ hoặc utility-white/black, dừng trước "/opacity".
		-- Khớp rộng "x-y", tw_group chỉ tô khi phần cuối là màu Tailwind
		tailwind = {
			pattern = tw_pattern("%f[%w:%-]()[%w:%-]+%-%w+()%f[^%w%-]"),
			group = tw_group,
			extmark_opts = { priority = 2000 },
		},
	},
})

-- Liệt kê toàn bộ tag comment trong project (giống :TodoTelescope của todo-comments)
local all_tags = {}
for _, words in pairs(tags) do
	vim.list_extend(all_tags, words)
end
table.sort(all_tags)
local todo_pattern = "\\b(" .. table.concat(all_tags, "|") .. ")(\\([^()]*\\))?:"
local todo_ns = vim.api.nvim_create_namespace("TodoPickerTags")
local function show_todos(buf, items, query)
	MiniPick.default_show(buf, items, query, { show_icons = true })
	vim.api.nvim_buf_clear_namespace(buf, todo_ns, 0, -1)

	local lines = vim.api.nvim_buf_get_lines(buf, 0, #items, false)
	local tab_spaces = string.rep(" ", vim.o.tabstop)
	for i, item in ipairs(items) do
		-- MiniPick thay tab trong nội dung và thêm icon trước đường dẫn.
		local content = item:match("^[^%z]+%z%d+%z%d+%z(.*)$")
		if content then
			content = content:gsub("%z", "│"):gsub("[\r\n]", " "):gsub("\t", tab_spaces)
			local offset = #lines[i] - #content
			for _, pattern in ipairs(tag_patterns) do
				for start_col, end_col in content:gmatch(pattern) do
					local group = tag_group[content:sub(start_col, end_col - 1)]
					if group then
						vim.api.nvim_buf_set_extmark(buf, todo_ns, i - 1, offset + start_col - 1, {
							end_col = offset + end_col - 1,
							hl_group = group,
							priority = 203,
						})
					end
				end
			end
		end
	end
end

vim.keymap.set(
	"n",
	"<leader>sT",
	function() require("config.pick").builtin.grep({ pattern = todo_pattern }, { source = { name = "Todo comments", show = show_todos } }) end,
	{ desc = "Todo comments" }
)
