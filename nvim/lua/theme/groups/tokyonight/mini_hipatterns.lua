-- Chép nguyên văn từ folke/tokyonight.nvim (Apache-2.0) lua/tokyonight/groups/mini_hipatterns.lua @ d8e9ca6 (chỉ đổi đường dẫn require). Đừng sửa tay.
local M = {}

M.url = "https://github.com/echasnovski/mini.hipatterns"

---@type tokyonight.HighlightsFn
function M.get(c)
  -- stylua: ignore
  return {
    MiniHipatternsFixme = { fg = c.black, bg = c.error, bold = true },
    MiniHipatternsHack  = { fg = c.black, bg = c.warning, bold = true },
    MiniHipatternsNote  = { fg = c.black, bg = c.hint, bold = true },
    MiniHipatternsTodo  = { fg = c.black, bg = c.info, bold = true },
  }
end

return M
