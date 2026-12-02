-- Chép nguyên văn từ catppuccin/nvim (MIT) lua/catppuccin/groups/integrations/dap.lua @ edefef7 (chỉ đổi đường dẫn require). Đừng sửa tay.
local M = {}

M.url = "https://github.com/mfussenegger/nvim-dap"

function M.get()
	return {
		DapBreakpoint = { fg = C.red },
		DapBreakpointCondition = { fg = C.yellow },
		DapBreakpointRejected = { fg = C.mauve },
		DapLogPoint = { fg = C.sky },
		DapStopped = { fg = C.maroon },
	}
end

return M
