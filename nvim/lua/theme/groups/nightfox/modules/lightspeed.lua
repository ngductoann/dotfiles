-- Chép nguyên văn từ EdenEast/nightfox.nvim (MIT) lua/nightfox/group/modules/lightspeed.lua @ 4dacd3f (chỉ đổi đường dẫn require). Đừng sửa tay.
-- https://github.com/ggandor/lightspeed.nvim

local M = {}

function M.get(spec, config, opts)
  -- stylua: ignore
  return {
    LightspeedGreyWash = { fg = spec.syntax.comment },
  }
end

return M
