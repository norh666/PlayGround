extends Node
## SaveManager — сохранение прогресса в user:// (JSON).
## Хранит золото, улучшения магазина, рекорды и настройки.

const SAVE_PATH := "user://astral_storm_save.json"
const SAVE_VERSION := 1
var data: Dictionary = {}

func _ready() -> void:
	load_game()

func default_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"gold": 0,
		"shop": {"vitality": 0, "might": 0, "agility": 0, "greed": 0},
		"records": {
			"best_time": 0.0,
			"best_level": 1,
			"best_kills": 0,
			"victories": 0,
			"runs": 0,
			"total_kills": 0,
			"best_gold": 0,
			"nightmare_victories": 0
		},
		"settings": {
			"muted": false,
			"last_character": "astra",
			"last_difficulty": "normal"
		},
		"seen_tips": []
	}

func load_game() -> void:
	data = default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		save_game()
		return
	var raw := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		push_warning("SaveManager: повреждённое сохранение, создан новый профиль.")
		save_game()
		return
	_deep_merge(data, parsed)
	# Приводим типы после JSON.
	data["gold"] = int(data.get("gold", 0))
	for k in data["shop"].keys():
		data["shop"][k] = int(data["shop"][k])
	_ensure_shop_keys()
	_ensure_settings()

func _deep_merge(base: Dictionary, incoming: Dictionary) -> void:
	for k in incoming.keys():
		if base.has(k) and base[k] is Dictionary and incoming[k] is Dictionary:
			_deep_merge(base[k], incoming[k])
		else:
			base[k] = incoming[k]

func _ensure_shop_keys() -> void:
	for u in GameData.upgrades:
		if not data["shop"].has(u.id):
			data["shop"][u.id] = 0

func _ensure_settings() -> void:
	var s: Dictionary = data.get("settings", {})
	if not s.has("muted"):
		s["muted"] = false
	if not s.has("last_character"):
		s["last_character"] = "astra"
	if not s.has("last_difficulty"):
		s["last_difficulty"] = "normal"
	data["settings"] = s

func save_game() -> void:
	_ensure_shop_keys()
	_ensure_settings()
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: не удалось записать " + SAVE_PATH)
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()

func reset_all() -> void:
	data = default_data()
	save_game()

# ---------------------------------------------------------------------------
# Золото и магазин
# ---------------------------------------------------------------------------
func get_gold() -> int:
	return int(data.get("gold", 0))

func add_gold(amount: int) -> void:
	data["gold"] = maxi(0, get_gold() + amount)
	save_game()

func get_upgrade_level(id: String) -> int:
	return int(data.get("shop", {}).get(id, 0))

func get_upgrade_cost(id: String) -> int:
	var cfg := GameData.upgrade(id)
	var costs: Array = cfg.get("costs", [])
	var lvl := get_upgrade_level(id)
	if lvl >= costs.size():
		return -1
	return int(costs[lvl])

func can_buy_upgrade(id: String) -> bool:
	var cost := get_upgrade_cost(id)
	return cost > 0 and get_gold() >= cost

func buy_upgrade(id: String) -> bool:
	var cost := get_upgrade_cost(id)
	if cost <= 0 or get_gold() < cost:
		return false
	data["gold"] = get_gold() - cost
	data["shop"][id] = get_upgrade_level(id) + 1
	save_game()
	return true

func shop_bonus(stat: String) -> float:
	var total := 0.0
	for u in GameData.upgrades:
		if str(u.get("stat", "")) == stat:
			total += float(u.get("per_rank", 0.0)) * float(get_upgrade_level(str(u.id)))
	return total

# ---------------------------------------------------------------------------
# Настройки
# ---------------------------------------------------------------------------
func get_setting(key: String, fallback: Variant = null) -> Variant:
	var s: Dictionary = data.get("settings", {})
	return s.get(key, fallback)

func set_setting(key: String, value: Variant, flush: bool = true) -> void:
	if not data.has("settings"):
		data["settings"] = {}
	data["settings"][key] = value
	if flush:
		save_game()

# ---------------------------------------------------------------------------
# Рекорды и итоги забега
# ---------------------------------------------------------------------------
func record_run(result: Dictionary) -> void:
	var r: Dictionary = data["records"]
	var time_sec: float = float(result.get("time", 0.0))
	var level: int = int(result.get("level", 1))
	var kills: int = int(result.get("kills", 0))
	var gold_earned: int = int(result.get("gold", 0))
	var victory: bool = bool(result.get("victory", false))
	var difficulty_id: String = str(result.get("difficulty", "normal"))
	r["runs"] = int(r.get("runs", 0)) + 1
	r["total_kills"] = int(r.get("total_kills", 0)) + kills
	r["best_time"] = maxf(float(r.get("best_time", 0.0)), time_sec)
	r["best_level"] = maxi(int(r.get("best_level", 1)), level)
	r["best_kills"] = maxi(int(r.get("best_kills", 0)), kills)
	r["best_gold"] = maxi(int(r.get("best_gold", 0)), gold_earned)
	if victory:
		r["victories"] = int(r.get("victories", 0)) + 1
		if difficulty_id == "nightmare":
			r["nightmare_victories"] = int(r.get("nightmare_victories", 0)) + 1
	save_game()

func get_records() -> Dictionary:
	return data.get("records", {})

func on_app_focus_lost() -> void:
	save_game()
