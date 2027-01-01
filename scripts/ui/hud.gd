extends Control
## HUD: полоса опыта, уровень, HP, таймер, счётчики, панель чар, рывок,
## виртуальный джойстик, баннеры событий, полоса HP босса и стрелка к нему.

const VIGNETTE_SHADER := preload("res://shaders/hud_vignette.gdshader")
const W := 720.0
const H := 1280.0
const JOY_MAX := 64.0
const DASH_CENTER := Vector2(620.0, 1146.0)
const DASH_RADIUS := 58.0
const JOY_IDLE_CENTER := Vector2(146.0, 1092.0)

signal pause_requested

const PAUSE_RECT := Rect2(662.0, 138.0, 44.0, 44.0)

var game: Node = null
var controls_enabled: bool = true
var touch_device: bool = false

# Джойстик.
var joy_index: int = -99
var joy_active: bool = false
var joy_origin: Vector2 = JOY_IDLE_CENTER
var joy_offset: Vector2 = Vector2.ZERO
var joy_vec: Vector2 = Vector2.ZERO
var _mouse_joy: bool = false

# Визуальные таймеры.
var _t: float = 0.0
var _hurt: float = 0.0
var _dash_flash: float = 0.0
var _dash_denied: float = 0.0
var _banners: Array = []
var _combo_pulse: float = 0.0
var _vignette: ColorRect
var _vmat: ShaderMaterial
var _last_hp: float = -1.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	touch_device = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	_vignette = ColorRect.new()
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vmat = ShaderMaterial.new()
	_vmat.shader = VIGNETTE_SHADER
	_vignette.material = _vmat
	add_child(_vignette)

func bind_game(p_game: Node) -> void:
	game = p_game
	controls_enabled = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	joy_active = false
	joy_index = -99
	joy_vec = Vector2.ZERO
	joy_offset = Vector2.ZERO
	_banners.clear()
	_hurt = 0.0
	_last_hp = -1.0

func set_controls_enabled(enabled: bool) -> void:
	controls_enabled = enabled
	mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE
	if not enabled:
		_release_joy()
		if game != null:
			game.set_move_input(Vector2.ZERO)

func show_banner(title: String, sub: String = "", color: Color = DK.C_CYAN, duration: float = 2.8) -> void:
	_banners.append({"title": title, "sub": sub, "color": color, "t": 0.0, "dur": duration})

func flash_hurt(amount: float = 0.8) -> void:
	_hurt = clampf(maxf(_hurt, amount), 0.0, 1.0)

func _release_joy() -> void:
	joy_active = false
	joy_index = -99
	_mouse_joy = false
	joy_vec = Vector2.ZERO
	joy_offset = Vector2.ZERO
	if game != null:
		game.set_move_input(Vector2.ZERO)

# ---------------------------------------------------------------------------
# Ввод
# ---------------------------------------------------------------------------
func _in_dash_button(pos: Vector2) -> bool:
	return pos.distance_to(DASH_CENTER) <= DASH_RADIUS + 16.0

func _in_joy_zone(pos: Vector2) -> bool:
	return pos.x < W * 0.5 and pos.y > 300.0

func _press_pointer(index: int, pos: Vector2) -> void:
	if not controls_enabled:
		return
	if PAUSE_RECT.has_point(pos):
		AudioManager.play("ui_click")
		pause_requested.emit()
		return
	if _in_dash_button(pos):
		_dash_press()
		return
	if _in_joy_zone(pos) and not joy_active:
		joy_active = true
		joy_index = index
		joy_origin = Vector2(clampf(pos.x, 80.0, W * 0.5 - 70.0), clampf(pos.y, 380.0, H - 150.0))
		joy_offset = Vector2.ZERO
		joy_vec = Vector2.ZERO
		if game != null:
			game.set_move_input(Vector2.ZERO)
		queue_redraw()

func _dash_press() -> void:
	if game == null:
		return
	var ok: bool = game.try_dash()
	if ok:
		_dash_flash = 0.22
	else:
		_dash_denied = 0.2

func _move_pointer(index: int, pos: Vector2) -> void:
	if not joy_active or index != joy_index:
		return
	joy_offset = pos - joy_origin
	if joy_offset.length() > JOY_MAX:
		joy_offset = joy_offset.normalized() * JOY_MAX
	var v := joy_offset / JOY_MAX
	if v.length() < 0.14:
		v = Vector2.ZERO
	else:
		v = v.normalized() * clampf((v.length() - 0.14) / 0.86, 0.0, 1.0)
	joy_vec = v
	if game != null:
		game.set_move_input(v)

func _release_pointer(index: int) -> void:
	if joy_active and index == joy_index:
		_release_joy()
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_press_pointer(st.index, st.position)
		else:
			_release_pointer(st.index)
		accept_event()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_move_pointer(sd.index, sd.position)
		accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_mouse_joy = false
				if _in_joy_zone(mb.position):
					_mouse_joy = true
				_press_pointer(-1, mb.position)
			else:
				_release_pointer(-1)
			accept_event()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _mouse_joy and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_move_pointer(-1, mm.position)
			accept_event()

# ---------------------------------------------------------------------------
# Обновление
# ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	_t += delta
	_hurt = maxf(0.0, _hurt - delta * 2.4)
	_dash_flash = maxf(0.0, _dash_flash - delta)
	_dash_denied = maxf(0.0, _dash_denied - delta)
	if not _banners.is_empty():
		_banners[0]["t"] += delta
		if float(_banners[0]["t"]) >= float(_banners[0]["dur"]):
			_banners.pop_front()
	if _vmat != null:
		_vmat.set_shader_parameter("hurt", _hurt)
		var low := 0.0
		if game != null and game.player_max_hp > 0.0:
			var ratio: float = game.player_hp / game.player_max_hp
			if ratio < 0.32:
				low = 1.0 - ratio / 0.32
		_vmat.set_shader_parameter("low_hp", low)
	# Принудительное обновление, если игра на паузе/прокачке тоже нужно отрисовывать HUD.
	queue_redraw()

func _draw() -> void:
	if game == null:
		return
	_draw_top()
	_draw_artifacts()
	_draw_banners()
	_draw_spell_panel()
	_draw_boss_indicator()
	_draw_joystick()
	_draw_dash_button()
	_draw_pause_button()

func _draw_pause_button() -> void:
	DK.panel(self, PAUSE_RECT, Color(0.055, 0.035, 0.14, 0.82), Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.4), 12, 1)
	DK.draw_icon(self, "pause", PAUSE_RECT.get_center(), 22.0, DK.C_CYAN, 0.9)

func _draw_top() -> void:
	# Полоса опыта.
	var xp_ratio: float = game.xp / maxf(1.0, game.xp_needed)
	var xp_rect := Rect2(20, 16, 680, 16)
	DK.bar(self, xp_rect, xp_ratio, DK.C_CYAN, Color(0.035, 0.025, 0.09, 0.92), Color(0.55, 0.45, 0.95, 0.35))
	# Переливающийся блик поверх заполнения.
	var fill_w := maxf(0.0, (xp_rect.size.x - 4.0) * clampf(xp_ratio, 0.0, 1.0))
	if fill_w > 6.0:
		DK.panel(self, Rect2(22, 19, fill_w, 4), Color(0.85, 0.75, 1.0, 0.38), Color(1, 1, 1, 0.0), 2, 0)
	# Маленькие звёздочки на полосе (деления).
	for k in range(1, 5):
		var sx := 20.0 + 680.0 * float(k) / 5.0
		draw_line(Vector2(sx, 19), Vector2(sx, 29), Color(0.02, 0.01, 0.07, 0.28), 1.0)
	# Бейдж уровня.
	var lv_rect := Rect2(20, 42, 94, 46)
	DK.panel(self, lv_rect, Color(0.10, 0.06, 0.24, 0.95), Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.65), 15, 2, 8, Color(0, 0, 0, 0.35))
	DK.draw_icon(self, "xp", Vector2(43, 65), 24, DK.C_CYAN)
	DK.text(self, "УР.%d" % int(game.level), Vector2(58, 74), 21, DK.C_TEXT, DK.FONT_BLACK)
	# HP.
	var hp_ratio: float = clampf(game.player_hp / maxf(1.0, game.player_max_hp), 0.0, 1.0)
	var hp_color := DK.C_GREEN.lerp(DK.C_RED, clampf((0.45 - hp_ratio) / 0.4, 0.0, 1.0))
	if hp_ratio < 0.3:
		hp_color = hp_color.lerp(Color.WHITE, 0.25 + 0.25 * sin(_t * 8.0))
	var hp_rect := Rect2(20, 101, 248, 28)
	DK.bar(self, hp_rect, hp_ratio, hp_color, Color(0.03, 0.02, 0.08, 0.9), Color(0.65, 0.55, 0.95, 0.3), 14)
	DK.draw_icon(self, "heart", Vector2(38, 115), 22, DK.C_PINK if hp_ratio < 0.3 else Color("#ff8fb3"))
	DK.text_center(self, "%d / %d" % [int(ceil(game.player_hp)), int(round(game.player_max_hp))], 160, 121, 19, Color.WHITE, DK.FONT_BLACK)
	# Таймер.
	var timer_text := GameData.format_time(game.run_time)
	DK.draw_icon(self, "clock", Vector2(314, 83), 20, DK.C_MUTED)
	DK.text_center(self, timer_text, 372, 86, 40, DK.C_TEXT, DK.FONT_BLACK)
	var sub_time := ""
	if game.boss != null:
		sub_time = "БОСС · " + str(game.boss.display_name).to_upper()
	elif float(game.next_boss_time) > 0.0:
		sub_time = "ДО БОССА " + GameData.format_time(maxf(0.0, float(game.next_boss_time) - float(game.run_time)))
	else:
		sub_time = "ФИНАЛЬНАЯ ФАЗА"
	DK.text_center(self, sub_time, 365, 128, 15, DK.C_MAGENTA if game.boss != null else DK.C_MUTED, DK.FONT_BOLD)
	# Счётчики.
	_draw_counter(Rect2(482, 100, 98, 30), "skull", str(int(game.kills)), DK.C_MAGENTA)
	_draw_counter(Rect2(588, 100, 112, 30), "gold", str(int(game.gold_run)), DK.C_GOLD)

func _draw_counter(rect: Rect2, icon_id: String, value: String, color: Color) -> void:
	DK.panel(self, rect, Color(0.045, 0.03, 0.12, 0.88), Color(color.r, color.g, color.b, 0.3), 15, 1)
	DK.draw_icon(self, icon_id, rect.position + Vector2(17, 15), 20, color)
	DK.text_right(self, value, rect.end.x - 12.0, rect.position.y + 22.0, 19, DK.C_TEXT, DK.FONT_BLACK)

func _draw_artifacts() -> void:
	var keys: Array = game.artifacts.keys()
	if keys.is_empty():
		return
	var n := mini(keys.size(), 6)
	for i in n:
		var id: String = keys[i]
		var cfg := GameData.artifact(id)
		var lvl: int = int(game.artifacts[id])
		var center := Vector2(36.0 + i * 37.0, 151.0)
		DK.icon_badge(self, center, 32.0, Color(str(cfg.get("color", "#a978ff"))), str(cfg.get("icon", "star")), Color(0.06, 0.04, 0.15, 0.9), 0.55, 9)
		# Уровень артефакта.
		DK.text_right(self, str(lvl), center.x + 15.0, center.y + 14.0, 12, DK.C_GOLD, DK.FONT_BLACK)

func _draw_spell_panel() -> void:
	var ids: Array = game.spells.keys()
	if ids.is_empty():
		return
	var start_y := 268.0
	for i in mini(ids.size(), 6):
		var id: String = ids[i]
		var cfg := GameData.spell(id)
		var lvl: int = int(game.spells[id])
		var col := Color(str(cfg.get("color", "#4de8ff")))
		var center := Vector2(668.0, start_y + i * 60.0)
		var rect := Rect2(center.x - 27.0, center.y - 25.0, 54.0, 50.0)
		DK.panel(self, rect, Color(0.055, 0.035, 0.14, 0.88), Color(col.r, col.g, col.b, 0.5), 14, 1, 6, Color(0, 0, 0, 0.3))
		DK.draw_icon(self, str(cfg.get("icon", "star")), center + Vector2(0, -5), 31.0, col)
		# Кулдаун: тёмный сектор поверх иконки.
		var ratio: float = game.spell_cd_ratio(id)
		if ratio > 0.01:
			draw_rect(Rect2(center.x - 20.0, center.y + 13.0, 40.0, 4.0), Color(0, 0, 0, 0.5))
			draw_rect(Rect2(center.x - 20.0, center.y + 13.0, 40.0 * (1.0 - ratio), 4.0), col)
		# Пипсы уровня.
		var max_lv := GameData.spell_max_level(id)
		var pip_w := 5.0
		var gap := 2.0
		var total := max_lv * pip_w + (max_lv - 1) * gap
		var px := center.x - total * 0.5
		for p in max_lv:
			var on := p < lvl
			draw_circle(Vector2(px + p * (pip_w + gap) + pip_w * 0.5, center.y + 21.0), 2.0 if not on else 2.5, col if on else Color(1, 1, 1, 0.16))

func _draw_banners() -> void:
	if _banners.is_empty():
		return
	var b: Dictionary = _banners[0]
	var t := float(b["t"])
	var dur := float(b["dur"])
	var enter := clampf(t / 0.22, 0.0, 1.0)
	var leave := clampf((dur - t) / 0.32, 0.0, 1.0)
	var a := minf(enter, leave)
	if a <= 0.01:
		return
	var col: Color = b["color"]
	var has_sub := str(b["sub"]) != ""
	var w := 520.0
	var h := 62.0 if has_sub else 46.0
	var y := 190.0 - (1.0 - enter) * 18.0
	var rect := Rect2(W * 0.5 - w * 0.5, y, w, h)
	DK.panel(self, rect, Color(0.055, 0.03, 0.14, 0.93 * a), Color(col.r, col.g, col.b, 0.8 * a), 16, 2, 14, Color(col.r, col.g, col.b, 0.22 * a))
	draw_rect(Rect2(rect.position.x + 14.0, rect.position.y + 12.0, 4.0, h - 24.0), Color(col.r, col.g, col.b, a))
	DK.text_center(self, str(b["title"]), W * 0.5 + 4.0, y + 30.0, 23, Color(lerpf(col.r, Color.WHITE.r, 0.55), lerpf(col.g, Color.WHITE.g, 0.55), lerpf(col.b, Color.WHITE.b, 0.55), a), DK.FONT_BLACK)
	if has_sub:
		DK.text_center(self, str(b["sub"]), W * 0.5 + 4.0, y + 50.0, 15, Color(DK.C_MUTED.r, DK.C_MUTED.g, DK.C_MUTED.b, a), DK.FONT_REG)

func _draw_joystick() -> void:
	var center := JOY_IDLE_CENTER
	var offset := Vector2.ZERO
	var active := joy_active
	if active:
		center = joy_origin
		offset = joy_offset
	# Подложка.
	if active:
		draw_circle(center, 86.0, Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.06))
		draw_circle(center, 68.0, Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.07))
	DK.panel(self, Rect2(center.x - 68.0, center.y - 68.0, 136.0, 136.0), Color(0.06, 0.04, 0.15, 0.42 if active else 0.28), Color(DK.C_PURPLE.r, DK.C_PURPLE.g, DK.C_PURPLE.b, 0.55 if active else 0.28), 68, 2)
	draw_arc(center, 46.0, 0.0, TAU, 32, Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.22 if active else 0.12), 1.6, true)
	# 4 засечки направления.
	for k in 4:
		var a := float(k) * PI * 0.5
		var dv := Vector2(cos(a), sin(a))
		draw_line(center + dv * 54.0, center + dv * 62.0, Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.45 if active else 0.22), 2.0, true)
	# Ручка.
	var knob := center + offset
	var knob_col := DK.C_CYAN if active else Color(0.52, 0.42, 0.86, 0.75)
	var knob_r := 31.0 if active else 28.0
	draw_circle(knob, knob_r + 9.0, Color(knob_col.r, knob_col.g, knob_col.b, 0.12 if active else 0.06))
	DK.panel(self, Rect2(knob.x - knob_r, knob.y - knob_r, knob_r * 2.0, knob_r * 2.0), Color(0.10, 0.065, 0.25, 0.92 if active else 0.62), Color(knob_col.r, knob_col.g, knob_col.b, 0.95 if active else 0.5), int(knob_r), 2, 8 if active else 0, Color(knob_col.r, knob_col.g, knob_col.b, 0.4))
	DK.draw_icon(self, "sparkle", knob, 24.0 if active else 20.0, knob_col, 1.0 if active else 0.55)
	# Подсказка.
	if not active:
		var hint := "WASD / СТРЕЛКИ" if not touch_device else "ЛЕВАЯ ПОЛОВИНА ЭКРАНА"
		DK.text_center(self, hint, JOY_IDLE_CENTER.x, JOY_IDLE_CENTER.y + 92.0, 12, Color(0.62, 0.58, 0.8, 0.6), DK.FONT_BOLD)

func _draw_dash_button() -> void:
	var cd_left: float = float(game.dash_cd_left)
	var cd_total: float = maxf(0.001, float(game.dash_cd_total))
	var ready := cd_left <= 0.0001
	var col := DK.C_CYAN if ready else Color(0.48, 0.43, 0.68)
	if _dash_denied > 0.0:
		col = DK.C_RED
	var center := DASH_CENTER
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	if ready:
		draw_circle(center, 74.0 + pulse * 3.0, Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.055 + 0.03 * pulse))
	if _dash_flash > 0.0:
		var fp := 1.0 - _dash_flash / 0.22
		draw_arc(center, 60.0 + fp * 26.0, 0.0, TAU, 36, Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 1.0 - fp), 3.0, true)
	DK.panel(self, Rect2(center.x - DASH_RADIUS, center.y - DASH_RADIUS, DASH_RADIUS * 2.0, DASH_RADIUS * 2.0), Color(0.075, 0.048, 0.19, 0.9), Color(col.r, col.g, col.b, 0.85 if ready else 0.4), int(DASH_RADIUS), 2, 10 if ready else 0, Color(col.r, col.g, col.b, 0.32))
	DK.draw_icon(self, "dash", center + Vector2(0, -8), 44.0, col if ready else DK.C_DIM)
	# Кольцо кулдауна.
	if not ready:
		var frac := clampf(cd_left / cd_total, 0.0, 1.0)
		DK.arc(self, center, DASH_RADIUS - 5.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - frac), DK.C_CYAN, 5.0, 40)
		DK.text_center(self, "%.1f" % cd_left, center.x, center.y + 27.0, 18, DK.C_TEXT, DK.FONT_BLACK)
	else:
		DK.arc(self, center, DASH_RADIUS - 5.0, -PI * 0.5, -PI * 0.5 + TAU, Color(DK.C_CYAN.r, DK.C_CYAN.g, DK.C_CYAN.b, 0.45 + 0.25 * pulse), 2.2, 40)
		DK.text_center(self, "ГОТОВ", center.x, center.y + 31.0, 13, DK.C_CYAN, DK.FONT_BLACK)
	var hint := "SPACE" if not touch_device else "РЫВОК"
	DK.text_center(self, hint, center.x, center.y + 86.0, 13, Color(0.72, 0.67, 0.9, 0.75), DK.FONT_BOLD)

func _draw_boss_indicator() -> void:
	if game.boss == null or not is_instance_valid(game.boss):
		return
	var boss: Enemy = game.boss
	if boss.dead:
		return
	# Полоса HP босса.
	var w := 560.0
	var bx := W * 0.5 - w * 0.5
	var by := 164.0
	var ratio := clampf(boss.hp / maxf(1.0, boss.max_hp), 0.0, 1.0)
	DK.text_center(self, str(boss.display_name).to_upper(), W * 0.5, by - 5.0, 18, Color("#ffe0fb"), DK.FONT_BLACK)
	DK.bar(self, Rect2(bx, by, w, 18), ratio, DK.C_MAGENTA, Color(0.05, 0.02, 0.1, 0.92), Color(1.0, 0.45, 0.85, 0.5), 9)
	for k in range(1, 4):
		draw_line(Vector2(bx + w * k / 4.0, by + 2.0), Vector2(bx + w * k / 4.0, by + 16.0), Color(0.05, 0.02, 0.1, 0.35), 1.5)
	DK.text_center(self, "%d / %d" % [int(ceil(boss.hp)), int(round(boss.max_hp))], W * 0.5, by + 14.0, 12, Color(1, 1, 1, 0.9), DK.FONT_BOLD)
	# Стрелка-индикатор, если босс за экраном.
	var rel: Vector2 = boss.position - game.player.position
	var screen_pos: Vector2 = Vector2(W * 0.5, H * 0.5) + rel
	var margin_x := 54.0
	var top_m := 238.0
	var bottom_m := 1060.0
	var inside: bool = screen_pos.x >= margin_x and screen_pos.x <= W - margin_x and screen_pos.y >= top_m and screen_pos.y <= bottom_m
	if inside:
		return
	var dir: Vector2 = (screen_pos - Vector2(W * 0.5, H * 0.5)).normalized()
	# Пересечение луча из центра с прямоугольником безопасной зоны.
	var cx := W * 0.5
	var cy := H * 0.5
	var tx := 99999.0
	var ty := 99999.0
	if absf(dir.x) > 0.0001:
		var bx_edge := (W - margin_x) if dir.x > 0.0 else margin_x
		tx = (bx_edge - cx) / dir.x
	if absf(dir.y) > 0.0001:
		var by_edge := bottom_m if dir.y > 0.0 else top_m
		ty = (by_edge - cy) / dir.y
	var tt := minf(tx, ty)
	var p: Vector2 = Vector2(cx, cy) + dir * tt
	var pulse := 0.6 + 0.4 * sin(_t * 6.0)
	var col := Color("#ff6fe0")
	DK.draw_icon(self, "boss", p - dir * 8.0, 40.0 + pulse * 4.0, col)
	# Треугольник-указатель.
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var tip: Vector2 = p + dir * 30.0
	var base: Vector2 = p + dir * 12.0
	DK.poly(self, PackedVector2Array([tip, base + perp * 13.0, base - perp * 13.0]), Color(col.r, col.g, col.b, 0.95))
	DK.poly(self, PackedVector2Array([tip + dir * 6.0, base + dir * 7.0 + perp * 7.0, base + dir * 7.0 - perp * 7.0]), Color(1, 1, 1, 0.9))
	# Дистанция.
	var dist_m := int(round(rel.length() / 12.0))
	DK.text_center(self, "%d м" % dist_m, p.x, p.y + 42.0, 13, Color(1, 0.85, 0.98, 0.9), DK.FONT_BOLD)
