extends ColorRect
## Живой астральный фон. Следит за камерой и передаёт позицию в шейдер.

const SHADER := preload("res://shaders/astral_bg.gdshader")

var cam_target: Vector2 = Vector2.ZERO
var cam_current: Vector2 = Vector2.ZERO
var boss_heat_target: float = 0.0
var boss_heat: float = 0.0
var boss_heat_speed: float = 0.9
var follow_enabled: bool = false
var drift_speed: float = 1.0
var auto_drift: bool = true
var _time: float = 0.0
var _mat: ShaderMaterial

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	material = _mat
	_push()

func follow(pos: Vector2) -> void:
	follow_enabled = true
	cam_target = pos

func set_boss_heat(value: float) -> void:
	boss_heat_target = clampf(value, 0.0, 1.0)

func _process(delta: float) -> void:
	_time += delta
	if auto_drift:
		if follow_enabled:
			# Камера следует за игроком с лёгким сглаживанием.
			cam_current = cam_current.lerp(cam_target, clampf(delta * 4.5, 0.0, 1.0))
		else:
			cam_current = Vector2(sin(_time * 0.045 * drift_speed) * 140.0, _time * 14.0 * drift_speed)
	if boss_heat != boss_heat_target:
		boss_heat = move_toward(boss_heat, boss_heat_target, delta * boss_heat_speed)
	_push()

func _push() -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("cam_offset", cam_current)
	_mat.set_shader_parameter("boss_heat", boss_heat)
