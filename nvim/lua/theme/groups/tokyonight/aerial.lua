-- Chép nguyên văn từ folke/tokyonight.nvim (Apache-2.0) lua/tokyonight/groups/aerial.lua @ d8e9ca6 (chỉ đổi đường dẫn require). Đừng sửa tay.
local M = {}

M.url = "https://github.com/stevearc/aerial.nvim"

---@type tokyonight.HighlightsFn
function M.get(c, opts)
  -- stylua: ignore
  local ret = {
    AerialNormal = { fg = c.fg, bg = c.none },
    AerialGuide  = { fg = c.fg_gutter },
    AerialLine   = "LspInlayHint",
  }
	require("theme.groups.tokyonight.kinds").kinds(ret, "Aerial%sIcon")
	return ret
end

return M
