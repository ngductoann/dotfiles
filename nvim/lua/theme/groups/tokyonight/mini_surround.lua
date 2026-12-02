-- Chép nguyên văn từ folke/tokyonight.nvim (Apache-2.0) lua/tokyonight/groups/mini_surround.lua @ d8e9ca6 (chỉ đổi đường dẫn require). Đừng sửa tay.
local M = {}

M.url = "https://github.com/echasnovski/mini.surround"

---@type tokyonight.HighlightsFn
function M.get(c)
  -- stylua: ignore
  return {
    MiniSurround = { bg = c.orange, fg = c.black },
  }
end

return M
