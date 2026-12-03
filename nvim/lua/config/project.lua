-- Project gần đây (lịch sử của project.nvim, plugins/project.lua) + mở project: cd rồi load session nếu có,
-- không thì mở picker file. Dùng chung cho nvdash (lua/config/nvdash.lua) và <leader>fp.
-- Không require plugin: nvdash vẽ lúc khởi động, đọc thẳng file lịch sử (đồng bộ, vài trăm byte).
local M = {}

M.history_file = vim.fn.stdpath("data") .. "/project_nvim/project_history"

local function is_dir(p)
	local st = vim.uv.fs_stat(p)
	return st ~= nil and st.type == "directory"
end

-- Danh sách thư mục, mới nhất trước. project.nvim ghi cũ → mới (mới nhất ở cuối), cộng thêm project của
-- phiên hiện tại (chưa ghi ra file tới lúc thoát).
---@param n? integer
---@return string[]
function M.recent(n)
	local list = {}
	local ok, history = pcall(require, "project_nvim.utils.history")
	if ok and history.recent_projects then
		list = history.get_recent_projects()
	else
		local f = io.open(M.history_file, "r")
		if f then
			for line in f:lines() do
				list[#list + 1] = line
			end
			f:close()
		end
		if ok then
			vim.list_extend(list, history.session_projects)
		end
	end

	local out, seen = {}, {}
	for i = #list, 1, -1 do
		local dir = vim.fs.normalize(list[i])
		if not seen[dir] and is_dir(dir) then
			seen[dir] = true
			out[#out + 1] = dir
			if n and #out >= n then
				break
			end
		end
	end
	return out
end

-- Mở project: đổi cwd (ghi vào lịch sử project.nvim) => có session của cwd thì load, không thì picker file
function M.open(dir)
	local ok, project = pcall(require, "project_nvim.project")
	if not (ok and project.set_pwd(dir, "dashboard")) then
		vim.api.nvim_set_current_dir(dir)
	end
	local session = require("config.session")
	if session.exists() then
		session.load()
	else
		Snacks.picker.files()
	end
end

-- Picker project (snacks): lịch sử project.nvim + thư mục dev mặc định của snacks, giữ thứ tự mới nhất trước
function M.pick()
	Snacks.picker.projects({
		projects = M.recent(),
		recent = false,
		matcher = { frecency = false, sort_empty = false },
		sort = { fields = { "score:desc", "idx" } },
		confirm = function(picker, item)
			picker:close()
			if item then
				M.open(item.file)
			end
		end,
	})
end

return M
