-- Chép nguyên văn từ EdenEast/nightfox.nvim (MIT) lua/nightfox/group/modules/lazy.lua @ 4dacd3f (chỉ đổi đường dẫn require). Đừng sửa tay.
local M = {}

function M.get(spec, config, opts)
	return {
		LazyButtonActive = { link = "TabLineSel" },
		LazyDimmed = { link = "LineNr" },
		LazyProp = { link = "LineNr" },
	}
end

return M
