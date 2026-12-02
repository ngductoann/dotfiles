-- Chép nguyên văn từ EdenEast/nightfox.nvim (MIT) lua/nightfox/group/modules/illuminate.lua @ 4dacd3f (chỉ đổi đường dẫn require). Đừng sửa tay.
-- https://github.com/RRethy/vim-illuminate

local M = {}

function M.get(spec, config, opts)
  -- stylua: ignore
  return {
    illuminatedWordText  = { link = "LspReferenceText" },
    illuminatedWordRead  = { link = "LspReferenceText" },
    illuminatedWordWrite = { link = "LspReferenceText" },
  }
end

return M
