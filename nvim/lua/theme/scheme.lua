-- Đọc scheme đang dùng: tên lấy từ file state (ngoài repo), màu đọc từ yaml trong repo tinted-theming/schemes.
-- Lua thuần + vim.pack: nvim và scripts/themes.lua (nvim -l) cùng dùng.
local M = {}

-- scripts/theme.sh đọc giá trị này bằng sed => giữ đúng dạng `local DEFAULT = "…"`
local DEFAULT = "base24/one-black"
M.state = (vim.env.XDG_STATE_HOME or vim.fn.expand("~/.local/state")) .. "/dotfiles/scheme"

local function current()
	local f = io.open(M.state)
	if not f then
		return DEFAULT
	end
	local s = vim.trim(f:read("a") or "")
	f:close()
	return s ~= "" and s or DEFAULT
end
-- "<base16|base24>/<tên file yaml>"
M.name = current()

local SRC = "https://github.com/tinted-theming/schemes"
local NAME = "tinted-schemes"

-- Đường dẫn repo schemes (chưa có thì vim.pack tải về, không hỏi)
function M.dir()
	vim.pack.add({ { src = SRC, name = NAME } }, { load = false, confirm = false })
	return vim.pack.get({ NAME }, { info = false })[1].path
end

-- Đọc scheme <id> ("<base16|base24>/<tên file yaml>"):
-- { system, name, author, variant, slug, palette = { base00 = "#rrggbb", … } }; base01 / base02 đã chỉnh (color.layers)
function M.read(id)
	local path = ("%s/%s.yaml"):format(M.dir(), id)
	local f = io.open(path)
	if not f then
		error("không có scheme " .. id .. " (" .. path .. ")", 0)
	end
	local s = { palette = {} }
	for line in f:lines() do
		local k, v = line:match('^%s*(base%x%x):%s*"(#%x+)"')
		if k then
			s.palette[k] = v:lower()
		else
			k, v = line:match('^(%w+):%s*"(.-)"')
			if k then
				s[k] = v
			end
		end
	end
	f:close()
	for i = 0, 15 do
		local k = ("base%02X"):format(i)
		if not s.palette[k] then
			error(("scheme %s thiếu %s"):format(id, k), 0)
		end
	end
	s.palette = require("theme.color").layers(s.palette) -- base01 / base02 tách khỏi nền (xem color.lua)
	s.variant = s.variant == "light" and "light" or "dark"
	s.slug = id:gsub("/", "-")
	return s
end

-- Mọi scheme có trong repo: { "base16/…", …, "base24/…" } (đã sắp xếp)
function M.all()
	local dir, out = M.dir(), {}
	for _, sys in ipairs({ "base16", "base24" }) do
		for file in vim.fs.dir(dir .. "/" .. sys) do
			if file:match("%.yaml$") then
				out[#out + 1] = sys .. "/" .. file:gsub("%.yaml$", "")
			end
		end
	end
	table.sort(out)
	return out
end

local cache
-- Scheme đang dùng (M.name), xem M.read
function M.load()
	cache = cache or M.read(M.name)
	return cache
end

-- 16 màu ANSI theo cách tinted-theming gán cho terminal; ô sáng 9–14 lấy base12–17 nếu là base24
function M.ansi(p)
	-- stylua: ignore
	return {
		p.base00, p.base08, p.base0B, p.base0A, p.base0D, p.base0E, p.base0C, p.base05,
		p.base03, p.base12 or p.base08, p.base14 or p.base0B, p.base13 or p.base0A,
		p.base16 or p.base0D, p.base17 or p.base0E, p.base15 or p.base0C, p.base07,
	}
end

return M
