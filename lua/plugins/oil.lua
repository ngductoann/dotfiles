-- File explorer: "-" mở oil dạng float (kèm preview) ở thư mục chứa file
--   gd: bật/tắt cột size + mtime   g.: hiện/ẩn dotfile   <C-p>: bật/tắt preview
--   q/<Esc>: đóng float   <leader>e: mở oil thay buffer hiện tại (không float)
-- Cột trái hiện git status từng file (oil-git-status: index | working tree)
--
--   ~/.config/nvim/lua                    ← tiêu đề: thư mục cha mờ, thư mục hiện tại accent
--        config/                         ← thư mục accent đậm, icon accent nhạt
--   M    init.lua                         ← cột 1 = index (staged, màu added), cột 2 = working tree
--     ?  new.lua                          ← untracked
--     ·  nvim.log                         ← ignored: chấm mờ (không lặp "!!")
--        .stylua.toml                     ← dotfile chữ mờ
-- Màu Oil* / OilGitStatus* ở lua/theme/highlights.lua.

vim.pack.add({
	"https://github.com/stevearc/oil.nvim",
	"https://github.com/refractalize/oil-git-status.nvim",
})

local map = vim.keymap.set

-- Style phẳng: viền là dấu cách cùng nền float (FloatBorder có nền
-- = NormalFloat ở mọi theme), vẫn giữ hàng trên để hiện title (đường dẫn / tên file preview).
local FLAT = { " ", " ", " ", " ", " ", " ", " ", " " }

local detail = false
local cols_simple = { "icon" }
local cols_detail = {
	"icon",
	{ "size", highlight = "OilMeta" },
	{ "mtime", highlight = "OilMeta", format = "%d/%m/%y %H:%M" },
}

-- Tiêu đề float: " ~/.config/nvim/lua " => phần cha mờ, tên thư mục hiện tại nổi (list chunk của nvim_win_set_config)
local function win_title(winid)
	local name = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(winid))
	local path = name:match("^oil://(.*)$")
	if not path then -- adapter khác (ssh, trash): giữ nguyên tên
		return " " .. name .. " "
	end
	path = vim.fn.fnamemodify(path, ":~"):gsub("/$", "")
	local parent, base = path:match("^(.*/)([^/]+)$")
	if not parent then
		return { { " " .. path .. " ", "FloatTitle" } }
	end
	return { { " " .. parent, "OilTitleDir" }, { base .. " ", "FloatTitle" } }
end

-- Lazy: setup lần đầu bấm "-" hoặc lần đầu vào buffer thư mục (nvim . / :e dir)
local oil_ready = false
local function oil_setup()
	if oil_ready then
		return
	end
	oil_ready = true
	require("oil").setup({
		columns = cols_simple,
		-- Giữ hai cột sign cho trạng thái index và working tree.
		win_options = {
			statuscolumn = "%s",
			signcolumn = "yes:2",
			number = false,
			relativenumber = false,
			wrap = false,
			cursorline = true,
			cursorlineopt = "both",
		},
		delete_to_trash = true, -- xoá vào trash (khôi phục được: g\ mở trash)
		skip_confirm_for_simple_edits = true, -- tạo/đổi tên đơn giản khỏi hỏi
		watch_for_changes = true, -- file đổi ngoài nvim => oil tự reload
		lsp_file_methods = { enabled = true, autosave_changes = "unmodified" }, -- rename file => LSP sửa import
		view_options = {
			show_hidden = true,
			natural_order = "fast",
			is_always_hidden = function(name) return name == ".." or name == ".git" or name == ".DS_Store" end,
		},
		float = {
			padding = 2,
			max_width = 0.85,
			max_height = 0.8,
			border = FLAT,
			preview_split = "right",
			get_win_title = win_title,
			win_options = { winblend = 0 },
		},
		preview_win = {
			-- Bỏ preview file lớn (>1MB) cho khỏi lag
			disable_preview = function(filename)
				local stat = vim.uv.fs_stat(filename)
				return stat ~= nil and stat.size > 1024 * 1024
			end,
		},
		confirmation = { border = FLAT },
		progress = { border = FLAT },
		keymaps_help = { border = FLAT },
		ssh = { border = FLAT },
		-- Trả <C-h>/<C-l> cho tmux-navigator, <C-s> cho save. Split: <C-v>/<C-x>
		keymaps = {
			["<C-h>"] = false,
			["<C-l>"] = false,
			["<C-s>"] = false,
			["<C-v>"] = { "actions.select", opts = { vertical = true } },
			["<C-x>"] = { "actions.select", opts = { horizontal = true } },
			["gR"] = "actions.refresh",
			["q"] = { "actions.close", mode = "n" },
			["<Esc>"] = { "actions.close", mode = "n" },
			["gd"] = {
				desc = "Toggle size/mtime",
				callback = function()
					detail = not detail
					require("oil").set_columns(detail and cols_detail or cols_simple)
				end,
			},
		},
	})
	-- Mỗi file 2 ô: index | working tree. Bỏ ký hiệu lặp: "??" => " ?", "!!" => " ·"
	require("oil-git-status").setup({
		show_ignored = true,
		symbols = {
			index = { ["?"] = " ", ["!"] = " " },
			working_tree = { ["!"] = "·" },
		},
	})
end

map("n", "-", function()
	oil_setup()
	require("oil").open_float(nil, { preview = {} })
end, { desc = "File explorer (float)" })
map("n", "<leader>e", function()
	oil_setup()
	require("oil").open()
end, { desc = "File explorer (buffer)" })

local function is_dir(name) return name ~= "" and vim.fn.isdirectory(name) == 1 end
if vim.iter(vim.fn.argv()):any(is_dir) then
	oil_setup() -- mở nvim với thư mục: phải setup trước khi buffer thư mục được tạo
else
	-- BufAdd (như oil): kịp hijack trước khi nvim đọc thư mục thành buffer readonly
	vim.api.nvim_create_autocmd("BufAdd", {
		group = vim.api.nvim_create_augroup("user_oil", { clear = true }),
		nested = true,
		callback = function(ev)
			if oil_ready then
				return true
			end
			if is_dir(vim.api.nvim_buf_get_name(ev.buf)) then
				oil_setup()
				-- autocmd BufAdd của oil vừa tạo, chưa chạy cho buffer này => chạy lại
				vim.api.nvim_exec_autocmds("BufAdd", { group = "Oil", buffer = ev.buf })
				return true
			end
		end,
	})
end
