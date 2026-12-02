-- Chép nguyên văn từ EdenEast/nightfox.nvim (MIT) lua/nightfox/group/modules/whichkey.lua @ 4dacd3f (chỉ đổi đường dẫn require). Đừng sửa tay.
-- https://github.com/folke/which-key.nvim

local M = {}

function M.get(spec, config, opts)
  -- stylua: ignore
  return {
    WhichKey          = { link = "Identifier" },
    WhichKeyGroup     = { link = "Function" },
    WhichKeyDesc      = { link = "Keyword" },
    WhichKeySeperator = { link = "Comment" },
    WhichKeySeparator = { link = "Comment" },
    WhichKeyFloat     = { link = "NormalFloat" },
    WhichKeyValue     = { link = "Comment" },
  }
end

return M
