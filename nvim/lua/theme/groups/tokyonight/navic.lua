-- Chép nguyên văn từ folke/tokyonight.nvim (Apache-2.0) lua/tokyonight/groups/navic.lua @ d8e9ca6 (chỉ đổi đường dẫn require). Đừng sửa tay.
local M = {}

M.url = "https://github.com/SmiteshP/nvim-navic"

---@type tokyonight.HighlightsFn
function M.get(c, opts)
  -- stylua: ignore
  local ret = {
    NavicSeparator = { fg = c.fg, bg = c.none },
    NavicText      = { fg = c.fg, bg = c.none },
  }
	require("theme.groups.tokyonight.kinds").kinds(ret, "NavicIcons%s")
	return ret
end

return M
