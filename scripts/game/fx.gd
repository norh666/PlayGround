class_name Fx
extends Node2D
## Визуальные эффекты: кольца, взрывы, молнии, телеграфы, порталы, следы рывка.
## Пул объектов; параметры задаются из Game перед показом.

var kind: String = "ring"
var color: Color = Color("#4de8ff")
var accent: Color = Color("#ffffff")
var life: float = 0.3
var max_life: float = 0.3
var radius: float = 20.0
var radius2: float = 80.0
var width: float = 4.0
var angle: float = 0.0
var length: float = 0.0
var points: PackedVector2Array = PackedVector2Array()
var seed_val: float = 0.0
var count: int = 10
var speed: float = 200.0
var telegraph: bool = true

func begin(p_kind: String, pos: Vector2) -> void:
	kind = p_kind
	position = pos
	color = Color("#4de8ff")
	accent = Color.WHITE
	life = 0.3
	max_life = 0.3
	radius = 20.0
	radius2 = 80.0
	width = 4.0
	angle = 0.0
	rotation = 0.0
	length = 0.0
	points = PackedVector2Array()
	seed_val = randf() * TAU
	count = 10
	speed = 200.0
	telegraph = true
	scale = Vector2.ONE
	modulate = Color.WHITE
	visible = true
	set_process(false)
	set_physics_process(false)

func _draw() -> void:
	match kind:
		"ring":
			_draw_ring()
		"nova":
			_draw_nova()
		"burst":
			_draw_burst()
		"hit":
			_draw_hit()
		"lightning":
			_draw_lightning()
		"meteor_warn":
			_draw_meteor_warn()
		"explosion":
			_draw_explosion()
		"boss_corridor":
			_draw_corridor(true)
		"corridor_burn":
			_draw_corridor(false)
		"dash_trail":
			_draw_dash_trail()
		"portal":
			_draw_portal()
		"levelup_beam":
			_draw_levelup_beam()

func _draw_ring() -> void:
	var p := clampf(1.0 - life / maxf(0.001, max_life), 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - p, 2.2)
	var r := lerpf(radius, radius2, eased)
	var a := 1.0 - p
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(color.r, color.g, color.b, a * 0.22), width * 2.4, true)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(color.r, color.g, color.b, a), width, true)
	draw_arc(Vector2.ZERO, maxf(1.0, r * 0.82), 0.0, TAU, 32, Color(accent.r, accent.g, accent.b, a * 0.35), maxf(1.0, width * 0.45), true)

func _draw_nova() -> void:
	var fade := clampf(life / maxf(0.001, max_life), 0.0, 1.0)
	var a := 0.35 + 0.65 * fade
	draw_circle(Vector2.ZERO, radius, Color(color.r, color.g, color.b, 0.045 * fade))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 56, Color(color.r, color.g, color.b, 0.20 * a), width * 3.0, true)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 56, Color(color.r, color.g, color.b, 0.95 * a), width, true)
	draw_arc(Vector2.ZERO, maxf(1.0, radius - width * 0.55), 0.0, TAU, 56, Color(accent.r, accent.g, accent.b, 0.85 * a), maxf(1.5, width * 0.36), true)
	if radius > width * 2.0:
		draw_arc(Vector2.ZERO, radius - width * 1.5, 0.0, TAU, 48, Color(accent.r, accent.g, accent.b, 0.22 * a), width * 0.5, true)

func _draw_burst() -> void:
	var p := clampf(1.0 - life / maxf(0.001, max_life), 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - p, 2.4)
	var a := 1.0 - p
	var base := radius + speed * eased
	for k in count:
		var ang := seed_val + float(k) * TAU / float(count) + sin(float(k) * 3.7) * 0.18
		var dv := Vector2(cos(ang), sin(ang))
		var r0 := base * (0.45 + 0.2 * sin(float(k) * 1.9))
		var r1 := base * (0.9 + 0.25 * cos(float(k) * 2.3))
		var w := maxf(1.2, width * (0.55 + 0.45 * a))
		draw_line(dv * r0, dv * r1, Color(color.r, color.g, color.b, a * 0.32), w * 2.2, true)
		draw_line(dv * r0, dv * r1, Color(color.r, color.g, color.b, a), w, true)
		draw_circle(dv * r1, w * 0.75, Color(accent.r, accent.g, accent.b, a))
	if p < 0.35:
		draw_circle(Vector2.ZERO, radius * 0.8 * (1.0 - p * 2.0), Color(accent.r, accent.g, accent.b, 0.45 * (1.0 - p * 2.8)))

func _draw_hit() -> void:
	var p := clampf(1.0 - life / maxf(0.001, max_life), 0.0, 1.0)
	var a := 1.0 - p
	var r := radius * (0.6 + 0.7 * p)
	DK.poly(self, DK.star_points(Vector2.ZERO, r * 2.0, r * 0.42, 4, seed_val + p * 1.2), Color(accent.r, accent.g, accent.b, a * 0.85))
	DK.poly(self, DK.star_points(Vector2.ZERO, r * 1.2, r * 0.3, 4, seed_val + 0.6 + p * 1.2), Color(color.r, color.g, color.b, a))
	draw_circle(Vector2.ZERO, r * 0.32, Color(1, 1, 1, a * 0.9))

func _draw_lightning() -> void:
	if points.size() < 2:
		return
	var a := clampf(life / maxf(0.001, max_life), 0.0, 1.0)
	draw_polyline(points, Color(color.r, color.g, color.b, a * 0.22), width * 4.0, true)
	draw_polyline(points, Color(color.r, color.g, color.b, a * 0.65), width * 2.0, true)
	draw_polyline(points, Color(1, 1, 1, a), width, true)
	# Маленькие вспышки в узлах.
	for i in range(0, points.size(), 5):
		draw_circle(points[i], width * 1.6, Color(color.r, color.g, color.b, a * 0.4))

func _draw_meteor_warn() -> void:
	var p := clampf(1.0 - life / maxf(0.001, max_life), 0.0, 1.0)
	var r := radius
	var pulse := 0.5 + 0.5 * sin(p * 22.0)
	draw_circle(Vector2.ZERO, r, Color(color.r, color.g, color.b, 0.07 + 0.06 * pulse))
	draw_circle(Vector2.ZERO, r * clampf(1.0 - p, 0.0, 1.0), Color(accent.r, accent.g, accent.b, 0.10 + 0.12 * p))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(color.r, color.g, color.b, 0.55 + 0.4 * pulse), 2.6, true)
	draw_arc(Vector2.ZERO, r * 0.94, 0.0, TAU, 36, Color(accent.r, accent.g, accent.b, 0.35), 1.4, true)
	# Вращающиеся штрихи телеграфа.
	for k in 4:
		var a := seed_val + p * 2.2 + float(k) * PI * 0.5
		draw_arc(Vector2.ZERO, r - 7.0, a, a + 0.5, 8, Color(accent.r, accent.g, accent.b, 0.9), 3.0, true)
	# Прицел.
	DK.line(self, Vector2(-r * 0.28, 0), Vector2(r * 0.28, 0), Color(accent.r, accent.g, accent.b, 0.6), 1.6)
	DK.line(self, Vector2(0, -r * 0.28), Vector2(0, r * 0.28), Color(accent.r, accent.g, accent.b, 0.6), 1.6)
	draw_circle(Vector2.ZERO, 3.0 + 2.0 * pulse, Color(1, 1, 1, 0.75))
	# Падающий метеор: смещается к центру по мере приближения.
	var k2 := 1.0 - p
	var fall_pos := Vector2(r * 0.9, -r * 1.9) * k2
	if p > 0.08:
		var dirv := Vector2(-0.42, 0.9).normalized()
		var tail_start := fall_pos - dirv * (r * 0.85)
		draw_line(tail_start, fall_pos, Color(color.r, color.g, color.b, 0.5), 6.0, true)
		draw_line(tail_start + dirv * r * 0.25, fall_pos, Color(accent.r, accent.g, accent.b, 0.85), 3.0, true)
		draw_circle(fall_pos, 8.0, color)
		draw_circle(fall_pos - dirv * 2.0, 4.5, Color("#fff6cf"))

func _draw_explosion() -> void:
	var p := clampf(1.0 - life / maxf(0.001, max_life), 0.0, 1.0)
	var a := 1.0 - p
	var r := radius * (0.35 + 0.65 * (1.0 - pow(1.0 - p, 2.2)))
	draw_circle(Vector2.ZERO, r, Color(color.r, color.g, color.b, 0.16 * a))
	draw_circle(Vector2.ZERO, r * 0.55, Color(accent.r, accent.g, accent.b, 0.22 * a))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 44, Color(color.r, color.g, color.b, a * 0.95), 6.0 * a + 1.5, true)
	draw_arc(Vector2.ZERO, r * 1.12, 0.0, TAU, 44, Color(accent.r, accent.g, accent.b, a * 0.5), 3.0 * a + 1.0, true)
	if p < 0.45:
		draw_circle(Vector2.ZERO, r * (0.9 - p * 1.6), Color(1.0, 0.95, 0.82, (0.45 - p) * 1.7))
	for k in 12:
		var ang := seed_val + float(k) * TAU / 12.0
		var dv := Vector2(cos(ang), sin(ang))
		var r0 := r * (0.72 + 0.12 * sin(float(k) * 2.1))
		var r1 := r * (1.08 + 0.16 * cos(float(k) * 1.7))
		draw_line(dv * r0, dv * r1, Color(accent.r, accent.g, accent.b, a), 3.0, true)

func _draw_corridor(is_telegraph: bool) -> void:
	if is_telegraph:
		var p := clampf(1.0 - life / maxf(0.001, max_life), 0.0, 1.0)
		var half_w := width * 0.5
		var pulse := 0.55 + 0.45 * sin(p * 26.0)
		# Заливка.
		draw_rect(Rect2(0, -half_w, length, width), Color(color.r, color.g, color.b, 0.11 + 0.07 * pulse))
		draw_rect(Rect2(0, -half_w * 0.55, length, width * 0.55), Color(accent.r, accent.g, accent.b, 0.06 + 0.06 * p))
		# Границы.
		DK.line(self, Vector2(0, -half_w), Vector2(length, -half_w), Color(color.r, color.g, color.b, 0.9), 3.0)
		DK.line(self, Vector2(0, half_w), Vector2(length, half_w), Color(color.r, color.g, color.b, 0.9), 3.0)
		draw_rect(Rect2(0, -half_w, length, width), Color(color.r, color.g, color.b, 0.5), false, 2.0)
		# Шевроны, бегущие к цели.
		for k in 5:
			var cx := fmod(float(k) * (length / 5.0) + p * (length / 5.0), length)
			var x0 := cx
			var x1 := minf(length, cx + 26.0)
			DK.line(self, Vector2(x0, -half_w + 12.0), Vector2(x1, 0), Color(accent.r, accent.g, accent.b, 0.55), 2.4)
			DK.line(self, Vector2(x0, half_w - 12.0), Vector2(x1, 0), Color(accent.r, accent.g, accent.b, 0.55), 2.4)
		# Стартовая вспышка.
		draw_circle(Vector2.ZERO, half_w * 0.9, Color(color.r, color.g, color.b, 0.18 + 0.15 * pulse))
		draw_arc(Vector2.ZERO, half_w * 0.9, 0.0, TAU, 28, Color(accent.r, accent.g, accent.b, 0.8), 3.0, true)
	else:
		var p := clampf(1.0 - life / maxf(0.001, max_life), 0.0, 1.0)
		var a := 1.0 - p
		var half_w := width * 0.5 * (0.5 + 0.5 * a)
		draw_rect(Rect2(0, -half_w, length, half_w * 2.0), Color(color.r, color.g, color.b, 0.20 * a))
		draw_rect(Rect2(length * 0.1, -half_w * 0.35, length * 0.8, half_w * 0.7), Color(accent.r, accent.g, accent.b, 0.35 * a))
		DK.line(self, Vector2(0, -half_w), Vector2(length, -half_w), Color(accent.r, accent.g, accent.b, a), 4.0)
		DK.line(self, Vector2(0, half_w), Vector2(length, half_w), Color(accent.r, accent.g, accent.b, a), 4.0)
		for k in 7:
			var yy := -half_w + (float(k) / 6.0) * half_w * 2.0
			var x0 := length * (0.15 + 0.12 * fmod(float(k) * 0.37 + p, 1.0))
			DK.line(self, Vector2(x0, yy), Vector2(length, yy), Color(1, 1, 1, a * 0.45), 1.6)

func _draw_dash_trail() -> void:
	var p := clampf(1.0 - life / maxf(0.001, max_life), 0.0, 1.0)
	var a := 1.0 - p
	# Локально +X — направление рывка; след тянется назад.
	draw_set_transform(Vector2.ZERO, angle, Vector2.ONE)
	var l := length * (0.7 + 0.5 * p)
	var pts := PackedVector2Array([Vector2(0, -13.0 * a), Vector2(-l, -4.0 * a), Vector2(-l, 4.0 * a), Vector2(0, 13.0 * a)])
	DK.poly(self, pts, Color(color.r, color.g, color.b, 0.35 * a))
	for k in 3:
		var yy := (float(k) - 1.0) * 9.0
		draw_line(Vector2(-l * (0.5 + 0.15 * k), yy), Vector2(4.0, yy * 0.4), Color(1, 1, 1, 0.5 * a), 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_portal() -> void:
	var p := clampf(1.0 - life / maxf(0.001, max_life), 0.0, 1.0)
	var a := sin(p * PI)
	var r := radius * (0.4 + 0.6 * p)
	for i in 3:
		draw_circle(Vector2.ZERO, r * (1.5 - i * 0.25), Color(color.r, color.g, color.b, (0.06 + i * 0.04) * a))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(color.r, color.g, color.b, 0.9 * a), 4.0, true)
	draw_arc(Vector2.ZERO, r * 0.72, p * 6.0, p * 6.0 + PI * 1.4, 24, Color(accent.r, accent.g, accent.b, 0.9 * a), 3.0, true)
	draw_arc(Vector2.ZERO, r * 0.45, -p * 8.0, -p * 8.0 + PI * 1.2, 20, Color(1, 1, 1, 0.7 * a), 2.2, true)
	for k in 6:
		var ang := float(k) * TAU / 6.0 + p * 3.0
		var dv := Vector2(cos(ang), sin(ang))
		DK.poly(self, PackedVector2Array([dv * r * 1.08, dv.rotated(0.16) * r * 0.86, dv.rotated(-0.16) * r * 0.86]), Color(accent.r, accent.g, accent.b, a))
	draw_circle(Vector2.ZERO, r * 0.2, Color(1, 1, 1, a * 0.75))

func _draw_levelup_beam() -> void:
	var p := clampf(1.0 - life / maxf(0.001, max_life), 0.0, 1.0)
	var a := sin(p * PI)
	var h := 260.0 * (0.35 + 0.65 * p)
	var w := 34.0 * (1.0 - p * 0.5)
	# Столб света.
	DK.poly(self, PackedVector2Array([Vector2(-w, 22), Vector2(-w * 0.45, -h), Vector2(w * 0.45, -h), Vector2(w, 22)]), Color(color.r, color.g, color.b, 0.22 * a))
	DK.poly(self, PackedVector2Array([Vector2(-w * 0.42, 22), Vector2(-w * 0.16, -h), Vector2(w * 0.16, -h), Vector2(w * 0.42, 22)]), Color(1, 1, 1, 0.35 * a))
	draw_arc(Vector2.ZERO, 34.0 + p * 90.0, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, a * 0.9), 5.0, true)
	draw_arc(Vector2.ZERO, 52.0 + p * 150.0, 0.0, TAU, 44, Color(color.r, color.g, color.b, a * 0.55), 3.0, true)
	for k in 8:
		var ang := float(k) * TAU / 8.0 + seed_val
		var rr := 30.0 + p * 110.0 + (k % 3) * 16.0
		var pos := Vector2(cos(ang) * rr * 0.8, sin(ang) * rr * 0.5 - p * 120.0 - (k % 2) * 30.0)
		DK.poly(self, DK.star_points(pos, 8.0 * (1.0 - p * 0.4), 3.0, 4, p * 2.0 + k), Color(accent.r, accent.g, accent.b, a))
