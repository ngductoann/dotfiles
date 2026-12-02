-- Chép nguyên văn từ folke/tokyonight.nvim (Apache-2.0) lua/tokyonight/groups/which-key.lua @ d8e9ca6 (chỉ đổi đường dẫn require). Đừng sửa tay.
local M = {}

M.url = "https://github.com/folke/which-key.nvim"

---@type tokyonight.HighlightsFn
function M.get(c, opts)
  -- stylua: ignore
  return {
    WhichKey          = { fg = c.cyan },
    WhichKeyGroup     = { fg = c.blue },
    WhichKeyDesc      = { fg = c.magenta },
    WhichKeySeparator = { fg = c.comment },
    WhichKeyNormal     = { bg = c.bg_sidebar },
    WhichKeyValue     = { fg = c.dark5 },
  }
end

return M
