#!/usr/bin/env bash
# Smoke test config: mở nvim headless (kèm 1 file lua để kích FileType/LSP/treesitter),
# kiểm tra Blink với chuỗi gõ đầu tiên và báo lỗi từ :messages hoặc notify.
# Dùng tool Mason đã cài sẵn, bỏ qua lượt tự cài để smoke test không chờ mạng.
# Dùng: scripts/check.sh   (exit 1 nếu có lỗi) — nên chạy sau khi sửa config / update nvim.
set -euo pipefail
cd "$(dirname "$0")/.."

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/check.lua" <<'LUA'
local lua_file_loaded = vim.bo.filetype == "lua" and vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()]
local lua_treesitter_fold = vim.wo.foldmethod == "expr" and vim.wo.foldexpr == "v:lua.vim.treesitter.foldexpr()"
local word = "alphabetical_fixture"
vim.schedule(function()
  local buf = vim.api.nvim_create_buf(false, false)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { word, "" })
  vim.api.nvim_set_current_buf(buf)
  vim.api.nvim_win_set_cursor(0, { 2, 0 })
  vim.api.nvim_input("ialp")
end)

vim.defer_fn(function()
  local messages = vim.api.nvim_exec2("messages", { output = true }).output
  local failed = vim.v.errmsg ~= ""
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
  for line in messages:gmatch("[^\n]+") do
    if line:find("Lỗi load", 1, true) or line:find("^E%d+:") or line:find("Error detected", 1, true) then
      failed = true
    end
  end
  if _G.MiniNotify then
    for _, n in pairs(MiniNotify.get_all()) do
      if n.level == "ERROR" then
        io.stderr:write(n.msg, "\n")
        failed = true
      end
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
NVIM_CHECK_ROOT="$PWD" NVIM_CHECK_SCRIPT="$tmp/check.lua" \
  XDG_CACHE_HOME="$tmp/cache" XDG_STATE_HOME="$tmp/state" NVIM_LOG_FILE="$tmp/nvim.log" \
  timeout 15s nvim --headless -n -i NONE -u "$PWD/init.lua" \
  --cmd 'lua local root = vim.env.NVIM_CHECK_ROOT; if not vim.tbl_contains(vim.opt.runtimepath:get(), root) then vim.opt.runtimepath:prepend(root) end; vim.g.mason_auto_install = false; vim.g.treesitter_auto_install = false' \
  "$PWD/init.lua" \
  -c 'doautocmd <nomodeline> UIEnter' -c 'lua dofile(vim.env.NVIM_CHECK_SCRIPT)' >"$tmp/output" 2>&1 || status=$?

output=$(<"$tmp/output")
if ((status != 0)) || [[ "$output" != *"✓ Config load không lỗi"* ]]; then
  echo "✗ Không xác minh được config Neovim (exit $status)" >&2
  cat "$tmp/output" >&2
  exit 1
fi
echo "✓ Config load không lỗi"

stylua=$(command -v stylua || echo "${XDG_DATA_HOME:-$HOME/.local/share}/nvim/mason/bin/stylua")
if [[ -x "$stylua" ]]; then
  "$stylua" --check . >/dev/null || { echo "✗ Lua chưa đúng format (chạy: stylua .)" >&2; exit 1; }
  echo "✓ stylua --check"
fi
