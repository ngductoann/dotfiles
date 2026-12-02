-- CMake (C/C++): configure Debug (build tự configure nếu chưa) vào build/ + compile_commands.json cho clangd, build, ctest, clean.
-- CMakePresets.json => dùng preset "default" nếu có không thì configure thường. Makefile thuần: template "make" có sẵn.
local tasks = require("config.tasks")
local t = tasks.template

---@type overseer.TemplateFileProvider
return {
	cache_key = function(opts) return vim.fs.find("CMakeLists.txt", { upward = true, path = opts.dir })[1] end,
	generator = function(opts)
		if vim.fn.executable("cmake") == 0 then
			return 'Command "cmake" not found'
		end
		-- CMakeLists.txt trên cùng (project gốc, không phải add_subdirectory con)
		local found = vim.fs.find("CMakeLists.txt", { upward = true, path = opts.dir, limit = math.huge })
		if #found == 0 then
			return "No CMakeLists.txt found"
		end
		local root = vim.fs.dirname(found[#found])
		local build = vim.fs.joinpath(root, "build")
		local efm = tasks.efm.gcc
		local configure = { "cmake", "-S", root, "-B", build, "-DCMAKE_BUILD_TYPE=Debug", "-DCMAKE_EXPORT_COMPILE_COMMANDS=ON" }
		-- build: chưa configure (không có CMakeCache.txt) thì configure trước
		local sh = vim.fn.shellescape
		local build_cmd = ("{ test -f %s || %s; } && cmake --build %s -j"):format(
			sh(vim.fs.joinpath(build, "CMakeCache.txt")),
			table.concat(vim.tbl_map(sh, configure), " "),
			sh(build)
		)
		local ret = {
			t({ name = "cmake configure", cmd = configure, cwd = root, efm = efm }),
			t({ name = "cmake build", cmd = build_cmd, cwd = root, efm = efm, tags = { "BUILD" } }),
			t({ name = "ctest", cmd = { "ctest", "--test-dir", build, "--output-on-failure" }, cwd = root, efm = efm, tags = { "TEST" } }),
			t({ name = "cmake clean", cmd = { "cmake", "--build", build, "--target", "clean" }, cwd = root, tags = { "CLEAN" } }),
		}
		if tasks.has(root, "CMakePresets.json") then
			table.insert(
				ret,
				t({ name = "cmake configure (preset default)", cmd = { "cmake", "--preset", "default" }, cwd = root, efm = efm })
			)
		end
		return ret
	end,
}
