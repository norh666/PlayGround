extends Control
## Экран паузы: список билда (чары и артефакты), статистика и кнопки управления.

signal resume_requested
signal restart_requested
signal menu_requested

const W := 720.0
const H := 1280.0
const PANEL := Rect2(32.0, 72.0, 656.0, 1136.0)
const BTN_RESUME := Rect2(100.0, 986.0, 520.0, 66.0)
const BTN_RESTART := Rect2(100.0, 1068.0, 252.0, 58.0)
const BTN_MENU := Rect2(368.0, 1068.0, 252.0, 58.0)
const BTN_MUTE := Rect2(628.0, 92.0, 40.0, 40.0)

var game: Node = null
var t: float = 0.0
var hover_action: String = ""
var _panel_alpha: float = 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = true
	queue_redraw()

func setup(p_game: Node) -> void:
	game = p_game
	t = 0.0
	_panel_alpha = 0.0
	hover_action = ""
	queue_redraw()

func _process(delta: float) -> void:
	t += delta
	_panel_alpha = move_toward(_panel_alpha, 1.0, delta * 5.0)
	var m := get_local_mouse_position()
	var h := ""
	if BTN_RESUME.has_point(m):
		h = "resume"
	elif BTN_RESTART.has_point(m):
		h = "restart"
	elif BTN_MENU.has_point(m):
		h = "menu"
	elif BTN_MUTE.has_point(m):
		h = "mute"
	if h != hover_action:
		hover_action = h
		if h != "":
			AudioManager.play("ui_hover", -10.0)
	queue_redraw()

func _handle_press(pos: Vector2) -> void:
	if BTN_RESUME.has_point(pos):
		AudioManager.play("ui_click")
		resume_requested.emit()
	elif BTN_RESTART.has_point(pos):
		AudioManager.play("ui_click")
		restart_requested.emit()
	elif BTN_MENU.has_point(pos):
		AudioManager.play("ui_click")
		menu_requested.emit()
	elif BTN_MUTE.has_point(pos):
		AudioManager.toggle_muted()
		AudioManager.play("ui_click")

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
	if not visible or game == null:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		if k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER or k.keycode == KEY_ESCAPE or k.keycode == KEY_P:
			AudioManager.play("ui_click")
			resume_requested.emit()
			get_viewport().set_input_as_handled()
		elif k.keycode == KEY_M:
			AudioManager.toggle_muted()
			get_viewport().set_input_as_handled()

func _draw() -> void:
	if game == null:
		return
	draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.012, 0.06, 0.78 * _panel_alpha))
	var off := (1.0 - _panel_alpha) * 24.0
	var pr := Rect2(PANEL.position + Vector2(0, off), PANEL.size)
	DK.panel(self, pr, Color(0.062, 0.04, 0.15, 0.98), Color(DK.C_PURPLE.r, DK.C_PURPLE.g, DK.C_PURPLE.b, 0.45), 28, 2, 24, Color(0, 0, 0, 0.5))
	# Верхнее свечение панели.
	draw_circle(Vector2(W * 0.5, pr.position.y + 40.0), 240.0, Color(DK.C_PURPLE.r, DK.C_PURPLE.g, DK.C_PURPLE.b, 0.07))
	# Заголовок.
	DK.text_center(self, "ПАУЗА", W * 0.5, pr.position.y + 66.0, 48, DK.C_TEXT, DK.FONT_BLACK)
	DK.text_center(self, "Астральный шторм замер в ожидании", W * 0.5, pr.position.y + 96.0, 17, DK.C_MUTED, DK.FONT_REG)
	# Кнопка звука.
	var muted: bool = AudioManager.muted
	var mute_hover := hover_action == "mute"
	DK.panel(self, BTN_MUTE, Color(0.10, 0.07, 0.22), Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.8 if mute_hover else 0.4), 12, 1)
	DK.draw_icon(self, "sound_off" if muted else "sound_on", BTN_MUTE.get_center(), 26.0, DK.C_DIM if muted else DK.C_CYAN)

	# Мини-статистика.
	var stats := [
		{"label": "ВРЕМЯ", "value": GameData.format_time(game.run_time), "icon": "clock", "color": DK.C_CYAN},
		{"label": "УРОВЕНЬ", "value": str(game.level), "icon": "xp", "color": DK.C_PURPLE},
		{"label": "УБИТО", "value": str(game.kills), "icon": "skull", "color": DK.C_MAGENTA},
		{"label": "ЗОЛОТО", "value": str(game.gold_run), "icon": "gold", "color": DK.C_GOLD}
	]
	var box_w := 146.0
	var bx0 := 62.0
	for i in stats.size():
		var st: Dictionary = stats[i]
		var r := Rect2(bx0 + i * (box_w + 8.6), pr.position.y + 126.0, box_w, 62.0)
		DK.panel(self, r, Color(0.045, 0.03, 0.11, 0.9), Color(st.color.r, st.color.g, st.color.b, 0.3), 14, 1)
		DK.draw_icon(self, str(st.icon), r.position + Vector2(24, 31), 24.0, st.color)
		DK.text(self, str(st.label), r.position + Vector2(43, 22), 11, DK.C_MUTED, DK.FONT_BOLD)
		DK.text(self, str(st.value), r.position + Vector2(43, 48), 22, DK.C_TEXT, DK.FONT_BLACK)

	# Строка героя.
	var ch: Dictionary = game.char_cfg
	var diff: Dictionary = game.diff_cfg
	var col := Color(str(ch.get("color", "#4de8ff")))
	var hero_line := "%s  ·  %s  ·  %s" % [str(ch.get("name", "")), str(ch.get("title", "")), str(diff.get("name", ""))]
	DK.draw_icon(self, "sparkle", Vector2(66, pr.position.y + 226.0), 20.0, col)
	DK.text(self, hero_line, Vector2(84, pr.position.y + 232.0), 18, DK.C_TEXT, DK.FONT_BOLD)
	DK.text_right(self, "Урон ×%.2f   HP %d/%d" % [float(game.damage_mult), int(ceil(game.player_hp)), int(round(game.player_max_hp))], 664.0, pr.position.y + 232.0, 15, DK.C_MUTED, DK.FONT_REG)

	# Список чар.
	var y := pr.position.y + 270.0
	_draw_section_header("ЧАРЫ", "spell", y, Color(str(DK.C_CYAN)))
	y += 20.0
	var spells: Dictionary = game.spells
	if spells.is_empty():
		DK.text(self, "Пока нет чар", Vector2(72, y + 26.0), 17, DK.C_DIM, DK.FONT_REG)
		y += 36.0
	else:
		for id in spells.keys():
			var cfg := GameData.spell(str(id))
			var lvl := int(spells[id])
			_draw_build_row(Rect2(58, y, 604, 44), cfg, lvl, GameData.spell_max_level(str(id)), str(cfg.get("tagline", "")))
			y += 48.0
	# Список артефактов.
	y = pr.position.y + 270.0 + 20.0 + 6.0 * 48.0 + 16.0
	_draw_section_header("АРТЕФАКТЫ", "artifact", y, DK.C_PURPLE)
	y += 20.0
	var artifacts: Dictionary = game.artifacts
	if artifacts.is_empty():
		DK.text(self, "Пока нет артефактов — выбирай их на экране прокачки", Vector2(72, y + 26.0), 17, DK.C_DIM, DK.FONT_REG)
	else:
		for id in artifacts.keys():
			var acfg := GameData.artifact(str(id))
			var alvl := int(artifacts[id])
			var row := {"name": acfg.get("name", ""), "icon": acfg.get("icon", "star"), "color": acfg.get("color", "#a978ff"), "tagline": acfg.get("desc", "")}
			_draw_build_row(Rect2(58, y, 604, 42), row, alvl, GameData.artifact_max_level(str(id)), "")
			y += 46.0

	# Кнопки.
	DK.button(self, BTN_RESUME, "ПРОДОЛЖИТЬ ЗАБЕГ", DK.C_CYAN, hover_action == "resume", false, 25, "Esc / Enter")
	DK.button(self, BTN_RESTART, "ЗАНОВО", DK.C_MAGENTA, hover_action == "restart", false, 20)
	DK.button(self, BTN_MENU, "В МЕНЮ", DK.C_PURPLE, hover_action == "menu", false, 20)
	DK.text_center(self, "Прогресс магазина и рекорды сохраняются автоматически", W * 0.5, pr.end.y - 22.0, 14, Color(0.58, 0.54, 0.76, 0.7), DK.FONT_REG)

func _draw_section_header(title: String, icon_id: String, y: float, color: Color) -> void:
	DK.draw_icon(self, icon_id, Vector2(70, y + 8.0), 18.0, color)
	DK.text(self, title, Vector2(86, y + 15.0), 16, color, DK.FONT_BLACK)
	draw_line(Vector2(86.0 + DK.text_width(title, 16, DK.FONT_BLACK) + 12.0, y + 9.0), Vector2(662, y + 9.0), Color(color.r, color.g, color.b, 0.25), 1.5, true)

func _draw_build_row(rect: Rect2, cfg: Dictionary, lvl: int, max_lvl: int, sub: String) -> void:
	var col := Color(str(cfg.get("color", "#4de8ff")))
	DK.panel(self, rect, Color(0.045, 0.03, 0.11, 0.72), Color(col.r, col.g, col.b, 0.22), 12, 1)
	DK.icon_badge(self, rect.position + Vector2(25, rect.size.y * 0.5), 34.0, col, str(cfg.get("icon", "star")), Color(0.07, 0.045, 0.16, 0.95), 0.55, 10)
	var name_txt := str(cfg.get("name", ""))
	DK.text(self, name_txt, rect.position + Vector2(52, rect.size.y * 0.5 + 7.0), 20, DK.C_TEXT, DK.FONT_BOLD)
	if sub != "":
		var name_w := DK.text_width(name_txt, 20, DK.FONT_BOLD)
		DK.text(self, "· " + sub, rect.position + Vector2(66 + name_w, rect.size.y * 0.5 + 7.0), 14, DK.C_DIM, DK.FONT_REG)
	# Пипсы уровня справа.
	var right_x := rect.end.x - 18.0
	for k in max_lvl:
		var px := right_x - float(max_lvl - 1 - k) * 15.0
		var py := rect.position.y + rect.size.y * 0.5
		if k < lvl:
			draw_circle(Vector2(px, py), 5.0, col)
		else:
			draw_circle(Vector2(px, py), 4.5, Color(1, 1, 1, 0.12))
	var lvl_txt := "Ур.%d" % lvl
	DK.text_right(self, lvl_txt, right_x - (max_lvl - 1) * 15.0 - 12.0, rect.position.y + rect.size.y * 0.5 + 5.0, 14, Color(lerpf(col.r, Color.WHITE.r, 0.35), 0.9), DK.FONT_BOLD)
