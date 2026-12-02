-- project.nvim: tự cd về root project (thư mục chứa .git / Makefile / package.json…) khi vào buffer,
-- nhớ lịch sử project (stdpath("data")/project_nvim/project_history) => nvdash + <leader>fp (config/project.lua).
-- Plugin đã ngừng cập nhật: detection "lsp" gọi vim.lsp.buf_get_clients (đã bị xoá khỏi nvim) => chỉ dùng "pattern".
-- Nạp ngay: cần autocmd VimEnter/BufEnter của nó để cd cả file mở từ dòng lệnh (setup chỉ vài ms, đọc lịch sử async).
vim.pack.add({ "https://github.com/ahmedkhalf/project.nvim" })

require("project_nvim").setup({
	detection_methods = { "pattern" },
	patterns = { ".git", "_darcs", ".hg", ".bzr", ".svn", "Makefile", "package.json", "go.mod", "Cargo.toml", "pyproject.toml", "pom.xml" },
	exclude_dirs = { vim.fn.stdpath("data") .. "/*", "/tmp/*" },
	silent_chdir = true,
	scope_chdir = "global",
})

-- Bỏ qua buffer không tên (nvim trống / nvdash lúc VimEnter): mặc định nó lấy cwd rồi cd lên root => mở nvim ở
-- thư mục con là bị đổi cwd ngay trước khi mở file nào
local project = require("project_nvim.project")
local is_file = project.is_file
project.is_file = function() return vim.api.nvim_buf_get_name(0) ~= "" and is_file() end

vim.keymap.set("n", "<leader>fp", function() require("config.project").pick() end, { desc = "Projects" })
