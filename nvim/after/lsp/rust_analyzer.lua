-- rust-analyzer của rustup (PATH, không qua mason). Cấu hình theo project: rust-analyzer.toml / clippy.toml
return {
	settings = {
		["rust-analyzer"] = {
			-- Lưu file => chạy clippy thay cargo check: lint giống CI
			check = { command = "clippy" },
		},
	},
}
