-- Lỗi trong output task => quickfix, parse từ stream gốc (on_output_lines).
-- Thay on_output_quickfix có sẵn: nó parse lại buffer terminal lúc xong, mà terminal ngắt dòng dài theo bề rộng
-- cửa sổ (đường dẫn dài là hỏng errorformat). errorformat lấy từ default_component_params của template
-- (config/tasks.lua), không có thì dùng 'errorformat' toàn cục.
-- Chỉ đụng quickfix khi có lỗi khớp; task fail + có lỗi => mở quickfix (không focus).
local MAX_LINES = 20000

-- Phần chữ thật sự hiển thị của dòng: bỏ đoạn bị ghi đè bởi \r / về cột 1 (spinner npm, tiến trình cargo),
-- link OSC 8 (gcc >= 10: "[-Wfoo]" bọc hyperlink) và mã ANSI còn sót
local function clean(line)
	line = line:gsub("\27%][^\7\27]*\7", ""):gsub("\27%][^\7\27]*\27\\", "")
	line = line:gsub("^.*\27%[1?G", ""):gsub("^.*\r(.)", "%1")
	return (line:gsub("\27%[[%d;?]*[%a@]", ""))
end

---@type overseer.ComponentFileDefinition
return {
	desc = "Parse output with errorformat into the quickfix (raw stream, no terminal wrapping)",
	params = {
		-- default_from_task: lấy default_component_params.errorformat của task (template)
		errorformat = { type = "string", optional = true, default_from_task = true },
		open_on_failure = { type = "boolean", default = true },
	},
	constructor = function(params)
		return {
			lines = {},
			on_reset = function(self) self.lines = {} end,
			on_output_lines = function(self, _, lines)
				for _, l in ipairs(lines) do
					self.lines[#self.lines + 1] = clean(l)
				end
				if #self.lines > MAX_LINES then
					self.lines = vim.list_slice(self.lines, #self.lines - MAX_LINES + 1)
				end
			end,
			-- Đặt quickfix từ output đã gom; trả về số lỗi khớp. open = mở quickfix khi có lỗi
			set = function(self, task, open)
				local items
				-- Trong cwd của task: đường dẫn tương đối (tsc, go test, pytest) trỏ đúng file
				require("overseer.util").run_in_cwd(
					task.cwd,
					function() items = vim.fn.getqflist({ lines = self.lines, efm = params.errorformat or vim.o.errorformat }).items end
				)
				items = vim.tbl_filter(function(i) return i.valid == 1 end, items)
				if #items == 0 then
					return 0
				end
				local cur = vim.fn.getqflist({ context = 0 }).context
				vim.fn.setqflist({}, cur == task.id and "r" or " ", { title = task.name, context = task.id, items = items })
				if open then
					local win = vim.api.nvim_get_current_win()
					vim.cmd("botright copen")
					vim.api.nvim_set_current_win(win)
				end
				return #items
			end,
			on_complete = function(self, task, status) self:set(task, params.open_on_failure and status == "FAILURE") end,
		}
	end,
}
