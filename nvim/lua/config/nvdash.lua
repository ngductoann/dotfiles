-- Màn hình khởi động nvdash (NvChad/ui): M.buttons() dựng mọi hàng, lua/chadrc.lua chỉ trỏ tới hàm này.
-- Tách khỏi chadrc: sửa bố cục ở đây không làm base46 compile lại (khoá cache theo mtime chadrc, plugins/nvchad.lua).
--
-- Toàn bộ vẽ bằng hàng "multicolumn" (mỗi đoạn một màu), mọi hàng content = "fit" và cùng bề rộng => thẳng cột:
--   logo: khối █ tô gradient blue → purple (NvDashLogo1..6), nét ╗╚═ là bóng mờ (NvDashLogoShadow)
--   dòng phụ: phiên bản + ngày · thân chia 2 cột dọc: Shortcuts │ Recent files, dưới là Projects (rộng hết 2 cột)
--   (icon màu, nhãn, phím = chip màu) · footer: số plugin + thời gian mở
-- Màu: NvDash* ở lua/theme/highlights.lua. nvdash gọi buttons() một lần lúc mở => thời gian khởi động đo đúng lúc
-- dashboard hiện.
local M = {}

local function pick(source, opts)
	return ("lua Snacks.picker.pick(%q, %s)"):format(source, vim.inspect(opts or {}, { newline = " ", indent = "" }))
end

local LOGO = {
	"███╗   ██╗██╗   ██╗██╗███╗   ███╗",
	"████╗  ██║██║   ██║██║████╗ ████║",
	"██╔██╗ ██║██║   ██║██║██╔████╔██║",
	"██║╚██╗██║╚██╗ ██╔╝██║██║╚██╔╝██║",
	"██║ ╚████║ ╚████╔╝ ██║██║ ╚═╝ ██║",
	"╚═╝  ╚═══╝  ╚═══╝  ╚═╝╚═╝     ╚═╝",
}

-- icon, nhãn, phím, lệnh, màu (NvDashIcon<màu> / NvDashKey<màu>)
local BUTTONS = {
	{ "\u{f016}", "Find file", "f", pick("files"), "Blue" },
	{ "\u{f1da}", "Recent files", "r", pick("recent"), "Green" },
	{ "\u{f002}", "Grep text", "/", pick("grep"), "Yellow" },
	{ "\u{f07b}", "Projects", "p", "lua require('config.project').pick()", "Teal" },
	{ "\u{f0e2}", "Restore session", "s", "lua require('config.session').load()", "Purple" },
	{ "\u{f1fc}", "Themes", "t", "lua require('nvchad.themes').open()", "Pink" },
	{ "\u{f013}", "Config", "c", pick("files", { cwd = vim.fn.stdpath("config") }), "Orange" },
	{ "\u{f040}", "New file", "n", "ene | startinsert", "Cyan" },
	{ "\u{f011}", "Quit", "q", "qa", "Red" },
}

local DASH_W = 37 -- bề rộng khối nút = vạch ngăn (logo 33): icon · nhãn · chip phím
local RECENT_N = 5
local PROJECT_N = 4 -- RECENT_N + PROJECT_N <= 9: phím 1-9

-- Hàng căn giữa theo bề rộng của chính nó; segs = { { txt, hl }, ... }
local function row(segs, extra)
	local r = vim.tbl_extend("force", { multicolumn = true, content = "fit", no_gap = true, pad = 0 }, extra or {})
	for _, s in ipairs(segs) do
		r[#r + 1] = { txt = s[1], hl = s[2], keys = s.keys, cmd = s.cmd } -- keys/cmd trên đoạn: nvdash map phím riêng
	end
	return r
end

-- Tách dòng logo thành đoạn khối (█) / bóng (còn lại)
local function logo_row(line, i)
	local segs = {}
	for ch in line:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
		local hl = ch == "█" and "NvDashLogo" .. i or "NvDashLogoShadow"
		local last = segs[#segs]
		if last and last[2] == hl then
			last[1] = last[1] .. ch
		else
			segs[#segs + 1] = { ch, hl }
		end
	end
	return row(segs)
end

local function blank() return row({ { " " } }) end

-- Tiêu đề khối: "Tên ────" bề rộng DASH_W
local function section_segs(title)
	return { { title .. " ", "NvDashSection" }, { ("─"):rep(DASH_W - vim.api.nvim_strwidth(title) - 1), "NvDashSep" } }
end

-- Đường dẫn dài => giữ phần đuôi: "…/lua/plugins/snacks.lua"
local function fit(str, w)
	if vim.api.nvim_strwidth(str) <= w then
		return str .. (" "):rep(w - vim.api.nvim_strwidth(str))
	end
	local chars = vim.fn.split(str, "\\zs")
	while vim.api.nvim_strwidth("…" .. table.concat(chars)) > w - 1 do
		table.remove(chars, 1)
	end
	local out = "…" .. table.concat(chars)
	return out .. (" "):rep(w - vim.api.nvim_strwidth(out)) -- chừa ô trước chip phím
end

-- File gần đây (v:oldfiles, shada đã đọc trước VimEnter): file trong cwd trước, thiếu thì lấy file ngoài cwd
local function recent_files()
	local cwd = vim.fs.normalize(vim.uv.cwd() or "") .. "/"
	local inside, outside = {}, {}
	for _, f in ipairs(vim.v.oldfiles) do
		f = vim.fs.normalize(f)
		if vim.uv.fs_stat(f) and not f:find("/%.git/") then
			table.insert(f:sub(1, #cwd) == cwd and inside or outside, f)
		end
		if #inside >= RECENT_N then
			break
		end
	end
	return vim.list_slice(vim.list_extend(inside, outside), 1, RECENT_N)
end

function M.buttons()
	local rows = { blank() }
	for i, line in ipairs(LOGO) do
		rows[#rows + 1] = logo_row(line, i)
	end

	local v = vim.version()
	rows[#rows + 1] = blank()
	rows[#rows + 1] = row({
		{ "\u{e62b} ", "NvDashAccent" },
		{ ("v%d.%d.%d%s"):format(v.major, v.minor, v.patch, v.prerelease and "-dev" or ""), "NvDashSub" },
		{ "   ·   ", "NvDashSep" },
		{ "\u{f073} ", "NvDashAccent" },
		{ os.date("%a %d %b"), "NvDashSub" },
	})
	rows[#rows + 1] = blank()
	rows[#rows + 1] = blank()

	-- Hai cột chia dọc: Shortcuts │ Recent files. Mỗi ô = list đoạn rộng đúng DASH_W (+ cmd của ô)
	local label_w = DASH_W - 4 - 3
	local left, right = { { segs = section_segs("Shortcuts") } }, { { segs = section_segs("Recent files") } }
	for _, b in ipairs(BUTTONS) do
		local icon, label, key, cmd, color = unpack(b)
		left[#left + 1] = {
			cmd = cmd,
			segs = {
				{ icon .. "   ", "NvDashIcon" .. color },
				{ label .. (" "):rep(label_w - vim.api.nvim_strwidth(label)), "NvDashLabel" },
				{ " " .. key .. " ", "NvDashKey" .. color, keys = key, cmd = cmd },
			},
		}
	end

	local files = recent_files()
	local ok, icons = pcall(require, "mini.icons")
	for i, f in ipairs(files) do
		local icon, icon_hl = "\u{f016}", "NvDashSub"
		if ok then
			icon, icon_hl = icons.get("file", f)
		end
		local cmd = "edit " .. vim.fn.fnameescape(f)
		right[#right + 1] = {
			cmd = cmd,
			segs = {
				{ icon .. "   ", icon_hl },
				{ fit(vim.fn.fnamemodify(f, ":~:."), label_w), "NvDashLabel" },
				{ " " .. i .. " ", "NvDashKeyRecent", keys = tostring(i), cmd = cmd },
			},
		}
	end
	if #files == 0 then
		right[#right + 1] = { segs = { { fit("No recent files", DASH_W), "NvDashSub" } } }
	end

	local empty = { segs = { { (" "):rep(DASH_W) } } }
	for i = 1, math.max(#left, #right) do
		local l, r = left[i] or empty, right[i] or empty
		local segs = vim.list_extend({}, l.segs)
		segs[#segs + 1] = { "  │  ", "NvDashSep" }
		vim.list_extend(segs, r.segs)
		-- <CR>/j/k theo hàng: ưu tiên ô trái; ô phải bấm bằng phím số
		rows[#rows + 1] = row(segs, { cmd = l.cmd or r.cmd })
	end
	rows[#rows + 1] = row({ { (" "):rep(DASH_W + 2) .. "│" .. (" "):rep(DASH_W + 2), "NvDashSep" } })

	-- Project gần đây (project.nvim, config/project.lua): khối rộng hết 2 cột, tiêu đề đóng đường chia dọc (┴).
	-- Phím số nối tiếp file gần đây.
	local full_w = DASH_W * 2 + 5
	local title = "Projects "
	rows[#rows + 1] = row({
		{ title, "NvDashSection" },
		{ ("─"):rep(DASH_W + 2 - #title) .. "┴" .. ("─"):rep(DASH_W + 2), "NvDashSep" },
	})
	local projects = require("config.project").recent(PROJECT_N)
	for i, dir in ipairs(projects) do
		local key = tostring(#files + i)
		local cmd = ("lua require('config.project').open(%q)"):format(dir)
		rows[#rows + 1] = row({
			{ "\u{f07b}   ", "NvDashIconYellow" },
			{ fit(vim.fn.fnamemodify(dir, ":~"), full_w - 4 - 3), "NvDashLabel" },
			{ " " .. key .. " ", "NvDashKeyRecent", keys = key, cmd = cmd },
		}, { cmd = cmd })
	end
	if #projects == 0 then
		rows[#rows + 1] = row({ { fit("No projects yet", full_w), "NvDashSub" } })
	end

	rows[#rows + 1] = blank()
	rows[#rows + 1] = row({ { ("─"):rep(full_w), "NvDashSep" } })
	rows[#rows + 1] = blank()
	-- vim.g.user_start_ns: đặt đầu init.lua
	local ms = (vim.uv.hrtime() - (vim.g.user_start_ns or vim.uv.hrtime())) / 1e6
	local n = #vim.tbl_filter(function(p) return p.active end, vim.pack.get(nil, { info = false }))
	rows[#rows + 1] = row({
		{ "\u{f1e6} ", "NvDashIconGreen" },
		{ tostring(n), "NvDashStat" },
		{ " plugins", "NvDashSub" },
		{ "   ·   ", "NvDashSep" },
		{ "\u{f0e7} ", "NvDashIconYellow" },
		{ ("%.1f"):format(ms), "NvDashStat" },
		{ " ms", "NvDashSub" },
	})
	return rows
end

return M
