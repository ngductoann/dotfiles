-- Go module (go.mod): build, run, test (+ race), vet, mod tidy, golangci-lint nếu có.
local tasks = require("config.tasks")
local t = tasks.template

---@type overseer.TemplateFileProvider
return {
	cache_key = function(opts) return vim.fs.find("go.mod", { upward = true, path = opts.dir })[1] end,
	generator = function(opts)
		if vim.fn.executable("go") == 0 then
			return 'Command "go" not found'
		end
		local root = tasks.root(opts.dir, { "go.mod" })
		if not root then
			return "No go.mod found"
		end
		local efm = tasks.efm.go
		local function go(name, args, tags)
			return t({ name = name, cmd = vim.list_extend({ "go" }, args), cwd = root, efm = efm, tags = tags })
		end
		local ret = {
			go("go build", { "build", "./..." }, { "BUILD" }),
			go("go run", { "run", "." }, { "RUN" }),
			go("go test", { "test", "./..." }, { "TEST" }),
			go("go test -race", { "test", "-race", "./..." }),
			go("go vet", { "vet", "./..." }),
			go("go mod tidy", { "mod", "tidy" }),
			go("go generate", { "generate", "./..." }),
			go("go clean", { "clean", "-cache", "-testcache" }, { "CLEAN" }),
		}
		if vim.fn.executable("golangci-lint") == 1 then
			table.insert(ret, t({ name = "golangci-lint", cmd = { "golangci-lint", "run", "./..." }, cwd = root, efm = efm }))
		end
		return ret
	end,
}
