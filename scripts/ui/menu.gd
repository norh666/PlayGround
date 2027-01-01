extends Control
## Главное меню: выбор персонажа и сложности, магазин, рекорды, звук.
## Интерфейс полностью рисуется кодом (immediate-mode) и работает с мышью/тачем.

const W := 720.0
const H := 1280.0
const CARD_W := 204.0
const CARD_H := 408.0
const CARD_Y := 262.0
const CARD_X0 := 40.0
const CARD_GAP := 14.0
const DIFF_RECT := Rect2(40.0, 704.0, 640.0, 50.0)
const PLAY_RECT := Rect2(64.0, 794.0, 592.0, 86.0)
const SHOP_BTN := Rect2(64.0, 894.0, 288.0, 60.0)
const RECORDS_BTN := Rect2(368.0, 894.0, 288.0, 60.0)
const MUTE_RECT := Rect2(656.0, 22.0, 40.0, 40.0)
const SHOP_PANEL := Rect2(24.0, 92.0, 672.0, 1080.0)
const SHOP_CLOSE := Rect2(140.0, 1024.0, 440.0, 62.0)
const REC_PANEL := Rect2(40.0, 150.0, 640.0, 980.0)
const REC_CLOSE := Rect2(170.0, 1012.0, 380.0, 62.0)

var mode: String = "main"          # main / shop / records
var t: float = 0.0
var _intro_t: float = 0.0
var selected_char: int = 0
var selected_diff: int = 1
var _buttons: Array = []
var _hover_id: String = ""
var _overlay_t: float = 0.0
var _starting: bool = false
var _tip: String = ""
var _tip_t: float = 0.0
var _shop_flash: float = 0.0
var _shop_flash_id: String = ""
var _char_slide: float = 1.0
var _bg: ColorRect

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	AudioManager.set_mode("menu")
	AudioManager.set_boss_mode(false)
	# Восстанавливаем прошлый выбор.
	var last_char := str(SaveManager.get_setting("last_character", "astra"))
	var last_diff := str(SaveManager.get_setting("last_difficulty", "normal"))
	var ci := _char_index(last_char)
	if ci >= 0:
		selected_char = ci
	var di := _diff_index(last_diff)
	if di >= 0:
		selected_diff = di
	_tip = GameData.random_tip()
	queue_redraw()

func _char_index(id: String) -> int:
	for i in GameData.characters.size():
		if str(GameData.characters[i].get("id", "")) == id:
			return i
	return -1

func _diff_index(id: String) -> int:
	for i in GameData.difficulties.size():
		if str(GameData.difficulties[i].get("id", "")) == id:
			return i
	return -1

func _process(delta: float) -> void:
	t += delta
	_intro_t += delta
	_overlay_t = move_toward(_overlay_t, 1.0 if mode != "main" else 0.0, delta * 5.5)
	_shop_flash = maxf(0.0, _shop_flash - delta)
	_tip_t += delta
	if _tip_t > 10.0:
		_tip_t = 0.0
		_tip = GameData.random_tip()
	_char_slide = move_toward(_char_slide, 1.0, delta * 5.0)
	# Обновляем кнопки для hover до _draw (на случай если мышь не двигалась).
	_update_hover()
	queue_redraw()

func _update_hover() -> void:
	var m := get_local_mouse_position()
	var new_id := ""
	for b in _buttons:
		if (b.rect as Rect2).has_point(m):
			new_id = str(b.id)
			break
	if new_id != _hover_id:
		_hover_id = new_id
		if new_id != "":
			AudioManager.play("ui_hover", -10.0)

# ---------------------------------------------------------------------------
# Ввод
# ---------------------------------------------------------------------------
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

func _handle_press(pos: Vector2) -> void:
	if _starting or _intro_t < 0.25:
		return
	for b in _buttons:
		if (b.rect as Rect2).has_point(pos):
			_on_action(str(b.action), b.data)
			return

func _on_action(action: String, data: Variant = null) -> void:
	match action:
		"char":
			var idx := int(data)
			if idx != selected_char:
				selected_char = idx
				_char_slide = 0.0
				AudioManager.play("ui_click")
				SaveManager.set_setting("last_character", str(GameData.characters[selected_char].id))
		"diff":
			var idx := int(data)
			if idx != selected_diff:
				selected_diff = idx
				AudioManager.play("ui_click")
				SaveManager.set_setting("last_difficulty", str(GameData.difficulties[selected_diff].id))
		"play":
			_start_run()
		"shop":
			mode = "shop"
			_overlay_t = 0.0
			AudioManager.play("ui_click")
		"records":
			mode = "records"
			_overlay_t = 0.0
			AudioManager.play("ui_click")
		"close":
			mode = "main"
			AudioManager.play("ui_click")
		"mute":
			AudioManager.toggle_muted()
			AudioManager.play("ui_click")
		"buy":
			_buy_upgrade(str(data))

func _buy_upgrade(id: String) -> void:
	if SaveManager.buy_upgrade(id):
		_shop_flash = 0.45
		_shop_flash_id = id
		AudioManager.play("buy")
	else:
		AudioManager.play("ui_click", -8.0, 0.7)

func _start_run() -> void:
	if _starting:
		return
	_starting = true
	SaveManager.set_setting("last_character", str(GameData.characters[selected_char].id))
	SaveManager.set_setting("last_difficulty", str(GameData.difficulties[selected_diff].id))
	AudioManager.play("levelup", -6.0, 1.05)
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		if mode != "main":
			if k.keycode == KEY_ESCAPE:
				mode = "main"
				AudioManager.play("ui_click")
				get_viewport().set_input_as_handled()
			return
		match k.keycode:
			KEY_LEFT, KEY_A:
				_on_action("char", wrapi(selected_char - 1, 0, GameData.characters.size()))
			KEY_RIGHT, KEY_D:
				_on_action("char", wrapi(selected_char + 1, 0, GameData.characters.size()))
			KEY_UP, KEY_W:
				_on_action("diff", wrapi(selected_diff - 1, 0, GameData.difficulties.size()))
			KEY_DOWN, KEY_S:
				_on_action("diff", wrapi(selected_diff + 1, 0, GameData.difficulties.size()))
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_start_run()
			KEY_M:
				_on_action("mute")
			_:
				return
		get_viewport().set_input_as_handled()

func _btn(rect: Rect2, action: String, data: Variant = null, id: String = "") -> void:
	_buttons.append({"rect": rect, "action": action, "data": data, "id": id if id != "" else action + ":" + str(data)})

func _is_hover(id: String) -> bool:
	return _hover_id == id

# ---------------------------------------------------------------------------
# Отрисовка
# ---------------------------------------------------------------------------
func _draw() -> void:
	_buttons.clear()
	# Плавное появление.
	var intro := clampf(_intro_t / 0.55, 0.0, 1.0)
	var slide := (1.0 - (1.0 - pow(1.0 - intro, 3.0))) * 22.0
	if mode == "main":
		_draw_main(slide, intro)
	else:
		_draw_main(0.0, 1.0)
		_draw_overlay()

func _draw_main(slide: float, intro: float) -> void:
	# Декоративное свечение в верхней части.
	draw_circle(Vector2(W * 0.5, 150.0), 300.0, Color(DK.C_PURPLE.r, DK.C_PURPLE.g, DK.C_PURPLE.b, 0.055 * intro))
	# Верхняя панель: золото и звук.
	var gold_pill := Rect2(24.0, 24.0, 124.0, 36.0)
	DK.panel(self, gold_pill, Color(0.06, 0.04, 0.15, 0.85), Color(DK.C_GOLD.r, DK.C_GOLD.g, DK.C_GOLD.b, 0.4), 18, 1)
	DK.draw_icon(self, "gold", Vector2(44, 42), 22.0, DK.C_GOLD)
	DK.text(self, str(SaveManager.get_gold()), Vector2(62, 49), 20, DK.C_TEXT, DK.FONT_BLACK)
	var muted: bool = AudioManager.muted
	DK.panel(self, MUTE_RECT, Color(0.06, 0.04, 0.15, 0.85), Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.45 if not muted else 0.2), 14, 1)
	DK.draw_icon(self, "sound_off" if muted else "sound_on", MUTE_RECT.get_center(), 25.0, DK.C_DIM if muted else DK.C_CYAN)
	_btn(MUTE_RECT, "mute", null, "mute")

	# Заголовок.
	var ty := -slide
	var logo_a := intro
	# Сигила над заголовком.
	var sig := Vector2(W * 0.5, 78.0 + ty)
	DK.poly(self, DK.star_points(sig, 13.0, 4.0, 4, 0.0), Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.9 * logo_a))
	draw_line(Vector2(210, sig.y), Vector2(330, sig.y), Color(DK.C_PURPLE.r, DK.C_PURPLE.g, DK.C_PURPLE.b, 0.4 * logo_a), 1.5, true)
	draw_line(Vector2(390, sig.y), Vector2(510, sig.y), Color(DK.C_PURPLE.r, DK.C_PURPLE.g, DK.C_PURPLE.b, 0.4 * logo_a), 1.5, true)
	draw_circle(Vector2(190, sig.y), 2.5, Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.6 * logo_a))
	draw_circle(Vector2(530, sig.y), 2.5, Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.6 * logo_a))
	# Название в две строки.
	DK.text_shadow(self, "АСТРАЛЬНЫЙ", Vector2(0, 136.0 + ty), 54, Color(0.86, 0.82, 1.0, logo_a), DK.FONT_BLACK, HORIZONTAL_ALIGNMENT_CENTER, W)
	# Свечение под «ШТОРМ».
	draw_circle(Vector2(W * 0.5, 180.0 + ty), 160.0, Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.06 * logo_a))
	DK.text_shadow(self, "ШТОРМ", Vector2(0, 200.0 + ty), 74, Color(0.55, 0.93, 1.0, logo_a), DK.FONT_BLACK, HORIZONTAL_ALIGNMENT_CENTER, W)
	DK.text_center(self, "ВЫЖИВИ В БЕЗДНЕ  ·  8 МИНУТ  ·  3 БОССА", W * 0.5, 234.0 + ty, 14, Color(DK.C_MUTED.r, DK.C_MUTED.g, DK.C_MUTED.b, logo_a), DK.FONT_BOLD)

	# Карты персонажей.
	for i in GameData.characters.size():
		_draw_char_card(i, GameData.characters[i], intro)
	# Сложность.
	var diff_cfg: Dictionary = GameData.difficulties[selected_diff]
	var dcol := Color(str(diff_cfg.get("color", "#4de8ff")))
	DK.text(self, "СЛОЖНОСТЬ", Vector2(44, 694.0), 14, DK.C_CYAN, DK.FONT_BLACK)
	DK.text_right(self, str(diff_cfg.get("name", "")).to_upper(), 676.0, 694.0, 14, Color(lerpf(dcol.r, Color.WHITE.r, 0.3), lerpf(dcol.g, Color.WHITE.g, 0.3), lerpf(dcol.b, Color.WHITE.b, 0.3), 1.0), DK.FONT_BLACK)
	var seg_w := (DIFF_RECT.size.x - 16.0) / 3.0
	for i in GameData.difficulties.size():
		var cfg: Dictionary = GameData.difficulties[i]
		var col := Color(str(cfg.get("color", "#4de8ff")))
		var r := Rect2(DIFF_RECT.position.x + i * (seg_w + 8.0), DIFF_RECT.position.y, seg_w, DIFF_RECT.size.y)
		var sel := i == selected_diff
		var hov := _is_hover("diff:%d" % i)
		var bg := Color(col.r, col.g, col.b, 0.26 if sel else (0.12 if hov else 0.055))
		DK.panel(self, r, bg, Color(col.r, col.g, col.b, 0.95 if sel else 0.3), 16, 2 if sel else 1, 10 if sel else 0, Color(col.r, col.g, col.b, 0.3))
		DK.text_center(self, str(cfg.get("short", cfg.get("name", ""))), r.position.x + seg_w * 0.5, r.position.y + 32.0, 19, Color(lerpf(col.r, Color.WHITE.r, 0.55), lerpf(col.g, Color.WHITE.g, 0.55), lerpf(col.b, Color.WHITE.b, 0.55), 1.0) if sel else DK.C_MUTED, DK.FONT_BLACK if sel else DK.FONT_BOLD)
		_btn(r, "diff", i, "diff:%d" % i)
	DK.text_center(self, str(diff_cfg.get("desc", "")), W * 0.5, 780.0, 14, DK.C_MUTED, DK.FONT_REG)

	# Кнопка старта.
	var play_hover := _is_hover("play") and mode == "main"
	var pulse := 0.5 + 0.5 * sin(t * 3.2)
	if not play_hover:
		draw_circle(Vector2(W * 0.5, PLAY_RECT.get_center().y), 190.0, Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.03 + 0.02 * pulse))
	DK.button(self, PLAY_RECT, "НАЧАТЬ ЗАБЕГ", DK.C_CYAN, play_hover, false, 31, "Выживи 8 минут и одолей Аватара Пустоты")
	# Маленькие звёзды на кнопке.
	DK.poly(self, DK.star_points(Vector2(PLAY_RECT.position.x + 46.0, PLAY_RECT.position.y + 37.0), 12.0, 4.0, 4, 0.0), Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.9))
	DK.poly(self, DK.star_points(Vector2(PLAY_RECT.end.x - 46.0, PLAY_RECT.position.y + 37.0), 12.0, 4.0, 4, 0.0), Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.9))
	_btn(PLAY_RECT, "play", null, "play")

	# Магазин и рекорды.
	_draw_secondary_button(SHOP_BTN, "shop", "МАГАЗИН", "shop", DK.C_GOLD, "4 улучшения × 5 рангов")
	_draw_secondary_button(RECORDS_BTN, "records", "РЕКОРДЫ", "trophy", DK.C_PURPLE, "лучшие забеги")

	# Сводка рекордов.
	var rec: Dictionary = SaveManager.get_records()
	var summary := [
		{"label": "ЛУЧШЕЕ ВРЕМЯ", "value": GameData.format_time(float(rec.get("best_time", 0.0))) if int(rec.get("runs", 0)) > 0 else "—", "color": DK.C_CYAN, "icon": "clock"},
		{"label": "РЕКОРД УРОВНЯ", "value": str(int(rec.get("best_level", 1))) if int(rec.get("runs", 0)) > 0 else "—", "color": DK.C_PURPLE, "icon": "xp"},
		{"label": "ПОБЕД", "value": str(int(rec.get("victories", 0))), "color": DK.C_GOLD, "icon": "trophy"}
	]
	var sw := 192.0
	for i in summary.size():
		var s: Dictionary = summary[i]
		var col: Color = s.color
		var r := Rect2(64.0 + i * (sw + 8.0), 972.0, sw, 68.0)
		DK.panel(self, r, Color(0.05, 0.033, 0.13, 0.78), Color(col.r, col.g, col.b, 0.25), 15, 1)
		DK.draw_icon(self, str(s.icon), r.position + Vector2(26, 34), 24.0, col)
		DK.text(self, str(s.label), r.position + Vector2(46, 25), 10, DK.C_MUTED, DK.FONT_BOLD)
		DK.text(self, str(s.value), r.position + Vector2(46, 51), 23, DK.C_TEXT, DK.FONT_BLACK)

	# Совет / подсказка.
	var tip_rect := Rect2(40.0, 1058.0, 640.0, 122.0)
	DK.panel(self, tip_rect, Color(0.052, 0.034, 0.135, 0.82), Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.22), 18, 1)
	DK.panel(self, Rect2(58.0, 1076.0, 38.0, 38.0), Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.12), Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.4), 11, 1)
	DK.draw_icon(self, "sparkle", Vector2(77.0, 1095.0), 24.0, DK.C_CYAN)
	DK.text(self, "СОВЕТ", Vector2(108.0, 1099.0), 15, DK.C_CYAN, DK.FONT_BLACK)
	var lines := DK.wrap_lines(_tip, tip_rect.size.x - 108.0 - 24.0, 17, DK.FONT_REG)
	for i in mini(lines.size(), 3):
		DK.text(self, lines[i], Vector2(108.0, 1124.0 + float(i) * 23.0), 17, Color(0.86, 0.83, 0.96, 0.92), DK.FONT_REG)
	DK.text_center(self, "v1.0.0  ·  Godot 4 Mobile  ·  игра работает полностью офлайн", W * 0.5, 1248.0, 13, Color(0.5, 0.46, 0.68, 0.7), DK.FONT_REG)

func _draw_secondary_button(rect: Rect2, action: String, label_txt: String, icon_id: String, color: Color, sub: String) -> void:
	var hov := _is_hover(action) and mode == "main"
	DK.panel(self, rect, Color(0.075, 0.048, 0.18, 0.9).lerp(color, 0.12 if hov else 0.03), Color(color.r, color.g, color.b, 0.75 if hov else 0.4), 18, 2 if hov else 1, 10 if hov else 0, Color(color.r, color.g, color.b, 0.28))
	DK.icon_badge(self, rect.position + Vector2(38, 30), 40.0, color, icon_id, Color(0.06, 0.04, 0.15, 0.95), 0.5, 12)
	DK.text(self, label_txt, rect.position + Vector2(66, 29), 20, DK.C_TEXT, DK.FONT_BLACK)
	DK.text(self, sub, rect.position + Vector2(66, 47), 12, DK.C_MUTED, DK.FONT_REG)
	_btn(rect, action, null, action)

func _draw_char_card(i: int, cfg: Dictionary, intro: float) -> void:
	var col := Color(str(cfg.get("color", "#4de8ff")))
	var accent := Color(str(cfg.get("accent", "#a978ff")))
	var r := Rect2(CARD_X0 + float(i) * (CARD_W + CARD_GAP), CARD_Y, CARD_W, CARD_H)
	var p := clampf((_intro_t - 0.08 - float(i) * 0.08) / 0.4, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - p, 3.0)
	if p <= 0.0:
		return
	var off_y := (1.0 - eased) * 34.0
	var rr := Rect2(r.position + Vector2(0, off_y), r.size)
	var sel := i == selected_char
	var hov := _is_hover("char:%d" % i) and mode == "main"
	var glow_a := (0.7 + 0.3 * sin(t * 3.0 + i)) if sel else 0.0
	if sel:
		DK.panel(self, rr.grow(4.0), Color(col.r, col.g, col.b, 0.07), Color(col.r, col.g, col.b, 0.38 * glow_a), 26, 2, 22, Color(col.r, col.g, col.b, 0.36 * glow_a))
	var bg_top := Color(0.105, 0.068, 0.24, 0.97 * eased) if sel else Color(0.065, 0.043, 0.155, 0.94 * eased)
	var bg_bottom := Color(0.06, 0.04, 0.15, 0.97 * eased)
	if hov and not sel:
		bg_bottom = Color(0.085, 0.055, 0.20, 0.97 * eased)
	DK.gradient_panel(self, rr, bg_top, bg_bottom, Color(col.r, col.g, col.b, (0.92 if sel else (0.55 if hov else 0.24)) * eased), 22, 2 if sel else 1, 12 if sel else 0, Color(0, 0, 0, 0.42))
	# Верхняя акцентная полоса.
	DK.panel(self, Rect2(rr.position.x + 22.0, rr.position.y + 1.0, rr.size.x - 44.0, 4.0), Color(col.r, col.g, col.b, (0.95 if sel else 0.35) * eased), Color(1, 1, 1, 0.0), 2, 0)
	# Плашка выбора.
	if sel:
		var pill := Rect2(rr.position.x + 52.0, rr.position.y + 12.0, 100.0, 24.0)
		DK.panel(self, pill, Color(col.r, col.g, col.b, 0.22), Color(col.r, col.g, col.b, 0.7), 12, 1)
		DK.text_center(self, "ВЫБРАН", rr.position.x + 102.0, rr.position.y + 29.0, 11, Color(lerpf(col.r, Color.WHITE.r, 0.45), lerpf(col.g, Color.WHITE.g, 0.45), lerpf(col.b, Color.WHITE.b, 0.45), 1.0), DK.FONT_BLACK)
	else:
		DK.text_center(self, "0%d" % (i + 1), rr.position.x + 102.0, rr.position.y + 29.0, 12, Color(0.58, 0.54, 0.76, 0.6), DK.FONT_BOLD)
	# Портрет.
	var pc := Vector2(rr.position.x + CARD_W * 0.5, rr.position.y + 146.0)
	draw_circle(pc + Vector2(0, -4), 68.0, Color(col.r, col.g, col.b, (0.14 if sel else 0.07) * eased))
	if sel:
		draw_arc(pc, 72.0, -t * 0.5, -t * 0.5 + PI * 1.25, 30, Color(col.r, col.g, col.b, 0.45), 2.0, true)
		draw_arc(pc, 72.0, PI - t * 0.5, PI - t * 0.5 + PI * 0.8, 24, Color(accent.r, accent.g, accent.b, 0.3), 1.6, true)
	HeroArt.draw_hero(self, str(cfg.get("id", "astra")), t, false, 1.0, 1.72, false)
	# Имя и титул.
	DK.text_center(self, str(cfg.get("name", "")), rr.position.x + CARD_W * 0.5, rr.position.y + 242.0, 27, Color(DK.C_TEXT.r, DK.C_TEXT.g, DK.C_TEXT.b, eased), DK.FONT_BLACK)
	DK.text_center(self, str(cfg.get("title", "")), rr.position.x + CARD_W * 0.5, rr.position.y + 262.0, 13, Color(lerpf(col.r, Color.WHITE.r, 0.25), lerpf(col.g, Color.WHITE.g, 0.25), lerpf(col.b, Color.WHITE.b, 0.25), 0.9 * eased), DK.FONT_BOLD)
	draw_line(Vector2(rr.position.x + 18.0, rr.position.y + 274.0), Vector2(rr.end.x - 18.0, rr.position.y + 274.0), Color(col.r, col.g, col.b, 0.22 * eased), 1.2, true)
	# Характеристики.
	var hp := int(round(float(cfg.get("hp", 100.0))))
	var spd := int(round(float(cfg.get("speed", 220.0))))
	var dmg_b := float(cfg.get("damage_bonus", 0.0))
	var stats := [
		["HP", str(hp), DK.C_PINK],
		["Скорость", str(spd), DK.C_CYAN],
		["Урон", ("+%d%%" % int(round(dmg_b * 100.0))) if dmg_b > 0.0 else "базовый", DK.C_ORANGE if dmg_b > 0.0 else DK.C_MUTED]
	]
	for k in stats.size():
		var sy := rr.position.y + 298.0 + float(k) * 23.0
		DK.text(self, str(stats[k][0]), Vector2(rr.position.x + 18.0, sy), 14, Color(DK.C_MUTED.r, DK.C_MUTED.g, DK.C_MUTED.b, eased), DK.FONT_REG)
		DK.text_right(self, str(stats[k][1]), rr.end.x - 18.0, sy, 14, Color((stats[k][2] as Color).r, (stats[k][2] as Color).g, (stats[k][2] as Color).b, eased), DK.FONT_BOLD)
	draw_line(Vector2(rr.position.x + 18.0, rr.position.y + 362.0), Vector2(rr.end.x - 18.0, rr.position.y + 362.0), Color(col.r, col.g, col.b, 0.22 * eased), 1.2, true)
	# Стартовые чары.
	var spell := GameData.spell(str(cfg.get("start_spell", "")))
	var sc := Color(str(spell.get("color", "#4de8ff")))
	DK.icon_badge(self, Vector2(rr.position.x + 37.0, rr.position.y + 384.0), 30.0, sc, str(spell.get("icon", "star")), Color(0.05, 0.032, 0.13, eased), 0.5, 9)
	DK.text(self, str(spell.get("name", "")), Vector2(rr.position.x + 57.0, rr.position.y + 389.0), 13, Color(DK.C_TEXT.r, DK.C_TEXT.g, DK.C_TEXT.b, 0.95 * eased), DK.FONT_BOLD)
	_btn(r, "char", i, "char:%d" % i)

# ---------------------------------------------------------------------------
# Оверлеи: магазин и рекорды
# ---------------------------------------------------------------------------
func _draw_overlay() -> void:
	var a := clampf(_overlay_t, 0.0, 1.0)
	draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.012, 0.06, 0.84 * a))
	var off := (1.0 - a) * 30.0
	if mode == "shop":
		_draw_shop(a, off)
	elif mode == "records":
		_draw_records(a, off)

func _draw_shop(a: float, off: float) -> void:
	var pr := Rect2(SHOP_PANEL.position + Vector2(0, off), SHOP_PANEL.size)
	DK.panel(self, pr, Color(0.058, 0.037, 0.14, 0.99), Color(DK.C_GOLD.r, DK.C_GOLD.g, DK.C_GOLD.b, 0.42), 28, 2, 26, Color(0, 0, 0, 0.55))
	draw_circle(Vector2(W * 0.5, pr.position.y + 40.0), 250.0, Color(DK.C_GOLD.r, DK.C_GOLD.g, DK.C_GOLD.b, 0.05))
	DK.draw_icon(self, "shop", Vector2(W * 0.5, pr.position.y + 46.0), 40.0, DK.C_GOLD)
	DK.text_center(self, "МАГАЗИН", W * 0.5, pr.position.y + 104.0, 44, DK.C_TEXT, DK.FONT_BLACK)
	DK.text_center(self, "Улучшения покупаются золотом и сохраняются навсегда", W * 0.5, pr.position.y + 128.0, 15, DK.C_MUTED, DK.FONT_REG)
	# Золото.
	var gp := Rect2(W * 0.5 - 112.0, pr.position.y + 144.0, 224.0, 42.0)
	DK.panel(self, gp, Color(0.11, 0.075, 0.10, 0.95), Color(DK.C_GOLD.r, DK.C_GOLD.g, DK.C_GOLD.b, 0.55), 21, 1)
	DK.draw_icon(self, "gold", gp.position + Vector2(28, 21), 24.0, DK.C_GOLD)
	DK.text(self, str(SaveManager.get_gold()), gp.position + Vector2(48, 29), 22, DK.C_GOLD, DK.FONT_BLACK)
	DK.text_right(self, "золота в копилке", gp.end.x - 18.0, gp.position.y + 27.0, 13, DK.C_MUTED, DK.FONT_REG)
	# Строки улучшений.
	var row_y0 := pr.position.y + 204.0
	var row_h := 172.0
	var row_gap := 12.0
	for i in GameData.upgrades.size():
		var cfg: Dictionary = GameData.upgrades[i]
		var r := Rect2(pr.position.x + 22.0, row_y0 + float(i) * (row_h + row_gap), pr.size.x - 44.0, row_h)
		_draw_shop_row(r, cfg, a)
	# Кнопка закрытия.
	var close_rect := Rect2(SHOP_CLOSE.position + Vector2(0, off), SHOP_CLOSE.size)
	DK.button(self, close_rect, "ЗАКРЫТЬ", DK.C_CYAN, _is_hover("close_shop"), false, 23)
	_btn(close_rect, "close", null, "close_shop")
	DK.text_center(self, "Рекорды и золото записываются в user://astral_storm_save.json", W * 0.5, pr.end.y - 24.0, 13, Color(0.55, 0.51, 0.72, 0.7), DK.FONT_REG)

func _draw_shop_row(rect: Rect2, cfg: Dictionary, a: float) -> void:
	var col := Color(str(cfg.get("color", "#ffd45c")))
	var id := str(cfg.get("id", ""))
	var lvl := SaveManager.get_upgrade_level(id)
	var max_rank := GameData.shop_max_rank
	var cost := SaveManager.get_upgrade_cost(id)
	var maxed := lvl >= max_rank or cost < 0
	var can_buy := not maxed and SaveManager.get_gold() >= cost
	var flash := (_shop_flash > 0.0 and _shop_flash_id == id)
	DK.panel(self, rect, Color(0.065, 0.043, 0.155, 0.94), Color(col.r, col.g, col.b, 0.85 if flash else 0.26), 18, 2 if flash else 1, 14 if flash else 0, Color(col.r, col.g, col.b, 0.35))
	DK.icon_badge(self, Vector2(rect.position.x + 54.0, rect.position.y + 60.0), 70.0, col, str(cfg.get("icon", "star")), Color(0.05, 0.032, 0.13, 0.98), 0.75, 20)
	DK.text(self, str(cfg.get("name", "")), rect.position + Vector2(102.0, 44.0), 24, DK.C_TEXT, DK.FONT_BLACK)
	DK.paragraph(self, str(cfg.get("desc", "")), rect.position + Vector2(102.0, 54.0), 300.0, 14, DK.C_MUTED, DK.FONT_REG, 3.0)
	# Ранг и пипсы.
	var pips_x := rect.position.x + 102.0
	var pips_y := rect.position.y + 126.0
	for k in max_rank:
		var px := pips_x + float(k) * 22.0
		if k < lvl:
			draw_circle(Vector2(px, pips_y), 6.5, col)
		else:
			draw_circle(Vector2(px, pips_y), 6.0, Color(1, 1, 1, 0.12))
	DK.text(self, "Ранг %d / %d" % [lvl, max_rank], Vector2(pips_x + float(max_rank) * 22.0 + 8.0, pips_y + 5.0), 14, DK.C_MUTED, DK.FONT_BOLD)
	var cur_bonus := float(cfg.get("per_rank", 0.0)) * float(lvl)
	var next_bonus := float(cfg.get("per_rank", 0.0)) * float(mini(lvl + 1, max_rank))
	var is_pct := str(cfg.get("icon", "")) != "heart"
	var cur_txt := ("+%d%%" % int(round(cur_bonus * 100.0))) if is_pct else ("+%d HP" % int(round(cur_bonus)))
	DK.text(self, "Сейчас: " + cur_txt, rect.position + Vector2(102.0, 154.0), 13, Color(lerpf(col.r, Color.WHITE.r, 0.25), lerpf(col.g, Color.WHITE.g, 0.25), lerpf(col.b, Color.WHITE.b, 0.25), 0.9), DK.FONT_BOLD)
	# Кнопка покупки.
	var buy_rect := Rect2(rect.end.x - 186.0, rect.position.y + 90.0, 168.0, 58.0)
	var hov := _is_hover("buy:" + id) and can_buy
	if maxed:
		DK.button(self, buy_rect, "МАКСИМУМ", DK.C_GOLD, false, true, 18)
	else:
		var label_txt := "КУПИТЬ"
		DK.button(self, buy_rect, label_txt, DK.C_GOLD, hov, not can_buy, 21)
		DK.draw_icon(self, "gold", Vector2(buy_rect.position.x + 30.0, buy_rect.position.y + 25.0), 20.0, DK.C_GOLD if can_buy else DK.C_DIM)
		DK.text_right(self, str(cost), buy_rect.end.x - 18.0, buy_rect.position.y + 33.0, 21, DK.C_TEXT if can_buy else DK.C_DIM, DK.FONT_BLACK)
		_btn(buy_rect, "buy", id, "buy:" + id)
	if not maxed:
		var nxt_txt := ("след: +%d%%" % int(round(next_bonus * 100.0))) if is_pct else ("след: +%d HP" % int(round(next_bonus)))
		DK.text_right(self, nxt_txt, rect.end.x - 20.0, rect.position.y + 40.0, 13, Color(DK.C_DIM.r, DK.C_DIM.g, DK.C_DIM.b, 0.9), DK.FONT_BOLD)

func _draw_records(a: float, off: float) -> void:
	var pr := Rect2(REC_PANEL.position + Vector2(0, off), REC_PANEL.size)
	DK.panel(self, pr, Color(0.058, 0.037, 0.14, 0.99), Color(DK.C_PURPLE.r, DK.C_PURPLE.g, DK.C_PURPLE.b, 0.5), 28, 2, 26, Color(0, 0, 0, 0.55))
	draw_circle(Vector2(W * 0.5, pr.position.y + 40.0), 250.0, Color(DK.C_PURPLE.r, DK.C_PURPLE.g, DK.C_PURPLE.b, 0.07))
	DK.draw_icon(self, "trophy", Vector2(W * 0.5, pr.position.y + 48.0), 46.0, DK.C_GOLD)
	DK.text_center(self, "РЕКОРДЫ", W * 0.5, pr.position.y + 112.0, 44, DK.C_TEXT, DK.FONT_BLACK)
	DK.text_center(self, "Летопись астральных забегов", W * 0.5, pr.position.y + 138.0, 15, DK.C_MUTED, DK.FONT_REG)
	var rec: Dictionary = SaveManager.get_records()
	var has_runs := int(rec.get("runs", 0)) > 0
	var rows := [
		{"label": "Лучшее время в шторме", "value": GameData.format_time(float(rec.get("best_time", 0.0))) if has_runs else "—", "icon": "clock", "color": DK.C_CYAN},
		{"label": "Рекордный уровень", "value": str(int(rec.get("best_level", 1))) if has_runs else "—", "icon": "xp", "color": DK.C_PURPLE},
		{"label": "Больше всего убийств за забег", "value": str(int(rec.get("best_kills", 0))) if has_runs else "—", "icon": "skull", "color": DK.C_MAGENTA},
		{"label": "Лучшее золото за забег", "value": "+%d" % int(rec.get("best_gold", 0)) if has_runs else "—", "icon": "gold", "color": DK.C_GOLD},
		{"label": "Побед всего", "value": str(int(rec.get("victories", 0))), "icon": "trophy", "color": DK.C_GOLD},
		{"label": "Побед на сложности «Кошмар»", "value": str(int(rec.get("nightmare_victories", 0))), "icon": "boss", "color": DK.C_MAGENTA},
		{"label": "Всего забегов", "value": str(int(rec.get("runs", 0))), "icon": "dash", "color": DK.C_CYAN},
		{"label": "Всего повержено врагов", "value": str(int(rec.get("total_kills", 0))), "icon": "sparkle", "color": DK.C_GREEN}
	]
	var y0 := pr.position.y + 166.0
	for i in rows.size():
		var row: Dictionary = rows[i]
		var col: Color = row.color
		var r := Rect2(pr.position.x + 26.0, y0 + float(i) * 80.0, pr.size.x - 52.0, 72.0)
		DK.panel(self, r, Color(0.052, 0.034, 0.13, 0.88), Color(col.r, col.g, col.b, 0.22), 16, 1)
		DK.icon_badge(self, r.position + Vector2(40.0, 36.0), 46.0, col, str(row.icon), Color(0.06, 0.04, 0.15, 0.95), 0.55, 13)
		DK.text(self, str(row.label), r.position + Vector2(78.0, 44.0), 19, DK.C_MUTED, DK.FONT_BOLD)
		DK.text_right(self, str(row.value), r.end.x - 24.0, r.position.y + 47.0, 29, DK.C_TEXT, DK.FONT_BLACK)
	var close_rect := Rect2(REC_CLOSE.position + Vector2(0, off), REC_CLOSE.size)
	DK.button(self, close_rect, "ЗАКРЫТЬ", DK.C_CYAN, _is_hover("close_records"), false, 23)
	_btn(close_rect, "close", null, "close_records")
	DK.text_center(self, "Рекорды обновляются после каждого забега", W * 0.5, pr.end.y - 24.0, 13, Color(0.55, 0.51, 0.72, 0.7), DK.FONT_REG)
