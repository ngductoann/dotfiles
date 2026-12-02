-- Palette "kanagawa-wave": gốc từ rebelot/kanagawa.nvim (MIT), theme wave, cấu hình mặc định.
-- Nguồn @ bb85e4b, chép nguyên văn:
--   palette = lua/kanagawa/colors.lua (bảng palette) · theme = lua/kanagawa/themes.lua (wave(palette): ui, syn, vcs, diff, diag, term)
-- Highlight nvim = highlight gốc của kanagawa.nvim (lua/theme/groups/kanagawa.lua, đọc `palette` + `theme`), group riêng
-- của config (statusline, winbar, picker…) ở lua/theme/highlights.lua.
-- Phần "Tên chung" cuối file ánh xạ sang tên chung của lua/theme (app khác + group riêng của config).
-- Sửa màu xong: `scripts/link-dotfiles.sh` để sinh lại theme terminal/tmux/sway/waybar/fuzzel/dunst.
local palette = {

	-- Bg Shades
	sumiInk0 = "#16161D",
	sumiInk1 = "#181820",
	sumiInk2 = "#1a1a22",
	sumiInk3 = "#1F1F28",
	sumiInk4 = "#2A2A37",
	sumiInk5 = "#363646",
	sumiInk6 = "#54546D", --fg

	-- Popup and Floats
	waveBlue1 = "#223249",
	waveBlue2 = "#2D4F67",

	-- Diff and Git
	winterGreen = "#2B3328",
	winterYellow = "#49443C",
	winterRed = "#43242B",
	winterBlue = "#252535",
	autumnGreen = "#76946A",
	autumnRed = "#C34043",
	autumnYellow = "#DCA561",

	-- Diag
	samuraiRed = "#E82424",
	roninYellow = "#FF9E3B",
	waveAqua1 = "#6A9589",
	dragonBlue = "#658594",

	-- Fg and Comments
	oldWhite = "#C8C093",
	fujiWhite = "#DCD7BA",
	fujiGray = "#727169",

	oniViolet = "#957FB8",
	oniViolet2 = "#b8b4d0",
	crystalBlue = "#7E9CD8",
	springViolet1 = "#938AA9",
	springViolet2 = "#9CABCA",
	springBlue = "#7FB4CA",
	lightBlue = "#A3D4D5", -- unused yet
	waveAqua2 = "#7AA89F", -- improve lightness: desaturated greenish Aqua

	-- waveAqua2  = "#68AD99",
	-- waveAqua4  = "#7AA880",
	-- waveAqua5  = "#6CAF95",
	-- waveAqua3  = "#68AD99",

	springGreen = "#98BB6C",
	boatYellow1 = "#938056",
	boatYellow2 = "#C0A36E",
	carpYellow = "#E6C384",

	sakuraPink = "#D27E99",
	waveRed = "#E46876",
	peachRed = "#FF5D62",
	surimiOrange = "#FFA066",
	katanaGray = "#717C7C",

	dragonBlack0 = "#0d0c0c",
	dragonBlack1 = "#12120f",
	dragonBlack2 = "#1D1C19",
	dragonBlack3 = "#181616",
	dragonBlack4 = "#282727",
	dragonBlack5 = "#393836",
	dragonBlack6 = "#625e5a",

	dragonWhite = "#c5c9c5",
	dragonGreen = "#87a987",
	dragonGreen2 = "#8a9a7b",
	dragonPink = "#a292a3",
	dragonOrange = "#b6927b",
	dragonOrange2 = "#b98d7b",
	dragonGray = "#a6a69c",
	dragonGray2 = "#9e9b93",
	dragonGray3 = "#7a8382",
	dragonBlue2 = "#8ba4b0",
	dragonViolet = "#8992a7",
	dragonRed = "#c4746e",
	dragonAqua = "#8ea4a2",
	dragonAsh = "#737c73",
	dragonTeal = "#949fb5",
	dragonYellow = "#c4b28a", --"#a99c8b",
	-- "#8a9aa3",

	lotusInk1 = "#545464",
	lotusInk2 = "#43436c",
	lotusGray = "#dcd7ba",
	lotusGray2 = "#716e61",
	lotusGray3 = "#8a8980",
	lotusWhite0 = "#d5cea3",
	lotusWhite1 = "#dcd5ac",
	lotusWhite2 = "#e5ddb0",
	lotusWhite3 = "#f2ecbc",
	lotusWhite4 = "#e7dba0",
	lotusWhite5 = "#e4d794",
	lotusViolet1 = "#a09cac",
	lotusViolet2 = "#766b90",
	lotusViolet3 = "#c9cbd1",
	lotusViolet4 = "#624c83",
	lotusBlue1 = "#c7d7e0",
	lotusBlue2 = "#b5cbd2",
	lotusBlue3 = "#9fb5c9",
	lotusBlue4 = "#4d699b",
	lotusBlue5 = "#5d57a3",
	lotusGreen = "#6f894e",
	lotusGreen2 = "#6e915f",
	lotusGreen3 = "#b7d0ae",
	lotusPink = "#b35b79",
	lotusOrange = "#cc6d00",
	lotusOrange2 = "#e98a00",
	lotusYellow = "#77713f",
	lotusYellow2 = "#836f4a",
	lotusYellow3 = "#de9800",
	lotusYellow4 = "#f9d791",
	lotusRed = "#c84053",
	lotusRed2 = "#d7474b",
	lotusRed3 = "#e82424",
	lotusRed4 = "#d9a594",
	lotusAqua = "#597b75",
	lotusAqua2 = "#5e857a",
	lotusTeal1 = "#4e8ca2",
	lotusTeal2 = "#6693bf",
	lotusTeal3 = "#5a7785",
	lotusCyan = "#d7e3d8",
}

local theme = {
	ui = {
		fg = palette.fujiWhite,
		fg_dim = palette.oldWhite,
		fg_reverse = palette.waveBlue1,

		bg_dim = palette.sumiInk1,
		bg_gutter = palette.sumiInk4,

		bg_m3 = palette.sumiInk0,
		bg_m2 = palette.sumiInk1,
		bg_m1 = palette.sumiInk2,
		bg = palette.sumiInk3,
		bg_p1 = palette.sumiInk4,
		bg_p2 = palette.sumiInk5,

		special = palette.springViolet1,
		nontext = palette.sumiInk6,
		whitespace = palette.sumiInk6,

		bg_search = palette.waveBlue2,
		bg_visual = palette.waveBlue1,

		pmenu = {
			fg = palette.fujiWhite,
			fg_sel = "none", -- This is important to make highlights pass-through
			bg = palette.waveBlue1,
			bg_sel = palette.waveBlue2,
			bg_sbar = palette.waveBlue1,
			bg_thumb = palette.waveBlue2,
		},
		float = {
			fg = palette.oldWhite,
			bg = palette.sumiInk0,
			fg_border = palette.sumiInk6,
			bg_border = palette.sumiInk0,
		},
	},
	syn = {
		string = palette.springGreen,
		variable = "none",
		number = palette.sakuraPink,
		constant = palette.surimiOrange,
		identifier = palette.carpYellow,
		-- parameter  = "#C3B1B1",
		-- parameter  = "#B1ADC8",
		-- parameter  = "#b8b4d0",
		parameter = palette.oniViolet2,
		-- parameter = "#d5a4a6",
		-- parameter  = "#C8ADAD",
		-- parameter  = "#d7a8a8",
		fun = palette.crystalBlue,
		statement = palette.oniViolet,
		keyword = palette.oniViolet,
		operator = palette.boatYellow2,
		preproc = palette.waveRed, --lightBlue? deserves its own color
		type = palette.waveAqua2,
		regex = palette.boatYellow2,
		deprecated = palette.katanaGray,
		comment = palette.fujiGray,
		punct = palette.springViolet2,
		special1 = palette.springBlue,
		special2 = palette.waveRed,
		special3 = palette.peachRed,
	},
	vcs = {
		added = palette.autumnGreen,
		removed = palette.autumnRed,
		changed = palette.autumnYellow,
	},
	diff = {
		add = palette.winterGreen,
		delete = palette.winterRed,
		change = palette.winterBlue,
		text = palette.winterYellow,
	},
	diag = {
		ok = palette.springGreen,
		error = palette.samuraiRed,
		warning = palette.roninYellow,
		info = palette.dragonBlue,
		hint = palette.waveAqua1,
	},
	term = {
		palette.sumiInk0, -- black
		palette.autumnRed, -- red
		palette.autumnGreen, -- green
		palette.boatYellow2, -- yellow
		palette.crystalBlue, -- blue
		palette.oniViolet, -- magenta
		palette.waveAqua1, -- cyan
		palette.oldWhite, -- white
		palette.fujiGray, -- bright black
		palette.samuraiRed, -- bright red
		palette.springGreen, -- bright green
		palette.carpYellow, -- bright yellow
		palette.springBlue, -- bright blue
		palette.springViolet1, -- bright magenta
		palette.waveAqua2, -- bright cyan
		palette.fujiWhite, -- bright white
		palette.surimiOrange, -- extended color 1
		palette.peachRed, -- extended color 2
	},
}

return {
	background = "dark",
	groups = "kanagawa",
	upstream = { palette = palette, theme = theme },

	-- Tên chung (lua/theme)
	bg = theme.ui.bg,
	fg = theme.ui.fg,
	fg_emphasis = theme.ui.fg,
	fg_bright = theme.ui.fg,
	fg_secondary = theme.ui.fg_dim,
	fg_muted = theme.syn.comment,
	fg_faint = theme.ui.nontext,
	comment = theme.syn.comment,
	gray = theme.ui.special,
	red = theme.syn.special3,
	orange = theme.syn.constant,
	yellow = theme.syn.identifier,
	green = theme.syn.string,
	cyan = theme.syn.type,
	blue = theme.syn.fun,
	purple = theme.syn.keyword,
	bg_raised = theme.ui.bg_p1,
	bg_line = theme.ui.bg_p2, -- CursorLine
	bg_float = theme.ui.float.bg, -- NormalFloat
	bg_selected = theme.ui.pmenu.bg_sel, -- PmenuSel
	bg_selection = theme.ui.bg_visual, -- Visual
	-- Search = bg_search, IncSearch = fg_reverse trên diag.warning
	cursearch = theme.diag.warning,
	bg_search_match = theme.ui.bg_search,
	bg_search_current = theme.diag.warning,
	fg_search_current = theme.ui.fg_reverse,

	-- 16 màu ANSI = theme.term của kanagawa.nvim
	ansi0 = theme.term[1],
	ansi1 = theme.term[2],
	ansi2 = theme.term[3],
	ansi3 = theme.term[4],
	ansi4 = theme.term[5],
	ansi5 = theme.term[6],
	ansi6 = theme.term[7],
	ansi7 = theme.term[8],
	ansi8 = theme.term[9],
	ansi9 = theme.term[10],
	ansi10 = theme.term[11],
	ansi11 = theme.term[12],
	ansi12 = theme.term[13],
	ansi13 = theme.term[14],
	ansi14 = theme.term[15],
	ansi15 = theme.term[16],

	-- Vai trò: diagnostic/git = diag.*, vcs.* của kanagawa
	accent = theme.syn.fun,
	error = theme.diag.error,
	warn = theme.diag.warning,
	info = theme.diag.info,
	hint = theme.diag.hint,
	added = theme.vcs.added,
	changed = theme.vcs.changed,
	removed = theme.vcs.removed,
	-- Mode = nền MiniStatuslineMode* của kanagawa.nvim (số dòng, con trỏ, khối session tmux cùng màu)
	mode_normal = theme.syn.fun,
	mode_insert = theme.diag.ok,
	mode_visual = theme.syn.keyword,
	mode_replace = theme.syn.constant,
	mode_command = theme.syn.operator,
	mode_other = theme.syn.type,
}
