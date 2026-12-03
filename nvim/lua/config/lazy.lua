-- Lazy-load cho vim.pack (tối giản, kiểu lz.n / lazy.nvim): cài + đăng ký plugin nhưng chưa nạp (không vào rtp,
-- không source plugin/), tới trigger đầu tiên mới packadd rồi chạy config.
--
--   local tool = require("config.lazy").add({ "https://github.com/foo/bar.nvim" }, {
--     event = { "BufReadPost", "User FooReady" }, -- "VeryLazy" = ngay sau khi UI vẽ xong (UIEnter + schedule)
--     ft = "markdown",
--     cmd = { "Foo", "FooToggle" },                -- lệnh giả: nạp rồi chạy lại đúng lệnh (range, !, args, mods)
--     keys = { "<C-h>", { "gx", mode = { "n", "x" } } }, -- phím giả: nạp rồi gõ lại (cho map do plugin tự tạo)
--     bang = true,                                 -- packadd!: chỉ thêm rtp, bỏ plugin/ (plugin tự setup mặc định)
--     config = function() require("bar").setup({}) return require("bar") end,
--   })
--   tool()  -- nạp ngay (lần sau trả lại kết quả config) => dùng trong keymap tự viết: map(..., function() tool().x() end)
--
-- Sau khi nạp không bắn lại event đã kích: config tự lo buffer hiện tại nếu cần (attach, hijack...).
local M = {}

---@alias LazyKey string|{ [1]: string, mode?: string|string[] }
---@class LazySpec
---@field event? string|string[]
---@field ft? string|string[]
---@field cmd? string|string[]
---@field keys? LazyKey|LazyKey[]
---@field bang? boolean
---@field config? fun(): any

-- Chạy fn ngay sau khi UI vẽ xong (UIEnter + schedule; đã qua thì schedule luôn): setup không chặn startup
-- cho thứ không cần ở khung hình đầu (text object, mapping phụ...).
function M.very_lazy(fn)
	if vim.v.vim_did_enter == 1 then
		vim.schedule(fn)
	else
		vim.api.nvim_create_autocmd("UIEnter", { once = true, callback = function() vim.schedule(fn) end })
	end
end

local function list(v)
	if v == nil then
		return {}
	end
	return type(v) == "table" and v or { v }
end

---@param plugins (string|vim.pack.Spec)[]
---@param spec? LazySpec
---@return fun(): any load
function M.add(plugins, spec)
	spec = spec or {}
	-- Tên lấy từ spec, không từ callback load: plugin đã add ở file khác (vd nvim-nio của neotest) thì
	-- vim.pack không gọi load lần nữa => thiếu packadd
	local names = {}
	for _, p in ipairs(plugins) do
		local s = type(p) == "string" and { src = p } or p
		names[#names + 1] = s.name or s.src:gsub("%.git$", ""):match("[^/]+$")
	end
	vim.pack.add(plugins, { load = function() end })

	local group = vim.api.nvim_create_augroup("lazy_" .. table.concat(names, "_"), { clear = true })
	local cmds, keys = list(spec.cmd), list(spec.keys)
	if type(spec.keys) == "table" and spec.keys.mode then
		keys = { spec.keys }
	end

	local loaded, result = false, nil
	local function load()
		if loaded then
			return result
		end
		loaded = true
		-- Gỡ trigger trước packadd: plugin tạo lại lệnh/phím cùng tên thì không đụng stub
		pcall(vim.api.nvim_del_augroup_by_id, group)
		for _, c in ipairs(cmds) do
			pcall(vim.api.nvim_del_user_command, c)
		end
		for _, k in ipairs(keys) do
			local lhs = type(k) == "table" and k[1] or k
			for _, mode in ipairs(list(type(k) == "table" and k.mode or "n")) do
				pcall(vim.keymap.del, mode, lhs)
			end
		end
		-- Đang trong init.lua (trước load-plugins): packadd! => plugin/ được source cùng lượt startup, khỏi source 2 lần
		local bang = spec.bang or vim.v.vim_did_init == 0
		for _, name in ipairs(names) do
			vim.cmd.packadd({ name, bang = bang })
		end
		if spec.config then
			result = spec.config()
		end
		return result
	end

	for _, ev in ipairs(list(spec.event)) do
		if ev == "VeryLazy" then
			M.very_lazy(load)
		else
			local event, pattern = ev:match("^(%S+)%s*(.*)$")
			vim.api.nvim_create_autocmd(event, {
				group = group,
				pattern = pattern ~= "" and pattern or nil,
				once = true,
				callback = function() load() end,
			})
		end
	end

	if spec.ft then
		vim.api.nvim_create_autocmd("FileType", { group = group, pattern = spec.ft, once = true, callback = function() load() end })
	end

	for _, c in ipairs(cmds) do
		vim.api.nvim_create_user_command(c, function(o)
			load()
			local range = o.range == 2 and ("%d,%d"):format(o.line1, o.line2) or o.range == 1 and tostring(o.line1) or ""
			vim.cmd(("%s %s%s%s %s"):format(o.mods, range, c, o.bang and "!" or "", o.args))
		end, {
			nargs = "*",
			bang = true,
			range = true,
			desc = "Lazy: " .. table.concat(names, ", "),
			complete = function(_, line)
				load()
				return vim.fn.getcompletion(line, "cmdline")
			end,
		})
	end

	for _, k in ipairs(keys) do
		local lhs = type(k) == "table" and k[1] or k
		vim.keymap.set(list(type(k) == "table" and k.mode or "n"), lhs, function()
			local count = vim.v.count > 0 and tostring(vim.v.count) or ""
			load()
			vim.api.nvim_feedkeys(count .. vim.keycode(lhs), "m", false)
		end, { desc = "Lazy: " .. table.concat(names, ", ") })
	end

	return load
end

return M
