-- Chép nguyên văn từ EdenEast/nightfox.nvim (MIT) lua/nightfox/group/modules/symbol_outline.lua @ 4dacd3f (chỉ đổi đường dẫn require). Đừng sửa tay.
-- https://github.com/simrat39/symbols-outline.nvim

local M = {}

function M.get(spec, config, opts)
  -- stylua: ignore
  return {
    FocusedSymbol = { link = "Search" },
    SymbolOutlineConnector = { link = "Conceal" },
  }
end

return M
