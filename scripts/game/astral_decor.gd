extends Node2D
## Фоновый слой мира: бесконечные руны, созвездия и пылинки с параллаксом.

var view_center: Vector2 = Vector2.ZERO
var t: float = 0.0
const CELL := 220.0

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _hash(cx: float, cy: float) -> float:
	var v := sin(cx * 127.1 + cy * 311.7) * 43758.5453
	return v - floor(v)

func _draw() -> void:
	# Видимая область в локальных координатах (центр мира минус параллакс).
	var half_w := 520.0
	var half_h := 820.0
	var min_cx := int(floor((view_center.x - half_w) / CELL))
	var max_cx := int(floor((view_center.x + half_w) / CELL))
	var min_cy := int(floor((view_center.y - half_h) / CELL))
	var max_cy := int(floor((view_center.y + half_h) / CELL))
	var purple := Color(0.62, 0.45, 1.0, 1.0)
	var cyan := Color(0.30, 0.90, 1.0, 1.0)
	for cy in range(min_cy, max_cy + 1):
		for cx in range(min_cx, max_cx + 1):
			var h := _hash(float(cx), float(cy))
			var center := Vector2(float(cx) * CELL, float(cy) * CELL) - view_center
			if h > 0.70:
				# Рунический круг.
				var rr := 24.0 + (h - 0.70) * 140.0
				var col := purple if int(abs(cx + cy)) % 2 == 0 else cyan
				var phase := t * 0.12 + h * 12.0
				draw_arc(center, rr, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.10), 1.4, true)
				draw_arc(center, rr * 0.72, phase, phase + PI * 1.25, 16, Color(col.r, col.g, col.b, 0.13), 1.8, true)
				draw_arc(center, rr * 0.72, phase + PI, phase + PI * 1.7, 10, Color(col.r, col.g, col.b, 0.08), 1.2, true)
				for k in 4:
					var a := phase * 0.7 + float(k) * PI * 0.5
					var dv := Vector2(cos(a), sin(a))
					draw_line(center + dv * rr * 0.86, center + dv * rr * 1.0, Color(col.r, col.g, col.b, 0.16), 1.6, true)
				if h > 0.86:
					var pts := DK.star_points(center, rr * 0.36, rr * 0.14, 4, phase * 0.4)
					DK.poly(self, pts, Color(col.r, col.g, col.b, 0.07))
			# Крошечные кристаллы-пылинки.
			if h < 0.16:
				var px := center + Vector2(_hash(float(cx) + 3.1, float(cy)) - 0.5, _hash(float(cx), float(cy) + 7.7) - 0.5) * CELL
				var tw := 0.45 + 0.35 * sin(t * 1.3 + h * 50.0)
				DK.poly(self, PackedVector2Array([px + Vector2(0, -6), px + Vector2(3, 0), px + Vector2(0, 6), px + Vector2(-3, 0)]), Color(0.62, 0.75, 1.0, 0.16 * tw))
	# Дрейфующие пылинки-искры поверх.
	for k in 18:
		var sx := _hash(float(k) * 1.37 + 2.0, 4.2) * 1000.0 - 500.0
		var sy := _hash(float(k) * 2.11 + 8.0, 9.3) * 1600.0 - 800.0
		var drift := Vector2(sin(t * 0.35 + k) * 26.0, cos(t * 0.27 + k * 1.7) * 22.0 - fmod(t * 9.0, 60.0))
		var p := Vector2(sx, sy) + drift
		var a := 0.16 + 0.14 * sin(t * 1.8 + k * 2.3)
		draw_circle(p, 2.2, Color(0.66, 0.56, 1.0, a))
		draw_circle(p, 5.0, Color(0.45, 0.7, 1.0, a * 0.25))
