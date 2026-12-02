-- Chép nguyên văn từ EdenEast/nightfox.nvim (MIT) lua/nightfox/group/modules/aerial.lua @ 4dacd3f (chỉ đổi đường dẫn require). Đừng sửa tay.
-- https://github.com/stevearc/aerial.nvim

local M = {}

function M.get(spec, config, opts)
  -- stylua: ignore
  return {
    AerialLine  = { link = "Search" },
    AerialGuide = { fg = spec.bg4 },
  }
end

return M
