-- vim.pack: hook build + phím quản lý plugin (<leader>pu cập nhật, <leader>pc xoá plugin không dùng).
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

-- ── Phím ────────────────────────────────────────────────────────────────────
local map = vim.keymap.set
map("n", "<leader>pu", function() vim.pack.update() end, { desc = "Update plugins" })
-- Các nhánh git dùng chung thư mục plugin => plugin còn trong nvim-pack-lock.json của nhánh khác (vd main) thì giữ,
-- không thì về nhánh đó phải tải lại
local function used_by_other_branches()
	local dir, keep = vim.fn.stdpath("config"), {}
	local refs = vim.system({ "git", "-C", dir, "for-each-ref", "--format=%(HEAD)%(refname:short)", "refs/heads" }, { text = true }):wait()
	for line in (refs.stdout or ""):gmatch("[^\n]+") do
		local branch = line:match("^ (.+)") -- "*" = nhánh hiện tại
		if branch then
			local res = vim.system({ "git", "-C", dir, "show", branch .. ":./nvim-pack-lock.json" }, { text = true }):wait()
			local ok, lock = pcall(vim.json.decode, res.code == 0 and res.stdout or "")
			for name in pairs(ok and type(lock) == "table" and lock.plugins or {}) do
				keep[name] = branch
			end
		end
	end
	return keep
end
map("n", "<leader>pc", function()
	local keep, unused, kept = used_by_other_branches(), {}, 0
	for _, p in ipairs(vim.pack.get()) do
		if not p.active then
			if keep[p.spec.name] then
				kept = kept + 1
			else
				unused[#unused + 1] = p.spec.name
			end
		end
	end
	local note = kept > 0 and ("\n(giữ %d plugin nhánh khác còn dùng)"):format(kept) or ""
	if #unused == 0 then
		return vim.notify("Không có plugin thừa" .. note)
	end
	if vim.fn.confirm("Xoá plugin không dùng?\n" .. table.concat(unused, "\n") .. note, "&Yes\n&No", 2) == 1 then
		vim.pack.del(unused)
	end
end, { desc = "Clean unused plugins" })
