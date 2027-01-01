extends Control
## Экран прокачки: три карты (чары / артефакт / мгновенный дар), реролл (2 за забег).

signal card_chosen(card: Dictionary)
signal reroll_requested

const W := 720.0
const H := 1280.0
const CARD_X := 48.0
const CARD_W := 624.0
const CARD_H := 224.0
const CARD_Y0 := 286.0
const CARD_GAP := 18.0
const REROLL_RECT := Rect2(190.0, 1072.0, 340.0, 66.0)

var cards: Array = []
var rerolls_left: int = 2
var level: int = 1
var pending_count: int = 1
var t: float = 0.0
var hover: int = -1
var locked: bool = false
var _enter_sound_played: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process_unhandled_input(true)
	queue_redraw()

func present(p_cards: Array, p_rerolls: int, p_level: int, p_pending: int) -> void:
	cards = p_cards
	rerolls_left = p_rerolls
	level = p_level
	pending_count = p_pending
	t = 0.0
	hover = -1
	locked = false
	visible = true
	queue_redraw()

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _card_rect(i: int) -> Rect2:
	return Rect2(CARD_X, CARD_Y0 + float(i) * (CARD_H + CARD_GAP), CARD_W, CARD_H)

func _card_at(pos: Vector2) -> int:
	for i in cards.size():
		if _card_rect(i).has_point(pos):
			return i
	return -1

func _choose(i: int) -> void:
	if locked or i < 0 or i >= cards.size():
		return
	locked = true
	AudioManager.play("buy", -4.0, 1.05)
	card_chosen.emit(cards[i])

func _reroll() -> void:
	if locked or rerolls_left <= 0:
		AudioManager.play("ui_click", -8.0, 0.7)
		return
	AudioManager.play("reroll", -2.0)
	reroll_requested.emit()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := _card_at((event as InputEventMouseMotion).position)
		if h != hover:
			hover = h
			if h >= 0:
				AudioManager.play("ui_hover", -10.0)
			queue_redraw()
	elif event is InputEventMouseButton:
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
	var idx := _card_at(pos)
	if idx >= 0:
		_choose(idx)
	elif REROLL_RECT.has_point(pos):
		_reroll()

func _unhandled_input(event: InputEvent) -> void:
	if not visible or locked:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		match k.keycode:
			KEY_1, KEY_KP_1:
				_choose(0)
				get_viewport().set_input_as_handled()
			KEY_2, KEY_KP_2:
				_choose(1)
				get_viewport().set_input_as_handled()
			KEY_3, KEY_KP_3:
				_choose(2)
				get_viewport().set_input_as_handled()
			KEY_R:
				_reroll()
				get_viewport().set_input_as_handled()

func _draw() -> void:
	# Затемнение.
	draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.012, 0.06, 0.84))
	draw_circle(Vector2(W * 0.5, 150), 280.0, Color(DK.C_PURPLE.r, DK.C_PURPLE.g, DK.C_PURPLE.b, 0.09))
	draw_circle(Vector2(W * 0.5, 150), 180.0, Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.07))
	# Заголовок.
	DK.text_center(self, "АСТРАЛЬНЫЙ ПОТОК СИЛЫ", W * 0.5, 96.0, 17, DK.C_CYAN, DK.FONT_BOLD)
	DK.text_shadow(self, "НОВЫЙ УРОВЕНЬ", Vector2(0, 170), 56, DK.C_TEXT, DK.FONT_BLACK, HORIZONTAL_ALIGNMENT_CENTER, W)
	# Звёзды вокруг заголовка.
	for k in 2:
		var sgn := -1.0 if k == 0 else 1.0
		DK.poly(self, DK.star_points(Vector2(W * 0.5 + sgn * 232.0, 146.0), 17.0, 5.0, 4, t * 0.5 + k), DK.C_GOLD if k == 0 else DK.C_CYAN)
	var lv_txt := "УРОВЕНЬ %d  ·  ВЫБЕРИ ОДИН ДАР" % level
	DK.text_center(self, lv_txt, W * 0.5, 214.0, 21, DK.C_MUTED, DK.FONT_BOLD)
	if pending_count > 1:
		var pill := Rect2(W * 0.5 - 105.0, 230.0, 210.0, 30.0)
		DK.panel(self, pill, Color(0.16, 0.08, 0.26, 0.95), Color(DK.C_GOLD.r, DK.C_GOLD.g, DK.C_GOLD.b, 0.7), 15, 1)
		DK.text_center(self, "ЕЩЁ ПОВЫШЕНИЙ: %d" % (pending_count - 1), W * 0.5, 251.0, 15, DK.C_GOLD, DK.FONT_BLACK)
	# Карты.
	for i in cards.size():
		_draw_card(i, cards[i])
	# Кнопка реролла.
	var can_reroll := rerolls_left > 0
	var hov := REROLL_RECT.has_point(get_local_mouse_position())
	DK.button(self, REROLL_RECT, "РЕРОЛЛ", DK.C_CYAN if can_reroll else DK.C_DIM, hov and can_reroll, not can_reroll, 24, "осталось: %d" % rerolls_left)
	DK.draw_icon(self, "reroll", Vector2(REROLL_RECT.position.x + 48.0, REROLL_RECT.position.y + 28.0), 28.0, DK.C_CYAN if can_reroll else DK.C_DIM)
	# Подсказка управления.
	DK.text_center(self, "1 · 2 · 3 — выбрать     R — реролл", W * 0.5, 1190.0, 16, Color(0.62, 0.58, 0.8, 0.75), DK.FONT_REG)
	DK.poly(self, DK.star_points(Vector2(W * 0.5, 1234.0), 10.0, 3.0, 4, t * 0.4), Color(DK.C_PURPLE.r, DK.C_PURPLE.g, DK.C_PURPLE.b, 0.6))

func _draw_card(i: int, card: Dictionary) -> void:
	var rect := _card_rect(i)
	var col := Color(str(card.get("color", "#4de8ff")))
	var delay := float(i) * 0.07
	var ap := clampf((t - delay) / 0.26, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - ap, 3.0)
	var offset_y := (1.0 - eased) * 46.0
	var offset_x := (1.0 - eased) * (60.0 if i % 2 == 0 else -60.0)
	var r := Rect2(rect.position + Vector2(offset_x, offset_y), rect.size)
	if ap <= 0.01:
		return
	var is_hover := (hover == i and ap >= 1.0)
	var dim := eased
	# Тень / свечение.
	if is_hover:
		DK.panel(self, r.grow(5.0), Color(col.r, col.g, col.b, 0.10), Color(col.r, col.g, col.b, 0.4), 26, 2, 20, Color(col.r, col.g, col.b, 0.4))
	DK.panel(self, r, Color(0.080, 0.052, 0.185, 0.97 * dim), Color(col.r, col.g, col.b, (0.95 if is_hover else 0.55) * dim), 22, 2, 14, Color(0, 0, 0, 0.4 * dim))
	# Акцентная полоса слева.
	DK.panel(self, Rect2(r.position.x + 10.0, r.position.y + 20.0, 5.0, r.size.y - 40.0), Color(col.r, col.g, col.b, dim), Color(1, 1, 1, 0), 3, 0)
	# Иконка.
	var icon_center := r.position + Vector2(88.0, 100.0)
	DK.icon_badge(self, icon_center, 104.0, col, str(card.get("icon", "star")), Color(0.05, 0.032, 0.13, dim), 0.85 * dim, 24)
	if is_hover:
		DK.arc(self, icon_center, 60.0, t * 1.8, t * 1.8 + PI * 0.7, Color(col.r, col.g, col.b, 0.65), 2.4, 18)
		DK.arc(self, icon_center, 60.0, t * 1.8 + PI, t * 1.8 + PI * 1.65, Color(col.r, col.g, col.b, 0.45), 2.0, 16)
	# Тип карты (чип справа сверху).
	var tag := str(card.get("tag", "ЧАРЫ"))
	var tag_w := DK.text_width(tag, 13, DK.FONT_BLACK) + 22.0
	var tag_rect := Rect2(r.end.x - tag_w - 18.0, r.position.y + 16.0, tag_w, 26.0)
	DK.panel(self, tag_rect, Color(col.r, col.g, col.b, 0.16 * dim), Color(col.r, col.g, col.b, 0.55 * dim), 13, 1)
	DK.text_center(self, tag, tag_rect.position.x + tag_w * 0.5, tag_rect.position.y + 18.0, 13, Color(lerpf(col.r, Color.WHITE.r, 0.35), lerpf(col.g, Color.WHITE.g, 0.35), lerpf(col.b, Color.WHITE.b, 0.35), dim), DK.FONT_BLACK)
	# Название.
	var tx := r.position.x + 162.0
	DK.text(self, str(card.get("name", "")), Vector2(tx, r.position.y + 62.0), 27, Color(DK.C_TEXT.r, DK.C_TEXT.g, DK.C_TEXT.b, dim), DK.FONT_BLACK)
	# Уровень.
	var lvl_text := str(card.get("level_text", ""))
	DK.text(self, lvl_text, Vector2(tx, r.position.y + 90.0), 17, Color(lerpf(col.r, Color.WHITE.r, 0.3), lerpf(col.g, Color.WHITE.g, 0.3), lerpf(col.b, Color.WHITE.b, 0.3), dim), DK.FONT_BOLD)
	# Описание следующего уровня.
	var desc := str(card.get("desc", ""))
	DK.paragraph(self, desc, Vector2(tx, r.position.y + 104.0), r.end.x - tx - 22.0, 18, Color(DK.C_TEXT.r, DK.C_TEXT.g, DK.C_TEXT.b, 0.94 * dim), DK.FONT_BOLD, 4.0)
	# Подпись/лор (одна строка).
	var sub := str(card.get("sub", ""))
	if sub != "":
		var sub_lines := DK.wrap_lines(sub, r.end.x - tx - 22.0, 14, DK.FONT_REG)
		if not sub_lines.is_empty():
			DK.text(self, sub_lines[0], Vector2(tx, r.position.y + 188.0), 14, Color(DK.C_MUTED.r, DK.C_MUTED.g, DK.C_MUTED.b, 0.9 * dim), DK.FONT_REG)
	# Пипсы уровней для чар/артефактов.
	var ctype := str(card.get("type", "spell"))
	if ctype != "boon":
		var max_lv: int = int(card.get("max_level", 5))
		var next_lv: int = int(card.get("next_level", 1))
		for k in max_lv:
			var px := r.position.x + 240.0 + float(k) * 19.0
			var py := r.position.y + 204.0
			if k < next_lv - 1:
				draw_circle(Vector2(px, py), 5.0, Color(col.r, col.g, col.b, dim))
			elif k == next_lv - 1:
				draw_circle(Vector2(px, py), 7.5, Color(col.r, col.g, col.b, 0.25 * dim))
				draw_circle(Vector2(px, py), 5.0, Color(col.r, col.g, col.b, dim))
				draw_arc(Vector2(px, py), 7.5, t * 2.2, t * 2.2 + PI * 1.3, 12, Color(1, 1, 1, 0.85 * dim), 1.6, true)
			else:
				draw_circle(Vector2(px, py), 5.0, Color(1, 1, 1, 0.12 * dim))
		DK.text_right(self, "макс. %d" % max_lv, r.end.x - 20.0, r.position.y + 209.0, 13, Color(DK.C_DIM.r, DK.C_DIM.g, DK.C_DIM.b, dim), DK.FONT_BOLD)
	else:
		DK.text_right(self, "без уровня", r.end.x - 20.0, r.position.y + 209.0, 13, Color(DK.C_DIM.r, DK.C_DIM.g, DK.C_DIM.b, dim), DK.FONT_BOLD)
	# Стрелка-призыв к выбору (пульсирует).
	if is_hover:
		var ax := r.end.x - 34.0
		var ay := r.position.y + 100.0
		var bob := sin(t * 5.0) * 3.0
		DK.poly(self, PackedVector2Array([Vector2(ax - 8.0 + bob, ay - 12.0), Vector2(ax + 8.0 + bob, ay), Vector2(ax - 8.0 + bob, ay + 12.0)]), Color(col.r, col.g, col.b, 0.95))
