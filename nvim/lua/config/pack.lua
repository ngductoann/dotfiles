-- Hook build sau khi vim.pack cài / cập nhật plugin. Phải tạo TRƯỚC vim.pack.add đầu tiên (theme, init.lua):
-- lệnh đó đồng bộ lockfile => trên máy mới nó cài MỌI plugin trong nvim-pack-lock.json luôn, hook tạo sau sẽ lỡ.
-- Tạo ở đây cũng bắt được vim.pack.update cho plugin chưa nạp (lazy, config/lazy.lua).
local build = {
	-- nvim-treesitter (nhánh main) cần :TSUpdate sau khi cài / cập nhật (plugins/treesitter.lua)
	["nvim-treesitter"] = function(ev)
		if not ev.data.active then
			vim.cmd.packadd("nvim-treesitter")
		end
		vim.cmd("TSUpdate")
	end,
	-- jsregexp cho LuaSnip (transformation kiểu VSCode, plugins/luasnip.lua): tuỳ chọn, build lỗi cũng không sao
	LuaSnip = function(ev)
		if vim.fn.has("win32") == 1 then
			return
		end
		vim.system({ "make", "install_jsregexp" }, { cwd = ev.data.path }, function(r)
			if r.code ~= 0 then
				vim.schedule(
					function() vim.notify("LuaSnip: build jsregexp lỗi (tuỳ chọn, bỏ qua được)", vim.log.levels.WARN) end
				)
			end
		end)
	end,
}

vim.api.nvim_create_autocmd("PackChanged", {
	callback = function(ev)
		local fn = build[ev.data.spec.name]
		if fn and ev.data.kind ~= "delete" then
			fn(ev)
		end
	end,
})
