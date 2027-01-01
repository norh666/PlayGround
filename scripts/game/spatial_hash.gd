class_name SpatialHash
extends RefCounted
## Пространственный хэш для быстрого поиска ближайших врагов и разделения.
## Сетка перестраивается каждый кадр; никаких физических тел и аллокаций узлов.

const CELL := 72.0

var buckets: Dictionary = {}

func clear() -> void:
	buckets.clear()

func cell_of(pos: Vector2) -> Vector2i:
	return Vector2i(int(floor(pos.x / CELL)), int(floor(pos.y / CELL)))

func insert(obj: Node2D) -> void:
	var key := cell_of(obj.position)
	var arr: Variant = buckets.get(key)
	if arr == null:
		arr = []
		buckets[key] = arr
	arr.append(obj)

## Мягкое расталкивание соседей без аллокации массива результатов.
func separation(pos: Vector2, radius: float, self_obj: Node2D) -> Vector2:
	var push := Vector2.ZERO
	var min_c := cell_of(pos - Vector2(radius, radius))
	var max_c := cell_of(pos + Vector2(radius, radius))
	for cy in range(min_c.y, max_c.y + 1):
		for cx in range(min_c.x, max_c.x + 1):
			var arr: Variant = buckets.get(Vector2i(cx, cy))
			if arr == null:
				continue
			for obj in arr:
				if obj == self_obj or obj.dead:
					continue
				var d: Vector2 = pos - obj.position
				var d2 := d.length_squared()
				var rr: float = radius + obj.radius
				if d2 > 0.0001 and d2 < rr * rr:
					var dd := sqrt(d2)
					push += d / dd * (1.0 - dd / rr)
	return push

## Ближайший живой враг без создания промежуточных массивов.
func nearest(pos: Vector2, radius: float) -> Node2D:
	var best: Node2D = null
	var best_d := radius * radius
	var min_c := cell_of(pos - Vector2(radius, radius))
	var max_c := cell_of(pos + Vector2(radius, radius))
	for cy in range(min_c.y, max_c.y + 1):
		for cx in range(min_c.x, max_c.x + 1):
			var arr: Variant = buckets.get(Vector2i(cx, cy))
			if arr == null:
				continue
			for obj in arr:
				if obj.dead:
					continue
				var d: Vector2 = obj.position - pos
				var d2 := d.length_squared()
				if d2 < best_d:
					best_d = d2
					best = obj
	return best

func query_radius(pos: Vector2, radius: float) -> Array:
	var out: Array = []
	var min_c := cell_of(pos - Vector2(radius, radius))
	var max_c := cell_of(pos + Vector2(radius, radius))
	var r2 := radius * radius
	for cy in range(min_c.y, max_c.y + 1):
		for cx in range(min_c.x, max_c.x + 1):
			var arr: Variant = buckets.get(Vector2i(cx, cy))
			if arr == null:
				continue
			for obj in arr:
				var d: Vector2 = obj.position - pos
				if d.length_squared() <= r2:
					out.append(obj)
	return out

func query_nearest(pos: Vector2, radius: float, max_count: int = 1, exclude: Array = []) -> Array:
	if max_count <= 1:
		var best: Node2D = null
		var best_d := radius * radius
		var min_c := cell_of(pos - Vector2(radius, radius))
		var max_c := cell_of(pos + Vector2(radius, radius))
		for cy in range(min_c.y, max_c.y + 1):
			for cx in range(min_c.x, max_c.x + 1):
				var arr: Variant = buckets.get(Vector2i(cx, cy))
				if arr == null:
					continue
				for obj in arr:
					if exclude.has(obj):
						continue
					var d: Vector2 = obj.position - pos
					var d2 := d.length_squared()
					if d2 < best_d:
						best_d = d2
						best = obj
		return [best] if best != null else []
	var found: Array = []
	var r2 := radius * radius
	var min_c2 := cell_of(pos - Vector2(radius, radius))
	var max_c2 := cell_of(pos + Vector2(radius, radius))
	for cy in range(min_c2.y, max_c2.y + 1):
		for cx in range(min_c2.x, max_c2.x + 1):
			var arr: Variant = buckets.get(Vector2i(cx, cy))
			if arr == null:
				continue
			for obj in arr:
				if exclude.has(obj):
					continue
				var d: Vector2 = obj.position - pos
				var d2 := d.length_squared()
				if d2 <= r2:
					found.append([d2, obj])
	found.sort_custom(func(a, b): return a[0] < b[0])
	var result: Array = []
	for i in mini(max_count, found.size()):
		result.append(found[i][1])
	return result
