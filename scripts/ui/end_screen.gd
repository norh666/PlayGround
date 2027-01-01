extends Control
## Экран победы / поражения: статистика забега, случайный совет, кнопки.

signal retry_requested
signal menu_requested

const W := 720.0
const H := 1280.0
const PANEL := Rect2(40.0, 90.0, 640.0, 1030.0)
const BTN_RETRY := Rect2(110.0, 870.0, 500.0, 74.0)
const BTN_MENU := Rect2(180.0, 966.0, 360.0, 58.0)

var victory: bool = false
var stats: Dictionary = {}
var tip: String = ""
var game: Node = null
var t: float = 0.0
var hover_action: String = ""
var _alpha: float = 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process_unhandled_input(true)
	queue_redraw()

func setup(p_game: Node, p_victory: bool, p_stats: Dictionary, p_tip: String) -> void:
	game = p_game
	victory = p_victory
	stats = p_stats
	tip = p_tip
	t = 0.0
	_alpha = 0.0
	hover_action = ""
	queue_redraw()

func _process(delta: float) -> void:
	t += delta
	_alpha = move_toward(_alpha, 1.0, delta * 3.6)
	var m := get_local_mouse_position()
	var h := ""
	if _alpha > 0.6:
		if BTN_RETRY.has_point(m):
			h = "retry"
		elif BTN_MENU.has_point(m):
			h = "menu"
	if h != hover_action:
		hover_action = h
		if h != "":
			AudioManager.play("ui_hover", -10.0)
	queue_redraw()

func _handle_press(pos: Vector2) -> void:
	if _alpha < 0.55:
		return
	if BTN_RETRY.has_point(pos):
		AudioManager.play("ui_click")
		retry_requested.emit()
	elif BTN_MENU.has_point(pos):
		AudioManager.play("ui_click")
		menu_requested.emit()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_handle_press(mb.position)
			accept_event()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_handle_press(st.position)
			accept_event()

func _unhandled_input(event: InputEvent) -> void:
	if not visible or _alpha < 0.55:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		if k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER or k.keycode == KEY_SPACE:
			AudioManager.play("ui_click")
			retry_requested.emit()
			get_viewport().set_input_as_handled()
		elif k.keycode == KEY_ESCAPE:
			AudioManager.play("ui_click")
			menu_requested.emit()
			get_viewport().set_input_as_handled()

func _draw() -> void:
	var a := _alpha
	if a <= 0.01:
		return
	var main_col := DK.C_GOLD if victory else DK.C_MAGENTA
	draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.012, 0.06, 0.86 * a))
	# Фоновое свечение.
	draw_circle(Vector2(W * 0.5, 180), 330.0, Color(main_col.r, main_col.g, main_col.b, 0.09 * a))
	draw_circle(Vector2(W * 0.5, 180), 210.0, Color(DK.C_PURPLE.r, DK.C_PURPLE.g, DK.C_PURPLE.b, 0.10 * a))
	var off := (1.0 - a) * 26.0
	var pr := Rect2(PANEL.position + Vector2(0, off), PANEL.size)
	DK.panel(self, pr, Color(0.060, 0.038, 0.145, 0.98), Color(main_col.r, main_col.g, main_col.b, 0.5), 30, 2, 26, Color(0, 0, 0, 0.5))
	# Декоративные лучи за сигилой.
	var sig := Vector2(W * 0.5, pr.position.y + 80.0)
	for k in 12:
		var ang := t * 0.18 + float(k) * TAU / 12.0
		var dv := Vector2(cos(ang), sin(ang))
		if k % 2 == 0:
			DK.line(self, sig + dv * 58.0, sig + dv * (92.0 + 8.0 * sin(t * 2.0 + k)), Color(main_col.r, main_col.g, main_col.b, 0.38 * a), 3.0)
		else:
			DK.line(self, sig + dv * 60.0, sig + dv * 78.0, Color(main_col.r, main_col.g, main_col.b, 0.22 * a), 2.0)
	draw_circle(sig, 48.0, Color(main_col.r, main_col.g, main_col.b, 0.10 * a))
	draw_arc(sig, 45.0, 0.0, TAU, 36, Color(main_col.r, main_col.g, main_col.b, 0.75 * a), 3.0, true)
	draw_arc(sig, 37.0, -t * 0.8, -t * 0.8 + PI * 1.3, 22, Color(lerpf(main_col.r, Color.WHITE.r, 0.4), lerpf(main_col.g, Color.WHITE.g, 0.4), lerpf(main_col.b, Color.WHITE.b, 0.4), 0.75 * a), 2.0, true)
	DK.draw_icon(self, "trophy" if victory else "skull", sig, 48.0, main_col)

	# Заголовок.
	var title := "ПОБЕДА!" if victory else "ПОРАЖЕНИЕ"
	var title_col := DK.C_GOLD if victory else Color("#ff7ab8")
	DK.text_shadow(self, title, Vector2(0, pr.position.y + 190.0), 64, Color(title_col.r, title_col.g, title_col.b, a), DK.FONT_BLACK, HORIZONTAL_ALIGNMENT_CENTER, W)
	var sub := "Аватар Пустоты рассыпался пеплом звёзд" if victory else "Шторм сомкнулся, но звёзды помнят твой путь"
	DK.text_center(self, sub, W * 0.5, pr.position.y + 226.0, 19, Color(DK.C_MUTED.r, DK.C_MUTED.g, DK.C_MUTED.b, a), DK.FONT_REG)
	var char_name := str(stats.get("character_name", ""))
	var diff_name := str(stats.get("difficulty_name", ""))
	DK.text_center(self, "%s  ·  %s" % [char_name, diff_name], W * 0.5, pr.position.y + 262.0, 17, Color(lerpf(main_col.r, Color.WHITE.r, 0.3), lerpf(main_col.g, Color.WHITE.g, 0.3), lerpf(main_col.b, Color.WHITE.b, 0.3), 0.95 * a), DK.FONT_BOLD)

	# Статистика 2×2.
	var boxes := [
		{"label": "ВРЕМЯ В ШТОРМЕ", "value": GameData.format_time(float(stats.get("time", 0.0))), "icon": "clock", "color": DK.C_CYAN},
		{"label": "ДОСТИГНУТЫЙ УРОВЕНЬ", "value": str(int(stats.get("level", 1))), "icon": "xp", "color": DK.C_PURPLE},
		{"label": "ПОВЕРЖЕНО ВРАГОВ", "value": str(int(stats.get("kills", 0))), "icon": "skull", "color": DK.C_MAGENTA},
		{"label": "ЗОЛОТА ДОБЫТО", "value": "+%d" % int(stats.get("gold", 0)), "icon": "gold", "color": DK.C_GOLD}
	]
	var bw := 280.0
	var bh := 88.0
	var bx0 := 76.0
	var by0 := pr.position.y + 288.0
	for i in boxes.size():
		var b: Dictionary = boxes[i]
		var col: Color = b.color
		var r := Rect2(bx0 + float(i % 2) * (bw + 16.0), by0 + float(i / 2) * (bh + 12.0), bw, bh)
		DK.panel(self, r, Color(0.045, 0.03, 0.11, 0.92), Color(col.r, col.g, col.b, 0.32), 16, 1)
		DK.icon_badge(self, r.position + Vector2(44, bh * 0.5), 50.0, col, str(b.icon), Color(0.07, 0.045, 0.16, 0.95), 0.55, 14)
		DK.text(self, str(b.label), r.position + Vector2(82, 30.0), 12, Color(DK.C_MUTED.r, DK.C_MUTED.g, DK.C_MUTED.b, a), DK.FONT_BOLD)
		DK.text(self, str(b.value), r.position + Vector2(82, 68.0), 32, Color(DK.C_TEXT.r, DK.C_TEXT.g, DK.C_TEXT.b, a), DK.FONT_BLACK)

	# Строка о награде и боссах.
	var bosses_killed := int(stats.get("bosses", 0))
	var note := "Золото зачислено в копилку  ·  Боссов повержено: %d из 3  ·  Рекорды обновлены" % bosses_killed
	DK.text_center(self, note, W * 0.5, pr.position.y + 500.0, 14, Color(0.66, 0.62, 0.84, 0.85 * a), DK.FONT_REG)

	# Карточка совета.
	var tip_rect := Rect2(76.0, pr.position.y + 524.0, 568.0, 206.0)
	DK.panel(self, tip_rect, Color(0.085, 0.055, 0.19, 0.96), Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.35), 20, 1)
	DK.panel(self, Rect2(tip_rect.position.x + 22.0, tip_rect.position.y + 22.0, 40.0, 40.0), Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.14), Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.5), 12, 1)
	DK.draw_icon(self, "sparkle", tip_rect.position + Vector2(42.0, 42.0), 26.0, DK.C_CYAN)
	DK.text(self, "СОВЕТ АСТРАЛЬНОГО ШТОРМА", tip_rect.position + Vector2(74.0, 49.0), 17, DK.C_CYAN, DK.FONT_BLACK)
	var lines := DK.wrap_lines(tip, tip_rect.size.x - 48.0, 21, DK.FONT_REG)
	for i in mini(lines.size(), 5):
		DK.text(self, lines[i], tip_rect.position + Vector2(24.0, 96.0 + float(i) * 31.0), 21, Color(DK.C_TEXT.r, DK.C_TEXT.g, DK.C_TEXT.b, 0.95 * a), DK.FONT_REG)

	# Кнопки.
	DK.button(self, BTN_RETRY, "ЕЩЁ РАЗ", main_col, hover_action == "retry", false, 27, "Enter / Space" if victory else "В бой снова")
	DK.button(self, BTN_MENU, "В МЕНЮ", DK.C_PURPLE, hover_action == "menu", false, 21)
	DK.text_center(self, "Звёзды выбирают смелых. До следующей встречи в шторме.", W * 0.5, pr.end.y - 24.0, 14, Color(0.58, 0.54, 0.76, 0.65), DK.FONT_REG)

	# Искры-конфетти при победе.
	if victory:
		for k in 14:
			var ang := float(k) * 1.9 + t * 0.4
			var rad := 200.0 + float(k % 4) * 55.0
			var pos := sig + Vector2(cos(ang) * rad * 0.7, sin(ang) * 150.0 + 30.0)
			var al := 0.25 + 0.25 * sin(t * 3.0 + k * 1.3)
			DK.poly(self, DK.star_points(pos, 6.0 + (k % 3) * 2.0, 2.0, 4, t + k), Color(DK.C_GOLD.r, DK.C_GOLD.g, DK.C_GOLD.b, al * a))
