class_name Pickup
extends Node2D
## Подбираемые предметы: кристаллы опыта (3 тира), монеты, сердца, магнит, сундуки.

var kind: String = "xp"
var tier: int = 1
var value: float = 1.0
var radius: float = 8.0
var age: float = 0.0
var magnetized: bool = false
var pull_velocity: Vector2 = Vector2.ZERO
var lifetime: float = 55.0
var color: Color = Color("#4de8ff")
var phase: float = 0.0
var dead: bool = false

func setup(p_kind: String, p_value: float, p_tier: int, p_color: Color, p_lifetime: float = 55.0) -> void:
	kind = p_kind
	value = p_value
	tier = p_tier
	color = p_color
	age = 0.0
	magnetized = false
	pull_velocity = Vector2.ZERO
	dead = false
	lifetime = p_lifetime
	phase = randf() * TAU
	match kind:
		"xp":
			radius = [5.0, 7.5, 10.5][clampi(tier - 1, 0, 2)]
		"coin":
			radius = 9.0
		"heart":
			radius = 14.0
		"magnet":
			radius = 15.0
		"chest":
			radius = 22.0
		_:
			radius = 8.0
	rotation = 0.0
	scale = Vector2.ONE
	modulate = Color.WHITE
	visible = true
	set_process(false)
	set_physics_process(false)
	queue_redraw()

func set_look_age(delta: float) -> void:
	age += delta
	# Мигание перед исчезновением.
	if lifetime - age < 7.0 and kind != "chest":
		modulate = Color(1, 1, 1, 0.45 + 0.35 * sin(age * 12.0))

func _draw() -> void:
	var r := radius
	match kind:
		"xp":
			_draw_crystal(r)
		"coin":
			_draw_coin(r)
		"heart":
			_draw_heart(r)
		"magnet":
			_draw_magnet(r)
		"chest":
			_draw_chest(r)

func _draw_crystal(r: float) -> void:
	for i in 3:
		draw_circle(Vector2.ZERO, r * (2.7 - i * 0.4), Color(color.r, color.g, color.b, 0.055 + i * 0.035))
	if tier >= 2:
		# Боковые осколки.
		for sgn in [-1.0, 1.0]:
			var off := Vector2(sgn * r * 0.92, r * 0.2)
			DK.poly(self, PackedVector2Array([off + Vector2(0, -r * 0.75), off + Vector2(r * 0.42, 0), off + Vector2(0, r * 0.65), off + Vector2(-r * 0.42, 0)]), Color(color.r, color.g, color.b, 0.82))
			DK.poly(self, PackedVector2Array([off + Vector2(0, -r * 0.75), off + Vector2(r * 0.42, 0), off + Vector2(0, 0)]), Color(1, 1, 1, 0.55))
	if tier >= 3:
		DK.poly(self, DK.star_points(Vector2.ZERO, r * 1.35, r * 0.55, 4, PI * 0.25), Color(color.r, color.g, color.b, 0.8))
	# Основной кристалл.
	var top := Vector2(0, -r * 1.45)
	var right := Vector2(r * 0.82, -r * 0.2)
	var bottom := Vector2(0, r * 1.45)
	var left := Vector2(-r * 0.82, -r * 0.2)
	DK.poly(self, PackedVector2Array([top, right, bottom, left]), color)
	DK.poly(self, PackedVector2Array([top, right, Vector2(0, -r * 0.15)]), Color(1, 1, 1, 0.7))
	DK.poly(self, PackedVector2Array([top, left, Vector2(0, -r * 0.15)]), Color(1, 1, 1, 0.35))
	DK.poly(self, PackedVector2Array([Vector2(0, -r * 0.15), right, bottom]), Color(color.r * 0.55, color.g * 0.55, color.b * 0.7, 1.0))
	DK.poly(self, PackedVector2Array([Vector2(0, -r * 0.15), Vector2(0, r * 1.45), left]), Color(color.r * 0.72, color.g * 0.72, color.b * 0.86, 1.0))
	DK.line(self, top, bottom, Color(1, 1, 1, 0.5), 1.0)
	draw_circle(Vector2(-r * 0.3, -r * 0.5), r * 0.14, Color(1, 1, 1, 0.9))

func _draw_coin(r: float) -> void:
	for i in 3:
		draw_circle(Vector2.ZERO, r * (2.3 - i * 0.35), Color(1.0, 0.82, 0.32, 0.055 + i * 0.035))
	draw_circle(Vector2.ZERO, r, Color("#ffd45c"))
	draw_circle(Vector2.ZERO, r * 0.78, Color("#ffb52e"))
	draw_arc(Vector2.ZERO, r * 0.64, 0, TAU, 20, Color("#fff0a8"), 1.8, true)
	DK.poly(self, DK.star_points(Vector2.ZERO, r * 0.46, r * 0.2, 4, 0.0), Color("#fff6d6"))
	draw_circle(Vector2(-r * 0.32, -r * 0.42), r * 0.14, Color(1, 1, 1, 0.8))

func _draw_heart(r: float) -> void:
	for i in 3:
		draw_circle(Vector2.ZERO, r * (2.1 - i * 0.35), Color(1.0, 0.36, 0.56, 0.06 + i * 0.04))
	draw_circle(Vector2(-r * 0.42, -r * 0.25), r * 0.52, Color("#ff5d8f"))
	draw_circle(Vector2(r * 0.42, -r * 0.25), r * 0.52, Color("#ff5d8f"))
	DK.poly(self, PackedVector2Array([Vector2(-r * 0.92, 0.0), Vector2(0, r * 1.05), Vector2(r * 0.92, 0.0), Vector2(r * 0.5, -r * 0.06), Vector2(0, r * 0.22), Vector2(-r * 0.5, -r * 0.06)]), Color("#ff5d8f"))
	draw_circle(Vector2(-r * 0.45, -r * 0.32), r * 0.19, Color(1, 1, 1, 0.75))
	# Крестик healing.
	draw_rect(Rect2(-r * 0.13, -r * 0.08, r * 0.26, r * 0.56), Color(1, 1, 1, 0.9))
	draw_rect(Rect2(-r * 0.28, r * 0.07, r * 0.56, r * 0.26), Color(1, 1, 1, 0.9))

func _draw_magnet(r: float) -> void:
	for i in 3:
		draw_circle(Vector2.ZERO, r * (2.1 - i * 0.35), Color(0.3, 0.9, 1.0, 0.065 + i * 0.04))
	var cyan := Color("#4de8ff")
	var cream := Color("#f2edff")
	# Дуга магнита.
	draw_arc(Vector2(0, -r * 0.08), r * 0.68, 0.0, PI, 24, cyan, r * 0.34, true)
	draw_rect(Rect2(-r * 0.85, -r * 0.1, r * 0.34, r * 0.66), cyan)
	draw_rect(Rect2(r * 0.51, -r * 0.1, r * 0.34, r * 0.66), cyan)
	draw_rect(Rect2(-r * 0.85, r * 0.36, r * 0.34, r * 0.22), cream)
	draw_rect(Rect2(r * 0.51, r * 0.36, r * 0.34, r * 0.22), cream)
	# Магнитные искры.
	for k in 3:
		var a := phase + float(k) * TAU / 3.0
		var p := Vector2(cos(a), sin(a)) * r * 1.25
		draw_circle(p, 2.0, Color(1, 0.86, 0.4, 0.9))

func _draw_chest(r: float) -> void:
	for i in 4:
		draw_circle(Vector2.ZERO, r * (2.1 - i * 0.28), Color(1.0, 0.82, 0.32, 0.05 + i * 0.03))
	# Сундук.
	DK.gradient_panel(self, Rect2(-r * 0.95, -r * 0.25, r * 1.9, r * 1.25), Color("#ffe680"), Color("#e09a24"), Color("#fff3b0"), int(r * 0.25), 2, 10, Color(1.0, 0.75, 0.25, 0.35))
	# Крышка.
	var lid := PackedVector2Array([Vector2(-r * 0.95, -r * 0.25), Vector2(-r * 0.82, -r * 0.72), Vector2(-r * 0.35, -r * 0.98), Vector2(r * 0.35, -r * 0.98), Vector2(r * 0.82, -r * 0.72), Vector2(r * 0.95, -r * 0.25)])
	DK.poly(self, lid, Color("#ffd45c"))
	DK.polyline(self, lid, Color("#fff3b0"), 2.2, true)
	DK.line(self, Vector2(-r * 0.35, -r * 0.96), Vector2(-r * 0.35, -r * 0.25), Color("#b87412"), 2.4)
	DK.line(self, Vector2(r * 0.35, -r * 0.96), Vector2(r * 0.35, -r * 0.25), Color("#b87412"), 2.4)
	DK.line(self, Vector2(-r * 0.95, -r * 0.25), Vector2(r * 0.95, -r * 0.25), Color("#b87412"), 3.0)
	# Замок.
	DK.panel(self, Rect2(-r * 0.24, -r * 0.24, r * 0.48, r * 0.52), Color("#fff3b0"), Color("#b87412"), int(r * 0.12), 2)
	draw_circle(Vector2(0, r * 0.05), r * 0.1, Color("#6a3a08"))
	# Звёздочки.
	DK.poly(self, DK.star_points(Vector2(-r * 1.2, -r * 0.9), r * 0.2, r * 0.07, 4), Color("#fff3b0"))
	DK.poly(self, DK.star_points(Vector2(r * 1.15, -r * 1.05), r * 0.16, r * 0.06, 4), Color("#fff3b0"))
