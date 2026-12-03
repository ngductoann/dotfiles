-- ── Quickfix: cột thẳng hàng `file | dòng:cột loại | nội dung` ─────────────────
-- Giữ dấu | để syntax qf gốc vẫn tô được; loại E/W/I/N/H tô bằng after/syntax/qf.vim.
function _G.QfText(info)
	local list = info.quickfix == 1 and vim.fn.getqflist({ id = info.id, items = 0 })
		or vim.fn.getloclist(info.winid, { id = info.id, items = 0 })
	local items, names, fw, pw = list.items or {}, {}, 0, 0
	for i = info.start_idx, info.end_idx do
		local it = items[i]
		local name = ""
		if it.valid == 1 and it.bufnr > 0 then
			name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(it.bufnr), ":~:.")
			if name == "" then
				name = "[No Name]"
			elseif vim.fn.strchars(name) > 40 then
				name = "…" .. vim.fn.strcharpart(name, vim.fn.strchars(name) - 39)
			end
		end
		names[i] = name
		fw = math.max(fw, vim.fn.strdisplaywidth(name))
		pw = math.max(pw, #tostring(it.lnum) + #tostring(it.col) + 1)
	end
	local lines = {}
	for i = info.start_idx, info.end_idx do
		local it = items[i]
		local text = vim.trim(it.text:gsub("\n%s*", " "))
		if it.valid == 0 then
			table.insert(lines, (" "):rep(fw) .. " |" .. (" "):rep(pw + 4) .. "| " .. text)
		else
			local pos = it.lnum > 0 and (it.lnum .. ":" .. it.col) or ""
			local kind = it.type ~= "" and it.type:upper():sub(1, 1) or " "
			local name = names[i] .. (" "):rep(fw - vim.fn.strdisplaywidth(names[i]))
			table.insert(lines, ("%s | %" .. pw .. "s %s | %s"):format(name, pos, kind, text))
		end
	end
	return lines
end
vim.o.quickfixtextfunc = "v:lua.QfText"

vim.api.nvim_create_autocmd("FileType", {
	pattern = "qf",
	callback = function()
		local wo = vim.wo[0][0] -- :setlocal
		wo.number = false
		wo.relativenumber = false
		wo.signcolumn = "no"
		wo.list = false
		wo.wrap = false
		wo.winfixheight = true
	end,
})

-- :grep / :make => mở quickfix khi có kết quả
vim.api.nvim_create_autocmd("QuickFixCmdPost", { pattern = "[^l]*", nested = true, command = "cwindow" })
vim.api.nvim_create_autocmd("QuickFixCmdPost", { pattern = "l*", nested = true, command = "lwindow" })
