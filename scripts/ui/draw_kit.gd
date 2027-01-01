class_name DK
extends RefCounted
## Набор векторных примитивов и палитра «Астрального шторма».
## Все спрайты и иконки рисуются кодом, без внешних ассетов.

const FONT_REG = preload("res://assets/fonts/Lato-Regular.ttf")
const FONT_BOLD = preload("res://assets/fonts/Lato-Bold.ttf")
const FONT_BLACK = preload("res://assets/fonts/Lato-Black.ttf")

const C_BG0 := Color(0.0392, 0.0235, 0.0863)      # #0a0616
const C_BG1 := Color(0.0824, 0.0471, 0.1804)      # #150c2e
const C_PANEL := Color(0.086, 0.058, 0.19)
const C_PANEL_HI := Color(0.14, 0.095, 0.29)
const C_PURPLE := Color(0.663, 0.471, 1.0)        # #a978ff
const C_VIOLET := Color(0.49, 0.30, 0.95)
const C_CYAN := Color(0.302, 0.909, 1.0)          # #4de8ff
const C_MAGENTA := Color(1.0, 0.302, 0.824)       # #ff4dd2
const C_GOLD := Color(1.0, 0.831, 0.361)          # #ffd45c
const C_PINK := Color(1.0, 0.365, 0.561)          # #ff5d8f
const C_GREEN := Color(0.361, 0.949, 0.714)       # #5cf2b6
const C_ORANGE := Color(1.0, 0.541, 0.302)        # #ff8a4d
const C_RED := Color(1.0, 0.231, 0.361)           # #ff3b5c
const C_TEXT := Color(0.949, 0.929, 1.0)          # #f2edff
const C_MUTED := Color(0.647, 0.612, 0.78)        # #a59cc7
const C_DIM := Color(0.435, 0.404, 0.565)         # #6f6790
const C_LINE := Color(0.42, 0.32, 0.75, 0.35)

static var _cache: Dictionary = {}

# ---------------------------------------------------------------------------
# Стили и панели
# ---------------------------------------------------------------------------
static func make_sb(bg: Color, border: Color, radius: int, bw: int, shadow_size: int = 0, shadow_color: Color = Color(0, 0, 0, 0.45)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	if shadow_size > 0:
		sb.shadow_size = shadow_size
		sb.shadow_color = shadow_color
		sb.shadow_offset = Vector2(0, 4)
	return sb

static func sb_cached(key: String, bg: Color, border: Color, radius: int, bw: int = 1, shadow_size: int = 0, shadow_color: Color = Color(0, 0, 0, 0.45)) -> StyleBoxFlat:
	if not _cache.has(key):
		_cache[key] = make_sb(bg, border, radius, bw, shadow_size, shadow_color)
	return _cache[key]

static func panel(ci: CanvasItem, rect: Rect2, bg: Color = C_PANEL, border: Color = C_LINE, radius: int = 18, bw: int = 1, shadow: int = 0, shadow_color: Color = Color(0, 0, 0, 0.45)) -> void:
	var key := "p|%s|%s|%d|%d|%d|%s" % [bg.to_html(), border.to_html(), radius, bw, shadow, shadow_color.to_html()]
	ci.draw_style_box(sb_cached(key, bg, border, radius, bw, shadow, shadow_color), rect)

static func gradient_panel(ci: CanvasItem, rect: Rect2, top: Color, bottom: Color, border: Color, radius: int = 20, bw: int = 1, shadow: int = 0, shadow_color: Color = Color(0, 0, 0, 0.45)) -> void:
	# Мягкий вертикальный градиент: несколько полупрозрачных полос внутри рамки.
	panel(ci, rect, bottom, border, radius, bw, shadow, shadow_color)
	var inner := rect.grow(-bw - 1.0)
	if inner.size.x <= 2.0 or inner.size.y <= 2.0:
		return
	var steps := 10
	var h := inner.size.y / float(steps)
	for i in steps:
		var t := float(i) / float(steps - 1)
		var c := top.lerp(bottom, t)
		var r := rect
		# Внутренние полосы чуть уже, чтобы не вылезать за скругление.
		ci.draw_rect(Rect2(inner.position.x + 4.0, inner.position.y + i * h, inner.size.x - 8.0, h + 0.5), c, true)

static func glow(ci: CanvasItem, center: Vector2, radius: float, color: Color, strength: float = 0.18, layers: int = 4) -> void:
	for i in layers:
		var k := 1.0 - float(i) / float(layers)
		ci.draw_circle(center, radius * (1.0 - float(i) * 0.6 / float(layers)), Color(color.r, color.g, color.b, strength * k * 0.55))

static func diamond_points(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	return PackedVector2Array([center + Vector2(0, -ry), center + Vector2(rx, 0), center + Vector2(0, ry), center + Vector2(-rx, 0)])

static func star_points(center: Vector2, r_out: float, r_in: float, points: int = 5, rot: float = -PI * 0.5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in points * 2:
		var a := rot + float(i) * PI / float(points)
		var r := r_out if i % 2 == 0 else r_in
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts

static func poly(ci: CanvasItem, pts: PackedVector2Array, color: Color) -> void:
	if pts.size() >= 3:
		ci.draw_colored_polygon(pts, color)

static func line(ci: CanvasItem, a: Vector2, b: Vector2, color: Color, width: float = 2.0) -> void:
	ci.draw_line(a, b, color, width, true)

static func polyline(ci: CanvasItem, pts: PackedVector2Array, color: Color, width: float = 2.0, closed: bool = false) -> void:
	if pts.size() < 2:
		return
	if closed:
		ci.draw_polyline(pts, color, width, true)
		ci.draw_line(pts[pts.size() - 1], pts[0], color, width, true)
	else:
		ci.draw_polyline(pts, color, width, true)

static func arc(ci: CanvasItem, center: Vector2, radius: float, start: float, end: float, color: Color, width: float = 3.0, points: int = 24) -> void:
	ci.draw_arc(center, radius, start, end, points, color, width, true)

# ---------------------------------------------------------------------------
# Текст
# ---------------------------------------------------------------------------
static func text(ci: CanvasItem, txt: String, pos: Vector2, size: int = 24, color: Color = C_TEXT, font: Font = FONT_BOLD, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	ci.draw_string(font, pos, txt, align, width, size, color)

static func text_center(ci: CanvasItem, txt: String, cx: float, baseline_y: float, size: int = 24, color: Color = C_TEXT, font: Font = FONT_BOLD) -> void:
	ci.draw_string(font, Vector2(cx - 400.0, baseline_y), txt, HORIZONTAL_ALIGNMENT_CENTER, 800.0, size, color)

static func text_right(ci: CanvasItem, txt: String, right_x: float, baseline_y: float, size: int = 24, color: Color = C_TEXT, font: Font = FONT_BOLD) -> void:
	ci.draw_string(font, Vector2(right_x - 600.0, baseline_y), txt, HORIZONTAL_ALIGNMENT_RIGHT, 600.0, size, color)

static func text_shadow(ci: CanvasItem, txt: String, pos: Vector2, size: int = 40, color: Color = C_TEXT, font: Font = FONT_BLACK, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	ci.draw_string(font, pos + Vector2(0, 4), txt, align, width, size, Color(0.02, 0.01, 0.06, 0.75))
	ci.draw_string(font, pos + Vector2(0, 2), txt, align, width, size, Color(0.02, 0.01, 0.06, 0.75))
	ci.draw_string(font, pos, txt, align, width, size, color)

static func text_width(txt: String, size: int, font: Font = FONT_BOLD) -> float:
	return font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x

static func wrap_lines(txt: String, max_width: float, size: int, font: Font = FONT_REG) -> PackedStringArray:
	var out := PackedStringArray()
	for raw_line in txt.split("\n"):
		var words := raw_line.split(" ", false)
		if words.is_empty():
			out.append("")
			continue
		var cur := ""
		for w in words:
			var trial := w if cur == "" else cur + " " + w
			if font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x <= max_width or cur == "":
				cur = trial
			else:
				out.append(cur)
				cur = w
		if cur != "":
			out.append(cur)
	return out

static func paragraph(ci: CanvasItem, txt: String, top_left: Vector2, max_width: float, size: int = 20, color: Color = C_TEXT, font: Font = FONT_REG, line_gap: float = 5.0, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> float:
	var lines := wrap_lines(txt, max_width, size, font)
	var line_h := float(size) + line_gap
	for i in lines.size():
		var line_txt: String = lines[i]
		if align == HORIZONTAL_ALIGNMENT_CENTER:
			ci.draw_string(font, Vector2(top_left.x, top_left.y + float(size) + float(i) * line_h), line_txt, HORIZONTAL_ALIGNMENT_CENTER, max_width, size, color)
		else:
			ci.draw_string(font, top_left + Vector2(0, float(size) + float(i) * line_h), line_txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)
	return float(lines.size()) * line_h

static func paragraph_height(txt: String, max_width: float, size: int = 20, font: Font = FONT_REG, line_gap: float = 5.0) -> float:
	return float(wrap_lines(txt, max_width, size, font).size()) * (float(size) + line_gap)

# ---------------------------------------------------------------------------
# Полосы и кнопки
# ---------------------------------------------------------------------------
static func bar(ci: CanvasItem, rect: Rect2, ratio: float, fill: Color, bg: Color = Color(0.04, 0.03, 0.1, 0.85), border: Color = Color(1, 1, 1, 0.1), radius: int = -1) -> void:
	var r := radius
	if r < 0:
		r = int(rect.size.y * 0.5)
	panel(ci, rect, bg, border, r, 1)
	var clamped := clampf(ratio, 0.0, 1.0)
	if clamped <= 0.001:
		return
	var pad := 2.0
	var inner := rect.grow(-pad)
	inner.size.x = maxf(inner.size.y, inner.size.x * clamped) if rect.size.x * clamped >= inner.size.y else rect.size.x * clamped
	if inner.size.x <= 0.0:
		return
	var rr := maxi(1, r - 2)
	panel(ci, inner, fill, Color(1, 1, 1, 0.16), rr, 1)
	# Блик сверху.
	if inner.size.y > 8.0:
		ci.draw_rect(Rect2(inner.position + Vector2(rr, 2), Vector2(maxf(0.0, inner.size.x - rr * 2.0), inner.size.y * 0.32)), Color(1, 1, 1, 0.13))

static func button(ci: CanvasItem, rect: Rect2, label: String, accent: Color = C_CYAN, hovered: bool = false, disabled: bool = false, font_size: int = 26, sub: String = "") -> void:
	var base := Color(0.075, 0.05, 0.17)
	var bg := base.lerp(accent, 0.20 if hovered else 0.09)
	if disabled:
		bg = Color(0.07, 0.06, 0.11)
		accent = C_DIM
	var border := Color(accent.r, accent.g, accent.b, 0.95 if hovered else 0.55)
	if disabled:
		border = Color(0.4, 0.38, 0.5, 0.35)
	panel(ci, rect, bg, border, 20, 2, 14 if (hovered and not disabled) else 0, Color(accent.r, accent.g, accent.b, 0.35))
	if not disabled:
		# Верхний блик.
		ci.draw_rect(Rect2(rect.position + Vector2(20, 2), Vector2(maxf(0.0, rect.size.x - 40), 2)), Color(1, 1, 1, 0.15))
	var ty := rect.position.y + rect.size.y * 0.5 + (float(font_size) * 0.34) - (5.0 if sub != "" else 0.0)
	var fc := C_TEXT if not disabled else C_DIM
	ci.draw_string(FONT_BLACK, Vector2(rect.position.x, ty), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, fc)
	if sub != "":
		ci.draw_string(FONT_REG, Vector2(rect.position.x, ty + font_size * 0.65 + 5.0), sub, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, maxi(12, int(font_size * 0.52)), C_MUTED if not disabled else C_DIM)

# ---------------------------------------------------------------------------
# Иконки (векторные, рисуются в квадрате size x size вокруг center)
# ---------------------------------------------------------------------------
static func icon_badge(ci: CanvasItem, center: Vector2, size: float, color: Color, icon_id: String, bg: Color = Color(0.07, 0.045, 0.16), border_alpha: float = 0.7, radius: int = 16, icon_color_override = null) -> void:
	var rect := Rect2(center - Vector2(size * 0.5, size * 0.5), Vector2(size, size))
	panel(ci, rect, bg, Color(color.r, color.g, color.b, border_alpha), radius, 2)
	ci.draw_circle(center, size * 0.38, Color(color.r, color.g, color.b, 0.10))
	var ic: Color = color if icon_color_override == null else icon_color_override
	draw_icon(ci, icon_id, center, size * 0.62, ic)

static func _p(center: Vector2, s: float, x: float, y: float) -> Vector2:
	return center + Vector2(x, y) * s

static func _circle_pts(center: Vector2, s: float, pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(_p(center, s, p[0], p[1]))
	return out

static func draw_icon(ci: CanvasItem, id: String, center: Vector2, size: float, color: Color = Color.WHITE, alpha: float = 1.0) -> void:
	var s := size * 0.5
	var c := Color(color.r, color.g, color.b, color.a * alpha)
	var c_soft := Color(color.r, color.g, color.b, 0.28 * alpha)
	var c_hi := Color(1, 1, 1, 0.85 * alpha)
	var dark := Color(0.05, 0.03, 0.12, 0.9 * alpha)
	match id:
		"star":
			ci.draw_circle(center, s * 0.95, c_soft)
			poly(ci, star_points(center, s * 1.0, s * 0.34, 4, -PI * 0.5), c_hi)
			poly(ci, star_points(center, s * 0.78, s * 0.26, 4, -PI * 0.5), c)
			ci.draw_circle(center, s * 0.16, Color(1, 1, 1, alpha))
		"flame":
			ci.draw_circle(center + Vector2(0, s * 0.1), s * 0.78, c_soft)
			poly(ci, _circle_pts(center, s, [[0, -0.95], [0.22, -0.4], [0.42, -0.15], [0.52, 0.25], [0.32, 0.68], [0, 0.85], [-0.32, 0.68], [-0.52, 0.25], [-0.4, -0.2], [-0.15, -0.5]]), c)
			poly(ci, _circle_pts(center, s, [[0, -0.15], [0.28, 0.35], [0.15, 0.68], [-0.1, 0.72], [-0.28, 0.4]]), Color(1, 0.93, 0.6, 0.95 * alpha))
			ci.draw_circle(_p(center, s, -0.05, 0.45), s * 0.12, c_hi)
		"nova":
			ci.draw_circle(center, s * 0.3, c_soft)
			ci.draw_arc(center, s * 0.82, 0, TAU, 32, c, s * 0.14, true)
			ci.draw_arc(center, s * 0.5, 0, TAU, 28, Color(c.r, c.g, c.b, 0.8 * alpha), s * 0.11, true)
			ci.draw_circle(center, s * 0.17, c_hi)
			for k in 4:
				var a := k * PI * 0.5 + 0.35
				line(ci, center + Vector2(cos(a), sin(a)) * s * 0.92, center + Vector2(cos(a), sin(a)) * s * 1.08, c_hi, s * 0.08)
		"lightning":
			ci.draw_circle(center, s * 0.8, c_soft)
			poly(ci, _circle_pts(center, s, [[0.18, -1.0], [-0.45, 0.08], [-0.02, 0.08], [-0.25, 1.0], [0.48, -0.16], [0.05, -0.16], [0.38, -1.0]]), c)
			poly(ci, _circle_pts(center, s, [[0.1, -0.78], [0.02, -0.18], [0.22, -0.18]]), c_hi)
		"meteor":
			ci.draw_circle(center, s * 0.85, c_soft)
			var tail := PackedVector2Array([_p(center, s, -0.95, 0.9), _p(center, s, -0.45, 0.3), _p(center, s, -0.05, 0.18), _p(center, s, 0.15, -0.1), _p(center, s, -0.2, 0.12), _p(center, s, -0.55, 0.55)])
			poly(ci, tail, Color(c.r, c.g, c.b, 0.55 * alpha))
			line(ci, _p(center, s, -0.85, 0.85), _p(center, s, -0.2, 0.22), c_hi, s * 0.1)
			ci.draw_circle(_p(center, s, 0.32, -0.3), s * 0.42, c)
			ci.draw_circle(_p(center, s, 0.25, -0.37), s * 0.2, Color(1, 0.95, 0.7, 0.95 * alpha))
			ci.draw_circle(_p(center, s, 0.45, -0.18), s * 0.1, dark)
		"ice":
			ci.draw_circle(center, s * 0.75, c_soft)
			for k in 3:
				var ang := k * PI / 3.0
				var dir := Vector2(cos(ang), sin(ang)) * s * 0.92
				line(ci, center - dir, center + dir, c, s * 0.13)
				for sgn in [-1.0, 1.0]:
					var tip: Vector2 = center + dir * 0.62 * sgn
					var back: Vector2 = (center + dir * 0.30 * sgn)
					var perp := Vector2(-dir.y, dir.x).normalized() * s * 0.28
					line(ci, back, tip + perp, c, s * 0.1)
					line(ci, back, tip - perp, c, s * 0.1)
			ci.draw_circle(center, s * 0.15, c_hi)
		"void":
			ci.draw_circle(center, s * 0.85, c_soft)
			var pts := PackedVector2Array()
			for k in 14:
				var a := -1.0 + k * 0.22
				var r := s * (0.92 - 0.22 * sin(k * 0.45))
				pts.append(center + Vector2(cos(a) * r, sin(a) * r))
			var pts2 := PackedVector2Array()
			for k in 14:
				var a := -1.0 + k * 0.22
				var r := s * (0.52 - 0.12 * sin(k * 0.45))
				pts2.append(center + Vector2(cos(a) * r, sin(a) * r) + Vector2(s * 0.2, s * 0.08))
			pts2.reverse()
			pts.append_array(pts2)
			poly(ci, pts, c)
			ci.draw_circle(_p(center, s, 0.28, 0.12), s * 0.12, c_hi)
		"heart":
			ci.draw_circle(center, s * 0.7, c_soft)
			ci.draw_circle(_p(center, s, -0.3, -0.12), s * 0.38, c)
			ci.draw_circle(_p(center, s, 0.3, -0.12), s * 0.38, c)
			poly(ci, _circle_pts(center, s, [[-0.67, 0.04], [0, 0.86], [0.67, 0.04], [0.42, 0.1], [0, 0.25], [-0.42, 0.1]]), c)
			ci.draw_circle(_p(center, s, -0.34, -0.22), s * 0.13, c_hi)
		"speed":
			ci.draw_circle(center, s * 0.75, c_soft)
			for k in 3:
				var x := -0.55 + k * 0.4
				var pts := PackedVector2Array([_p(center, s, x - 0.35, -0.7), _p(center, s, x + 0.25, -0.25), _p(center, s, x - 0.15, 0.0), _p(center, s, x + 0.35, 0.6)])
				polyline(ci, pts, c, s * 0.17)
			ci.draw_circle(_p(center, s, -0.72, -0.25), s * 0.09, c_hi)
			ci.draw_circle(_p(center, s, 0.1, 0.3), s * 0.08, c_hi)
		"magnet":
			ci.draw_circle(center, s * 0.75, c_soft)
			ci.draw_arc(center + Vector2(0, -0.05) * s, s * 0.62, 0.0, PI, 24, c, s * 0.3, true)
			ci.draw_rect(Rect2(_p(center, s, -0.77, -0.05), Vector2(s * 0.3, s * 0.55)), c)
			ci.draw_rect(Rect2(_p(center, s, 0.47, -0.05), Vector2(s * 0.3, s * 0.55)), c)
			ci.draw_rect(Rect2(_p(center, s, -0.77, 0.28), Vector2(s * 0.3, s * 0.2)), c_hi)
			ci.draw_rect(Rect2(_p(center, s, 0.47, 0.28), Vector2(s * 0.3, s * 0.2)), c_hi)
			ci.draw_circle(center + Vector2(0, s * 0.18), s * 0.16, c_hi)
		"cooldown":
			ci.draw_circle(center, s * 0.75, c_soft)
			ci.draw_arc(center, s * 0.72, -PI * 0.5, PI * 1.25, 26, c, s * 0.17, true)
			line(ci, center, center + Vector2(0, -s * 0.44), c_hi, s * 0.14)
			line(ci, center, center + Vector2(s * 0.3, s * 0.16), c_hi, s * 0.14)
			ci.draw_circle(center, s * 0.2, c)
			ci.draw_arc(center, s * 0.93, -PI * 0.5, PI * 0.2, 12, Color(c.r, c.g, c.b, 0.5 * alpha), s * 0.08, true)
		"damage":
			ci.draw_circle(center, s * 0.75, c_soft)
			poly(ci, _circle_pts(center, s, [[-0.2, -0.95], [0.22, -0.95], [0.52, -0.35], [0.32, 0.25], [0.62, 0.92], [0.22, 0.92], [0, 0.42], [-0.2, 0.92], [-0.6, 0.92], [-0.3, 0.25], [-0.5, -0.35]]), c)
			line(ci, _p(center, s, 0.02, -0.75), _p(center, s, 0.02, 0.2), c_hi, s * 0.1)
			ci.draw_circle(_p(center, s, 0.02, 0.85), s * 0.11, c_hi)
		"regen":
			ci.draw_circle(center, s * 0.75, c_soft)
			ci.draw_circle(center + Vector2(0, s * 0.15), s * 0.5, c)
			poly(ci, _circle_pts(center, s, [[-0.5, 0.0], [-0.18, -0.42], [-0.08, 0.08]]), Color(0.95, 1, 0.95, alpha))
			poly(ci, _circle_pts(center, s, [[0.5, 0.0], [0.18, -0.42], [0.08, 0.08]]), Color(0.95, 1, 0.95, alpha))
			line(ci, center + Vector2(0, -s * 0.98), center + Vector2(0, s * 0.42), Color(0.95, 1, 0.95, alpha), s * 0.11)
			line(ci, center + Vector2(0, s * 0.05), center + Vector2(s * 0.3, s * 0.05), Color(0.95, 1, 0.95, alpha), s * 0.1)
		"xp":
			ci.draw_circle(center, s * 0.75, c_soft)
			poly(ci, _circle_pts(center, s, [[-0.6, -0.55], [0.6, -0.55], [0.6, 0.55], [-0.6, 0.55]]), c)
			poly(ci, _circle_pts(center, s, [[-0.34, -0.3], [0.34, -0.3], [0.34, 0.3], [-0.34, 0.3]]), dark)
			line(ci, _p(center, s, -0.2, -0.2), _p(center, s, 0.18, -0.2), c_hi, s * 0.08)
			line(ci, _p(center, s, -0.2, 0.02), _p(center, s, 0.08, 0.02), c_hi, s * 0.08)
			poly(ci, _circle_pts(center, s, [[0.0, -0.85], [0.22, -0.55], [0.0, -0.25], [-0.22, -0.55]]), c_hi)
		"gold":
			ci.draw_circle(center, s * 0.8, c_soft)
			ci.draw_circle(center, s * 0.7, c)
			ci.draw_arc(center, s * 0.56, 0, TAU, 24, Color(0.55, 0.36, 0.05, 0.8 * alpha), s * 0.1, true)
			poly(ci, star_points(center, s * 0.4, s * 0.17, 4), c_hi)
		"dash":
			ci.draw_circle(center, s * 0.8, c_soft)
			poly(ci, _circle_pts(center, s, [[0.25, -0.9], [-0.55, 0.1], [-0.08, 0.1], [-0.3, 0.9], [0.55, -0.2], [0.08, -0.2], [0.38, -0.9]]), c)
			line(ci, _p(center, s, -0.9, -0.35), _p(center, s, -0.5, -0.35), c_hi, s * 0.1)
			line(ci, _p(center, s, -0.95, 0.1), _p(center, s, -0.62, 0.1), c_hi, s * 0.1)
		"skull":
			ci.draw_circle(center, s * 0.75, c_soft)
			ci.draw_circle(center + Vector2(0, -s * 0.14), s * 0.58, c)
			ci.draw_rect(Rect2(_p(center, s, -0.3, 0.25), Vector2(s * 0.6, s * 0.42)), c)
			ci.draw_circle(_p(center, s, -0.24, -0.12), s * 0.17, dark)
			ci.draw_circle(_p(center, s, 0.24, -0.12), s * 0.17, dark)
			line(ci, _p(center, s, -0.1, 0.48), _p(center, s, -0.1, 0.68), dark, s * 0.08)
			line(ci, _p(center, s, 0.1, 0.48), _p(center, s, 0.1, 0.68), dark, s * 0.08)
		"clock":
			ci.draw_circle(center, s * 0.78, c_soft)
			ci.draw_circle(center, s * 0.68, c)
			ci.draw_circle(center, s * 0.55, dark)
			line(ci, center, center + Vector2(0, -s * 0.36), c_hi, s * 0.11)
			line(ci, center, center + Vector2(s * 0.25, s * 0.12), c_hi, s * 0.11)
			ci.draw_circle(center, s * 0.1, c)
		"chest":
			ci.draw_circle(center, s * 0.78, c_soft)
			panel(ci, Rect2(center + Vector2(-0.66, -0.1) * s, Vector2(1.32, 0.85) * s), c, Color(0.3, 0.18, 0.02, 0.9 * alpha), int(maxi(2, s * 0.14)), 1)
			ci.draw_rect(Rect2(center + Vector2(-0.66, -0.45) * s, Vector2(1.32, 0.42) * s), c)
			ci.draw_arc(center + Vector2(0, -0.05) * s, s * 0.58, PI, TAU, 16, c, s * 0.2, true)
			ci.draw_rect(Rect2(center + Vector2(-0.11, -0.13) * s, Vector2(0.22, 0.32) * s), c_hi)
			ci.draw_rect(Rect2(center + Vector2(-0.66, 0.0) * s, Vector2(1.32, 0.09) * s), Color(0.3, 0.18, 0.02, 0.7 * alpha))
		"shop":
			ci.draw_circle(center, s * 0.75, c_soft)
			ci.draw_rect(Rect2(center + Vector2(-0.55, 0.25) * s, Vector2(1.1, 0.55) * s), c)
			ci.draw_rect(Rect2(center + Vector2(-0.35, -0.45) * s, Vector2(0.7, 0.55) * s), c)
			ci.draw_arc(center + Vector2(0, -0.45) * s, s * 0.35, PI, TAU, 16, c, s * 0.13, true)
			ci.draw_rect(Rect2(center + Vector2(-0.55, -0.45) * s, Vector2(1.1, 0.16) * s), c_hi)
			ci.draw_rect(Rect2(center + Vector2(-0.1, 0.25) * s, Vector2(0.2, 0.3) * s), dark)
		"trophy":
			ci.draw_circle(center, s * 0.75, c_soft)
			poly(ci, _circle_pts(center, s, [[-0.5, -0.75], [0.5, -0.75], [0.42, 0.0], [0.16, 0.25], [-0.16, 0.25], [-0.42, 0.0]]), c)
			ci.draw_arc(_p(center, s, -0.5, -0.4), s * 0.3, PI * 0.5, PI * 1.5, 12, c, s * 0.12, true)
			ci.draw_arc(_p(center, s, 0.5, -0.4), s * 0.3, -PI * 0.5, PI * 0.5, 12, c, s * 0.12, true)
			ci.draw_rect(Rect2(center + Vector2(-0.1, 0.25) * s, Vector2(0.2, 0.38) * s), c)
			ci.draw_rect(Rect2(center + Vector2(-0.42, 0.62) * s, Vector2(0.84, 0.24) * s), c_hi)
			poly(ci, star_points(_p(center, s, 0, -0.38), s * 0.22, s * 0.1, 4), c_hi)
		"sound_on", "sound_off":
			ci.draw_circle(center, s * 0.75, c_soft)
			poly(ci, _circle_pts(center, s, [[-0.72, -0.22], [-0.36, -0.22], [0.02, -0.58], [0.02, 0.58], [-0.36, 0.22], [-0.72, 0.22]]), c)
			if id == "sound_on":
				ci.draw_arc(center + Vector2(s * 0.1, 0), s * 0.38, -PI * 0.28, PI * 0.28, 12, c, s * 0.13, true)
				ci.draw_arc(center + Vector2(s * 0.1, 0), s * 0.68, -PI * 0.26, PI * 0.26, 14, Color(c.r, c.g, c.b, 0.7 * alpha), s * 0.13, true)
			else:
				line(ci, _p(center, s, 0.28, -0.3), _p(center, s, 0.82, 0.3), c_hi, s * 0.14)
				line(ci, _p(center, s, 0.82, -0.3), _p(center, s, 0.28, 0.3), c_hi, s * 0.14)
		"pause":
			ci.draw_rect(Rect2(center + Vector2(-0.46, -0.62) * s, Vector2(0.3, 1.24) * s), c)
			ci.draw_rect(Rect2(center + Vector2(0.16, -0.62) * s, Vector2(0.3, 1.24) * s), c)
		"play":
			poly(ci, _circle_pts(center, s, [[-0.42, -0.72], [0.72, 0.0], [-0.42, 0.72]]), c)
		"reroll":
			ci.draw_circle(center, s * 0.75, c_soft)
			ci.draw_arc(center, s * 0.62, -PI * 0.85, PI * 0.35, 22, c, s * 0.17, true)
			poly(ci, _circle_pts(center, s, [[0.12, -0.9], [0.62, -0.38], [0.04, -0.28]]), c)
			ci.draw_arc(center, s * 0.62, PI * 0.15, PI * 1.35, 22, Color(c.r, c.g, c.b, 0.65 * alpha), s * 0.17, true)
			poly(ci, _circle_pts(center, s, [[-0.12, 0.9], [-0.62, 0.38], [-0.04, 0.28]]), c)
		"lock":
			ci.draw_arc(center + Vector2(0, -s * 0.18), s * 0.38, PI, TAU, 16, c, s * 0.16, true)
			panel(ci, Rect2(center + Vector2(-0.52, -0.1) * s, Vector2(1.04, 0.85) * s), c, Color(1, 1, 1, 0.2 * alpha), int(maxi(2, s * 0.14)), 1)
			ci.draw_circle(center + Vector2(0, 0.25) * s, s * 0.13, dark)
		"arrow_up":
			poly(ci, _circle_pts(center, s, [[0, -0.78], [0.68, 0.1], [0.26, 0.1], [0.26, 0.72], [-0.26, 0.72], [-0.26, 0.1], [-0.68, 0.1]]), c)
		"sparkle":
			poly(ci, star_points(center, s * 1.0, s * 0.22, 4), c)
			ci.draw_circle(center, s * 0.22, c_hi)
		"boss":
			ci.draw_circle(center, s * 0.85, c_soft)
			ci.draw_arc(center, s * 0.72, 0, TAU, 28, c, s * 0.14, true)
			poly(ci, _circle_pts(center, s, [[-0.42, -0.55], [-0.62, 0.05], [-0.38, 0.6], [0, 0.22], [0.38, 0.6], [0.62, 0.05], [0.42, -0.55], [0, -0.3]]), c)
			ci.draw_circle(_p(center, s, -0.2, 0.0), s * 0.11, dark)
			ci.draw_circle(_p(center, s, 0.2, 0.0), s * 0.11, dark)
			line(ci, _p(center, s, -0.5, -0.6), _p(center, s, -0.82, -0.95), c_hi, s * 0.12)
			line(ci, _p(center, s, 0.5, -0.6), _p(center, s, 0.82, -0.95), c_hi, s * 0.12)
		_:
			ci.draw_circle(center, s * 0.7, c_soft)
			poly(ci, star_points(center, s * 0.85, s * 0.34, 5), c)

static func color_hex(hex: String, fallback: Color = C_CYAN) -> Color:
	if hex == "":
		return fallback
	return Color(hex)
