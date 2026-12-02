-- Inlay hint: dùng chung cho TS và JS (mỗi ngôn ngữ đọc section riêng)
local hints = {
	parameterNames = { enabled = "literals" },
	parameterTypes = { enabled = true },
	variableTypes = { enabled = false },
	propertyDeclarationTypes = { enabled = true },
	functionLikeReturnTypes = { enabled = true },
	enumMemberValues = { enabled = true },
}

return {
	settings = {
		vtsls = {
			-- Dùng typescript trong node_modules của project (đúng version, khỏi lệch lỗi)
			autoUseWorkspaceTsdk = true,
			-- Server tự lọc fuzzy + cắt bớt => gửi ít item hơn, menu nhanh hơn ở project lớn
			experimental = { completion = { enableServerSideFuzzyMatch = true, entriesLimit = 200 } },
		},
		typescript = { inlayHints = hints, updateImportsOnFileMove = { enabled = "always" } },
		javascript = { inlayHints = hints, updateImportsOnFileMove = { enabled = "always" } },
	},
}
