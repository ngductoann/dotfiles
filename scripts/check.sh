#!/usr/bin/env bash
# Smoke test config: mở nvim headless (kèm 1 file lua để kích FileType/LSP/treesitter),
# kiểm tra Blink với chuỗi gõ đầu tiên, phím <leader> che nhau (tiền tố), màu chìm (theme/audit.lua: scheme đang
# dùng + mọi scheme) và báo lỗi từ :messages hoặc notify.
# Dùng tool Mason đã cài sẵn (:MasonInstallAll), bỏ qua tự cài parser để smoke test không chờ mạng.
# Thêm: stylua, shellcheck, shfmt (nếu có), cú pháp shell script, sway -C.
# Dùng: scripts/check.sh   (exit 1 nếu có lỗi) — nên chạy sau khi sửa config / update nvim.
set -euo pipefail
cd "$(dirname "$0")/.."
nvim_dir="$PWD/nvim"

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/check.lua" <<'LUA'
local lua_file_loaded = vim.bo.filetype == "lua" and vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()]
local lua_treesitter_fold = vim.wo.foldmethod == "expr" and vim.wo.foldexpr == "v:lua.vim.treesitter.foldexpr()"
local word = "alphabetical_fixture"
vim.schedule(function()
	-- blink setup sau lần vẽ đầu (lazy, config/lazy.lua) rồi chờ kiểm tra binary (bất đồng bộ) mới nghe phím:
	-- chờ tới lúc đó (người gõ không nhanh tới vậy), vẫn là lượt gõ đầu tiên
	vim.wait(2000, function() return package.loaded["blink.cmp.completion.trigger"] ~= nil end, 10)
	local buf = vim.api.nvim_create_buf(false, false)
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, { word, "" })
	vim.api.nvim_set_current_buf(buf)
	vim.api.nvim_win_set_cursor(0, { 2, 0 })
	vim.api.nvim_input("ialp")
end)

vim.defer_fn(function()
	local messages = vim.api.nvim_exec2("messages", { output = true }).output
	-- mini.files gỡ autocmd nvim.dir bằng silent! (vẫn ghi v:errmsg) => bỏ qua E216
	local failed = vim.v.errmsg ~= "" and not vim.v.errmsg:find("^E216")
	if not lua_file_loaded or not lua_treesitter_fold then
		io.stderr:write("Tree-sitter không bật highlight và fold cho file Lua\n")
		failed = true
	end
	local blink = package.loaded["blink.cmp"]
	local items = blink and blink.get_items() or {}
	if not vim.tbl_contains(items, function(item) return item.label == word end, { predicate = true }) then
		io.stderr:write("Blink không gợi ý từ trong buffer ở lượt gõ đầu tiên\n")
		failed = true
	end
	-- Phím <leader> vừa là mapping vừa là tiền tố của mapping khác (vd <leader>x và <leader>xx): mini.clue phải chờ
	-- thêm phím => mapping ngắn gần như không bấm được. Bỏ qua trigger của mini.clue ("Query keys after ...").
	local leader, lhs = vim.fn.keytrans(vim.g.mapleader or "\\"), {}
	for _, m in ipairs(vim.api.nvim_get_keymap("n")) do
		local l = vim.fn.keytrans(m.lhsraw or m.lhs)
		if vim.startswith(l, leader) and #l > #leader and not (m.desc or ""):find("^Query keys") then
			lhs[#lhs + 1] = l
		end
	end
	for _, a in ipairs(lhs) do
		for _, b in ipairs(lhs) do
			if a ~= b and vim.startswith(b, a) then
				io.stderr:write(("Phím %s là tiền tố của %s\n"):format(a, b))
				failed = true
			end
		end
	end
	-- Highlight chìm (chữ sát nền, dòng chọn / con trỏ menu sát Normal) ở scheme đang dùng, kể cả nhóm plugin tự tạo;
	-- menu blink đang mở (gõ "alp" ở trên) => nhóm của nó đã có
	for _, e in ipairs(require("theme.audit").runtime()) do
		io.stderr:write("Màu chìm: " .. e .. "\n")
		failed = true
	end
	for line in messages:gmatch("[^\n]+") do
		if line:find("Lỗi load", 1, true) or line:find("^E%d+:") or line:find("Error detected", 1, true) then
			failed = true
		end
	end
	if failed then
		io.stderr:write(messages, "\n", vim.v.errmsg, "\n")
		vim.cmd("cquit")
	end
	print("✓ Config load không lỗi")
	vim.cmd("qa!")
end, 2000)
LUA

status=0
NVIM_CHECK_ROOT="$nvim_dir" NVIM_CHECK_SCRIPT="$tmp/check.lua" \
	XDG_CACHE_HOME="$tmp/cache" XDG_STATE_HOME="$tmp/state" NVIM_LOG_FILE="$tmp/nvim.log" \
	timeout 15s nvim --headless -n -i NONE -u "$nvim_dir/init.lua" \
	--cmd 'lua local root = vim.env.NVIM_CHECK_ROOT; if not vim.tbl_contains(vim.opt.runtimepath:get(), root) then vim.opt.runtimepath:prepend(root) end; vim.g.treesitter_auto_install = false' \
	"$nvim_dir/init.lua" \
	-c 'doautocmd <nomodeline> UIEnter' -c 'lua dofile(vim.env.NVIM_CHECK_SCRIPT)' >"$tmp/output" 2>&1 || status=$?

output=$(<"$tmp/output")
if ((status != 0)) || [[ "$output" != *"✓ Config load không lỗi"* ]]; then
	echo "✗ Không xác minh được config Neovim (exit $status)" >&2
	cat "$tmp/output" >&2
	exit 1
fi
echo "✓ Config load không lỗi"

# Màu: mọi scheme tinted-theming × highlight của nvim/lua/theme (đổi scheme không làm chìm chữ / dòng chọn)
nvim -l - "$nvim_dir" >"$tmp/theme" 2>&1 <<'LUA' || {
vim.opt.runtimepath:prepend(arg[1])
local bad = require("theme.audit").static()
for id, errs in vim.spairs(bad) do
	print(id)
	for _, e in ipairs(errs) do print("  " .. e) end
end
os.exit(next(bad) and 1 or 0)
LUA
	echo "✗ Highlight chìm vào nền (nvim/lua/theme/audit.lua):" >&2
	cat "$tmp/theme" >&2
	exit 1
}
echo "✓ Màu đủ tương phản ở mọi scheme"

# Rice: mọi scheme điền được mọi template của scripts/themes.lua, chữ ${X_on_Y} không chìm vào nền (kể cả bản chỉ số
# màu của yazi), mọi @tên waybar/style.css · gtk-3.0/gtk.css dùng đều được định nghĩa. Không ghi file nào.
nvim -l scripts/themes.lua --check >"$tmp/rice" 2>&1 || {
	echo "✗ Màu rice (scripts/themes.lua --check):" >&2
	cat "$tmp/rice" >&2
	exit 1
}
echo "✓ Màu rice đủ tương phản ở mọi scheme"

# Formatter / linter: bản trong PATH, không có thì bản Mason cài (plugins/mason.lua); thiếu cả hai => bỏ qua bước đó
tool() { command -v "$1" || echo "${XDG_DATA_HOME:-$HOME/.local/share}/nvim/mason/bin/$1"; }

stylua=$(tool stylua)
if [[ -x "$stylua" ]]; then
	"$stylua" --check . >/dev/null || {
		echo "✗ Lua chưa đúng format (chạy: stylua .)" >&2
		exit 1
	}
	echo "✓ stylua --check"
fi

shell_files=(bin/* sway/*.sh scripts/*.sh)
shellcheck=$(tool shellcheck)
if [[ -x "$shellcheck" ]]; then
	"$shellcheck" -x -S warning "${shell_files[@]}" || {
		echo "✗ shellcheck" >&2
		exit 1
	}
	echo "✓ shellcheck"
fi
# shfmt đọc indent từ .editorconfig. Lưu ý: key mảng kết hợp có "/" phải quote (a["x/y"]), không shfmt tách thành x / y
shfmt=$(tool shfmt)
if [[ -x "$shfmt" ]]; then
	"$shfmt" -d "${shell_files[@]}" >/dev/null || {
		echo "✗ shell script chưa đúng format (chạy: shfmt -w ${shell_files[*]})" >&2
		exit 1
	}
	echo "✓ shfmt"
fi

# Shell script: lỗi cú pháp (sh -n cho script #!/bin/sh, bash -n cho còn lại)
for f in bin/* sway/*.sh scripts/*.sh zsh/*; do
	case "$(head -n 1 "$f")" in
	*/sh | *shell=sh) sh -n "$f" ;;
	*bash*) bash -n "$f" ;;
	*) if [[ "$f" == zsh/* ]]; then zsh -n "$f"; else continue; fi ;;
	esac || {
		echo "✗ $f lỗi cú pháp" >&2
		exit 1
	}
done
echo "✓ shell script"

# sway: -C chỉ đọc config rồi thoát (không mở phiên)
if command -v sway >/dev/null; then
	sway -C -c sway/config >/dev/null 2>"$tmp/sway" || {
		echo "✗ sway/config" >&2
		cat "$tmp/sway" >&2
		exit 1
	}
	echo "✓ sway -C"
fi
