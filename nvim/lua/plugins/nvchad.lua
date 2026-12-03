-- NvChad/ui + base46: theme (base46), statusline, tabufline (buffer line), nvdash, theme picker, colorify.
-- Cấu hình ở lua/chadrc.lua; màu dùng chung với rice + group riêng của config ở lua/theme/.
--   <leader>th  theme picker (đổi theme cho nvim và mọi app: scripts/themes.lua)
--   ]b / [b  buffer kế / trước theo thứ tự tabufline · <leader>x đóng buffer · <leader>? cheatsheet
--   nút toggle (cạnh 󰅖) trên tabufline: đổi bản tối ↔ sáng của theme (gruvbox ↔ gruvbox_light…), cả rice
-- Menu chuột phải / <leader>m + minty (chọn màu): plugins/menu.lua (volt, cùng bộ với theme picker)
-- Phải nạp trước plugin khác kể cả snacks (thay colorscheme, icon lspkind cho picker) và sau mini-icons (mock
-- nvim-web-devicons cho stl/tabufline). Snacks chưa setup ở đây => chỉ dùng `Snacks` trong callback.
vim.g.base46_cache = vim.fn.stdpath("data") .. "/base46/"

vim.pack.add({
	"https://github.com/nvim-lua/plenary.nvim",
	"https://github.com/nvchad/volt",
	"https://github.com/nvchad/base46",
	"https://github.com/nvchad/ui",
})

local M = {}
local theme = require("theme")

-- Cache highlight của base46 (stdpath("data")/base46/) chỉ dựng lại khi đổi theme / transparency (file state ngoài
-- repo, lua/theme/state.lua) / chadrc (vd scripts/theme.sh đổi theme lúc nvim không chạy): khoá ghi ở file "key"
local function cache_key()
	local st = vim.uv.fs_stat(vim.fn.stdpath("config") .. "/lua/chadrc.lua")
	local base46 = vim.api.nvim_get_runtime_file("lua/base46/init.lua", false)[1]
	local bt = base46 and vim.uv.fs_stat(base46)
	return table.concat({
		theme.current(),
		tostring(theme.transparent()),
		st and (st.mtime.sec .. ":" .. st.size) or "-",
		bt and tostring(bt.mtime.sec) or "-",
	}, "\n")
end

local key_file = vim.g.base46_cache .. "key"
local function read_key()
	local f = io.open(key_file)
	if not f then
		return nil
	end
	local s = f:read("a")
	f:close()
	return s
end
local function write_key()
	local f = io.open(key_file, "w")
	if f then
		f:write(cache_key())
		f:close()
	end
end

if read_key() ~= cache_key() then
	require("base46").compile()
	write_key()
end
for _, file in ipairs(vim.fn.readdir(vim.g.base46_cache)) do
	if file ~= "key" then
		dofile(vim.g.base46_cache .. file)
	end
end
theme.apply()

-- Mỗi lần base46 nạp lại theme (picker preview/chọn, toggle, sửa file config): group riêng của config + báo
-- ColorScheme cho plugin tự dựng lại group dẫn xuất (snacks, blink, autocmd mode/inactive ở config/autocmds.lua)
vim.api.nvim_create_autocmd("User", {
	pattern = "NvThemeReload",
	group = vim.api.nvim_create_augroup("user_nvchad", { clear = true }),
	callback = function()
		write_key()
		theme.apply()
		-- Ex* của volt (menu, minty, theme picker, cheatsheet) chỉ tính một lần lúc require => tính lại theo theme mới
		if package.loaded["volt.highlights"] then
			package.loaded["volt.highlights"] = nil
			require("volt.highlights")
		end
		vim.api.nvim_exec_autocmds("ColorScheme", { pattern = theme.current(), modeline = false })
	end,
})

-- Đồng bộ rice (terminal, tmux, sway, waybar…) sang theme `name`: scripts/themes.lua chạy nền (ghi state theme =>
-- nvim mở sau cũng dùng theme này), báo kết quả. Bỏ qua nvim này khi script nạp lại theme cho các nvim đang mở.
local script = vim.fs.joinpath(vim.fs.dirname(vim.uv.fs_realpath(vim.fn.stdpath("config"))), "scripts/themes.lua")
function M.sync_rice(name)
	if not vim.uv.fs_stat(script) then
		return
	end
	vim.system(
		{ vim.v.progpath, "-l", script, name },
		{ text = true, env = { NVIM_THEMES_SKIP = vim.v.servername } },
		vim.schedule_wrap(function(out)
			if out.code == 0 then
				Snacks.notify.info("Rice: " .. name, { title = "Theme" })
			else
				Snacks.notify.error(vim.trim(out.stderr or ""), { title = "Theme: scripts/themes.lua" })
			end
		end)
	)
end

-- Được gọi bởi script (RPC) ở các nvim khác khi đổi theme. Sửa thẳng bảng nvconfig đang dùng (như
-- nvchad.themes.utils.reload_theme): base46 giữ tham chiếu tới bảng này, nạp lại module nvconfig => base46 đọc bảng cũ
function M.reload(name)
	require("nvconfig").base46.theme = name
	require("base46").load_all_highlights()
end

-- Bật/tắt nền trong suốt (scripts/opacity.sh gọi qua RPC; transparency trong chadrc đọc từ state opacity)
function M.set_transparency(on)
	require("nvconfig").base46.transparency = on
	require("base46").load_all_highlights()
end

-- Nút toggle của tabufline (base46.toggle_theme): cặp tối ↔ sáng của theme đang dùng. Theme không có bản sáng/tối
-- riêng => onedark ↔ one_light như mặc định NvChad. base46 đòi theme hiện tại nằm trong cặp => đặt lại mỗi lần đổi.
local PAIRS = {
	ayu_dark = "ayu_light",
	catppuccin = "catppuccin-latte",
	["default-dark"] = "default-light",
	espresso = "espresso-light",
	everforest = "everforest_light",
	flexoki = "flexoki-light",
	github_dark = "github_light",
	gruvbox = "gruvbox_light",
	["material-darker"] = "material-lighter",
	["oceanic-next"] = "oceanic-light",
	onedark = "one_light",
	onenord = "onenord_light",
	penumbra_dark = "penumbra_light",
	rosepine = "rosepine-dawn",
	seoul256_dark = "seoul256_light",
	solarized_dark = "solarized_light",
	vscode_dark = "vscode_light",
}
local back = {} -- theme vừa rời bằng nút toggle => bấm lại về đúng theme đó (kanagawa → one_light → kanagawa)
local function set_toggle_pair()
	local cur = theme.current()
	local other = back[cur] or PAIRS[cur] or vim.iter(PAIRS):find(function(_, light) return light == cur end)
	if not other then
		local ok, t = pcall(theme.base46, cur)
		other = ok and t.type == "light" and "onedark" or "one_light"
	end
	local cfg = require("nvconfig").base46
	cfg.theme_toggle = { cur, other }
	-- Icon nút như base46.toggle_theme: bản tối (theme đầu của cặp) = toggle_on, bản sáng = toggle_off
	local ok, t = pcall(theme.base46, cur)
	vim.g.icon_toggled = ok and t.type == "light"
	vim.g.toggle_theme_icon = vim.g.icon_toggled and " \u{f204}  " or " \u{f205}  "
end

-- Theme picker: <CR> = đổi theme cho nvim này + rice + state (KHÔNG ghi chadrc như mặc định của NvChad)
function M.picker_mappings(buf)
	vim.keymap.set({ "i", "n" }, "<cr>", function()
		local state = require("nvchad.themes.state")
		local name = state.themes_shown[state.index]
		state.confirmed = true
		local old = theme.current()
		require("nvconfig").base46.theme = name
		require("volt").close()
		if name ~= old then
			M.sync_rice(name)
		end
	end, { buffer = buf })
end

require("nvchad")
-- :MasonInstallAll của NvChad/ui (cài tool dò từ lspconfig/conform, require mason ngay): bỏ, plugins/mason.lua tạo
-- lại bản riêng (danh sách config/tools.lua, chỉ nạp mason khi gọi)
pcall(vim.api.nvim_del_user_command, "MasonInstallAll")

-- toggle_theme của base46 chỉ đổi nvim (+ thử thay `theme = "<cũ>"` trong chadrc: không có dòng đó => chadrc giữ
-- nguyên): hàm này đổi luôn cả rice + state. Không bọc thẳng
-- require("base46").toggle_theme: load_all_highlights() reload_module("base46") mỗi lần đổi theme => bản bọc mất
-- sau lần toggle đầu. Gọi base46 qua require mỗi lần để luôn dùng module đang nạp.
function M.toggle_theme()
	set_toggle_pair()
	local from = theme.current()
	require("base46").toggle_theme()
	local name = theme.current()
	if name == from then
		return
	end
	back[name] = from
	set_toggle_pair()
	M.sync_rice(name)
end
-- modules.lua của tabufline gán icon mặc định + định nghĩa hàm click TbToggle_theme (gọi thẳng base46) lúc nạp =>
-- nạp trước, rồi trỏ nút vào M.toggle_theme và đặt icon theo bản sáng/tối
pcall(require, "nvchad.tabufline.modules")
vim.cmd([[
function! TbToggle_theme(a, b, c, d)
	lua require("plugins.nvchad").toggle_theme()
endfunction
]])
set_toggle_pair()
vim.api.nvim_create_autocmd("User", {
	pattern = "NvThemeReload",
	group = vim.api.nvim_create_augroup("user_nvchad_toggle", { clear = true }),
	callback = set_toggle_pair,
})

local map = vim.keymap.set
map("n", "<leader>th", function() require("nvchad.themes").open() end, { desc = "Themes (NvChad)" })
-- Không map <Tab>: trùng <C-i> (nhảy tới trong jumplist) ở terminal không phân biệt hai phím
map("n", "]b", function() require("nvchad.tabufline").next() end, { desc = "Next buffer" })
map("n", "[b", function() require("nvchad.tabufline").prev() end, { desc = "Previous buffer" })
map("n", "<leader>x", function() require("nvchad.tabufline").close_buffer() end, { desc = "Close buffer" })
map("n", "<leader>?", "<cmd>NvCheatsheet<cr>", { desc = "Cheatsheet" })

-- au.lua của NvChad/ui hiện thông báo "blink integration" một lần (thư mục đánh dấu nvnotify1): bỏ qua
vim.fn.mkdir(vim.fn.stdpath("data") .. "/nvnotify1", "p")

return M
