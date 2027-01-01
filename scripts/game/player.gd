extends Node2D
## Игрок: только визуал и состояние анимации. Логика (движение, рывок, урон) — в Game.

var char_id: String = "astra"
var char_cfg: Dictionary = {}
var char_color: Color = Color("#4de8ff")
var accent: Color = Color("#a978ff")
var anim_t: float = 0.0
var moving: bool = false
var facing_x: float = 1.0
var invuln: float = 0.0
var hurt_flash: float = 0.0
var dashing: bool = false
var hp_ratio: float = 1.0
var radius: float = 15.0

func configure(cfg: Dictionary) -> void:
	char_cfg = cfg
	char_id = str(cfg.get("id", "astra"))
	char_color = Color(str(cfg.get("color", "#4de8ff")))
	accent = Color(str(cfg.get("accent", "#a978ff")))
	queue_redraw()

func advance(delta: float, dir: Vector2, is_moving: bool, invuln_left: float, flash_left: float, dash_left: float, hp_pct: float) -> void:
	anim_t += delta
	moving = is_moving
	if absf(dir.x) > 0.08:
		facing_x = signf(dir.x) if dir.x != 0.0 else facing_x
	invuln = invuln_left
	hurt_flash = flash_left
	dashing = dash_left > 0.0
	hp_ratio = hp_pct
	if hurt_flash > 0.0:
		modulate = Color(2.6, 2.2, 2.4, 1.0)
	elif invuln > 0.0 and dash_left <= 0.0:
		modulate = Color(1, 1, 1, 0.55 + 0.35 * sin(anim_t * 34.0))
	elif dash_left > 0.0:
		modulate = Color(1.35, 1.5, 1.8, 0.92)
	else:
		modulate = Color.WHITE
	queue_redraw()

func _draw() -> void:
	# След рывка / скоростные линии.
	if dashing:
		for k in 3:
			var yy := -22.0 + k * 20.0
			draw_line(Vector2(-facing_x * 22.0, yy), Vector2(-facing_x * (58.0 + k * 10.0), yy + 3.0), Color(char_color.r, char_color.g, char_color.b, 0.28 - k * 0.06), 3.0, true)
	HeroArt.draw_hero(self, char_id, anim_t, moving, facing_x, 1.12, true)
