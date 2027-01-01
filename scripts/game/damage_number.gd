class_name DamageNumber
extends Node2D
## Всплывающая цифра урона / критического удара / опыта.

var text: String = "0"
var color: Color = Color.WHITE
var crit: bool = false
var velocity: Vector2 = Vector2(0, -70)
var life: float = 0.65
var max_life: float = 0.65
var font_size: int = 22
var active: bool = false
var outline: Color = Color(0.03, 0.01, 0.08, 0.95)

func show_number(p_text: String, pos: Vector2, p_color: Color, p_crit: bool, p_life: float = 0.65, p_size: int = 22) -> void:
	text = p_text
	position = pos
	color = p_color
	crit = p_crit
	life = p_life
	max_life = p_life
	font_size = p_size
	velocity = Vector2(randf_range(-32.0, 32.0), -randf_range(62.0, 92.0))
	active = true
	visible = true
	rotation = randf_range(-0.08, 0.08)
	scale = Vector2.ONE * (1.32 if p_crit else 1.0)
	modulate = Color.WHITE
	queue_redraw()

func _draw() -> void:
	var size := font_size + (6 if crit else 0)
	var font: Font = DK.FONT_BLACK if crit else DK.FONT_BOLD
	var w := 240.0
	draw_string(font, Vector2(-w * 0.5 + 2.0, 2.0), text, HORIZONTAL_ALIGNMENT_CENTER, w, size, outline)
	draw_string(font, Vector2(-w * 0.5 - 2.0, 2.0), text, HORIZONTAL_ALIGNMENT_CENTER, w, size, outline)
	draw_string(font, Vector2(-w * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_CENTER, w, size, color)
	if crit:
		draw_string(font, Vector2(-w * 0.5, -1.0), text, HORIZONTAL_ALIGNMENT_CENTER, w, size, Color(1, 1, 1, 0.42))
