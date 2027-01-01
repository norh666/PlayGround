extends Node2D
## Рисует орбитальные сферы пламени (чары «Сферы пламени») в мировых координатах.

var orbs: PackedVector2Array = PackedVector2Array()
var orb_radius: float = 15.0
var orb_color: Color = Color("#ff7a4d")
var accent: Color = Color("#ffd45c")
var t: float = 0.0

func set_orbs(p_orbs: PackedVector2Array, p_radius: float, p_color: Color, p_accent: Color) -> void:
	orbs = p_orbs
	orb_radius = p_radius
	orb_color = p_color
	accent = p_accent
	queue_redraw()

func clear_orbs() -> void:
	if not orbs.is_empty():
		orbs = PackedVector2Array()
		queue_redraw()

func _process(delta: float) -> void:
	t += delta

func _draw() -> void:
	for i in orbs.size():
		var pos := orbs[i]
		var r := orb_radius
		# Ореол.
		for k in 4:
			draw_circle(pos, r * (2.2 - k * 0.3), Color(orb_color.r, orb_color.g, orb_color.b, 0.035 + k * 0.035))
		# Хвост пламени (тангенциальный).
		var dir_angle := pos.angle() + PI * 0.5
		for k in 3:
			var back := pos - Vector2(cos(dir_angle), sin(dir_angle)) * (r * (0.8 + k * 0.65))
			draw_circle(back, r * (0.62 - k * 0.15), Color(orb_color.r, orb_color.g, orb_color.b, 0.34 - k * 0.09))
		# Ядро.
		draw_circle(pos, r, orb_color)
		draw_circle(pos + Vector2(0, -r * 0.18), r * 0.72, Color(1.0, 0.56, 0.24, 0.96))
		draw_circle(pos + Vector2(-r * 0.12, -r * 0.32), r * 0.46, accent)
		draw_circle(pos + Vector2(-r * 0.18, -r * 0.42), r * 0.22, Color(1.0, 0.98, 0.86, 0.95))
		# Язычок пламени.
		var wob := sin(t * 9.0 + float(i) * 1.7) * r * 0.16
		DK.poly(self, PackedVector2Array([pos + Vector2(-r * 0.46, -r * 0.3), pos + Vector2(wob, -r * 1.55 - r * 0.2 * sin(t * 7.0 + i)), pos + Vector2(r * 0.46, -r * 0.3)]), Color(1.0, 0.62, 0.28, 0.8))
		# Искры.
		for k in 2:
			var a := t * 3.2 + float(i) * 2.1 + float(k) * PI
			var sp := pos + Vector2(cos(a), sin(a)) * r * (1.5 + 0.2 * k)
			draw_circle(sp, 2.0, Color(1.0, 0.86, 0.5, 0.8))
