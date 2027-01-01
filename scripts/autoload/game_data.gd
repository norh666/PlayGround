extends Node
## GameData — загружает все числовые параметры игры из JSON в data/.
## Никакие балансные числа не захардкожены в игровой логике.

var game: Dictionary = {}
var characters: Array = []
var difficulties: Array = []
var spells: Array = []
var artifacts: Array = []
var boons: Array = []
var enemies: Dictionary = {}
var bosses: Array = []
var upgrades: Array = []
var shop_max_rank: int = 5
var tips: Array = []

var _char_by_id: Dictionary = {}
var _diff_by_id: Dictionary = {}
var _spell_by_id: Dictionary = {}
var _artifact_by_id: Dictionary = {}
var _boon_by_id: Dictionary = {}
var _upgrade_by_id: Dictionary = {}
var _enemy_order: Array = []

func _ready() -> void:
	load_all()

func _load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("GameData: не найден файл данных " + path)
		return {}
	var raw := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw)
	if parsed == null:
		push_error("GameData: ошибка JSON в " + path)
		return {}
	return parsed

func load_all() -> void:
	game = _load_json("res://data/game.json")
	var chars_doc: Dictionary = _load_json("res://data/characters.json")
	characters = chars_doc.get("characters", [])
	var diff_doc: Dictionary = _load_json("res://data/difficulties.json")
	difficulties = diff_doc.get("difficulties", [])
	var spells_doc: Dictionary = _load_json("res://data/spells.json")
	spells = spells_doc.get("spells", [])
	var artifacts_doc: Dictionary = _load_json("res://data/artifacts.json")
	artifacts = artifacts_doc.get("artifacts", [])
	var boons_doc: Dictionary = _load_json("res://data/boons.json")
	boons = boons_doc.get("boons", [])
	var enemies_doc: Dictionary = _load_json("res://data/enemies.json")
	enemies = enemies_doc.get("enemies", {})
	var bosses_doc: Dictionary = _load_json("res://data/bosses.json")
	# Боссы хранятся в game.json, чтобы все тайминги забега были в одном файле.
	bosses = game.get("bosses", [])
	# Позволяет переопределить боссов отдельным файлом при моддинге.
	if FileAccess.file_exists("res://data/bosses.json"):
		var b_override: Variant = _load_json("res://data/bosses.json")
		if b_override is Dictionary and b_override.has("bosses"):
			bosses = b_override["bosses"]
	var shop_doc: Dictionary = _load_json("res://data/shop.json")
	upgrades = shop_doc.get("upgrades", [])
	shop_max_rank = int(shop_doc.get("max_rank", 5))
	var tips_doc: Dictionary = _load_json("res://data/tips.json")
	tips = tips_doc.get("tips", [])
	_enemy_order = enemies.keys()

	_char_by_id.clear()
	for c in characters:
		_char_by_id[c.id] = c
	_diff_by_id.clear()
	for d in difficulties:
		_diff_by_id[d.id] = d
	_spell_by_id.clear()
	for s in spells:
		_spell_by_id[s.id] = s
	_artifact_by_id.clear()
	for a in artifacts:
		_artifact_by_id[a.id] = a
	_boon_by_id.clear()
	for b in boons:
		_boon_by_id[b.id] = b
	_upgrade_by_id.clear()
	for u in upgrades:
		_upgrade_by_id[u.id] = u

# ---------------------------------------------------------------------------
# Доступ к данным
# ---------------------------------------------------------------------------
func character(id: String) -> Dictionary:
	return _char_by_id.get(id, characters[0] if not characters.is_empty() else {})

func difficulty(id: String) -> Dictionary:
	return _diff_by_id.get(id, difficulties[0] if not difficulties.is_empty() else {})

func spell(id: String) -> Dictionary:
	return _spell_by_id.get(id, {})

func artifact(id: String) -> Dictionary:
	return _artifact_by_id.get(id, {})

func boon(id: String) -> Dictionary:
	return _boon_by_id.get(id, {})

func enemy(id: String) -> Dictionary:
	return enemies.get(id, {})

func upgrade(id: String) -> Dictionary:
	return _upgrade_by_id.get(id, {})

func enemy_ids() -> Array:
	return _enemy_order

func spell_level_cfg(spell_id: String, level: int) -> Dictionary:
	var sp := spell(spell_id)
	if sp.is_empty():
		return {}
	var levels: Array = sp.get("levels", [])
	if levels.is_empty():
		return {}
	return levels[clampi(level - 1, 0, levels.size() - 1)]

func spell_max_level(spell_id: String) -> int:
	return mini(5, int(spell(spell_id).get("levels", []).size()))

func artifact_max_level(id: String) -> int:
	return mini(5, int(artifact(id).get("max_level", 5)))

func xp_to_next(level: int) -> float:
	var xp_cfg: Dictionary = game.get("xp", {})
	var base: float = float(xp_cfg.get("base", 5.0))
	var linear: float = float(xp_cfg.get("linear", 4.0))
	var coeff: float = float(xp_cfg.get("coeff", 1.25))
	var power: float = float(xp_cfg.get("power", 1.38))
	return floor(base + linear * float(level - 1) + coeff * pow(float(level), power))

func format_time(seconds: float) -> String:
	var total := maxi(0, int(floor(seconds)))
	return "%02d:%02d" % [total / 60, total % 60]

func random_tip(rng: RandomNumberGenerator = null) -> String:
	if tips.is_empty():
		return "Двигайся, бей, расти. Шторм не ждёт."
	if rng != null:
		return str(tips[rng.randi_range(0, tips.size() - 1)])
	return str(tips[randi() % tips.size()])

func artifact_next_text(id: String, current_level: int, artifact_count: int) -> String:
	var a := artifact(id)
	if a.is_empty():
		return ""
	if current_level >= artifact_max_level(id):
		return "Максимальный уровень"
	var per: float = float(a.get("per_level", 0.0))
	var new_level := current_level + 1
	var cur_bonus := per * float(current_level)
	var new_bonus := per * float(new_level)
	var pct := bool(a.get("unit", "flat") in ["percent", "cooldown"])
	if pct:
		return "%s: +%d%% → +%d%%" % [a.get("name", ""), int(round(cur_bonus * 100.0)), int(round(new_bonus * 100.0))]
	if id == "vitality":
		return "%s: +%d HP → +%d HP" % [a.get("name", ""), int(round(cur_bonus)), int(round(new_bonus))]
	return "%s: +%.1f/с → +%.1f/с" % [a.get("name", ""), cur_bonus, new_bonus]
