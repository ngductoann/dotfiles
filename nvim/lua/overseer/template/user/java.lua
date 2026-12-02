-- Java: Maven (pom.xml, ưu tiên ./mvnw) hoặc Gradle (build.gradle[.kts], ưu tiên ./gradlew).
-- Spring Boot (có plugin trong pom / build file) => thêm spring-boot:run / bootRun.
-- Test / debug từng test vẫn qua nvim-jdtls (plugins/jdtls.lua); ở đây là chạy cả project.
local tasks = require("config.tasks")
local t = tasks.template

local function contains(file, pattern)
	local f = io.open(file, "r")
	if not f then
		return false
	end
	local s = f:read("*a")
	f:close()
	return s:find(pattern, 1, true) ~= nil
end

local MARKERS = { "pom.xml", "build.gradle", "build.gradle.kts", "settings.gradle", "settings.gradle.kts" }

---@type overseer.TemplateFileProvider
return {
	cache_key = function(opts) return vim.fs.find(MARKERS, { upward = true, path = opts.dir })[1] end,
	generator = function(opts)
		-- Gốc = thư mục cao nhất có wrapper / settings (multi-module), không thì build file gần nhất
		local root = tasks.root(opts.dir, { "mvnw", "gradlew", "settings.gradle", "settings.gradle.kts" }) or tasks.root(opts.dir, MARKERS)
		if not root then
			return "No Maven / Gradle project found"
		end
		local efm = tasks.efm.java
		local ret = {}

		if tasks.has(root, "pom.xml") then
			local mvn = tasks.has(root, "mvnw") and "./mvnw" or "mvn"
			local function m(name, args, tags)
				table.insert(ret, t({ name = name, cmd = vim.list_extend({ mvn, "-B" }, args), cwd = root, efm = efm, tags = tags }))
			end
			m("mvn compile", { "compile" }, { "BUILD" })
			m("mvn test", { "test" }, { "TEST" })
			m("mvn package", { "package", "-DskipTests" })
			m("mvn verify", { "verify" })
			m("mvn install", { "install", "-DskipTests" })
			m("mvn clean", { "clean" }, { "CLEAN" })
			if contains(vim.fs.joinpath(root, "pom.xml"), "spring-boot") then
				m("mvn spring-boot:run", { "spring-boot:run" }, { "RUN" })
			end
		else
			local gradle = tasks.has(root, "gradlew") and "./gradlew" or "gradle"
			local function g(name, args, tags)
				table.insert(
					ret,
					t({ name = name, cmd = vim.list_extend({ gradle, "--console=plain" }, args), cwd = root, efm = efm, tags = tags })
				)
			end
			g("gradle build", { "build", "-x", "test" }, { "BUILD" })
			g("gradle test", { "test" }, { "TEST" })
			g("gradle run", { "run" }, { "RUN" })
			g("gradle check", { "check" })
			g("gradle clean", { "clean" }, { "CLEAN" })
			for _, f in ipairs({ "build.gradle", "build.gradle.kts" }) do
				if contains(vim.fs.joinpath(root, f), "org.springframework.boot") then
					g("gradle bootRun", { "bootRun" }, { "RUN" })
					break
				end
			end
		end
		return ret
	end,
}
