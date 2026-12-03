-- Tính toán màu hex "#rrggbb": pha trộn, tương phản WCAG, chỉnh độ sáng comment.
local M = {}

local function rgb(h) return tonumber(h:sub(2, 3), 16), tonumber(h:sub(4, 5), 16), tonumber(h:sub(6, 7), 16) end

-- Trộn fg vào bg theo tỉ lệ a (0 = fg, 1 = bg), như utils.blend của tinted-nvim
function M.blend(fg, bg, a)
	local fr, fg_, fb = rgb(fg)
	local br, bg_, bb = rgb(bg)
	local function mix(x, y) return math.floor(x * (1 - a) + y * a + 0.5) end
	return ("#%02x%02x%02x"):format(mix(fr, br), mix(fg_, bg_), mix(fb, bb))
end

-- Độ sáng tương đối WCAG (0 = đen, 1 = trắng)
local function lum(h)
	local t = {}
	for i, j in ipairs({ 2, 4, 6 }) do
		local c = tonumber(h:sub(j, j + 1), 16) / 255
		t[i] = c <= 0.03928 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * t[1] + 0.7152 * t[2] + 0.0722 * t[3]
end

-- Tỉ lệ tương phản WCAG giữa hai màu
function M.contrast(a, b)
	local x, y = lum(a), lum(b)
	return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05)
end

-- Pha from dần về to (ít nhất có thể) tới khi ok(màu) đúng; ok phải đơn điệu theo mức pha
local function push(from, to, ok)
	if ok(from) then
		return from
	end
	local a, b = 0, 1
	for _ = 1, 20 do
		local m = (a + b) / 2
		if ok(M.blend(from, to, m)) then
			b = m
		else
			a = m
		end
	end
	return M.blend(from, to, b)
end

-- Đẩy c ra xa ref (về phía trắng nếu c sáng hơn ref, đen nếu tối hơn) tới khi tương phản >= min
function M.away(c, ref, min)
	local to = lum(c) >= lum(ref) and "#ffffff" or "#000000"
	if M.contrast(to, ref) < min then -- phía đó không đủ chỗ (ref quá sáng / quá tối) => sang phía kia
		to = to == "#ffffff" and "#000000" or "#ffffff"
		c = ref
	end
	return push(c, to, function(x) return M.contrast(x, ref) >= min end)
end

-- Ngưỡng tách lớp nền (tương phản WCAG): base01 / nền, base02 / nền, base02 / base01
M.LAYER = { base01 = 1.15, base02 = 1.3, step = 1.1 }

-- Lớp nền base01 (Visual, PmenuSel = dòng chọn của blink, CursorLine, DiffChange…; rice: nền phụ) và base02
-- (MatchParen, QuickFixLine, dòng chọn của mini.pick / fzf / yazi…) phải tách khỏi base00. Không ít scheme có base01
-- trùng hoặc gần trùng nền (one-black, cupcake, mellow-purple…), base02 trùng base01 (darcula, cupertino…) => chỗ
-- chọn / con trỏ biến mất. Ô nào dưới ngưỡng thì đẩy dần về phía chữ (base05) tới ngưỡng, giữ màu gốc nếu nó đã nằm
-- đúng phía (tối hơn nền ở scheme sáng / sáng hơn ở scheme tối), không thì đi từ ô thấp hơn.
-- Trả palette mới (không sửa p).
function M.layers(p)
	local out = vim.deepcopy(p)
	local L = M.LAYER
	local dir = lum(p.base05) > lum(p.base00) and 1 or -1 -- phía của chữ so với nền
	local function beyond(c, ref) return (lum(c) - lum(ref)) * dir > 0 end
	local function start(key, below) return beyond(p[key], below) and p[key] or below end
	out.base01 = push(
		start("base01", p.base00),
		p.base05,
		function(c) return beyond(c, p.base00) and M.contrast(c, p.base00) >= L.base01 end
	)
	out.base02 = push(
		start("base02", out.base01),
		p.base05,
		function(c) return beyond(c, out.base01) and M.contrast(c, p.base00) >= L.base02 and M.contrast(c, out.base01) >= L.step end
	)
	return out
end

-- Tương phản tối thiểu của chữ phụ (base03) trên nền dòng chọn
M.SELECTION = 1.8

-- Nền dòng chọn (QuickFixLine, mục chọn của mini.pick / blink, dòng preview): base02, nhưng chữ phụ base03 (số
-- dòng:cột của quickfix…) phải còn đọc được trên đó. Scheme có base02 sát base03 (one-black: #4f5666 / #545862) =>
-- dòng chọn che mất chữ => lùi base02 về base01 vừa đủ (không đủ thì dùng base01). p: palette đã qua layers().
function M.selection(p)
	return push(p.base02, p.base01, function(c) return M.contrast(p.base03, c) >= M.SELECTION end)
end

-- Màu comment: base03 nếu tương phản trên nền đã trong [lo, hi]; tối quá thì pha dần về base05, sáng quá thì pha
-- dần về nền (scheme bright: base03 gần sáng bằng chữ; chalk: base03 gần chìm vào nền)
function M.dim(p, lo, hi)
	local c = M.contrast(p.base03, p.base00)
	if c >= lo and c <= hi then
		return p.base03
	end
	local to = c < lo and p.base05 or p.base00
	local function reached(m)
		local x = M.contrast(M.blend(p.base03, to, m), p.base00)
		return c < lo and x >= lo or c > hi and x <= hi
	end
	local a, b = 0, 1 -- tìm m nhỏ nhất (lệch base03 ít nhất) mà blend(base03, to, m) vào khoảng [lo, hi]
	for _ = 1, 20 do
		local m = (a + b) / 2
		if reached(m) then
			b = m
		else
			a = m
		end
	end
	return M.blend(p.base03, to, b)
end

return M
