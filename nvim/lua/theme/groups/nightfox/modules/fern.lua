-- Chép nguyên văn từ EdenEast/nightfox.nvim (MIT) lua/nightfox/group/modules/fern.lua @ 4dacd3f (chỉ đổi đường dẫn require). Đừng sửa tay.
-- https://github.com/lambdalisue/fern.vim

local M = {}

function M.get(spec, config, opts)
  -- stylua: ignore
  return {
    FernBranchText = { fg = spec.palette.blue.base },
  }
end

return M
