-- ── Statuscolumn: `dấu │ số dòng │ git` ──────────────────────────────────────
local function hl(group, s) return "%#" .. group .. "#" .. s end

-- Trái: dấu diagnostic (hoặc plugin khác), fold đóng thì `›` · giữa: %l (tự lo number / relativenumber, numhl;
-- %* trả về màu gốc của cột số)
-- · phải: vạch gitsigns sát chữ. Buffer đặc biệt (oil, help…) giữ %s mặc định.
function _G.StatusCol()
	local buf = vim.api.nvim_get_current_buf() -- khi vẽ statuscolumn, nvim đặt cửa sổ đang vẽ làm hiện tại
	if vim.bo[buf].buftype ~= "" then
		return "%s"
	end
	local lnum, virt = vim.v.lnum, vim.v.virtnum
	local sign, git
	for _, m in ipairs(vim.api.nvim_buf_get_extmarks(buf, -1, { lnum - 1, 0 }, { lnum - 1, -1 }, { type = "sign", details = true })) do
		local d = m[4] or {}
		if d.sign_text then
			local slot = (d.sign_hl_group or ""):find("^GitSigns") and "git" or "sign"
			local cur = slot == "git" and git or sign
			if not cur or (d.priority or 0) > (cur.priority or 0) then
				if slot == "git" then
					git = d
				else
					sign = d
				end
			end
		end
	end
	local function show(d) return d and hl(d.sign_hl_group or "SignColumn", vim.trim(d.sign_text)) or " " end
	local left = " "
	if virt == 0 then
		if sign then
			left = show(sign)
		elseif vim.fn.foldclosed(lnum) == lnum then
			left = hl("FoldColumn", "›")
		end
	end
	-- vạch ▏ nằm sát mép trái ô => tự có khoảng cách với chữ, không cần thêm space phía sau
	return left .. "%* " .. (virt == 0 and "%l" or "") .. " " .. (virt >= 0 and show(git) or " ")
end
vim.o.statuscolumn = "%{%v:lua.StatusCol()%}"
