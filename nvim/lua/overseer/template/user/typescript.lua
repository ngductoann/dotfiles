-- JS/TS: script trong package.json đã có template "npm" của overseer (tự nhận npm / pnpm / yarn / bun theo lockfile).
-- Thêm: typecheck tsc --noEmit (tsconfig.json) => lỗi vào quickfix, bản watch để chạy nền.
local tasks = require("config.tasks")
local t = tasks.template

---@type overseer.TemplateFileProvider
return {
	cache_key = function(opts) return vim.fs.find("tsconfig.json", { upward = true, path = opts.dir })[1] end,
	generator = function(opts)
		local root = tasks.root(opts.dir, { "tsconfig.json" })
		if not root then
			return "No tsconfig.json found"
		end
		local local_tsc = vim.fs.joinpath(root, "node_modules", ".bin", "tsc")
		-- node_modules của project > tsc global > npx tải gói typescript (npx tsc trần lấy nhầm gói "tsc")
		local tsc = vim.fn.executable(local_tsc) == 1 and { local_tsc }
			or vim.fn.executable("tsc") == 1 and { "tsc" }
			or { "npx", "--yes", "--package=typescript", "tsc" }
		local function cmd(...) return vim.list_extend(vim.deepcopy(tsc), { "--noEmit", "--pretty", "false", ... }) end
		return {
			t({ name = "tsc typecheck", cmd = cmd(), cwd = root, efm = tasks.efm.tsc, tags = { "BUILD" } }),
			t({ name = "tsc typecheck --watch", cmd = cmd("--watch", "--preserveWatchOutput"), cwd = root, efm = tasks.efm.tsc }),
		}
	end,
}
