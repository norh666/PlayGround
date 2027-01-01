class_name Projectile
extends Node2D
## Снаряд (игрока или врага). Логика полёта и столкновений — в Game.

var kind: String = "star"        # star, ice, void, enemy, boss
var vel: Vector2 = Vector2.ZERO
var dir: Vector2 = Vector2.RIGHT
var speed: float = 600.0
var damage: float = 10.0
var radius: float = 6.0
var pierce_left: int = 0
var hit_set: Dictionary = {}
var life: float = 3.0
var max_life: float = 3.0
var homing: float = 0.0
var target: Enemy = null
var origin: Vector2 = Vector2.ZERO
var range_max: float = 300.0
var traveled: float = 0.0
var state: String = "out"        # out / back (для серпа)
var spin: float = 0.0
var spin_speed: float = 8.0
var color: Color = Color("#4de8ff")
var accent: Color = Color("#a978ff")
var slow_factor: float = 0.5
var slow_duration: float = 1.6
var dead: bool = false
var boomerang_done: bool = false
var spin_angle: float = 0.0
var is_boss_bullet: bool = false
var wobble: float = 0.0
var hostile: bool = false

func launch(p_kind: String, p_pos: Vector2, p_dir: Vector2, p_damage: float, p_speed: float, p_life: float, p_radius: float, p_pierce: int, p_color: Color, p_accent: Color) -> void:
	kind = p_kind
	position = p_pos
	dir = p_dir.normalized() if p_dir.length_squared() > 0.0001 else Vector2.RIGHT
	speed = p_speed
	vel = dir * speed
	damage = p_damage
	life = p_life
	max_life = p_life
	radius = p_radius
	pierce_left = p_pierce
	hit_set = {}
	target = null
	origin = p_pos
	traveled = 0.0
	state = "out"
	homing = 0.0
	range_max = 300.0
	color = p_color
	accent = p_accent
	slow_factor = 0.5
	slow_duration = 1.6
	dead = false
	boomerang_done = false
	spin_angle = randf() * TAU
	spin_speed = 8.0
	is_boss_bullet = false
	hostile = p_kind == "enemy" or p_kind == "boss"
	modulate = Color.WHITE
	visible = true
	rotation = 0.0
	set_process(false)
	set_physics_process(false)
	queue_redraw()

func launch_void(p_pos: Vector2, p_dir: Vector2, p_damage: float, p_speed: float, p_range: float, p_pierce: int, p_color: Color, p_accent: Color) -> void:
	launch("void", p_pos, p_dir, p_damage, p_speed, 6.0, 16.0, p_pierce, p_color, p_accent)
	range_max = p_range
	spin_speed = 11.0

func _draw() -> void:
	match kind:
		"star":
			_draw_star()
		"ice":
			_draw_ice()
		"void":
			_draw_void()
		_:
			_draw_enemy_orb()

func _draw_star() -> void:
	for i in 3:
		draw_circle(Vector2.ZERO, 15.0 - i * 3.0, Color(color.r, color.g, color.b, 0.07 + i * 0.045))
	# Хвост.
	draw_line(Vector2(-14, 0), Vector2(-26, 0), Color(color.r, color.g, color.b, 0.35), 3.0, true)
	draw_line(Vector2(-8, 0), Vector2(-38, 0), Color(color.r, color.g, color.b, 0.18), 1.8, true)
	DK.poly(self, DK.star_points(Vector2.ZERO, 11.0, 3.6, 4, 0.0), Color("#e6fbff"))
	DK.poly(self, DK.star_points(Vector2.ZERO, 8.0, 2.8, 4, PI * 0.25), accent)
	draw_circle(Vector2.ZERO, 3.0, Color.WHITE)

func _draw_ice() -> void:
	for i in 3:
		draw_circle(Vector2.ZERO, 15.0 - i * 3.0, Color(color.r, color.g, color.b, 0.07 + i * 0.05))
	# Вытянутый осколок, направленный по +X.
	DK.poly(self, PackedVector2Array([Vector2(15, 0), Vector2(4, 4.4), Vector2(-4, 3.2), Vector2(-9, 0), Vector2(-4, -3.2), Vector2(4, -4.4)]), Color("#d9fbff"))
	DK.poly(self, PackedVector2Array([Vector2(15, 0), Vector2(4, 4.4), Vector2(-1, 0), Vector2(4, -4.4)]), color)
	DK.line(self, Vector2(-9, 0), Vector2(13, 0), Color(1, 1, 1, 0.8), 1.2)
	draw_circle(Vector2(9, 0), 2.0, Color.WHITE)

func _draw_void() -> void:
	for i in 4:
		draw_circle(Vector2.ZERO, 25.0 - i * 4.0, Color(color.r, color.g, color.b, 0.045 + i * 0.028))
	# Полумесяц: внешняя дуга и вырезанная внутренняя.
	var pts := PackedVector2Array()
	for k in 13:
		var a := -1.35 + 2.7 * float(k) / 12.0
		pts.append(Vector2(cos(a), sin(a)) * 18.0)
	for k in 11:
		var a := 1.15 - 2.3 * float(k) / 10.0
		pts.append(Vector2(7.0 + cos(a) * 15.0, sin(a) * 15.0))
	DK.poly(self, pts, color)
	DK.polyline(self, pts, Color(1, 0.82, 1.0, 0.9), 1.6, true)
	var inner := PackedVector2Array()
	for k in 9:
		var a := -1.1 + 2.2 * float(k) / 8.0
		inner.append(Vector2(cos(a), sin(a)) * 15.0 + Vector2(2.5, 0))
	DK.polyline(self, inner, Color(1, 1, 1, 0.75), 2.0)
	draw_circle(Vector2(15.0, 0), 3.0, Color.WHITE)
	draw_circle(Vector2(-13.0, 10.0), 2.2, accent)
	draw_circle(Vector2(-17.0, -6.0), 1.6, accent)

func _draw_enemy_orb() -> void:
	var r := radius
	var c := color
	var a := accent
	for i in 3:
		draw_circle(Vector2.ZERO, r * (2.15 - i * 0.3), Color(c.r, c.g, c.b, 0.08 + i * 0.055))
	if is_boss_bullet:
		# Вращающаяся корона-шип вокруг ядра.
		for k in 3:
			var ang := spin_angle + float(k) * TAU / 3.0
			var p := Vector2(cos(ang), sin(ang)) * r * 1.25
			DK.poly(self, DK.star_points(p, r * 0.55, r * 0.22, 3, ang + PI * 0.5), Color(a.r, a.g, a.b, 0.9))
	draw_circle(Vector2.ZERO, r, c.darkened(0.45))
	draw_circle(Vector2.ZERO, r * 0.72, c)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 18, Color(1, 1, 1, 0.5), 1.6, true)
	draw_circle(Vector2.ZERO, r * 0.36, a)
	draw_circle(Vector2.ZERO, r * 0.18, Color(1, 1, 1, 0.95))
