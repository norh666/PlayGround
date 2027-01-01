class_name Enemy
extends Node2D
## Враг (обычный, элита или босс). Визуал рисуется кодом, логика — в Game.
## Узел переиспользуется через ObjectPool, поэтому не хранит ссылок на мир.

# Идентификация и параметры
var uid: int = 0
var type_id: String = "flame"
var display_name: String = "Огонёк"
var cfg: Dictionary = {}
var is_elite: bool = false
var is_boss: bool = false
var boss_index: int = -1
var shape: String = "flame"
var behavior: String = "chase"

# Боевые характеристики
var hp: float = 1.0
var max_hp: float = 1.0
var speed: float = 80.0
var damage: float = 8.0
var radius: float = 15.0
var xp_value: float = 1.0
var gold_chance: float = 0.05
var gold_value: int = 1
var knockback_res: float = 0.0

# Состояния
var slow_t: float = 0.0
var slow_factor: float = 1.0
var hit_flash: float = 0.0
var touch_cd: float = 0.0
var orb_cd: float = 0.0
var sep_push: Vector2 = Vector2.ZERO
var knock_vel: Vector2 = Vector2.ZERO
var anim_t: float = 0.0
var facing_angle: float = 0.0
var zigzag_amp: float = 0.85
var zigzag_freq: float = 6.5
var zig_phase: float = 0.0
var dead: bool = false

# Визуал
var color: Color = Color("#ff8a4d")
var accent: Color = Color("#ffe08a")
var elite_phase: float = 0.0

# Босс
var boss_radial_t: float = 0.0
var boss_summon_t: float = 0.0
var boss_dash_t: float = 0.0
var boss_spiral_t: float = 0.0
var boss_spiral_fire_t: float = 0.0
var boss_spiral_left: float = 0.0
var boss_spiral_angle: float = 0.0
var boss_telegraph_t: float = 0.0
var boss_telegraph_time: float = 0.0
var boss_telegraph_dir: Vector2 = Vector2.RIGHT
var boss_telegraph_len: float = 0.0
var boss_telegraph_width: float = 0.0
var boss_dash_left: float = 0.0
var boss_dash_dir: Vector2 = Vector2.RIGHT
var boss_dash_speed: float = 0.0
var boss_dashing: bool = false
var boss_enraged: bool = false
var boss_dash_hit: bool = false

func setup_normal(p_cfg: Dictionary, run_time: float, diff: Dictionary, p_elite: bool, p_uid: int, scale_cfg: Dictionary) -> void:
	cfg = p_cfg
	uid = p_uid
	type_id = str(cfg.get("id", "flame"))
	display_name = str(cfg.get("name", "Враг"))
	shape = str(cfg.get("shape", type_id))
	behavior = str(cfg.get("behavior", "chase"))
	is_elite = p_elite
	is_boss = false
	boss_index = -1
	dead = false
	var minutes := run_time / 60.0
	var hp_grow := 1.0 + maxf(0.0, minutes) * float(scale_cfg.get("hp_per_min", 0.22))
	var dmg_grow := 1.0 + maxf(0.0, minutes) * float(scale_cfg.get("damage_per_min", 0.09))
	var spd_grow := 1.0 + minf(float(scale_cfg.get("speed_cap", 0.35)), maxf(0.0, minutes) * float(scale_cfg.get("speed_per_min", 0.012)))
	max_hp = float(cfg.get("hp", 10.0)) * hp_grow * float(diff.get("hp_mult", 1.0))
	speed = float(cfg.get("speed", 80.0)) * spd_grow
	damage = float(cfg.get("damage", 8.0)) * dmg_grow * float(diff.get("damage_mult", 1.0))
	radius = float(cfg.get("radius", 15.0))
	xp_value = float(cfg.get("xp", 1.0))
	gold_chance = float(cfg.get("gold_chance", 0.05))
	gold_value = int(cfg.get("gold", 1))
	color = Color(str(cfg.get("color", "#ff8a4d")))
	accent = Color(str(cfg.get("accent", "#ffe08a")))
	knockback_res = float(cfg.get("knockback_res", 0.0))
	zigzag_amp = float(cfg.get("zigzag_amp", 0.85))
	zigzag_freq = float(cfg.get("zigzag_freq", 6.5))
	elite_phase = randf() * TAU
	zig_phase = randf() * TAU
	if p_elite:
		var el: Dictionary = GameData.game.get("director", {}).get("elite", {})
		max_hp *= float(el.get("hp_mult", 6.0))
		radius *= float(el.get("radius_mult", 1.35))
		damage *= float(el.get("damage_mult", 1.3))
		xp_value *= float(el.get("xp_mult", 8.0))
		gold_value = int(round(float(gold_value) * float(el.get("gold_mult", 5.0))))
		gold_chance = 1.0
		display_name = "Элита · " + display_name
	hp = max_hp
	slow_t = 0.0
	slow_factor = 1.0
	hit_flash = 0.0
	touch_cd = 0.0
	orb_cd = 0.0
	sep_push = Vector2.ZERO
	knock_vel = Vector2.ZERO
	anim_t = 0.0
	facing_angle = 0.0
	rotation = 0.0
	modulate = Color.WHITE
	visible = true
	set_process(false)
	set_physics_process(false)
	queue_redraw()

func setup_boss(p_cfg: Dictionary, p_index: int, diff: Dictionary) -> void:
	cfg = p_cfg
	uid = 100000 + p_index
	type_id = str(cfg.get("id", "boss"))
	display_name = str(cfg.get("name", "Босс"))
	shape = str(cfg.get("shape", "guardian"))
	behavior = "boss"
	is_elite = false
	is_boss = true
	boss_index = p_index
	dead = false
	max_hp = float(cfg.get("hp", 3000.0)) * float(diff.get("hp_mult", 1.0))
	hp = max_hp
	speed = float(cfg.get("speed", 70.0))
	damage = float(cfg.get("damage", 20.0)) * float(diff.get("damage_mult", 1.0))
	radius = float(cfg.get("radius", 60.0))
	xp_value = float(cfg.get("xp", 80.0))
	gold_value = int(cfg.get("gold", 50))
	gold_chance = 1.0
	color = Color(str(cfg.get("color", "#9b6dff")))
	accent = Color(str(cfg.get("accent", "#ff4dd2")))
	knockback_res = 1.0
	slow_t = 0.0
	slow_factor = 1.0
	hit_flash = 0.0
	touch_cd = 0.0
	orb_cd = 0.0
	sep_push = Vector2.ZERO
	knock_vel = Vector2.ZERO
	anim_t = 0.0
	facing_angle = 0.0
	rotation = 0.0
	modulate = Color.WHITE
	visible = true
	# Таймеры способностей (первый залп — с небольшой задержкой).
	boss_radial_t = 2.2
	boss_summon_t = 3.6
	boss_dash_t = 5.2
	boss_spiral_t = float(cfg.get("spiral_cd", 10.0)) * 0.8
	boss_spiral_fire_t = 0.0
	boss_spiral_left = 0.0
	boss_spiral_angle = randf() * TAU
	boss_telegraph_t = 0.0
	boss_telegraph_time = 0.0
	boss_dash_left = 0.0
	boss_dashing = false
	boss_enraged = false
	boss_dash_hit = false
	set_process(false)
	set_physics_process(false)
	queue_redraw()

func is_boss_dashing() -> bool:
	return is_boss and boss_dashing

func is_slowed() -> bool:
	return slow_t > 0.0 and slow_factor < 1.0

# ---------------------------------------------------------------------------
# Отрисовка
# ---------------------------------------------------------------------------
func _draw() -> void:
	# Тень (круг симметричен, поэтому не зависит от поворота тела).
	draw_set_transform(Vector2(0, radius * 0.82), 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, radius * 0.95, Color(0.01, 0.0, 0.04, 0.42))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if is_boss:
		_draw_boss()
		return
	# Мягкое свечение вокруг врага.
	for i in 3:
		draw_circle(Vector2.ZERO, radius * (1.65 - i * 0.18), Color(color.r, color.g, color.b, 0.055 + i * 0.025))
	match shape:
		"mouse":
			_draw_mouse()
		"shade":
			_draw_shade()
		"devourer":
			_draw_devourer()
		_:
			_draw_flame()
	if is_elite:
		_draw_elite_ring()

func _draw_flame() -> void:
	var r := radius
	var pts := PackedVector2Array([
		Vector2(0, -r * 1.45), Vector2(r * 0.34, -r * 0.72), Vector2(r * 0.65, -r * 0.28),
		Vector2(r * 0.92, r * 0.22), Vector2(r * 0.62, r * 0.8), Vector2(0, r),
		Vector2(-r * 0.62, r * 0.8), Vector2(-r * 0.92, r * 0.22), Vector2(-r * 0.62, -r * 0.3),
		Vector2(-r * 0.3, -r * 0.75)
	])
	DK.poly(self, pts, color)
	DK.poly(self, PackedVector2Array([
		Vector2(0, -r * 0.95), Vector2(r * 0.34, -r * 0.2), Vector2(r * 0.46, r * 0.32),
		Vector2(0, r * 0.76), Vector2(-r * 0.46, r * 0.32), Vector2(-r * 0.32, -r * 0.2)
	]), Color(accent.r, accent.g, accent.b, 0.92))
	draw_circle(Vector2(0, r * 0.34), r * 0.28, Color(1.0, 0.98, 0.82, 0.9))
	# Глазки-угольки.
	draw_circle(Vector2(-r * 0.28, -r * 0.02), r * 0.16, Color("#2a1030"))
	draw_circle(Vector2(r * 0.28, -r * 0.02), r * 0.16, Color("#2a1030"))
	draw_circle(Vector2(-r * 0.24, -r * 0.07), r * 0.05, Color("#fff3c4"))
	draw_circle(Vector2(r * 0.32, -r * 0.07), r * 0.05, Color("#fff3c4"))
	# Искры.
	draw_circle(Vector2(-r * 0.95, -r * 0.85), r * 0.1, Color(accent.r, accent.g, accent.b, 0.8))
	draw_circle(Vector2(r * 0.85, -r * 1.0), r * 0.07, Color(accent.r, accent.g, accent.b, 0.7))

func _draw_mouse() -> void:
	var r := radius
	draw_set_transform(Vector2.ZERO, facing_angle, Vector2.ONE)
	# Хвост.
	var tail := PackedVector2Array()
	for k in 5:
		var kx := -r * (0.8 + k * 0.36)
		tail.append(Vector2(kx, sin(float(k) * 1.5 + zig_phase) * r * 0.28 * float(k) * 0.4))
	DK.polyline(self, tail, Color(accent.r, accent.g, accent.b, 0.85), maxf(1.8, r * 0.16))
	# Уши.
	draw_circle(Vector2(-r * 0.5, -r * 0.72), r * 0.44, color)
	draw_circle(Vector2(-r * 0.06, -r * 0.9), r * 0.42, color)
	draw_circle(Vector2(-r * 0.5, -r * 0.72), r * 0.24, Color(accent.r, accent.g, accent.b, 0.75))
	draw_circle(Vector2(-r * 0.06, -r * 0.9), r * 0.23, Color(accent.r, accent.g, accent.b, 0.75))
	# Тело.
	draw_circle(Vector2(-r * 0.22, 0), r * 0.86, color)
	draw_circle(Vector2(r * 0.48, r * 0.05), r * 0.62, color.lightened(0.1))
	draw_circle(Vector2(-r * 0.3, r * 0.26), r * 0.55, Color(color.r * 0.72, color.g * 0.72, color.b * 0.82, 1.0))
	# Глаз.
	draw_circle(Vector2(r * 0.62, -r * 0.08), r * 0.19, Color("#ff3b5c"))
	draw_circle(Vector2(r * 0.67, -r * 0.14), r * 0.07, Color(1, 1, 1, 0.9))
	# Усы.
	DK.line(self, Vector2(r * 0.95, r * 0.12), Vector2(r * 1.42, r * 0.0), Color(1, 1, 1, 0.55), 1.2)
	DK.line(self, Vector2(r * 0.94, r * 0.22), Vector2(r * 1.4, r * 0.36), Color(1, 1, 1, 0.55), 1.2)
	# Клык.
	DK.poly(self, PackedVector2Array([Vector2(r * 0.88, r * 0.28), Vector2(r * 1.02, r * 0.62), Vector2(r * 0.76, r * 0.42)]), Color("#fff6fb"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_shade() -> void:
	var r := radius
	# Рваный плащ.
	var pts := PackedVector2Array([
		Vector2(0, -r * 1.1), Vector2(r * 0.72, -r * 0.62), Vector2(r * 0.98, r * 0.1),
		Vector2(r * 0.82, r * 0.78), Vector2(r * 0.56, r * 0.58), Vector2(r * 0.48, r * 1.15),
		Vector2(r * 0.18, r * 0.78), Vector2(0, r * 1.2), Vector2(-r * 0.2, r * 0.78),
		Vector2(-r * 0.5, r * 1.15), Vector2(-r * 0.58, r * 0.58), Vector2(-r * 0.84, r * 0.78),
		Vector2(-r * 0.98, r * 0.1), Vector2(-r * 0.72, -r * 0.62)
	])
	DK.poly(self, pts, color)
	DK.poly(self, PackedVector2Array([
		Vector2(0, -r * 0.82), Vector2(r * 0.5, -r * 0.36), Vector2(r * 0.56, r * 0.28),
		Vector2(r * 0.22, r * 0.66), Vector2(0, r * 0.38), Vector2(-r * 0.22, r * 0.66),
		Vector2(-r * 0.56, r * 0.28), Vector2(-r * 0.5, -r * 0.36)
	]), Color("#160c36"))
	# Глаза.
	DK.poly(self, PackedVector2Array([Vector2(-r * 0.44, -r * 0.06), Vector2(-r * 0.12, -r * 0.18), Vector2(-r * 0.16, r * 0.12)]), Color("#d9fbff"))
	DK.poly(self, PackedVector2Array([Vector2(r * 0.44, -r * 0.06), Vector2(r * 0.12, -r * 0.18), Vector2(r * 0.16, r * 0.12)]), Color("#d9fbff"))
	draw_circle(Vector2(-r * 0.25, -r * 0.02), r * 0.07, accent)
	draw_circle(Vector2(r * 0.25, -r * 0.02), r * 0.07, accent)
	# Руки-дым.
	DK.arc(self, Vector2(-r * 0.95, r * 0.1), r * 0.35, -PI * 0.4, PI * 0.5, Color(color.r, color.g, color.b, 0.85), r * 0.25, 10)
	DK.arc(self, Vector2(r * 0.95, r * 0.1), r * 0.35, PI * 0.5, PI * 1.4, Color(color.r, color.g, color.b, 0.85), r * 0.25, 10)

func _draw_devourer() -> void:
	var r := radius
	# Шипы по кругу.
	for k in 8:
		var a := float(k) * TAU / 8.0 + 0.2
		var b := Vector2(cos(a), sin(a))
		DK.poly(self, PackedVector2Array([Vector2(0, 0) + b.rotated(-0.28) * r * 0.8, Vector2(0, 0) + b * r * 1.38, Vector2(0, 0) + b.rotated(0.28) * r * 0.8]), Color(accent.r, accent.g, accent.b, 0.75))
	draw_circle(Vector2.ZERO, r * 0.98, color)
	draw_circle(Vector2(-r * 0.2, -r * 0.24), r * 0.64, color.lightened(0.12))
	# Рога.
	DK.polyline(self, PackedVector2Array([Vector2(-r * 0.55, -r * 0.62), Vector2(-r * 0.96, -r * 1.15), Vector2(-r * 0.52, -r * 1.32)]), accent, r * 0.16)
	DK.polyline(self, PackedVector2Array([Vector2(r * 0.55, -r * 0.62), Vector2(r * 0.96, -r * 1.15), Vector2(r * 0.52, -r * 1.32)]), accent, r * 0.16)
	# Три глаза.
	for k in 3:
		var ex := (float(k) - 1.0) * r * 0.42
		var ey := -r * 0.32 - (r * 0.12 if k == 1 else 0.0)
		draw_circle(Vector2(ex, ey), r * 0.17, Color("#fff0b0"))
		draw_circle(Vector2(ex, ey), r * 0.08, Color("#3a0c1e"))
	# Пасть.
	draw_set_transform(Vector2(0, r * 0.38), 0.0, Vector2(1.0, 0.52))
	draw_circle(Vector2.ZERO, r * 0.74, Color("#22061a"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for k in 6:
		var tx := (float(k) - 2.5) * r * 0.22
		DK.poly(self, PackedVector2Array([Vector2(tx - r * 0.09, r * 0.24), Vector2(tx + r * 0.09, r * 0.24), Vector2(tx, r * 0.56)]), Color("#fff4f8"))
		DK.poly(self, PackedVector2Array([Vector2(tx - r * 0.085, r * 0.66), Vector2(tx + r * 0.085, r * 0.66), Vector2(tx, r * 0.46)]), Color("#ffe6ef"))

func _draw_elite_ring() -> void:
	var rr := radius + 9.5
	var gold := Color("#ffd45c")
	for i in 3:
		draw_arc(Vector2.ZERO, rr + 3.0 - i * 1.5, 0.0, TAU, 36, Color(gold.r, gold.g, gold.b, 0.07 + i * 0.035), 5.0, true)
	for k in 4:
		var a := elite_phase + float(k) * PI * 0.5
		draw_arc(Vector2.ZERO, rr, a, a + 1.02, 10, gold, 2.6, true)
		var dp := Vector2(cos(a + 1.3), sin(a + 1.3)) * rr
		DK.poly(self, DK.star_points(dp, 4.2, 1.8, 4, a), Color("#fff3b0"))
	# Корона.
	DK.poly(self, PackedVector2Array([Vector2(-radius * 0.42, -radius * 1.16), Vector2(-radius * 0.42, -radius * 1.52), Vector2(-radius * 0.16, -radius * 1.32), Vector2(0, -radius * 1.68), Vector2(radius * 0.16, -radius * 1.32), Vector2(radius * 0.42, -radius * 1.52), Vector2(radius * 0.42, -radius * 1.16)]), gold)
	# Полоска HP элиты.
	var w := radius * 2.4
	var bx := -w * 0.5
	var by := -radius * 1.95
	draw_rect(Rect2(bx - 1.0, by - 1.0, w + 2.0, 6.0), Color(0.03, 0.02, 0.08, 0.85))
	draw_rect(Rect2(bx, by, w * clampf(hp / maxf(1.0, max_hp), 0.0, 1.0), 4.0), gold)

# ---------------------------------------------------------------------------
# Боссы
# ---------------------------------------------------------------------------
func _draw_boss() -> void:
	var r := radius
	# Аура.
	for i in 5:
		draw_circle(Vector2.ZERO, r * (2.05 - i * 0.16), Color(color.r, color.g, color.b, 0.025 + i * 0.018))
		draw_circle(Vector2.ZERO, r * (1.85 - i * 0.12), Color(accent.r, accent.g, accent.b, 0.02 + i * 0.012))
	var body_col := Color(color.r * 0.42, color.g * 0.36, color.b * 0.56, 1.0)
	match shape:
		"devourer":
			# Вращающиеся осколки звёзд.
			for k in 4:
				var a := anim_t * 0.85 + float(k) * PI * 0.5
				var p := Vector2(cos(a), sin(a)) * (r + 26.0)
				DK.poly(self, DK.star_points(p, 15.0, 5.5, 4, anim_t * 1.4 + k), Color("#ffe66d") if k % 2 == 0 else color)
			draw_arc(Vector2.ZERO, r + 15.0, anim_t * 0.5, anim_t * 0.5 + TAU * 0.72, 40, Color(color.r, color.g, color.b, 0.55), 3.0, true)
			draw_circle(Vector2.ZERO, r, body_col)
			draw_circle(Vector2(-r * 0.22, -r * 0.24), r * 0.62, Color("#131a3e"))
			draw_arc(Vector2.ZERO, r * 0.96, 0.0, TAU, 44, color, 4.0, true)
			# Глаза.
			for k in 3:
				var ex := (float(k) - 1.0) * r * 0.34
				var ey := -r * 0.28 + (r * 0.1 if k == 1 else 0.0)
				draw_circle(Vector2(ex, ey), r * 0.13, accent)
				draw_circle(Vector2(ex, ey), r * 0.055, Color("#081026"))
			# Пасть.
			draw_set_transform(Vector2(0, r * 0.38), 0.0, Vector2(1.0, 0.5))
			draw_circle(Vector2.ZERO, r * 0.62, Color("#050818"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for k in 7:
				var tx := (float(k) - 3.0) * r * 0.15
				DK.poly(self, PackedVector2Array([Vector2(tx - r * 0.065, r * 0.3), Vector2(tx + r * 0.065, r * 0.3), Vector2(tx, r * 0.54)]), Color("#e6fbff"))
			# Кольцо-коронa.
			DK.arc(self, Vector2.ZERO, r * 0.58, anim_t * 0.3, anim_t * 0.3 + TAU, Color("#e6fbff"), 1.6, 24)
		"avatar":
			# Корона из лучей.
			var spikes: Array = []
			for k in 24:
				var a := anim_t * 0.25 + float(k) * TAU / 24.0
				var rr := r * (1.78 if k % 2 == 0 else 1.42)
				spikes.append(Vector2(cos(a), sin(a)) * rr)
			DK.poly(self, PackedVector2Array(spikes), Color(accent.r, accent.g, accent.b, 0.86))
			draw_circle(Vector2.ZERO, r * 1.32, Color(color.r, color.g, color.b, 0.55))
			draw_circle(Vector2.ZERO, r * 1.12, Color("#1a0b2c"))
			# Вращающиеся руны.
			draw_arc(Vector2.ZERO, r * 1.22, anim_t * 0.7, anim_t * 0.7 + TAU * 0.8, 36, Color("#ffe66d"), 2.4, true)
			draw_arc(Vector2.ZERO, r * 1.22, anim_t * 0.7 + PI, anim_t * 0.7 + PI + TAU * 0.55, 28, Color(color.r, color.g, color.b, 0.9), 2.4, true)
			for k in 3:
				var a := anim_t * 1.15 + float(k) * TAU / 3.0
				var p := Vector2(cos(a), sin(a)) * (r * 1.62)
				draw_circle(p, 8.0, Color("#fff0b0"))
				draw_circle(p, 13.0, Color(accent.r, accent.g, accent.b, 0.22))
			# Ядро-затмение.
			draw_circle(Vector2.ZERO, r * 0.86, Color("#07030f"))
			draw_arc(Vector2.ZERO, r * 0.84, 0.0, TAU, 44, color, 5.0, true)
			draw_arc(Vector2.ZERO, r * 0.98, -0.5, 0.5, 12, Color("#fff0b0"), 3.0, true)
			draw_arc(Vector2.ZERO, r * 0.98, PI - 0.5, PI + 0.5, 12, Color("#fff0b0"), 3.0, true)
			# Щелевидный глаз.
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
			draw_circle(Vector2.ZERO, r * 0.46, Color("#fff0b0"))
			draw_circle(Vector2.ZERO, r * 0.31, color)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.36, 0.62))
			draw_circle(Vector2.ZERO, r * 0.44, Color("#12051f"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_:
			# Страж Бездны: вращающиеся сегменты кольца.
			for k in 6:
				var a := anim_t * 0.55 + float(k) * TAU / 6.0
				draw_arc(Vector2.ZERO, r + 19.0, a, a + 0.72, 14, Color(accent.r, accent.g, accent.b, 0.9), 5.0, true)
				var dp := Vector2(cos(a + 0.9), sin(a + 0.9)) * (r + 19.0)
				DK.poly(self, DK.star_points(dp, 8.0, 3.2, 4, -a), accent)
			draw_arc(Vector2.ZERO, r + 8.0, -anim_t * 0.4, -anim_t * 0.4 + TAU * 0.7, 36, Color(color.r, color.g, color.b, 0.6), 3.0, true)
			# Мантия.
			DK.poly(self, PackedVector2Array([
				Vector2(-r * 0.78, r * 0.2), Vector2(-r * 1.08, r * 1.15), Vector2(-r * 0.5, r * 0.92),
				Vector2(-r * 0.2, r * 1.35), Vector2(0, r * 1.0), Vector2(r * 0.2, r * 1.35),
				Vector2(r * 0.5, r * 0.92), Vector2(r * 1.08, r * 1.15), Vector2(r * 0.78, r * 0.2)
			]), Color("#1c1146"))
			# Доспех-маска.
			DK.poly(self, PackedVector2Array([
				Vector2(0, -r * 1.12), Vector2(r * 0.7, -r * 0.7), Vector2(r * 0.86, r * 0.08),
				Vector2(r * 0.42, r * 0.74), Vector2(0, r * 0.95), Vector2(-r * 0.42, r * 0.74),
				Vector2(-r * 0.86, r * 0.08), Vector2(-r * 0.7, -r * 0.7)
			]), body_col)
			DK.polyline(self, PackedVector2Array([
				Vector2(0, -r * 1.12), Vector2(r * 0.7, -r * 0.7), Vector2(r * 0.86, r * 0.08),
				Vector2(r * 0.42, r * 0.74), Vector2(0, r * 0.95), Vector2(-r * 0.42, r * 0.74),
				Vector2(-r * 0.86, r * 0.08), Vector2(-r * 0.7, -r * 0.7), Vector2(0, -r * 1.12)
			]), color, 3.0)
			# Рога.
			DK.polyline(self, PackedVector2Array([Vector2(-r * 0.58, -r * 0.78), Vector2(-r * 1.04, -r * 1.32), Vector2(-r * 0.62, -r * 1.5)]), accent, r * 0.15)
			DK.polyline(self, PackedVector2Array([Vector2(r * 0.58, -r * 0.78), Vector2(r * 1.04, -r * 1.32), Vector2(r * 0.62, -r * 1.5)]), accent, r * 0.15)
			# Плечевые сферы.
			draw_circle(Vector2(-r * 0.88, r * 0.42), r * 0.25, Color("#2a1a66"))
			draw_circle(Vector2(r * 0.88, r * 0.42), r * 0.25, Color("#2a1a66"))
			draw_circle(Vector2(-r * 0.88, r * 0.42), r * 0.12, accent)
			draw_circle(Vector2(r * 0.88, r * 0.42), r * 0.12, accent)
			# Всевидящее око.
			DK.poly(self, PackedVector2Array([Vector2(-r * 0.48, -r * 0.12), Vector2(0, -r * 0.4), Vector2(r * 0.48, -r * 0.12), Vector2(0, r * 0.32)]), Color("#ffe6fb"))
			draw_circle(Vector2.ZERO, r * 0.23, accent)
			draw_circle(Vector2.ZERO, r * 0.11, Color("#16051f"))
			draw_circle(Vector2(-r * 0.07, -r * 0.1), r * 0.05, Color(1, 1, 1, 0.9))
			# Третий глаз.
			draw_circle(Vector2(0, -r * 0.62), r * 0.1, Color("#ffe6fb"))
			draw_circle(Vector2(0, -r * 0.62), r * 0.05, accent)

func _process(_delta: float) -> void:
	# Анимация включается Game только для элиты и боссов.
	pass
