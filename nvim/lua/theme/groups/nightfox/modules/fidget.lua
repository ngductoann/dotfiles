-- Chép nguyên văn từ EdenEast/nightfox.nvim (MIT) lua/nightfox/group/modules/fidget.lua @ 4dacd3f (chỉ đổi đường dẫn require). Đừng sửa tay.
-- https://github.com/j-hui/fidget.nvim

local M = {}

function M.get(spec, config, opts)
  -- stylua: ignore
  return {
    FidgetTitle = { link = "Title" },
    FidgetTask = { link = "LineNr" },
  }
end

return M
