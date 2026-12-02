-- Chép nguyên văn từ folke/tokyonight.nvim (Apache-2.0) lua/tokyonight/groups/dap.lua @ d8e9ca6 (chỉ đổi đường dẫn require). Đừng sửa tay.
local Util = require("theme.groups.tokyonight.util")

local M = {}

M.url = "https://github.com/mfussenegger/nvim-dap"

---@type tokyonight.HighlightsFn
function M.get(c, opts)
  -- stylua: ignore
  return {
    DapStoppedLine = { bg = Util.blend_bg(c.warning, 0.1) }, -- Used for "Warning" diagnostic virtual text
  }
end

return M
