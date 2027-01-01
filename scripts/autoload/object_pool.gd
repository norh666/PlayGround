extends Node
## ObjectPool — пулы игровых объектов (враги, снаряды, подборы, эффекты, цифры урона).
## Позволяет переиспользовать узлы и не создавать мусор в кадре.

var _pools: Dictionary = {}
var _created: Dictionary = {}
var _active: Dictionary = {}

func acquire(key: String, factory: Callable) -> Node:
	var pool: Array = _pools.get(key, [])
	if pool.is_empty():
		var node: Node = factory.call()
		_created[key] = int(_created.get(key, 0)) + 1
		_active[key] = int(_active.get(key, 0)) + 1
		return node
	var n: Node = pool.pop_back()
	_active[key] = int(_active.get(key, 0)) + 1
	return n

func release(key: String, node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	# Возвращаем узел в пул: выключаем обработку и видимость.
	node.set_process(false)
	node.set_physics_process(false)
	if node is CanvasItem:
		node.visible = false
	if node is Node2D:
		node.position = Vector2.ZERO
		node.rotation = 0.0
		node.scale = Vector2.ONE
		node.modulate = Color.WHITE
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	add_child(node)
	var pool: Array = _pools.get(key, [])
	pool.append(node)
	_pools[key] = pool
	_active[key] = maxi(0, int(_active.get(key, 0)) - 1)

func prewarm(key: String, factory: Callable, count: int) -> void:
	var pool: Array = _pools.get(key, [])
	for i in count:
		var node: Node = factory.call()
		node.set_process(false)
		node.set_physics_process(false)
		if node is CanvasItem:
			node.visible = false
		add_child(node)
		pool.append(node)
	_pools[key] = pool

func clear_all() -> void:
	for key in _pools.keys():
		for n in _pools[key]:
			if is_instance_valid(n):
				n.queue_free()
	_pools.clear()
	_created.clear()
	_active.clear()

func active_count(key: String) -> int:
	return int(_active.get(key, 0))

func created_count(key: String) -> int:
	return int(_created.get(key, 0))

func pool_size(key: String) -> int:
	return (_pools.get(key, []) as Array).size()

func get_stats() -> Dictionary:
	return {"created": _created.duplicate(), "active": _active.duplicate()}
