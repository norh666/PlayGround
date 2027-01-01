class_name HeroArt
extends RefCounted
## Векторные портреты трёх чародеев. Используются игроком и меню выбора героя.

static func _pc(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(Vector2(p[0], p[1]))
	return out

static func _c(hex: String, a: float = 1.0) -> Color:
	var col := Color(hex)
	col.a = a
	return col

static func draw_hero(c: CanvasItem, char_id: String, t: float = 0.0, moving: bool = false, facing_x: float = 1.0, scale: float = 1.0, aura: bool = true) -> void:
	var bob := (sin(t * 7.0) * 2.2 if moving else sin(t * 2.3) * 1.6)
	if aura:
		_draw_aura(c, char_id, t, scale)
	# Тень.
	c.draw_set_transform(Vector2(0, 34.0 * scale), 0.0, Vector2(1.0, 0.36))
	c.draw_circle(Vector2.ZERO, 25.0 * scale, Color(0.01, 0.0, 0.04, 0.45))
	c.draw_set_transform(Vector2(0, bob * scale), 0.0, Vector2(scale * (1.0 if facing_x >= 0.0 else -1.0), scale))
	match char_id:
		"pyrra":
			_draw_pyrra(c, t)
		"umbra":
			_draw_umbra(c, t)
		_:
			_draw_astra(c, t)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _draw_aura(c: CanvasItem, char_id: String, t: float, scale: float) -> void:
	var col := Color("#4de8ff")
	if char_id == "pyrra":
		col = Color("#ff7a4d")
	elif char_id == "umbra":
		col = Color("#a46dff")
	# Мягкое свечение и вращающееся рунное кольцо под ногами.
	for i in 3:
		c.draw_circle(Vector2(0, 10.0 * scale), (46.0 - i * 9.0) * scale, Color(col.r, col.g, col.b, 0.035 + i * 0.025))
	c.draw_set_transform(Vector2(0, 30.0 * scale), 0.0, Vector2(1.0, 0.36))
	c.draw_arc(Vector2.ZERO, 34.0 * scale, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.42), 2.0, true)
	c.draw_arc(Vector2.ZERO, 26.0 * scale, t * 0.8, t * 0.8 + PI * 1.2, 16, Color(col.r, col.g, col.b, 0.30), 1.6, true)
	for k in 4:
		var a := t * 0.5 + k * PI * 0.5
		var p := Vector2(cos(a), sin(a)) * 34.0 * scale
		c.draw_circle(p, 2.2 * scale, Color(col.r, col.g, col.b, 0.75))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ---------------------------------------------------------------------------
# Астра — звёздная ткачиха в остроконечной шляпе
# ---------------------------------------------------------------------------
static func _draw_astra(c: CanvasItem, t: float) -> void:
	var cyan := Color("#4de8ff")
	var violet := Color("#3b2d8f")
	var violet_dark := Color("#271b62")
	var purple := Color("#7d55e8")
	var skin := Color("#f4d7e8")
	var glow := Color(cyan.r, cyan.g, cyan.b, 0.22)
	# Звёздный нимб за спиной.
	c.draw_circle(Vector2(0, -24), 30.0 + sin(t * 2.0) * 1.5, Color(purple.r, purple.g, purple.b, 0.13))
	c.draw_polyline(DK.star_points(Vector2(0, -24), 36.0, 26.0, 8, t * 0.15), Color(cyan.r, cyan.g, cyan.b, 0.22), 1.5, true)
	# Плащ.
	DK.poly(c, _pc([[-14, -8], [-30, 14], [-26, 28], [-14, 25], [-8, 16]]), violet_dark)
	DK.poly(c, _pc([[-26, 28], [-22, 30], [-19, 23], [-14, 25]]), Color(cyan.r, cyan.g, cyan.b, 0.35))
	# Мантия.
	DK.poly(c, _pc([[-12, -5], [12, -5], [18, 20], [15, 31], [6, 28], [0, 33], [-7, 28], [-17, 31], [-18, 18]]), violet)
	DK.poly(c, _pc([[-6, -4], [6, -4], [9, 18], [4, 29], [-4, 29], [-9, 18]]), purple)
	DK.poly(c, _pc([[-12, 24], [0, 28], [12, 24], [15, 31], [6, 28], [0, 33], [-7, 28], [-17, 31]]), Color("#1c134a"))
	# Отделка и пояс.
	DK.line(c, Vector2(-16, 29), Vector2(-8, 26), cyan, 2.0)
	DK.line(c, Vector2(16, 29), Vector2(8, 26), cyan, 2.0)
	DK.line(c, Vector2(0, 27), Vector2(0, 33), cyan, 2.0)
	DK.line(c, Vector2(-11, 9), Vector2(11, 9), Color("#ffd45c"), 2.6)
	c.draw_circle(Vector2(0, 9), 3.0, Color("#fff0b0"))
	DK.poly(c, _pc([[0, 11], [3, 21], [0, 25], [-3, 21]]), Color("#4de8ff"))
	# Плечи.
	c.draw_circle(Vector2(-12, -4), 5.5, purple)
	c.draw_circle(Vector2(12, -4), 5.5, purple)
	# Голова и волосы.
	c.draw_circle(Vector2(-2, -22), 13.0, Color("#bfe9ff"))
	c.draw_circle(Vector2(4, -16), 5.0, Color("#bfe9ff"))
	c.draw_circle(Vector2(0, -19), 10.0, skin)
	# Чёлка.
	DK.poly(c, _pc([[-10, -24], [-7, -31], [1, -27], [7, -32], [11, -24], [6, -25], [2, -22], [-3, -25], [-8, -22]]), Color("#d6f4ff"))
	# Глаза.
	c.draw_circle(Vector2(-4, -19), 1.8, Color("#12224a"))
	c.draw_circle(Vector2(4, -19), 1.8, Color("#12224a"))
	c.draw_circle(Vector2(-3.3, -19.7), 0.7, Color.WHITE)
	c.draw_circle(Vector2(4.7, -19.7), 0.7, Color.WHITE)
	DK.arc(c, Vector2(0, -15), 3.0, 0.2, PI - 0.2, Color("#b56a8c"), 1.2, 8)
	# Шляпа.
	DK.poly(c, _pc([[-22, -28], [-4, -34], [2, -62], [10, -70], [9, -54], [20, -30], [10, -29], [0, -32], [-10, -28]]), Color("#4a35b8"))
	DK.poly(c, _pc([[3, -34], [2, -62], [10, -70], [9, -54], [13, -42]]), Color("#6a4ee0"))
	DK.poly(c, _pc([[-21, -28], [2, -35], [20, -30], [10, -26], [-8, -25]]), Color("#2a1c78"))
	DK.line(c, Vector2(-20, -29), Vector2(20, -31), cyan, 2.4)
	c.draw_circle(Vector2(8, -56), 3.2, Color("#ffd45c"))
	DK.poly(c, DK.star_points(Vector2(10, -72), 7.0, 3.0, 4, t * 0.8), Color("#fff3b0"))
	c.draw_circle(Vector2(10, -72), 12.0, Color(1.0, 0.85, 0.45, 0.15))
	# Посох со звездой.
	DK.line(c, Vector2(21, 28), Vector2(27, -34), Color("#cbb8ff"), 3.2)
	DK.line(c, Vector2(27, -34), Vector2(27, -42), Color("#8f7bdd"), 2.4)
	c.draw_circle(Vector2(27, -46), 14.0 + sin(t * 4.0) * 1.5, glow)
	DK.poly(c, DK.star_points(Vector2(27, -46), 10.5, 4.5, 4, t * 0.9), Color("#d9fbff"))
	DK.poly(c, DK.star_points(Vector2(27, -46), 6.0, 2.5, 4, -t * 0.9), cyan)
	c.draw_circle(Vector2(27, -46), 2.6, Color.WHITE)

# ---------------------------------------------------------------------------
# Пирра — пламенная ведунья с летающими сферами
# ---------------------------------------------------------------------------
static func _draw_pyrra(c: CanvasItem, t: float) -> void:
	var orange := Color("#ff8a4d")
	var gold := Color("#ffd45c")
	var red := Color("#d92b6b")
	var dark := Color("#571446")
	var skin := Color("#ffd9c7")
	# Огненный плащ-хвост.
	c.draw_circle(Vector2(-8, -12), 32.0 + sin(t * 3.0) * 2.0, Color(orange.r, orange.g, orange.b, 0.12))
	DK.poly(c, _pc([[-12, -12], [-30, 2], [-34, 22 + sin(t * 5.0) * 3.0], [-22, 17], [-20, 30], [-10, 21]]), Color("#8e1e57"))
	DK.poly(c, _pc([[-30, 2], [-35, 12], [-31, 20], [-26, 9]]), Color(orange.r, orange.g, orange.b, 0.75))
	DK.poly(c, _pc([[-22, 18], [-24, 31], [-17, 25], [-15, 18]]), Color(gold.r, gold.g, gold.b, 0.7))
	# Платье.
	DK.poly(c, _pc([[-11, -5], [11, -5], [18, 19], [16, 31], [5, 29], [0, 33], [-6, 29], [-16, 31], [-18, 19]]), Color("#7d1a52"))
	DK.poly(c, _pc([[-6, -4], [6, -4], [10, 18], [5, 29], [-5, 29], [-10, 18]]), Color("#b62a6a"))
	DK.poly(c, _pc([[-16, 29], [0, 29], [16, 29], [16, 31], [5, 29], [0, 33], [-6, 29], [-16, 31]]), Color("#ff8a4d"))
	DK.line(c, Vector2(-11, 8), Vector2(11, 8), gold, 2.6)
	c.draw_circle(Vector2(0, 8), 3.2, gold)
	DK.poly(c, _pc([[0, 10], [3, 20], [0, 26], [-3, 20]]), Color("#ff8a4d"))
	# Волосы сзади (пламя).
	DK.poly(c, _pc([[-13, -24], [-19, -8], [-16, 8 + sin(t * 4.0) * 2.0], [-8, 14], [-8, -2], [-10, -16]]), Color("#e0355e"))
	DK.poly(c, _pc([[12, -24], [19, -8], [17, 10 + cos(t * 4.3) * 2.0], [9, 16], [9, -2], [11, -16]]), Color("#ff6a3d"))
	# Голова.
	c.draw_circle(Vector2(0, -19), 10.0, skin)
	# Чёлка.
	DK.poly(c, _pc([[-11, -23], [-8, -32], [0, -29], [8, -33], [12, -23], [5, -26], [1, -21], [-4, -26]]), Color("#ff5b36"))
	DK.poly(c, _pc([[-10, -23], [-14, -10], [-10, -13], [-7, -20]]), Color("#e0355e"))
	DK.poly(c, _pc([[10, -23], [14, -9], [10, -13], [7, -20]]), Color("#ff7a3d"))
	# Глаза.
	c.draw_circle(Vector2(-4, -18.5), 1.8, Color("#55122f"))
	c.draw_circle(Vector2(4, -18.5), 1.8, Color("#55122f"))
	c.draw_circle(Vector2(-3.3, -19.2), 0.7, Color.WHITE)
	c.draw_circle(Vector2(4.7, -19.2), 0.7, Color.WHITE)
	DK.poly(c, _pc([[-2, -14], [2, -14], [0, -12.4]]), Color("#c23a5c"))
	# Корона-пламя.
	for k in 3:
		var fx := -7.0 + k * 7.0
		var fh := 11.0 + (4.0 if k == 1 else 0.0) + sin(t * 7.0 + k) * 2.0
		DK.poly(c, _pc([[fx - 4, -29], [fx, -29 - fh], [fx + 4, -29]]), gold if k == 1 else orange)
	DK.poly(c, _pc([[-1, -31], [0, -42 - sin(t * 5.0) * 1.5], [2, -31]]), Color("#fff0b0"))
	# Летающие сферы пламени.
	for k in 2:
		var a := t * 1.7 + k * PI
		var oc := Vector2(25.0 + cos(a) * 3.0, -4.0 + sin(a) * 7.0 + (0.0 if k == 0 else 24.0))
		if k == 1:
			oc = Vector2(-25.0 + cos(a + 1.0) * 3.0, 2.0 + sin(a + 1.0) * 6.0)
		c.draw_circle(oc, 12.0, Color(orange.r, orange.g, orange.b, 0.20))
		c.draw_circle(oc, 7.0, Color("#ff6a3d"))
		c.draw_circle(oc + Vector2(0, -2), 4.2, gold)
		c.draw_circle(oc + Vector2(0, -3), 2.0, Color("#fff6cf"))
		DK.poly(c, _pc([[oc.x - 4, oc.y - 6], [oc.x, oc.y - 15 - sin(t * 8.0 + k) * 2.0], [oc.x + 4, oc.y - 6]]), orange)

# ---------------------------------------------------------------------------
# Умбра — тень между звёзд с парными клинками
# ---------------------------------------------------------------------------
static func _draw_umbra(c: CanvasItem, t: float) -> void:
	var violet := Color("#3a2470")
	var dark := Color("#1c1238")
	var cyan := Color("#4de8ff")
	var lilac := Color("#b894ff")
	c.draw_circle(Vector2(0, -12), 30.0 + sin(t * 2.4) * 1.5, Color(0.45, 0.28, 0.95, 0.15))
	# Шлейф плаща.
	DK.poly(c, _pc([[-11, -8], [-25, 10], [-23 + sin(t * 5.0) * 2.0, 31], [-13, 22], [-9, 30], [0, 22], [10, 30], [13, 22], [23 + cos(t * 5.0) * 2.0, 31], [25, 10], [11, -8]]), dark)
	DK.poly(c, _pc([[-23, 23], [-27, 34], [-20, 28]]), Color(cyan.r, cyan.g, cyan.b, 0.35))
	DK.poly(c, _pc([[23, 23], [27, 34], [20, 28]]), Color(cyan.r, cyan.g, cyan.b, 0.35))
	# Тело.
	DK.poly(c, _pc([[-10, -6], [10, -6], [14, 18], [9, 30], [0, 25], [-9, 30], [-14, 18]]), violet)
	DK.poly(c, _pc([[-5, -4], [5, -4], [7, 19], [0, 26], [-7, 19]]), Color("#2c1b58"))
	DK.line(c, Vector2(-12, 18), Vector2(0, 24), cyan, 2.0)
	DK.line(c, Vector2(12, 18), Vector2(0, 24), cyan, 2.0)
	DK.line(c, Vector2(-9, 7), Vector2(9, 7), lilac, 2.2)
	# Шарф.
	DK.poly(c, _pc([[-11, -7], [11, -7], [17 + sin(t * 5.5) * 3.0, 2], [9, 2], [0, 0], [-9, 2], [-19 + cos(t * 5.0) * 3.0, 5], [-13, -1]]), Color("#2fb9dd"))
	DK.line(c, Vector2(-12, -2), Vector2(-22 + sin(t * 5.0) * 4.0, 4), cyan, 2.2)
	# Голова в капюшоне.
	DK.poly(c, _pc([[-13, -14], [-18, -30], [-7, -36], [0, -33], [7, -36], [18, -30], [13, -14], [8, -8], [-8, -8]]), Color("#2d1c5c"))
	DK.poly(c, _pc([[-15, -28], [-25, -40], [-10, -35]]), Color("#3a2470"))
	DK.poly(c, _pc([[15, -28], [25, -40], [10, -35]]), Color("#3a2470"))
	# Лицо-тень.
	c.draw_circle(Vector2(0, -21), 8.8, Color("#0d0820"))
	DK.poly(c, _pc([[-11, -24], [-6, -34], [0, -28], [6, -34], [11, -24], [5, -27], [0, -25], [-5, -27]]), Color("#4a2d90"))
	# Глаза.
	DK.poly(c, _pc([[-7.5, -21], [-2, -23], [-3, -19.2]]), cyan)
	DK.poly(c, _pc([[7.5, -21], [2, -23], [3, -19.2]]), cyan)
	c.draw_circle(Vector2(-4.5, -21), 1.1, Color.WHITE)
	c.draw_circle(Vector2(4.5, -21), 1.1, Color.WHITE)
	# Клинки.
	_draw_dagger(c, Vector2(20, 4), -0.28 + sin(t * 2.5) * 0.05, violet, cyan)
	_draw_dagger(c, Vector2(-20, 4), PI + 0.28 - sin(t * 2.5) * 0.05, violet, cyan)
	c.draw_circle(Vector2(19, 4), 3.4, Color("#1a1136"))
	c.draw_circle(Vector2(-19, 4), 3.4, Color("#1a1136"))

static func _draw_dagger(c: CanvasItem, origin: Vector2, ang: float, hilt: Color, blade: Color) -> void:
	var d := Vector2(cos(ang), sin(ang))
	var n := Vector2(-d.y, d.x)
	DK.line(c, origin - d * 6.0, origin + d * 8.0, hilt, 4.0)
	DK.poly(c, PackedVector2Array([origin + d * 8.0 + n * 4.0, origin + d * 33.0, origin + d * 8.0 - n * 4.0, origin + d * 5.0]), Color("#e6fbff"))
	DK.poly(c, PackedVector2Array([origin + d * 9.0, origin + d * 31.0, origin + d * 5.5]), blade)
