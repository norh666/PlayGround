extends Node2D
## Game — ядро забега «Астрального шторма»: игрок, директор волн, враги, боссы,
## чары, артефакты, подборы, эффекты, прокачка, пауза и финал забега.
## Все числовые параметры берутся из data/*.json; узлы переиспользуются через пулы.

@onready var background: ColorRect = $BackgroundLayer/AstralBackground
@onready var decor: Node2D = $World/Decor
@onready var world: Node2D = $World
@onready var fx_root: Node2D = $World/Fx
@onready var pickups_root: Node2D = $World/Pickups
@onready var enemies_root: Node2D = $World/Enemies
@onready var projectiles_root: Node2D = $World/Projectiles
@onready var orbs_node: Node2D = $World/Orbs
@onready var player: Node2D = $World/Player
@onready var numbers_root: Node2D = $World/DamageNumbers
@onready var camera: Camera2D = $Camera2D
@onready var hud: Control = $UILayer/HUD
@onready var level_up_screen: Control = $UILayer/LevelUpScreen
@onready var pause_screen: Control = $UILayer/PauseScreen
@onready var end_screen: Control = $UILayer/EndScreen

const FX_POOL := "fx"
const ENEMY_POOL := "enemy"
const PROJ_POOL := "projectile"
const PICKUP_POOL := "pickup"
const NUMBER_POOL := "damage_number"

const MAX_DAMAGE_NUMBERS := 26
const MAX_FX_ALIVE := 110
const MAX_PROJECTILES := 420
const MAX_PICKUPS := 520

# ---------------------------------------------------------------------------
# Публичное состояние для HUD / экранов (читается напрямую)
# ---------------------------------------------------------------------------
var state: String = "playing"          # playing / levelup / paused / ended
var char_cfg: Dictionary = {}
var diff_cfg: Dictionary = {}
var run_time: float = 0.0
var level: int = 1
var xp: float = 0.0
var xp_needed: float = 6.0
var player_hp: float = 100.0
var player_max_hp: float = 100.0
var kills: int = 0
var gold_run: int = 0
var bosses_killed: int = 0
var spells: Dictionary = {}            # id -> уровень
var artifacts: Dictionary = {}         # id -> уровень
var boss: Enemy = null
var next_boss_time: float = 0.0
var dash_cd_left: float = 0.0
var dash_cd_total: float = 2.6
var damage_mult: float = 1.0

# ---------------------------------------------------------------------------
# Внутреннее состояние
# ---------------------------------------------------------------------------
var rng := RandomNumberGenerator.new()
var hash := SpatialHash.new()
var enemies: Array = []
var projectiles: Array = []
var pickups: Array = []
var active_fx: Array = []
var active_numbers: Array = []
var novas: Array = []
var meteors: Array = []

var spell_cd: Dictionary = {}
var spell_cd_max: Dictionary = {}
var orbit_t: float = 0.0

var player_speed: float = 220.0
var player_radius: float = 15.0
var invuln_left: float = 0.0
var hurt_flash: float = 0.0
var dash_left: float = 0.0
var dash_duration: float = 0.18
var dash_speed_mult: float = 3.4
var dash_cooldown: float = 2.6
var dash_invuln: bool = true
var dash_dir: Vector2 = Vector2.RIGHT
var dash_trail_t: float = 0.0
var last_aim_dir: Vector2 = Vector2.RIGHT

var touch_input: Vector2 = Vector2.ZERO
var pickup_bonus: float = 0.0
var xp_mult: float = 1.0
var gold_mult: float = 1.0
var regen_flat: float = 0.0
var crit_chance: float = 0.10
var crit_mult: float = 2.0
var player_max_level: int = 80
var invuln_duration: float = 0.65

var pending_levelups: int = 0
var rerolls_left: int = 2
var shown_cards: Array = []

var director_timer: float = 0.8
var elite_timer: float = 45.0
var event_timer: float = 28.0
var banner_cooldown: float = 0.0
var merge_timer: float = 0.0

var boss_spawned: Array = []
var boss_warned: Array = []
var next_uid: int = 1
var screen_shake: float = 0.0
var end_handled: bool = false
var run_duration: float = 480.0
var max_enemies_cap: int = 420
var scale_cfg: Dictionary = {}
var director_cfg: Dictionary = {}
var pickups_cfg: Dictionary = {}
var player_cfg: Dictionary = {}
var xp_cfg: Dictionary = {}
var crystal_values: Array = [1, 4, 14]
var crystal_colors: Array = ["#59f0ff", "#a978ff", "#ffd45c"]

func _ready() -> void:
	rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	director_cfg = GameData.game.get("director", {})
	scale_cfg = director_cfg.get("scale", {})
	pickups_cfg = GameData.game.get("pickups", {})
	player_cfg = GameData.game.get("player", {})
	xp_cfg = GameData.game.get("xp", {})
	crystal_values = xp_cfg.get("crystal_values", crystal_values)
	crystal_colors = xp_cfg.get("crystal_colors", crystal_colors)
	run_duration = float(GameData.game.get("run_duration", 480.0))
	max_enemies_cap = int(director_cfg.get("max_enemies", 420))
	max_enemies_cap = int(float(max_enemies_cap))
	crit_chance = float(player_cfg.get("crit_chance", 0.10))
	crit_mult = float(player_cfg.get("crit_mult", 2.0))
	player_max_level = int(player_cfg.get("max_level", 80))
	invuln_duration = float(player_cfg.get("hurt_invulnerability", 0.65))
	var dash_cfg: Dictionary = GameData.game.get("dash", {})
	dash_duration = float(dash_cfg.get("duration", 0.18))
	dash_speed_mult = float(dash_cfg.get("speed_mult", 3.4))
	dash_cooldown = float(dash_cfg.get("cooldown", 2.6))
	dash_invuln = bool(dash_cfg.get("invulnerable", true))
	dash_cd_total = dash_cooldown
	elite_timer = float(director_cfg.get("elite_first", 45.0))
	event_timer = float(director_cfg.get("first_event", 28.0))

	var last_char := str(SaveManager.get_setting("last_character", "astra"))
	var last_diff := str(SaveManager.get_setting("last_difficulty", "normal"))
	char_cfg = GameData.character(last_char)
	diff_cfg = GameData.difficulty(last_diff)

	spells.clear()
	spell_cd.clear()
	spell_cd_max.clear()
	orbit_t = 0.0
	var start_spell := str(char_cfg.get("start_spell", "star_arrow"))
	spells[start_spell] = 1
	spell_cd[start_spell] = 0.25
	spell_cd_max[start_spell] = maxf(0.1, float(GameData.spell(start_spell).get("cooldown", 1.0)))
	artifacts.clear()

	level = 1
	xp = 0.0
	xp_needed = GameData.xp_to_next(level)
	pending_levelups = 0
	rerolls_left = int(GameData.game.get("rerolls", 2))
	kills = 0
	gold_run = 0
	bosses_killed = 0
	run_time = 0.0
	run_finished_reset()
	boss = null
	boss_spawned.clear()
	boss_warned.clear()
	for i in GameData.bosses.size():
		boss_spawned.append(false)
		boss_warned.append(false)
	next_boss_time = _compute_next_boss_time()

	player.configure(char_cfg)
	player.position = Vector2.ZERO
	player.radius = player_radius
	camera.position = Vector2.ZERO
	background.follow(Vector2.ZERO)
	background.set_boss_heat(0.0)
	decor.position = Vector2.ZERO
	decor.view_center = Vector2.ZERO

	recalc_stats()
	player_hp = player_max_hp

	# Подключаем UI.
	hud.bind_game(self)
	if not hud.pause_requested.is_connected(_on_pause_pressed):
		hud.pause_requested.connect(_on_pause_pressed)
	if not level_up_screen.card_chosen.is_connected(_on_card_chosen):
		level_up_screen.card_chosen.connect(_on_card_chosen)
	if not level_up_screen.reroll_requested.is_connected(_on_reroll_requested):
		level_up_screen.reroll_requested.connect(_on_reroll_requested)
	if not pause_screen.resume_requested.is_connected(_resume_game):
		pause_screen.resume_requested.connect(_resume_game)
	if not pause_screen.restart_requested.is_connected(_restart_run):
		pause_screen.restart_requested.connect(_restart_run)
	if not pause_screen.menu_requested.is_connected(_go_menu):
		pause_screen.menu_requested.connect(_go_menu)
	if not end_screen.retry_requested.is_connected(_restart_run):
		end_screen.retry_requested.connect(_restart_run)
	if not end_screen.menu_requested.is_connected(_go_menu):
		end_screen.menu_requested.connect(_go_menu)
	level_up_screen.visible = false
	pause_screen.visible = false
	end_screen.visible = false

	AudioManager.set_mode("game")
	AudioManager.set_boss_mode(false)

	_prewarm_pools()
	state = "playing"
	hud.set_controls_enabled(true)
	# Стартовый баннер с именем героя.
	hud.show_banner(str(char_cfg.get("name", "")).to_upper(), str(char_cfg.get("title", "")), Color(str(char_cfg.get("color", "#4de8ff"))), 2.4)

func run_finished_reset() -> void:
	end_handled = false

func _compute_next_boss_time() -> float:
	for i in GameData.bosses.size():
		if not bool(boss_spawned[i]):
			return float(GameData.bosses[i].get("spawn_time", 0.0))
	return 0.0

# ---------------------------------------------------------------------------
# Пересчёт характеристик из магазина, артефактов и персонажа
# ---------------------------------------------------------------------------
func recalc_stats() -> void:
	var base_hp := float(char_cfg.get("hp", 100.0))
	var shop_hp := SaveManager.shop_bonus("max_hp")
	var art_hp := 0.0
	var art_speed := 0.0
	var art_cd := 0.0
	var art_dmg := 0.0
	var art_pickup := 0.0
	var art_xp := 0.0
	var art_regen := 0.0
	for id in artifacts.keys():
		var a := GameData.artifact(str(id))
		if a.is_empty():
			continue
		var per := float(a.get("per_level", 0.0)) * float(int(artifacts[id]))
		match str(a.get("stat", "")):
			"speed_pct":
				art_speed += per
			"max_hp_flat":
				art_hp += per
			"pickup_pct":
				art_pickup += per
			"cooldown_pct":
				art_cd += per
			"damage_pct":
				art_dmg += per
			"regen_flat":
				art_regen += per
			"xp_pct":
				art_xp += per
	player_max_hp = maxf(1.0, base_hp + shop_hp + art_hp)
	player_speed = float(char_cfg.get("speed", 220.0)) * (1.0 + SaveManager.shop_bonus("speed_pct") + art_speed)
	damage_mult = 1.0 + float(char_cfg.get("damage_bonus", 0.0)) + SaveManager.shop_bonus("damage_pct") + art_dmg
	cooldown_mult = clampf(1.0 - art_cd, 0.35, 1.0)
	pickup_bonus = art_pickup
	xp_mult = 1.0 + art_xp
	regen_flat = art_regen
	gold_mult = (1.0 + SaveManager.shop_bonus("gold_pct")) * float(diff_cfg.get("gold_mult", 1.0))
	if player_hp > player_max_hp:
		player_hp = player_max_hp
	for id in spells.keys():
		var lvl := int(spells[id])
		var lc := GameData.spell_level_cfg(str(id), lvl)
		var base_cd := float(lc.get("cooldown", GameData.spell(str(id)).get("cooldown", 1.0)))
		if base_cd > 0.0:
			spell_cd_max[id] = maxf(0.05, base_cd * cooldown_mult)

# ---------------------------------------------------------------------------
# Ввод верхнего уровня
# ---------------------------------------------------------------------------
func _unhandled_input(event: InputEvent) -> void:
	if state != "playing":
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		if k.keycode == KEY_SPACE:
			try_dash()
			get_viewport().set_input_as_handled()
		elif k.keycode == KEY_ESCAPE or k.keycode == KEY_P:
			request_pause()
			get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		SaveManager.on_app_focus_lost()
		if state == "playing":
			request_pause()

func _keyboard_dir() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1.0
	if v.length_squared() > 1.0:
		v = v.normalized()
	return v

func _current_move_dir() -> Vector2:
	var k := _keyboard_dir()
	if k != Vector2.ZERO:
		return k
	return touch_input

func set_move_input(v: Vector2) -> void:
	touch_input = v.limit_length(1.0)

func try_dash() -> bool:
	if state != "playing" or dash_cd_left > 0.0:
		return false
	var d := _current_move_dir()
	if d.length_squared() < 0.01:
		d = last_aim_dir
	if d.length_squared() < 0.01:
		d = Vector2.RIGHT
	dash_dir = d.normalized()
	last_aim_dir = dash_dir
	dash_left = dash_duration
	dash_cd_left = dash_cooldown
	dash_cd_total = dash_cooldown
	if dash_invuln:
		invuln_left = maxf(invuln_left, dash_duration)
	dash_trail_t = 0.0
	AudioManager.play("dash", -3.0)
	_spawn_fx("ring", player.position, Color(str(char_cfg.get("color", "#4de8ff"))), Color.WHITE, 0.26, 0.26, 14.0, 58.0, 4.0)
	return true

# ---------------------------------------------------------------------------
# Главный цикл
# ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if state == "playing":
		_simulate(dt)
	# Камера и фон обновляются всегда (в паузе — без симуляции мира).
	var sh := Vector2.ZERO
	if screen_shake > 0.01:
		sh = Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * screen_shake
		screen_shake = maxf(0.0, screen_shake - dt * 38.0)
	else:
		screen_shake = 0.0
	camera.position = player.position + sh
	background.follow(player.position)
	background.set_boss_heat(1.0 if (boss != null and is_instance_valid(boss) and not boss.dead) else 0.0)
	decor.position = player.position
	decor.view_center = player.position

func _simulate(delta: float) -> void:
	run_time += delta
	banner_cooldown = maxf(0.0, banner_cooldown - delta)
	_update_player(delta)
	_update_director(delta)
	_update_boss_spawns(delta)
	_rebuild_hash()
	_update_enemies(delta)
	_rebuild_hash()
	_update_spells(delta)
	_update_novas(delta)
	_update_meteors(delta)
	_update_projectiles(delta)
	_update_pickups(delta)
	_update_fx(delta)
	_update_numbers(delta)
	_cleanup_dead_enemies()
	if state == "playing" and pending_levelups > 0:
		_open_level_up()

func _rebuild_hash() -> void:
	hash.clear()
	for e in enemies:
		if e != null and is_instance_valid(e) and not e.dead:
			hash.insert(e)

# ---------------------------------------------------------------------------
# Игрок: движение, рывок, таймеры, получение урона
# ---------------------------------------------------------------------------
func _update_player(delta: float) -> void:
	dash_cd_left = maxf(0.0, dash_cd_left - delta)
	invuln_left = maxf(0.0, invuln_left - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	var move := _current_move_dir()
	if move.length_squared() > 0.0001:
		last_aim_dir = move.normalized()
	var moving := move.length_squared() > 0.01
	if dash_left > 0.0:
		dash_left = maxf(0.0, dash_left - delta)
		player.position += dash_dir * player_speed * dash_speed_mult * delta
		dash_trail_t -= delta
		if dash_trail_t <= 0.0:
			dash_trail_t = 0.045
			var col := Color(str(char_cfg.get("color", "#4de8ff")))
			_spawn_fx("dash_trail", player.position, col, Color.WHITE, 0.24, 0.24, 0.0, 0.0, 0.0, dash_dir.angle(), 54.0)
	elif moving:
		player.position += move * player_speed * delta
	if regen_flat > 0.0 and player_hp > 0.0 and player_hp < player_max_hp:
		player_hp = minf(player_max_hp, player_hp + regen_flat * delta)
	player.radius = player_radius
	player.advance(delta, move, moving, invuln_left, hurt_flash, dash_left, player_hp / maxf(1.0, player_max_hp))

func hurt_player(amount: float, _from_pos: Vector2 = Vector2.ZERO) -> bool:
	if state != "playing" or amount <= 0.0:
		return false
	if invuln_left > 0.0 and dash_left > 0.0 and dash_invuln:
		return false
	if invuln_left > 0.0:
		return false
	player_hp -= amount
	invuln_left = invuln_duration
	hurt_flash = 0.2
	screen_shake = maxf(screen_shake, 9.0)
	hud.flash_hurt(clampf(0.4 + amount / maxf(1.0, player_max_hp) * 1.4, 0.3, 1.0))
	AudioManager.play("hurt", -1.0)
	_spawn_number("-" + str(int(round(amount))), player.position + Vector2(0.0, -34.0), Color("#ff6b8f"), false, 0.7, 21)
	_spawn_fx("hit", player.position, Color("#ff5d8f"), Color.WHITE, 0.25, 0.25, 26.0, 0.0, 3.0)
	if player_hp <= 0.0:
		player_hp = 0.0
		end_run(false)
	return true

# ---------------------------------------------------------------------------
# Пулы и вспомогательные фабрики
# ---------------------------------------------------------------------------
func _prewarm_pools() -> void:
	if ObjectPool.pool_size(ENEMY_POOL) == 0:
		ObjectPool.prewarm(ENEMY_POOL, Callable(self, "_make_enemy"), 90)
	if ObjectPool.pool_size(PROJ_POOL) == 0:
		ObjectPool.prewarm(PROJ_POOL, Callable(self, "_make_projectile"), 60)
	if ObjectPool.pool_size(PICKUP_POOL) == 0:
		ObjectPool.prewarm(PICKUP_POOL, Callable(self, "_make_pickup"), 90)
	if ObjectPool.pool_size(FX_POOL) == 0:
		ObjectPool.prewarm(FX_POOL, Callable(self, "_make_fx"), 36)
	if ObjectPool.pool_size(NUMBER_POOL) == 0:
		ObjectPool.prewarm(NUMBER_POOL, Callable(self, "_make_number"), 26)

func _make_enemy() -> Node:
	return Enemy.new()

func _make_projectile() -> Node:
	return Projectile.new()

func _make_pickup() -> Node:
	return Pickup.new()

func _make_fx() -> Node:
	return Fx.new()

func _make_number() -> Node:
	return DamageNumber.new()

func _acquire(key: String, root: Node, factory_method: String) -> Node:
	var n: Node = ObjectPool.acquire(key, Callable(self, factory_method))
	if n.get_parent() != root:
		if n.get_parent() != null:
			n.get_parent().remove_child(n)
		root.add_child(n)
	return n

# ---------------------------------------------------------------------------
# Позиции спавна
# ---------------------------------------------------------------------------
func _offscreen_spawn_pos(extra: float = 0.0) -> Vector2:
	var ang := rng.randf() * TAU
	return _offscreen_pos_at_angle(ang, extra)

func _offscreen_pos_at_angle(ang: float, extra: float = 0.0, min_dist: float = 0.0) -> Vector2:
	var dir := Vector2(cos(ang), sin(ang))
	var tx := 99999.0
	var ty := 99999.0
	if absf(dir.x) > 0.001:
		tx = 440.0 / absf(dir.x)
	if absf(dir.y) > 0.001:
		ty = 720.0 / absf(dir.y)
	var t := minf(tx, ty) + rng.randf_range(0.0, 60.0) + extra
	t = maxf(t, min_dist)
	return player.position + dir * t

# ---------------------------------------------------------------------------
# Экраны и управление состоянием
# ---------------------------------------------------------------------------
func _on_pause_pressed() -> void:
	request_pause()

func request_pause() -> void:
	if state != "playing":
		return
	state = "paused"
	hud.set_controls_enabled(false)
	pause_screen.setup(self)
	pause_screen.visible = true
	pause_screen.queue_redraw()

func _resume_game() -> void:
	if state != "paused":
		return
	pause_screen.visible = false
	state = "playing"
	hud.set_controls_enabled(true)

func _restart_run() -> void:
	AudioManager.set_boss_mode(false)
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _go_menu() -> void:
	AudioManager.set_boss_mode(false)
	AudioManager.set_mode("menu")
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _open_level_up() -> void:
	if state != "playing":
		return
	state = "levelup"
	hud.set_controls_enabled(false)
	shown_cards = _generate_cards()
	AudioManager.play("levelup", -2.0)
	_spawn_fx("levelup_beam", player.position, Color(str(char_cfg.get("color", "#4de8ff"))), Color(str(char_cfg.get("accent", "#a978ff"))), 0.65, 0.65, 40.0, 90.0, 3.0)
	level_up_screen.present(shown_cards, rerolls_left, level, pending_levelups)

func _on_reroll_requested() -> void:
	if state != "levelup" or rerolls_left <= 0:
		return
	rerolls_left -= 1
	shown_cards = _generate_cards()
	level_up_screen.present(shown_cards, rerolls_left, level, pending_levelups)

func _on_card_chosen(card: Dictionary) -> void:
	if state != "levelup":
		return
	_apply_card(card)
	pending_levelups = maxi(0, pending_levelups - 1)
	if pending_levelups > 0:
		shown_cards = _generate_cards()
		level_up_screen.present(shown_cards, rerolls_left, level, pending_levelups)
	else:
		level_up_screen.visible = false
		state = "playing"
		hud.set_controls_enabled(true)

func end_run(victory: bool) -> void:
	if end_handled:
		return
	end_handled = true
	state = "ended"
	hud.set_controls_enabled(false)
	level_up_screen.visible = false
	pause_screen.visible = false
	AudioManager.set_boss_mode(false)
	AudioManager.set_mode("menu")
	AudioManager.play("victory" if victory else "defeat", -1.0)
	if gold_run > 0:
		SaveManager.add_gold(gold_run)
	var result := {
		"time": run_time,
		"level": level,
		"kills": kills,
		"gold": gold_run,
		"victory": victory,
		"difficulty": str(diff_cfg.get("id", "normal"))
	}
	SaveManager.record_run(result)
	var stats := {
		"time": run_time,
		"level": level,
		"kills": kills,
		"gold": gold_run,
		"bosses": bosses_killed,
		"character_name": str(char_cfg.get("name", "")),
		"difficulty_name": str(diff_cfg.get("name", "")),
		"victory": victory
	}
	var tip := GameData.random_tip(rng)
	end_screen.setup(self, victory, stats, tip)
	end_screen.visible = true
	end_screen.move_to_front()

# ---------------------------------------------------------------------------
# Директор волн
# ---------------------------------------------------------------------------
func _choose_enemy_type() -> String:
	var ids: Array = GameData.enemy_ids()
	var total := 0.0
	var candidates: Array = []
	var weights: Array = []
	for id in ids:
		var cfg := GameData.enemy(str(id))
		if run_time >= float(cfg.get("min_time", 0.0)):
			var w := float(cfg.get("weight", 1.0))
			candidates.append(str(id))
			weights.append(w)
			total += w
	if candidates.is_empty():
		return "flame"
	var roll := rng.randf() * total
	for i in candidates.size():
		roll -= float(weights[i])
		if roll <= 0.0:
			return str(candidates[i])
	return str(candidates[candidates.size() - 1])

func _update_director(delta: float) -> void:
	var spawn_mult := float(diff_cfg.get("spawn_mult", 1.0))
	var progress := clampf(run_time / maxf(1.0, run_duration), 0.0, 1.0)
	var base_interval := float(director_cfg.get("base_interval", 1.05))
	var min_interval := float(director_cfg.get("min_interval", 0.16))
	var interval := lerpf(base_interval, min_interval, pow(progress, 0.85))
	interval = maxf(0.08, interval)
	var batch := lerpf(float(director_cfg.get("batch_start", 1.0)), float(director_cfg.get("batch_end", 5.0)), progress) * spawn_mult

	director_timer -= delta
	if director_timer <= 0.0:
		director_timer += interval
		if director_timer < 0.0:
			director_timer = 0.0
		var count := maxi(1, int(round(batch)))
		for i in count:
			if enemies.size() >= max_enemies_cap:
				break
			var type_id := _choose_enemy_type()
			_spawn_normal(type_id, _offscreen_spawn_pos(0.0), false)

	# Элитный враг по таймеру.
	elite_timer -= delta
	if elite_timer <= 0.0:
		elite_timer = float(director_cfg.get("elite_interval", 50.0))
		if enemies.size() < max_enemies_cap:
			var type_id := _choose_enemy_type()
			var pos := _offscreen_spawn_pos(0.0)
			var elite := _spawn_normal(type_id, pos, true)
			if elite != null:
				AudioManager.play("elite", -3.0)
				_spawn_fx("portal", pos, Color("#ffd45c"), Color("#ff8a4d"), 0.6, 0.6, 52.0)
				if banner_cooldown <= 0.0:
					hud.show_banner("ЭЛИТА", elite.display_name, Color("#ffd45c"), 2.0)
					banner_cooldown = 2.2

	# События волн.
	event_timer -= delta
	if event_timer <= 0.0:
		event_timer = rng.randf_range(
			float(director_cfg.get("event_interval_min", 17.0)),
			float(director_cfg.get("event_interval_max", 27.0)))
		if run_time >= float(director_cfg.get("first_event", 28.0)) and enemies.size() < max_enemies_cap:
			_trigger_wave_event(spawn_mult)

func _trigger_wave_event(spawn_mult: float) -> void:
	var pick := rng.randi_range(0, 2)
	var count := 0
	if pick == 0:
		var ring: Dictionary = director_cfg.get("ring", {})
		count = maxi(1, int(round(float(ring.get("count", 26)) * spawn_mult)))
		var base_radius := float(ring.get("radius", 560.0))
		var offset := rng.randf() * TAU
		for i in count:
			if enemies.size() >= max_enemies_cap:
				break
			var ang := offset + float(i) * TAU / float(count)
			_spawn_normal(_choose_enemy_type(), _offscreen_pos_at_angle(ang, 0.0, base_radius), false)
		if banner_cooldown <= 0.0:
			hud.show_banner("ОКРУЖЕНИЕ", "Кольцо врагов смыкается", Color("#ff8a4d"), 1.9)
			banner_cooldown = 2.4
	elif pick == 1:
		var wall: Dictionary = director_cfg.get("wall", {})
		count = maxi(1, int(round(float(wall.get("count", 34)) * spawn_mult)))
		var width := float(wall.get("width", 760.0))
		var ang := rng.randf() * TAU
		var dir := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-dir.y, dir.x)
		var center := _offscreen_pos_at_angle(ang, 80.0, 620.0)
		for i in count:
			if enemies.size() >= max_enemies_cap:
				break
			var off := lerpf(-width * 0.5, width * 0.5, float(i) / float(maxi(1, count - 1)))
			_spawn_normal(_choose_enemy_type(), center + perp * off + Vector2(rng.randf_range(-12.0, 12.0), rng.randf_range(-12.0, 12.0)), false)
		if banner_cooldown <= 0.0:
			hud.show_banner("СТЕНА ТЬМЫ", "Волна идёт стеной", Color("#a978ff"), 1.9)
			banner_cooldown = 2.4
	else:
		var pack: Dictionary = director_cfg.get("pack", {})
		count = maxi(1, int(round(float(pack.get("count", 9)) * spawn_mult)))
		var center := _offscreen_spawn_pos(40.0)
		for i in count:
			if enemies.size() >= max_enemies_cap:
				break
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * 74.0
			_spawn_normal(_choose_enemy_type(), center + Vector2(cos(a), sin(a)) * r, false)
		if banner_cooldown <= 0.0:
			hud.show_banner("СТАЯ", "Тени сбились в группу", Color("#4de8ff"), 1.9)
			banner_cooldown = 2.4

func _spawn_normal(type_id: String, pos: Vector2, elite: bool = false) -> Enemy:
	if enemies.size() >= max_enemies_cap:
		return null
	var cfg := GameData.enemy(type_id)
	if cfg.is_empty():
		cfg = GameData.enemy("flame")
		if cfg.is_empty():
			return null
	var e: Enemy = _acquire(ENEMY_POOL, enemies_root, "_make_enemy")
	e.setup_normal(cfg, run_time, diff_cfg, elite, next_uid, scale_cfg)
	next_uid += 1
	e.position = pos
	e.rotation = 0.0
	enemies.append(e)
	return e

# ---------------------------------------------------------------------------
# Боссы: предупреждение, спавн, способности
# ---------------------------------------------------------------------------
func _update_boss_spawns(_delta: float) -> void:
	var lead := float(GameData.game.get("boss_warning_lead", 9.0))
	for i in GameData.bosses.size():
		if bool(boss_spawned[i]):
			continue
		var cfg: Dictionary = GameData.bosses[i]
		var spawn_time := float(cfg.get("spawn_time", 150.0))
		if not bool(boss_warned[i]) and run_time >= spawn_time - lead:
			boss_warned[i] = true
			hud.show_banner("ПРИБЛИЖАЕТСЯ БОСС", str(cfg.get("name", "Босс")), Color("#ff4dd2"), 3.0)
			AudioManager.play("warn", -3.0)
		if run_time >= spawn_time and (boss == null or not is_instance_valid(boss) or boss.dead):
			_spawn_boss(i)
			break
	next_boss_time = _compute_next_boss_time()

func _spawn_boss(index: int) -> void:
	if index < 0 or index >= GameData.bosses.size():
		return
	var cfg: Dictionary = GameData.bosses[index]
	var e: Enemy = _acquire(ENEMY_POOL, enemies_root, "_make_enemy")
	e.setup_boss(cfg, index, diff_cfg)
	var pos := _offscreen_spawn_pos(30.0)
	e.position = pos
	e.rotation = 0.0
	enemies.append(e)
	boss = e
	boss_spawned[index] = true
	var col := Color(str(cfg.get("color", "#9b6dff")))
	var accent := Color(str(cfg.get("accent", "#ff4dd2")))
	_spawn_fx("portal", pos, col, accent, 0.95, 0.95, 96.0)
	_spawn_fx("ring", pos, accent, Color.WHITE, 0.7, 0.7, 30.0, 190.0, 6.0)
	AudioManager.play("boss_spawn", -1.0)
	AudioManager.set_boss_mode(true)
	hud.show_banner(str(cfg.get("name", "БОСС")).to_upper(), str(cfg.get("epithet", "")), accent, 3.0)
	banner_cooldown = 3.2

func _update_enemies(delta: float) -> void:
	var ppos: Vector2 = player.position
	for e in enemies:
		if e == null or not is_instance_valid(e) or e.dead:
			continue
		if e.slow_t > 0.0:
			e.slow_t -= delta
			if e.slow_t <= 0.0:
				e.slow_factor = 1.0
		if e.hit_flash > 0.0:
			e.hit_flash -= delta
			if e.hit_flash <= 0.0:
				e.modulate = Color.WHITE
		if e.touch_cd > 0.0:
			e.touch_cd -= delta
		if e.orb_cd > 0.0:
			e.orb_cd -= delta
		if e.is_boss:
			_update_boss(e, delta, ppos)
			continue
		var to_player: Vector2 = ppos - e.position
		var dist := to_player.length()
		var dir: Vector2 = to_player / dist if dist > 0.001 else Vector2.RIGHT
		var spd: float = e.speed * e.slow_factor
		if e.behavior == "zigzag":
			var perp := Vector2(-dir.y, dir.x)
			var zig := sin(run_time * e.zigzag_freq + e.zig_phase) * e.zigzag_amp * 0.55
			dir = (dir + perp * zig).normalized()
		var move := dir * spd
		var push := hash.separation(e.position, e.radius + 5.0, e)
		if push.length_squared() > 0.0001:
			if push.length_squared() > 1.0:
				push = push.normalized()
			move += push * 70.0
		if e.knock_vel.length_squared() > 1.0:
			move += e.knock_vel
			e.knock_vel = e.knock_vel.move_toward(Vector2.ZERO, 1500.0 * delta)
		else:
			e.knock_vel = Vector2.ZERO
		e.position += move * delta
		if e.shape == "mouse" and not e.is_elite:
			e.rotation = dir.angle()
		if e.position.distance_squared_to(ppos) > 1700.0 * 1700.0:
			e.position = _offscreen_spawn_pos(0.0)
			continue
		if e.touch_cd <= 0.0 and e.position.distance_to(ppos) < e.radius * 0.82 + player_radius:
			if hurt_player(e.damage, e.position):
				e.touch_cd = 0.85
			else:
				e.touch_cd = 0.25
		if e.is_elite:
			e.elite_phase += delta * 1.5
			if e.position.distance_squared_to(ppos) < 950.0 * 950.0:
				e.queue_redraw()

func _update_boss(b: Enemy, delta: float, ppos: Vector2) -> void:
	var cfg: Dictionary = b.cfg
	b.anim_t += delta
	if not b.boss_enraged and b.hp <= b.max_hp * 0.35:
		b.boss_enraged = true
		hud.show_banner("ЯРОСТЬ БОССА", b.display_name, Color("#ff4dd2"), 2.2)
		AudioManager.play("boss_spawn", -6.0, 1.2)
	var enraged := b.boss_enraged
	var to_player: Vector2 = ppos - b.position
	var dist := to_player.length()
	var dir: Vector2 = to_player / dist if dist > 0.001 else Vector2.RIGHT
	var diff_dmg := float(diff_cfg.get("damage_mult", 1.0))

	# Телеграф рывка.
	if b.boss_telegraph_t > 0.0:
		b.boss_telegraph_t -= delta
		if b.boss_telegraph_t <= 0.0:
			b.boss_telegraph_t = 0.0
			b.boss_dashing = true
			b.boss_dash_dir = b.boss_telegraph_dir
			b.boss_dash_left = b.boss_telegraph_len
			b.boss_dash_speed = float(cfg.get("dash_speed", 1400.0))
			b.boss_dash_hit = false
			b.boss_dash_t = float(cfg.get("dash_cd", 8.0)) * (0.78 if enraged else 1.0)
			AudioManager.play("dash", -2.0, 0.7)
		b.queue_redraw()
		return

	# Сам рывок.
	if b.boss_dashing:
		var step := b.boss_dash_dir * b.boss_dash_speed * delta
		var prev_pos := b.position
		b.position += step
		b.boss_dash_left -= b.boss_dash_speed * delta
		if not b.boss_dash_hit:
			var closest := Geometry2D.get_closest_point_to_segment(ppos, prev_pos, b.position)
			if ppos.distance_to(closest) <= float(cfg.get("dash_width", 100.0)) * 0.5:
				if hurt_player(b.damage * 1.15, b.position):
					b.boss_dash_hit = true
		if b.boss_dash_left <= 0.0:
			b.boss_dashing = false
			var start_pos := b.position - b.boss_telegraph_dir * b.boss_telegraph_len
			_spawn_fx("corridor_burn", start_pos,
				Color(str(cfg.get("color", "#9b6dff"))), Color(str(cfg.get("accent", "#ff4dd2"))),
				0.5, 0.5, 0.0, 0.0, b.boss_telegraph_width, b.boss_telegraph_dir.angle(), b.boss_telegraph_len)
		b.queue_redraw()
		return

	# Обычное преследование.
	var spd := b.speed * (1.18 if enraged else 1.0)
	b.position += dir * spd * delta
	if b.touch_cd <= 0.0 and b.position.distance_to(ppos) < b.radius * 0.78 + player_radius:
		if hurt_player(b.damage, b.position):
			b.touch_cd = 0.85
		else:
			b.touch_cd = 0.25

	# Радиальный залп.
	b.boss_radial_t -= delta
	if b.boss_radial_t <= 0.0:
		b.boss_radial_t = float(cfg.get("radial_cd", 3.5)) * (0.72 if enraged else 1.0)
		var count := int(cfg.get("radial_count", 12))
		var base_angle := b.anim_t * 0.55 + float(cfg.get("radial_offset", 0.0)) * TAU
		var bcol := Color(str(cfg.get("color", "#9b6dff")))
		var bacc := Color(str(cfg.get("accent", "#ff4dd2")))
		for k in count:
			var ang := base_angle + float(k) * TAU / float(maxi(1, count))
			var bdir := Vector2(cos(ang), sin(ang))
			_spawn_enemy_bullet(b.position + bdir * b.radius * 0.72, bdir,
				float(cfg.get("radial_damage", 10.0)) * diff_dmg,
				float(cfg.get("radial_speed", 220.0)), 6.0, 8.5, bcol, bacc, true)
		AudioManager.play("boss_shot", -4.0)

	# Призыв свиты.
	b.boss_summon_t -= delta
	if b.boss_summon_t <= 0.0:
		b.boss_summon_t = float(cfg.get("summon_cd", 9.0)) * (0.8 if enraged else 1.0)
		var types: Array = cfg.get("summon_types", ["flame"])
		var scount := int(cfg.get("summon_count", 5))
		for k in scount:
			if enemies.size() >= max_enemies_cap or types.is_empty():
				break
			var tid := str(types[rng.randi_range(0, types.size() - 1)])
			var ang := rng.randf() * TAU
			var pos := b.position + Vector2(cos(ang), sin(ang)) * (b.radius + 30.0 + rng.randf_range(0.0, 40.0))
			_spawn_normal(tid, pos, false)
		_spawn_fx("portal", b.position, Color(str(cfg.get("color", "#9b6dff"))), Color(str(cfg.get("accent", "#ff4dd2"))), 0.5, 0.5, b.radius * 1.5)
		AudioManager.play("orb", -6.0, 0.7)

	# Подготовка рывка.
	b.boss_dash_t -= delta
	if b.boss_dash_t <= 0.0:
		b.boss_telegraph_time = float(cfg.get("dash_telegraph", 0.8)) * (0.85 if enraged else 1.0)
		b.boss_telegraph_t = b.boss_telegraph_time
		b.boss_telegraph_dir = dir
		b.boss_telegraph_len = float(cfg.get("dash_length", 600.0))
		b.boss_telegraph_width = float(cfg.get("dash_width", 100.0))
		var tcol := Color(str(cfg.get("color", "#9b6dff")))
		var tacc := Color(str(cfg.get("accent", "#ff4dd2")))
		_spawn_fx("boss_corridor", b.position, tcol, tacc, b.boss_telegraph_time, b.boss_telegraph_time,
			0.0, 0.0, b.boss_telegraph_width, b.boss_telegraph_dir.angle(), b.boss_telegraph_len)
		AudioManager.play("warn", -5.0, 0.9)

	# Спиральный залп Аватара.
	if int(cfg.get("spiral", 0)) > 0:
		if b.boss_spiral_left > 0.0:
			b.boss_spiral_left -= delta
			b.boss_spiral_fire_t -= delta
			if b.boss_spiral_fire_t <= 0.0:
				b.boss_spiral_fire_t = float(cfg.get("spiral_interval", 0.15)) * (0.82 if enraged else 1.0)
				var arms := maxi(1, int(cfg.get("spiral", 3)))
				var scol := Color(str(cfg.get("color", "#ff4dd2")))
				var sacc := Color(str(cfg.get("accent", "#ffd45c")))
				for k in arms:
					var ang := b.boss_spiral_angle + float(k) * TAU / float(arms)
					var sdir := Vector2(cos(ang), sin(ang))
					_spawn_enemy_bullet(b.position + sdir * b.radius * 0.75, sdir,
						float(cfg.get("spiral_damage", 12.0)) * diff_dmg,
						float(cfg.get("spiral_speed", 250.0)), 6.0, 7.5, scol, sacc, false)
				b.boss_spiral_angle += 0.24
				AudioManager.play("boss_shot", -9.0, 1.2)
		else:
			b.boss_spiral_t -= delta
			if b.boss_spiral_t <= 0.0:
				b.boss_spiral_left = float(cfg.get("spiral_duration", 3.2))
				b.boss_spiral_fire_t = 0.0
				b.boss_spiral_t = float(cfg.get("spiral_cd", 10.0)) * (0.8 if enraged else 1.0)
				AudioManager.play("warn", -5.0, 1.15)
	b.queue_redraw()

func _spawn_enemy_bullet(pos: Vector2, dir: Vector2, dmg: float, speed: float, life: float, radius: float, color: Color, accent: Color, crown: bool) -> void:
	if projectiles.size() >= MAX_PROJECTILES:
		return
	var p: Projectile = _acquire(PROJ_POOL, projectiles_root, "_make_projectile")
	p.launch("boss", pos, dir, dmg, speed, life, radius, 0, color, accent)
	p.is_boss_bullet = crown
	p.hostile = true
	projectiles.append(p)

# ---------------------------------------------------------------------------
# Урон, смерть врагов, награды
# ---------------------------------------------------------------------------
func hit_enemy(e: Enemy, base_damage: float, allow_crit: bool = true, opts: Dictionary = {}) -> float:
	if e == null or not is_instance_valid(e) or e.dead:
		return 0.0
	var dmg := base_damage * damage_mult
	var is_crit := allow_crit and rng.randf() < crit_chance
	if is_crit:
		dmg *= crit_mult
	e.hp -= dmg
	e.hit_flash = 0.1
	e.modulate = Color(2.3, 2.0, 2.15, 1.0)
	var kb := float(opts.get("knockback", 0.0))
	if kb > 0.0:
		var kb_dir := Vector2.ZERO
		var src = opts.get("source_pos", null)
		if src is Vector2:
			kb_dir = e.position - (src as Vector2)
		if kb_dir.length_squared() < 0.001:
			kb_dir = e.position - player.position
		if kb_dir.length_squared() > 0.001:
			kb_dir = kb_dir.normalized()
		e.knock_vel += kb_dir * kb * 2.5 * (1.0 - e.knockback_res)
	var slow := float(opts.get("slow_factor", 0.0))
	if slow > 0.0 and slow < 1.0 and not e.is_boss:
		e.slow_factor = slow if e.slow_t <= 0.0 else minf(e.slow_factor, slow)
		e.slow_t = maxf(e.slow_t, float(opts.get("slow_duration", 1.5)))
	var col := Color("#ffd45c") if is_crit else Color("#ffffff")
	var pos := e.position + Vector2(rng.randf_range(-8.0, 8.0), -e.radius - 8.0)
	if is_crit:
		_spawn_number(str(int(round(dmg))) + "!", pos, col, true, 0.7, 25)
	else:
		_spawn_number(str(int(round(dmg))), pos, col, false, 0.55, 19)
	if is_crit:
		AudioManager.play("crit", -7.0)
	else:
		AudioManager.play("hit", -13.0)
	if e.hp <= 0.0:
		kill_enemy(e)
	return dmg

func kill_enemy(e: Enemy) -> void:
	if e == null or not is_instance_valid(e) or e.dead:
		return
	e.dead = true
	kills += 1
	var col: Color = e.color
	var accent: Color = e.accent
	if e.is_boss:
		_on_boss_killed(e)
		return
	if e.is_elite:
		_drop_xp(e.position, e.xp_value)
		_spawn_pickup("chest", 0.0, 0, Color("#ffd45c"), 90.0, e.position + Vector2(rng.randf_range(-12.0, 12.0), rng.randf_range(-12.0, 12.0)))
		_spawn_fx("burst", e.position, Color("#ffd45c"), accent, 0.42, 0.42, 10.0, 0.0, 3.5, 0.0, 0.0)
		AudioManager.play("elite", -7.0, 1.25)
	else:
		_drop_xp(e.position, e.xp_value)
		if rng.randf() < e.gold_chance:
			_spawn_pickup("coin", float(e.gold_value), 0, Color("#ffd45c"), 55.0, e.position + Vector2(rng.randf_range(-10.0, 10.0), rng.randf_range(-10.0, 10.0)))
		var roll := rng.randf()
		if roll < 0.012:
			_spawn_pickup("heart", 0.0, 0, Color("#ff5d8f"), 55.0, e.position)
		elif roll < 0.018:
			_spawn_pickup("magnet", 0.0, 0, Color("#4de8ff"), 55.0, e.position)
	# Небольшая вспышка смерти (не для каждого врага, чтобы не забивать пул).
	if active_fx.size() < MAX_FX_ALIVE - 6:
		_spawn_fx("hit", e.position, col, accent, 0.22, 0.22, minf(34.0, e.radius * 1.35), 0.0, 2.6)

func _on_boss_killed(e: Enemy) -> void:
	if boss == e:
		boss = null
	bosses_killed += 1
	AudioManager.set_boss_mode(false)
	AudioManager.play("boss_spawn", -5.0, 0.62)
	var col: Color = e.color
	var accent: Color = e.accent
	_clear_hostile_projectiles()
	_spawn_fx("explosion", e.position, col, accent, 0.62, 0.62, 150.0, 150.0, 8.0)
	_spawn_fx("ring", e.position, accent, Color.WHITE, 0.7, 0.7, 40.0, 280.0, 7.0)
	_spawn_fx("burst", e.position, col, accent, 0.65, 0.65, 20.0, 0.0, 5.0, 0.0, 0.0)
	screen_shake = maxf(screen_shake, 14.0)
	hud.show_banner("БОСС ПОВЕРЖЕН", e.display_name, Color("#ffd45c"), 2.8)
	# Награда: кристаллы опыта, монеты и сундук.
	_drop_xp(e.position, e.xp_value)
	var coin_count := 6
	var coin_val := maxf(1.0, round(float(e.gold_value) / float(coin_count)))
	for i in coin_count:
		var a := rng.randf() * TAU
		var r := rng.randf_range(30.0, 90.0)
		_spawn_pickup("coin", coin_val, 0, Color("#ffd45c"), 70.0, e.position + Vector2(cos(a), sin(a)) * r)
	_spawn_pickup("chest", 0.0, 0, Color("#ffd45c"), 120.0, e.position + Vector2(0.0, 26.0))
	if e.boss_index >= GameData.bosses.size() - 1:
		end_run(true)

func _clear_hostile_projectiles() -> void:
	for p in projectiles:
		if p != null and is_instance_valid(p) and p.hostile:
			p.dead = true

func _drop_xp(pos: Vector2, total_value: float) -> void:
	if total_value <= 0.0:
		return
	var count := 1
	if total_value > float(crystal_values[2]):
		count = mini(8, int(ceil(total_value / float(crystal_values[2]))))
	var per := total_value / float(count)
	var tier := 1
	if per >= float(crystal_values[2]):
		tier = 3
	elif per >= float(crystal_values[1]):
		tier = 2
	var col := Color(str(crystal_colors[clampi(tier - 1, 0, crystal_colors.size() - 1)]))
	for i in count:
		var a := rng.randf() * TAU
		var r := rng.randf_range(4.0, 26.0) if count > 1 else rng.randf_range(0.0, 7.0)
		_spawn_pickup("xp", per, tier, col, float(pickups_cfg.get("lifetime", 55.0)), pos + Vector2(cos(a), sin(a)) * r)

func _spawn_pickup(kind: String, value: float, tier: int, color: Color, lifetime: float, pos: Vector2) -> Pickup:
	if pickups.size() >= MAX_PICKUPS:
		_force_pickup_room()
	var pk: Pickup = _acquire(PICKUP_POOL, pickups_root, "_make_pickup")
	pk.setup(kind, value, tier, color, lifetime)
	pk.position = pos
	pickups.append(pk)
	return pk

func _force_pickup_room() -> void:
	for i in pickups.size():
		var pk: Pickup = pickups[i]
		if pk.kind == "xp" or pk.kind == "coin":
			ObjectPool.release(PICKUP_POOL, pk)
			pickups.remove_at(i)
			return

func _cleanup_dead_enemies() -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var e = enemies[i]
		if e == null or not is_instance_valid(e) or e.dead:
			if e != null and is_instance_valid(e):
				ObjectPool.release(ENEMY_POOL, e)
			enemies.remove_at(i)

# ---------------------------------------------------------------------------
# Чары
# ---------------------------------------------------------------------------
func spell_cd_ratio(id: String) -> float:
	if id == "flame_orbs":
		return 0.0
	if not spells.has(id):
		return 0.0
	var mx := float(spell_cd_max.get(id, 1.0))
	if mx <= 0.0001:
		return 0.0
	return clampf(float(spell_cd.get(id, 0.0)) / mx, 0.0, 1.0)

func _update_spells(delta: float) -> void:
	for key in spells.keys():
		var id := str(key)
		var lvl := int(spells[key])
		var sp := GameData.spell(id)
		var lc := GameData.spell_level_cfg(id, lvl)
		if sp.is_empty() or lc.is_empty():
			continue
		if id == "flame_orbs":
			_update_flame_orbs(lc, sp, delta)
			continue
		var cd := float(spell_cd.get(id, 0.0)) - delta
		if cd <= 0.0:
			var cast_cd := maxf(0.12, float(lc.get("cooldown", sp.get("cooldown", 1.0))) * cooldown_mult)
			spell_cd_max[id] = cast_cd
			if _cast_spell(id, lc, sp):
				spell_cd[id] = cast_cd
			else:
				spell_cd[id] = minf(0.22, cast_cd)
		else:
			spell_cd[id] = cd

func _update_flame_orbs(lc: Dictionary, sp: Dictionary, delta: float) -> void:
	spell_cd["flame_orbs"] = 0.0
	spell_cd_max["flame_orbs"] = 1.0
	var count := int(lc.get("count", 2))
	var orbit_r := float(lc.get("radius", 82.0))
	var spd := float(lc.get("orbit_speed", 2.3))
	var orb_r := float(lc.get("orb_radius", 15.0))
	var dmg := float(lc.get("damage", 9.0))
	var hit_cd := float(lc.get("hit_cd", 0.5))
	orbit_t += delta * spd
	var col := Color(str(sp.get("color", "#ff7a4d")))
	var accent := Color(str(sp.get("accent", "#ffd45c")))
	var pos_arr := PackedVector2Array()
	pos_arr.resize(count)
	for i in count:
		var ang := orbit_t + float(i) * TAU / float(maxi(1, count))
		var orb_pos: Vector2 = player.position + Vector2(cos(ang), sin(ang)) * orbit_r
		pos_arr[i] = orb_pos
		var near := hash.query_radius(orb_pos, orb_r + 38.0)
		for e in near:
			if e == null or not is_instance_valid(e) or e.dead or e.orb_cd > 0.0:
				continue
			var rr: float = orb_r + e.radius
			if orb_pos.distance_squared_to(e.position) <= rr * rr:
				e.orb_cd = hit_cd
				hit_enemy(e, dmg, true, {"knockback": 35.0, "source_pos": player.position})
	orbs_node.set_orbs(pos_arr, orb_r, col, accent)

func _cast_spell(id: String, lc: Dictionary, sp: Dictionary) -> bool:
	match id:
		"star_arrow":
			return _cast_star_arrow(lc, sp)
		"nova_ring":
			return _cast_nova_ring(lc, sp)
		"chain_lightning":
			return _cast_chain_lightning(lc, sp)
		"meteor_rain":
			return _cast_meteor_rain(lc, sp)
		"ice_shards":
			return _cast_ice_shards(lc, sp)
		"void_scythe":
			return _cast_void_scythe(lc, sp)
	return false

func _nearest_targets(pos: Vector2, radius: float, max_count: int) -> Array:
	var raw := hash.query_nearest(pos, radius, max_count, [])
	var out: Array = []
	for e in raw:
		if e != null and is_instance_valid(e) and not e.dead:
			out.append(e)
	if out.size() < max_count:
		# Добираем живых, если мёртвые успели попасть в выборку.
		var extra := hash.query_radius(pos, radius)
		var more: Array = []
		for e in extra:
			if e == null or not is_instance_valid(e) or e.dead or out.has(e):
				continue
			more.append([pos.distance_squared_to(e.position), e])
		more.sort_custom(func(a, b): return a[0] < b[0])
		for item in more:
			if out.size() >= max_count:
				break
			out.append(item[1])
	return out

func _spawn_player_projectile(kind: String, pos: Vector2, dir: Vector2, dmg: float, speed: float, life: float, radius: float, pierce: int, color: Color, accent: Color) -> Projectile:
	if projectiles.size() >= MAX_PROJECTILES:
		return null
	var p: Projectile = _acquire(PROJ_POOL, projectiles_root, "_make_projectile")
	p.launch(kind, pos, dir, dmg, speed, life, radius, pierce, color, accent)
	projectiles.append(p)
	return p

func _cast_star_arrow(lc: Dictionary, sp: Dictionary) -> bool:
	var count := int(lc.get("count", 1))
	var range_max := float(lc.get("range", 560.0))
	var targets := _nearest_targets(player.position, range_max, count)
	if targets.is_empty():
		return false
	var dmg := float(lc.get("damage", 16.0))
	var speed := float(lc.get("speed", 620.0))
	var pierce := int(lc.get("pierce", 0))
	var col := Color(str(sp.get("color", "#4de8ff")))
	var accent := Color(str(sp.get("accent", "#a978ff")))
	var life := maxf(0.9, range_max / maxf(1.0, speed) + 0.45)
	for i in count:
		var target: Enemy = targets[i % targets.size()]
		var dir := target.position - player.position
		if dir.length_squared() < 0.001:
			dir = last_aim_dir
		else:
			dir = dir.normalized()
		if i >= targets.size():
			dir = dir.rotated(rng.randf_range(-0.22, 0.22))
		var origin: Vector2 = player.position + dir * 16.0
		var p := _spawn_player_projectile("star", origin, dir, dmg, speed, life, 8.0, pierce, col, accent)
		if p == null:
			break
		p.homing = float(lc.get("homing", 6.5))
		p.range_max = range_max
		p.target = target
		p.life = life
		p.max_life = life
	AudioManager.play_varied("shoot", -6.0, 0.06)
	return true

func _cast_ice_shards(lc: Dictionary, sp: Dictionary) -> bool:
	var count := int(lc.get("count", 8))
	var dmg := float(lc.get("damage", 12.0))
	var speed := float(lc.get("speed", 480.0))
	var range_max := float(lc.get("range", 430.0))
	var pierce := int(lc.get("pierce", 1))
	var col := Color(str(sp.get("color", "#7fe9ff")))
	var accent := Color(str(sp.get("accent", "#d8fbff")))
	var slow := float(sp.get("slow", 0.5))
	var slow_dur := float(sp.get("slow_duration", 1.6))
	var life := range_max / maxf(1.0, speed) + 0.06
	var offset := rng.randf() * TAU
	for i in count:
		var ang := offset + float(i) * TAU / float(maxi(1, count))
		var dir := Vector2(cos(ang), sin(ang))
		var origin: Vector2 = player.position + dir * 17.0
		var p := _spawn_player_projectile("ice", origin, dir, dmg, speed, life, 9.0, pierce, col, accent)
		if p == null:
			break
		p.range_max = range_max
		p.slow_factor = slow
		p.slow_duration = slow_dur
		p.life = life
		p.max_life = life
	AudioManager.play("ice", -6.0)
	return true

func _cast_void_scythe(lc: Dictionary, sp: Dictionary) -> bool:
	var count := int(lc.get("count", 1))
	var dmg := float(lc.get("damage", 26.0))
	var speed := float(lc.get("speed", 520.0))
	var range_max := float(lc.get("range", 300.0))
	var spin := float(lc.get("spin", 10.0))
	var col := Color(str(sp.get("color", "#ff4dd2")))
	var accent := Color(str(sp.get("accent", "#a978ff")))
	var base_dir := last_aim_dir
	var tgt := hash.nearest(player.position, 520.0)
	if tgt != null and not tgt.dead:
		var d := tgt.position - player.position
		if d.length_squared() > 0.001:
			base_dir = d.normalized()
	var base_ang := base_dir.angle()
	for i in count:
		var offset := (float(i) - float(count - 1) * 0.5) * 0.42
		if count == 1:
			offset = 0.0
		elif count == 2:
			offset = -0.36 if i == 0 else 0.36
		var ang := base_ang + offset
		var dir := Vector2(cos(ang), sin(ang))
		var origin: Vector2 = player.position + dir * 18.0
		if projectiles.size() >= MAX_PROJECTILES:
			break
		var p: Projectile = _acquire(PROJ_POOL, projectiles_root, "_make_projectile")
		p.launch_void(origin, dir, dmg, speed, range_max, 9999, col, accent)
		p.spin_speed = spin
		p.range_max = range_max
		projectiles.append(p)
	AudioManager.play("void", -5.0)
	return true

func _next_chain_target(pos: Vector2, radius: float, visited: Dictionary) -> Enemy:
	var arr := hash.query_radius(pos, radius)
	var best: Enemy = null
	var best_d := radius * radius
	for e in arr:
		if e == null or not is_instance_valid(e) or e.dead or visited.has(e.uid):
			continue
		var d2: float = pos.distance_squared_to(e.position)
		if d2 < best_d:
			best_d = d2
			best = e
	return best

func _cast_chain_lightning(lc: Dictionary, sp: Dictionary) -> bool:
	var range_max := float(lc.get("range", 360.0))
	var jump := float(lc.get("jump_range", 220.0))
	var targets_count := int(lc.get("targets", 3))
	var dmg := float(lc.get("damage", 20.0))
	var col := Color(str(sp.get("color", "#ffe66d")))
	var accent := Color(str(sp.get("accent", "#4de8ff")))
	var visited: Dictionary = {}
	var current := _next_chain_target(player.position, range_max, visited)
	if current == null:
		return false
	var points := PackedVector2Array()
	points.append(player.position)
	var cur_pos: Vector2 = player.position
	var hit_count := 0
	while current != null and hit_count < targets_count:
		visited[current.uid] = true
		points.append(current.position)
		hit_enemy(current, dmg, true, {"knockback": 15.0, "source_pos": cur_pos})
		hit_count += 1
		cur_pos = current.position
		current = _next_chain_target(cur_pos, jump, visited)
	var fx := _spawn_fx("lightning", Vector2.ZERO, col, accent, 0.24, 0.24, 0.0, 0.0, 3.4)
	fx.points = points
	fx.rotation = 0.0
	fx.queue_redraw()
	AudioManager.play("lightning", -4.0)
	return true

func _cast_nova_ring(lc: Dictionary, sp: Dictionary) -> bool:
	var max_radius := float(lc.get("radius", 160.0))
	var speed := float(lc.get("speed", 370.0))
	var width := float(lc.get("width", 30.0))
	var dmg := float(lc.get("damage", 24.0))
	var kb := float(lc.get("knockback", 260.0))
	var col := Color(str(sp.get("color", "#a978ff")))
	var accent := Color(str(sp.get("accent", "#4de8ff")))
	var duration := maxf(0.15, max_radius / maxf(1.0, speed))
	var center: Vector2 = player.position
	var fx := _spawn_fx("nova", center, col, accent, duration, duration, 0.0, 0.0, width)
	fx.radius = 0.0
	fx.queue_redraw()
	novas.append({
		"center": center,
		"radius": 0.0,
		"max_radius": max_radius,
		"speed": speed,
		"width": width,
		"damage": dmg,
		"knockback": kb,
		"hit": {},
		"fx": fx
	})
	AudioManager.play("nova", -4.0)
	return true

func _update_novas(delta: float) -> void:
	for i in range(novas.size() - 1, -1, -1):
		var n: Dictionary = novas[i]
		var fx: Fx = n.fx
		if fx == null or not is_instance_valid(fx) or fx.life <= 0.0:
			novas.remove_at(i)
			continue
		var radius := minf(float(n.max_radius), float(n.radius) + float(n.speed) * delta)
		n.radius = radius
		fx.radius = radius
		var center: Vector2 = n.center
		var half_w := float(n.width) * 0.5
		var hit: Dictionary = n.hit
		var list := hash.query_radius(center, radius + half_w + 46.0)
		var dmg := float(n.damage)
		var kb := float(n.knockback)
		for e in list:
			if e == null or not is_instance_valid(e) or e.dead or hit.has(e.uid):
				continue
			var d: float = center.distance_to(e.position)
			if absf(d - radius) <= half_w + e.radius:
				hit[e.uid] = true
				hit_enemy(e, dmg, true, {"source_pos": center, "knockback": kb})

func _random_enemy_in_radius(center: Vector2, radius: float) -> Enemy:
	var arr := hash.query_radius(center, radius)
	var alive: Array = []
	for e in arr:
		if e != null and is_instance_valid(e) and not e.dead:
			alive.append(e)
	if alive.is_empty():
		return null
	return alive[rng.randi_range(0, alive.size() - 1)]

func _cast_meteor_rain(lc: Dictionary, sp: Dictionary) -> bool:
	var count := int(lc.get("count", 2))
	var dmg := float(lc.get("damage", 42.0))
	var radius := float(lc.get("radius", 78.0))
	var spread := float(lc.get("spread", 430.0))
	var telegraph := maxf(0.2, float(sp.get("telegraph", 0.75)))
	var col := Color(str(sp.get("color", "#ff8a4d")))
	var accent := Color(str(sp.get("accent", "#ffd45c")))
	for i in count:
		var pos: Vector2
		var tgt := _random_enemy_in_radius(player.position, spread)
		if tgt != null:
			pos = tgt.position + Vector2(rng.randf_range(-36.0, 36.0), rng.randf_range(-36.0, 36.0))
		else:
			var ang := rng.randf() * TAU
			var r := sqrt(rng.randf()) * spread * 0.8
			pos = player.position + Vector2(cos(ang), sin(ang)) * r
		var warn := _spawn_fx("meteor_warn", pos, col, accent, telegraph, telegraph, radius, radius, 0.0)
		warn.seed_val = rng.randf() * TAU
		warn.queue_redraw()
		meteors.append({
			"pos": pos,
			"radius": radius,
			"damage": dmg,
			"timer": telegraph,
			"fx": warn,
			"color": col,
			"accent": accent
		})
	AudioManager.play("warn", -10.0, 1.25)
	return true

func _update_meteors(delta: float) -> void:
	for i in range(meteors.size() - 1, -1, -1):
		var m: Dictionary = meteors[i]
		m.timer = float(m.timer) - delta
		if float(m.timer) > 0.0:
			continue
		var pos: Vector2 = m.pos
		var radius := float(m.radius)
		var dmg := float(m.damage)
		var col: Color = m.color
		var accent: Color = m.accent
		var list := hash.query_radius(pos, radius + 46.0)
		for e in list:
			if e == null or not is_instance_valid(e) or e.dead:
				continue
			if pos.distance_to(e.position) <= radius + e.radius:
				hit_enemy(e, dmg, true, {"source_pos": pos, "knockback": 110.0})
		var efx := _spawn_fx("explosion", pos, col, accent, 0.42, 0.42, radius, radius, 7.0)
		efx.seed_val = rng.randf() * TAU
		efx.queue_redraw()
		_spawn_fx("ring", pos, col, accent, 0.34, 0.34, radius * 0.35, radius * 1.18, 5.0)
		screen_shake = maxf(screen_shake, 4.0)
		AudioManager.play_varied("meteor", -3.0, 0.08)
		meteors.remove_at(i)

# ---------------------------------------------------------------------------
# Снаряды
# ---------------------------------------------------------------------------
func _update_projectiles(delta: float) -> void:
	var ppos: Vector2 = player.position
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Projectile = projectiles[i]
		if p == null or not is_instance_valid(p) or p.dead:
			if p != null and is_instance_valid(p):
				ObjectPool.release(PROJ_POOL, p)
			projectiles.remove_at(i)
			continue
		if p.hostile:
			p.position += p.vel * delta
			p.life -= delta
			p.spin_angle += p.spin_speed * delta
			p.rotation = p.spin_angle
			var hit_r: float = p.radius + player_radius * 0.78
			if p.position.distance_squared_to(ppos) <= hit_r * hit_r:
				hurt_player(p.damage, p.position)
				p.dead = true
			if p.dead or p.life <= 0.0 or p.position.distance_squared_to(ppos) > 1700.0 * 1700.0:
				ObjectPool.release(PROJ_POOL, p)
				projectiles.remove_at(i)
			continue

		p.life -= delta
		if p.life <= 0.0:
			ObjectPool.release(PROJ_POOL, p)
			projectiles.remove_at(i)
			continue

		match p.kind:
			"void":
				p.spin_angle += p.spin_speed * delta
				p.rotation = p.spin_angle
				if p.state == "out":
					p.position += p.vel * delta
					p.traveled += p.speed * delta
					if p.traveled >= p.range_max:
						p.state = "back"
						p.hit_set.clear()
				else:
					var back_dir: Vector2 = ppos - p.position
					var back_len := back_dir.length()
					if back_len <= 30.0:
						p.dead = true
					else:
						p.vel = back_dir / back_len * p.speed * 1.12
						p.position += p.vel * delta
						p.traveled += p.speed * delta
			"star":
				var tgt: Enemy = p.target
				if tgt != null and (not is_instance_valid(tgt) or tgt.dead):
					p.target = null
					tgt = null
				if tgt == null:
					var cand = hash.nearest(p.position, 320.0)
					if cand != null and is_instance_valid(cand) and not cand.dead:
						p.target = cand
						tgt = cand
				if tgt != null:
					var desired: Vector2 = tgt.position - p.position
					if desired.length_squared() > 0.001:
						var cur_dir := p.vel.normalized()
						var nd := cur_dir.lerp(desired.normalized(), clampf(p.homing * delta, 0.0, 1.0))
						if nd.length_squared() > 0.0001:
							p.vel = nd.normalized() * p.speed
				p.position += p.vel * delta
				p.traveled += p.speed * delta
				p.rotation = p.vel.angle()
				if p.traveled > p.range_max:
					p.dead = true
			_:
				p.position += p.vel * delta
				p.traveled += p.speed * delta
				p.rotation = p.vel.angle()
				if p.traveled > p.range_max:
					p.dead = true

		if p.dead:
			ObjectPool.release(PROJ_POOL, p)
			projectiles.remove_at(i)
			continue

		var hits := hash.query_radius(p.position, p.radius + 46.0)
		for e in hits:
			if e == null or not is_instance_valid(e) or e.dead or p.hit_set.has(e.uid):
				continue
			var rr: float = p.radius + e.radius
			if p.position.distance_squared_to(e.position) <= rr * rr:
				p.hit_set[e.uid] = true
				var opts := {"source_pos": p.position, "knockback": 40.0}
				if p.kind == "ice":
					opts["knockback"] = 22.0
					opts["slow_factor"] = p.slow_factor
					opts["slow_duration"] = p.slow_duration
				elif p.kind == "void":
					opts["knockback"] = 70.0
				hit_enemy(e, p.damage, true, opts)
				if p.pierce_left > 0:
					p.pierce_left -= 1
				else:
					p.dead = true
					break
		if p.dead:
			ObjectPool.release(PROJ_POOL, p)
			projectiles.remove_at(i)

# ---------------------------------------------------------------------------
# Подборы
# ---------------------------------------------------------------------------
func _update_pickups(delta: float) -> void:
	var ppos: Vector2 = player.position
	var magnet_speed := float(pickups_cfg.get("magnet_speed", 980.0))
	var base_attract := maxf(float(pickups_cfg.get("base_attract", 135.0)), float(player_cfg.get("pickup_radius", 105.0)))
	var attract := base_attract * (1.0 + pickup_bonus)
	var coin_pull := float(pickups_cfg.get("coin_pull", 150.0)) * (1.0 + pickup_bonus)
	var merge_threshold := int(pickups_cfg.get("merge_threshold", 350))
	for i in range(pickups.size() - 1, -1, -1):
		var pk: Pickup = pickups[i]
		if pk == null or not is_instance_valid(pk):
			pickups.remove_at(i)
			continue
		if pk.dead:
			ObjectPool.release(PICKUP_POOL, pk)
			pickups.remove_at(i)
			continue
		pk.set_look_age(delta)
		if pk.kind != "chest" and pk.age >= pk.lifetime:
			ObjectPool.release(PICKUP_POOL, pk)
			pickups.remove_at(i)
			continue
		var to_p: Vector2 = ppos - pk.position
		var dist := to_p.length()
		var pull_r := 0.0
		match pk.kind:
			"xp":
				pull_r = attract
			"coin":
				pull_r = maxf(attract, coin_pull)
			"heart":
				pull_r = attract
			_:
				pull_r = 0.0
		var should_pull: bool = pk.magnetized or (pull_r > 0.0 and dist <= pull_r)
		if should_pull:
			pk.magnetized = true
			var dir := to_p / dist if dist > 0.001 else Vector2.RIGHT
			if dist <= magnet_speed * delta:
				pk.position = ppos
			else:
				pk.position += dir * magnet_speed * delta
		var collect_r := player_radius + pk.radius * 0.62
		if pk.kind == "chest":
			collect_r = player_radius + float(pickups_cfg.get("chest_radius", 22.0)) * 0.8
		if pk.position.distance_to(ppos) <= collect_r:
			_collect_pickup(pk)
			pk.dead = true
		if pk.dead:
			ObjectPool.release(PICKUP_POOL, pk)
			pickups.remove_at(i)
	merge_timer -= delta
	if pickups.size() > merge_threshold and merge_timer <= 0.0:
		merge_timer = 0.45
		_merge_pickups()

func _collect_pickup(pk: Pickup) -> void:
	match pk.kind:
		"xp":
			add_xp(pk.value)
			AudioManager.play_varied("pickup", -12.0, 0.06)
		"coin":
			var amount := maxi(1, int(round(pk.value * gold_mult)))
			gold_run += amount
			AudioManager.play("coin", -5.0)
		"heart":
			var heal := float(pickups_cfg.get("heart_heal", 25.0))
			var before := player_hp
			player_hp = minf(player_max_hp, player_hp + heal)
			AudioManager.play("heal", -4.0)
			if player_hp > before + 0.5:
				_spawn_number("+%d" % int(round(player_hp - before)), player.position + Vector2(0.0, -34.0), Color("#5cf2b6"), false, 0.65, 20)
		"magnet":
			for other in pickups:
				if other != null and is_instance_valid(other) and not other.dead and other.kind == "xp":
					other.magnetized = true
			AudioManager.play("pickup", -2.0, 0.65)
			_spawn_fx("ring", player.position, Color("#4de8ff"), Color.WHITE, 0.45, 0.45, 30.0, 320.0, 5.0)
		"chest":
			_open_chest(pk.position)

func _open_chest(pos: Vector2) -> void:
	var gold_add := maxi(1, int(round(28.0 * gold_mult)))
	gold_run += gold_add
	add_xp(35.0)
	player_hp = minf(player_max_hp, player_hp + player_max_hp * 0.15)
	for other in pickups:
		if other != null and is_instance_valid(other) and not other.dead and (other.kind == "xp" or other.kind == "coin"):
			other.magnetized = true
	_spawn_fx("portal", pos, Color("#ffd45c"), Color("#fff3b0"), 0.6, 0.6, 58.0)
	_spawn_fx("ring", pos, Color("#ffd45c"), Color.WHITE, 0.55, 0.55, 20.0, 170.0, 5.0)
	_spawn_number("+" + str(gold_add), pos + Vector2(0.0, -24.0), Color("#ffd45c"), true, 0.9, 24)
	AudioManager.play("chest", -2.0)
	screen_shake = maxf(screen_shake, 3.0)

func _merge_pickups() -> void:
	var groups := {1: [], 2: []}
	for pk in pickups:
		if pk != null and is_instance_valid(pk) and not pk.dead and pk.kind == "xp" and pk.tier < 3 and pk.age > 0.4 and not pk.magnetized:
			(groups[pk.tier] as Array).append(pk)
	for tier in [1, 2]:
		var arr: Array = groups[tier]
		var gcount: int = arr.size() / 3
		for g in gcount:
			var a: Pickup = arr[g * 3]
			var b: Pickup = arr[g * 3 + 1]
			var c: Pickup = arr[g * 3 + 2]
			if a == null or b == null or c == null or a.dead or b.dead or c.dead:
				continue
			var mid: Vector2 = (a.position + b.position + c.position) / 3.0
			var total: float = a.value + b.value + c.value
			var new_tier: int = tier + 1
			var col := Color(str(crystal_colors[clampi(new_tier - 1, 0, crystal_colors.size() - 1)]))
			a.setup("xp", total, new_tier, col, float(pickups_cfg.get("lifetime", 55.0)))
			a.position = mid
			b.dead = true
			c.dead = true
	for i in range(pickups.size() - 1, -1, -1):
		var pk: Pickup = pickups[i]
		if pk == null or not is_instance_valid(pk) or pk.dead:
			if pk != null and is_instance_valid(pk):
				ObjectPool.release(PICKUP_POOL, pk)
			pickups.remove_at(i)

# ---------------------------------------------------------------------------
# Эффекты и цифры урона
# ---------------------------------------------------------------------------
func _spawn_fx(kind: String, pos: Vector2, color: Color = Color("#4de8ff"), accent: Color = Color.WHITE, life: float = 0.3, max_life: float = -1.0, radius: float = 20.0, radius2: float = 80.0, width: float = 4.0, angle: float = 0.0, length: float = 0.0) -> Fx:
	var fx: Fx = _acquire(FX_POOL, fx_root, "_make_fx")
	fx.begin(kind, pos)
	fx.color = color
	fx.accent = accent
	fx.life = life
	fx.max_life = life if max_life < 0.0 else max_life
	fx.radius = radius
	fx.radius2 = radius2
	fx.width = width
	fx.angle = angle
	fx.rotation = angle
	fx.length = length
	fx.seed_val = rng.randf() * TAU
	fx.queue_redraw()
	active_fx.append(fx)
	return fx

func _update_fx(delta: float) -> void:
	for i in range(active_fx.size() - 1, -1, -1):
		var fx = active_fx[i]
		if fx == null or not is_instance_valid(fx):
			active_fx.remove_at(i)
			continue
		fx.life -= delta
		if fx.life <= 0.0:
			ObjectPool.release(FX_POOL, fx)
			active_fx.remove_at(i)
		else:
			fx.queue_redraw()

func _spawn_number(text: String, pos: Vector2, color: Color, crit: bool, life: float = 0.65, size: int = 22) -> void:
	if active_numbers.size() >= MAX_DAMAGE_NUMBERS:
		if not crit:
			return
		var old := active_numbers.pop_front()
		if old != null and is_instance_valid(old):
			ObjectPool.release(NUMBER_POOL, old)
	var dn: DamageNumber = _acquire(NUMBER_POOL, numbers_root, "_make_number")
	dn.show_number(text, pos, color, crit, life, size)
	active_numbers.append(dn)

func _update_numbers(delta: float) -> void:
	for i in range(active_numbers.size() - 1, -1, -1):
		var dn = active_numbers[i]
		if dn == null or not is_instance_valid(dn):
			active_numbers.remove_at(i)
			continue
		dn.life -= delta
		if dn.life <= 0.0:
			ObjectPool.release(NUMBER_POOL, dn)
			active_numbers.remove_at(i)
			continue
		dn.position += dn.velocity * delta
		dn.velocity.y += 135.0 * delta
		dn.modulate.a = clampf(dn.life / maxf(0.001, dn.max_life * 0.5), 0.0, 1.0)

# ---------------------------------------------------------------------------
# Опыт, уровни и карты прокачки
# ---------------------------------------------------------------------------
func add_xp(amount: float) -> void:
	if amount <= 0.0:
		return
	if level >= player_max_level:
		xp = xp_needed
		return
	xp += amount * xp_mult
	while xp >= xp_needed and level < player_max_level:
		xp -= xp_needed
		level += 1
		pending_levelups += 1
		xp_needed = GameData.xp_to_next(level)
	if level >= player_max_level:
		xp = xp_needed

func _generate_cards() -> Array:
	var pool: Array = []
	var spell_slots := int(GameData.game.get("spell_slots", 6))
	var artifact_slots := int(GameData.game.get("artifact_slots", 6))
	for s in GameData.spells:
		var id := str(s.get("id", ""))
		var cur := int(spells.get(id, 0))
		var maxlv := GameData.spell_max_level(id)
		if cur > 0:
			if cur < maxlv:
				pool.append({"type": "spell", "id": id, "weight": 12.0})
		elif spells.size() < spell_slots:
			pool.append({"type": "spell", "id": id, "weight": 9.0})
	for a in GameData.artifacts:
		var id := str(a.get("id", ""))
		var cur := int(artifacts.get(id, 0))
		var maxlv := GameData.artifact_max_level(id)
		if cur > 0:
			if cur < maxlv:
				pool.append({"type": "artifact", "id": id, "weight": 10.0})
		elif artifacts.size() < artifact_slots:
			pool.append({"type": "artifact", "id": id, "weight": 7.5})
	for b in GameData.boons:
		pool.append({"type": "boon", "id": str(b.get("id", "")), "weight": 3.2})
	var chosen: Array = []
	for pick in 3:
		if pool.is_empty():
			break
		var total := 0.0
		for c in pool:
			total += float(c.weight)
		var roll := rng.randf() * total
		var idx := pool.size() - 1
		for i in pool.size():
			roll -= float(pool[i].weight)
			if roll <= 0.0:
				idx = i
				break
		var entry: Dictionary = pool[idx]
		pool.remove_at(idx)
		chosen.append(_make_card(str(entry.type), str(entry.id)))
	return chosen

func _artifact_bonus_text(a: Dictionary, lvl: int) -> String:
	var per := float(a.get("per_level", 0.0)) * float(lvl)
	var unit := str(a.get("unit", "flat"))
	if unit == "percent" or unit == "cooldown":
		return "+%d%%" % int(round(per * 100.0))
	if str(a.get("stat", "")) == "max_hp_flat":
		return "+%d HP" % int(round(per))
	return "+%.1f/с" % per

func _make_card(type: String, id: String) -> Dictionary:
	match type:
		"spell":
			var cfg := GameData.spell(id)
			var cur := int(spells.get(id, 0))
			var next_lvl := cur + 1
			var maxlv := GameData.spell_max_level(id)
			var lc := GameData.spell_level_cfg(id, next_lvl)
			var card := {
				"type": "spell",
				"id": id,
				"tag": "ЧАРЫ",
				"name": str(cfg.get("name", "")),
				"icon": str(cfg.get("icon", "star")),
				"color": str(cfg.get("color", "#4de8ff")),
				"max_level": maxlv,
				"next_level": next_lvl,
				"level_text": ("НОВЫЕ ЧАРЫ" if cur == 0 else "УР. %d → %d" % [cur, next_lvl])
			}
			if cur == 0:
				card["desc"] = str(cfg.get("desc", ""))
				card["sub"] = str(lc.get("text", ""))
			else:
				card["desc"] = str(lc.get("text", ""))
				card["sub"] = str(cfg.get("tagline", ""))
			return card
		"artifact":
			var cfg := GameData.artifact(id)
			var cur := int(artifacts.get(id, 0))
			var next_lvl := cur + 1
			var maxlv := GameData.artifact_max_level(id)
			var cur_txt := _artifact_bonus_text(cfg, cur)
			var nxt_txt := _artifact_bonus_text(cfg, next_lvl)
			var card := {
				"type": "artifact",
				"id": id,
				"tag": "АРТЕФАКТ",
				"name": str(cfg.get("name", "")),
				"icon": str(cfg.get("icon", "star")),
				"color": str(cfg.get("color", "#a978ff")),
				"max_level": maxlv,
				"next_level": next_lvl,
				"level_text": ("НОВЫЙ АРТЕФАКТ" if cur == 0 else "УР. %d → %d" % [cur, next_lvl])
			}
			if cur == 0:
				card["desc"] = str(cfg.get("desc", ""))
				card["sub"] = "Эффект 1 ур.: " + nxt_txt
			else:
				card["desc"] = "%s  →  %s" % [cur_txt, nxt_txt]
				card["sub"] = str(cfg.get("desc", ""))
			return card
		_:
			var cfg := GameData.boon(id)
			return {
				"type": "boon",
				"id": id,
				"tag": "ДАР",
				"name": str(cfg.get("name", "")),
				"icon": str(cfg.get("icon", "star")),
				"color": str(cfg.get("color", "#ffd45c")),
				"max_level": 1,
				"next_level": 1,
				"level_text": "МГНОВЕННЫЙ ДАР",
				"desc": str(cfg.get("desc", "")),
				"sub": "Действует сразу"
			}

func _apply_card(card: Dictionary) -> void:
	var type := str(card.get("type", ""))
	var id := str(card.get("id", ""))
	match type:
		"spell":
			var new_lvl := int(card.get("next_level", int(spells.get(id, 0)) + 1))
			spells[id] = new_lvl
			spell_cd[id] = minf(float(spell_cd.get(id, 0.0)), 0.3)
			if id != "flame_orbs":
				var lc := GameData.spell_level_cfg(id, new_lvl)
				var base_cd := float(lc.get("cooldown", GameData.spell(id).get("cooldown", 1.0)))
				spell_cd_max[id] = maxf(0.05, base_cd * cooldown_mult)
			else:
				spell_cd_max[id] = 1.0
		"artifact":
			var new_lvl := int(card.get("next_level", int(artifacts.get(id, 0)) + 1))
			artifacts[id] = new_lvl
			recalc_stats()
			if id == "vitality":
				var per := float(GameData.artifact(id).get("per_level", 20.0))
				player_hp = minf(player_max_hp, player_hp + per)
		"boon":
			_apply_boon(GameData.boon(id).get("effect", {}))

func _apply_boon(eff: Dictionary) -> void:
	var etype := str(eff.get("type", ""))
	var val := float(eff.get("value", 0.0))
	match etype:
		"heal_pct":
			player_hp = minf(player_max_hp, player_hp + player_max_hp * val)
			AudioManager.play("heal", -3.0)
		"gold":
			gold_run += int(val)
			AudioManager.play("coin", -3.0)
		"magnet_all":
			for pk in pickups:
				if pk != null and is_instance_valid(pk) and not pk.dead and pk.kind == "xp":
					pk.magnetized = true
			AudioManager.play("pickup", -2.0, 0.65)
			_spawn_fx("ring", player.position, Color("#4de8ff"), Color.WHITE, 0.45, 0.45, 30.0, 320.0, 5.0)
		"xp":
			add_xp(val)
			AudioManager.play("pickup", -4.0)
		"dash_heal":
			dash_cd_left = 0.0
			player_hp = minf(player_max_hp, player_hp + val)
			AudioManager.play("heal", -4.0)
			_spawn_fx("ring", player.position, Color("#5cf2b6"), Color.WHITE, 0.4, 0.4, 20.0, 110.0, 4.0)

