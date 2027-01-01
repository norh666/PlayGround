extends Node
## AudioManager — полностью процедурный звук: синтез SFX и двух слоёв музыки.
## Обычная тема сменяется более плотной и быстрой темой босса (кроссфейд).

const RATE := 22050
const SFX_VOICES := 14
const SFX_GAIN_DB := -3.0

var sounds: Dictionary = {}
var _sfx_players: Array = []
var _next_voice: int = 0
var _music_normal: AudioStreamPlayer
var _music_boss: AudioStreamPlayer
var _boss_target: float = 0.0
var _boss_mix: float = 0.0
var _mode: String = "menu"
var muted: bool = false
var _rng := RandomNumberGenerator.new()
var _buf := PackedFloat32Array()
var _last_play_ms: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	muted = bool(SaveManager.get_setting("muted", false))
	AudioServer.set_bus_mute(0, muted)
	_build_all()
	_setup_players()
	_apply_music_volumes()

func _process(delta: float) -> void:
	if _boss_mix != _boss_target:
		_boss_mix = move_toward(_boss_mix, _boss_target, delta * 1.15)
		_apply_music_volumes()

# ---------------------------------------------------------------------------
# Публичное API
# ---------------------------------------------------------------------------
func toggle_muted() -> bool:
	set_muted(not muted)
	return muted

func set_muted(value: bool) -> void:
	muted = value
	AudioServer.set_bus_mute(0, muted)
	SaveManager.set_setting("muted", muted)

func play(sfx_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not sounds.has(sfx_name) or _sfx_players.is_empty():
		return
	# Защита от лавины одинаковых звуков за один кадр.
	var now := Time.get_ticks_msec()
	if _last_play_ms.has(sfx_name) and now - int(_last_play_ms[sfx_name]) < 45:
		return
	_last_play_ms[sfx_name] = now
	var player: AudioStreamPlayer = _sfx_players[_next_voice]
	_next_voice = (_next_voice + 1) % _sfx_players.size()
	player.stream = sounds[sfx_name]
	player.volume_db = SFX_GAIN_DB + volume_db
	player.pitch_scale = pitch
	player.play()

func play_varied(sfx_name: String, volume_db: float = 0.0, pitch_spread: float = 0.08) -> void:
	play(sfx_name, volume_db, 1.0 + _rng.randf_range(-pitch_spread, pitch_spread))

func set_mode(mode: String) -> void:
	_mode = mode
	if mode == "menu":
		_boss_target = 0.0
	_apply_music_volumes()

func set_boss_mode(active: bool) -> void:
	_boss_target = 1.0 if active else 0.0

# ---------------------------------------------------------------------------
# Проигрыватели
# ---------------------------------------------------------------------------
func _setup_players() -> void:
	for i in SFX_VOICES:
		var p := AudioStreamPlayer.new()
		p.name = "Sfx%d" % i
		add_child(p)
		_sfx_players.append(p)
	_music_normal = AudioStreamPlayer.new()
	_music_normal.name = "MusicNormal"
	_music_normal.stream = sounds.get("music_normal")
	add_child(_music_normal)
	_music_boss = AudioStreamPlayer.new()
	_music_boss.name = "MusicBoss"
	_music_boss.stream = sounds.get("music_boss")
	add_child(_music_boss)
	_music_normal.play()
	_music_boss.play()

func _apply_music_volumes() -> void:
	if _music_normal == null:
		return
	var normal_db := -14.0
	var boss_db := -60.0
	if _mode == "menu":
		normal_db = -21.0
		boss_db = -60.0
	elif _mode == "game":
		normal_db = lerpf(-13.0, -18.0, _boss_mix)
		boss_db = lerpf(-60.0, -10.0, _boss_mix)
	elif _mode == "off":
		normal_db = -60.0
		boss_db = -60.0
	_music_normal.volume_db = normal_db
	_music_boss.volume_db = boss_db

# ---------------------------------------------------------------------------
# Синтез
# ---------------------------------------------------------------------------
func _build_all() -> void:
	_build_sfx()
	sounds["music_normal"] = _make_music(false)
	sounds["music_boss"] = _make_music(true)

func _new_buf(seconds: float) -> void:
	var n := int(seconds * RATE)
	_buf = PackedFloat32Array()
	_buf.resize(n)

func _wave(start_sec: float, dur: float, f0: float, f1: float, vol: float, decay: float, wave_type: String = "sine", attack: float = 0.004, vib: float = 0.0, vib_hz: float = 6.0) -> void:
	var start := int(start_sec * RATE)
	var n := int(dur * RATE)
	if start >= _buf.size():
		return
	for j in n:
		var idx := start + j
		if idx >= _buf.size():
			break
		var t := float(j) / float(RATE)
		var k := float(j) / float(maxi(1, n))
		var f := lerpf(f0, f1, k)
		if vib > 0.0:
			f *= 1.0 + sin(TAU * vib_hz * t) * vib
		var phase := TAU * f * t
		var v := 0.0
		match wave_type:
			"triangle":
				v = asin(sin(phase)) * 2.0 / PI
			"square":
				v = 1.0 if sin(phase) >= 0.0 else -1.0
			"saw":
				v = 2.0 * (phase / TAU - floor(phase / TAU + 0.5))
			_:
				v = sin(phase)
		var env := 1.0
		if t < attack:
			env = t / attack
		if decay > 0.0:
			env *= exp(-decay * t)
		# Плавное затухание к концу, чтобы не было щелчка.
		env *= clampf((1.0 - k) * 12.0, 0.0, 1.0)
		_buf[idx] += v * vol * env

func _noise(start_sec: float, dur: float, vol: float, decay: float, smooth: float = 0.0) -> void:
	var start := int(start_sec * RATE)
	var n := int(dur * RATE)
	if start >= _buf.size():
		return
	var y := 0.0
	for j in n:
		var idx := start + j
		if idx >= _buf.size():
			break
		var t := float(j) / float(RATE)
		var k := float(j) / float(maxi(1, n))
		var white := _rng.randf_range(-1.0, 1.0)
		if smooth > 0.0:
			y += (white - y) * smooth
			white = y
		var env := exp(-decay * t) * clampf((1.0 - k) * 14.0, 0.0, 1.0)
		_buf[idx] += white * vol * env

func _finish() -> AudioStreamWAV:
	return _buf_to_wav(_buf, false)

func _buf_to_wav(buf: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var count := buf.size()
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		var v: float = clampf(buf[i], -0.98, 0.98)
		bytes.encode_s16(i * 2, int(round(v * 32767.0)))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = count
	return wav

func _build_sfx() -> void:
	_rng.seed = 1337
	# Звёздная стрела.
	_new_buf(0.20)
	_wave(0.0, 0.16, 1100.0, 1750.0, 0.30, 9.0, "sine")
	_wave(0.0, 0.12, 550.0, 900.0, 0.18, 11.0, "triangle")
	_noise(0.0, 0.05, 0.10, 30.0, 0.6)
	sounds["shoot"] = _finish()
	# Касание сферы пламени.
	_new_buf(0.14)
	_wave(0.0, 0.12, 380.0, 520.0, 0.28, 14.0, "triangle")
	_noise(0.0, 0.08, 0.12, 24.0, 0.25)
	sounds["orb"] = _finish()
	# Кольцо новы.
	_new_buf(0.50)
	_wave(0.0, 0.46, 180.0, 620.0, 0.26, 5.0, "sine")
	_wave(0.0, 0.40, 90.0, 260.0, 0.24, 6.0, "triangle")
	_noise(0.0, 0.40, 0.20, 7.0, 0.10)
	sounds["nova"] = _finish()
	# Цепная молния.
	_new_buf(0.28)
	_wave(0.0, 0.24, 140.0, 60.0, 0.22, 4.0, "saw", 0.002, 0.3, 38.0)
	for k in 5:
		_noise(0.01 * k, 0.035, 0.32, 40.0, 0.9)
		_wave(0.01 * k, 0.03, 900.0 + k * 240.0, 1500.0 + k * 200.0, 0.18, 30.0, "square")
	sounds["lightning"] = _finish()
	# Взрыв метеора.
	_new_buf(0.62)
	_noise(0.0, 0.55, 0.45, 6.0, 0.06)
	_wave(0.0, 0.45, 120.0, 38.0, 0.50, 6.5, "sine")
	_noise(0.0, 0.12, 0.25, 28.0, 0.4)
	sounds["meteor"] = _finish()
	# Телеграф метеора.
	_new_buf(0.26)
	_wave(0.0, 0.22, 220.0, 160.0, 0.18, 3.0, "sine", 0.03, 0.05, 9.0)
	sounds["warn"] = _finish()
	# Ледяные осколки.
	_new_buf(0.22)
	for k in 4:
		_wave(k * 0.015, 0.17, 1300.0 + k * 310.0, 1900.0 + k * 250.0, 0.14, 16.0, "sine")
	_noise(0.0, 0.12, 0.12, 26.0, 0.85)
	sounds["ice"] = _finish()
	# Серп пустоты.
	_new_buf(0.36)
	_wave(0.0, 0.32, 200.0, 720.0, 0.22, 4.0, "saw", 0.03)
	_noise(0.0, 0.32, 0.16, 5.0, 0.15)
	_wave(0.08, 0.20, 700.0, 300.0, 0.12, 8.0, "triangle")
	sounds["void"] = _finish()
	# Попадание.
	_new_buf(0.09)
	_noise(0.0, 0.07, 0.26, 36.0, 0.35)
	_wave(0.0, 0.07, 180.0, 90.0, 0.26, 26.0, "triangle")
	sounds["hit"] = _finish()
	# Крит.
	_new_buf(0.16)
	_wave(0.0, 0.14, 1320.0, 1760.0, 0.26, 15.0, "sine")
	_wave(0.0, 0.10, 660.0, 660.0, 0.18, 18.0, "square")
	_noise(0.0, 0.04, 0.18, 50.0, 0.4)
	sounds["crit"] = _finish()
	# Урон игроку.
	_new_buf(0.30)
	_wave(0.0, 0.27, 240.0, 70.0, 0.42, 7.0, "saw", 0.002, 0.04, 22.0)
	_noise(0.0, 0.16, 0.24, 18.0, 0.15)
	sounds["hurt"] = _finish()
	# Подбор кристалла.
	_new_buf(0.10)
	_wave(0.0, 0.085, 880.0, 1320.0, 0.20, 18.0, "sine")
	_wave(0.0, 0.06, 1760.0, 1760.0, 0.08, 26.0, "triangle")
	sounds["pickup"] = _finish()
	# Монета.
	_new_buf(0.20)
	_wave(0.0, 0.07, 1568.0, 1568.0, 0.22, 12.0, "square")
	_wave(0.055, 0.13, 2093.0, 2093.0, 0.22, 12.0, "square")
	_wave(0.0, 0.16, 784.0, 1046.0, 0.10, 10.0, "sine")
	sounds["coin"] = _finish()
	# Лечение / сундук.
	_new_buf(0.55)
	for k in 4:
		_wave(k * 0.075, 0.3, 523.25 * pow(1.26, k), 523.25 * pow(1.26, k), 0.20, 5.0, "sine")
		_wave(k * 0.075, 0.24, 523.25 * pow(1.26, k) * 2.0, 523.25 * pow(1.26, k) * 2.0, 0.08, 7.0, "triangle")
	sounds["heal"] = _finish()
	_new_buf(0.55)
	for k in 4:
		_wave(k * 0.075, 0.3, 523.25 * pow(1.26, k), 523.25 * pow(1.26, k), 0.20, 5.0, "sine")
		_wave(k * 0.075, 0.24, 523.25 * pow(1.26, k) * 2.0, 523.25 * pow(1.26, k) * 2.0, 0.08, 7.0, "triangle")
	_noise(0.15, 0.3, 0.05, 6.0, 0.9)
	sounds["chest"] = _finish()
	# Уровень вверх.
	_new_buf(0.85)
	var notes := [523.25, 659.25, 783.99, 1046.5, 1318.5]
	for k in notes.size():
		_wave(k * 0.085, 0.42, notes[k], notes[k], 0.22, 6.0, "triangle")
		_wave(k * 0.085, 0.36, notes[k] * 2.0, notes[k] * 2.0, 0.08, 8.0, "sine")
	_noise(0.02, 0.5, 0.04, 6.0, 0.95)
	sounds["levelup"] = _finish()
	# Рывок.
	_new_buf(0.28)
	_noise(0.0, 0.24, 0.28, 9.0, 0.25)
	_wave(0.0, 0.22, 180.0, 820.0, 0.18, 7.0, "sine", 0.02)
	sounds["dash"] = _finish()
	# Интерфейс.
	_new_buf(0.08)
	_wave(0.0, 0.065, 620.0, 920.0, 0.20, 28.0, "triangle")
	sounds["ui_click"] = _finish()
	_new_buf(0.07)
	_wave(0.0, 0.055, 900.0, 1100.0, 0.12, 34.0, "sine")
	sounds["ui_hover"] = _finish()
	_new_buf(0.25)
	_wave(0.0, 0.09, 1568.0, 1568.0, 0.22, 12.0, "square")
	_wave(0.06, 0.16, 2093.0, 2093.0, 0.22, 11.0, "square")
	_wave(0.12, 0.12, 2637.0, 2637.0, 0.12, 14.0, "sine")
	sounds["buy"] = _finish()
	_new_buf(0.22)
	_noise(0.0, 0.18, 0.16, 12.0, 0.2)
	_wave(0.0, 0.16, 520.0, 260.0, 0.15, 12.0, "triangle")
	sounds["reroll"] = _finish()
	# Элита.
	_new_buf(0.65)
	_wave(0.0, 0.6, 110.0, 110.0, 0.30, 3.5, "sine", 0.005, 0.02, 3.0)
	_wave(0.0, 0.5, 164.8, 164.8, 0.18, 4.5, "triangle")
	_wave(0.0, 0.4, 220.0, 246.9, 0.12, 6.0, "saw")
	sounds["elite"] = _finish()
	# Появление босса.
	_new_buf(1.1)
	_wave(0.0, 1.0, 55.0, 42.0, 0.48, 1.8, "saw", 0.05, 0.03, 7.0)
	_wave(0.0, 0.9, 82.4, 61.7, 0.28, 2.0, "square", 0.05)
	_noise(0.0, 0.9, 0.20, 2.2, 0.03)
	_wave(0.25, 0.7, 220.0, 440.0, 0.12, 3.5, "sine", 0.1)
	sounds["boss_spawn"] = _finish()
	# Выстрел босса.
	_new_buf(0.18)
	_wave(0.0, 0.15, 180.0, 80.0, 0.28, 10.0, "square")
	_noise(0.0, 0.08, 0.12, 30.0, 0.3)
	sounds["boss_shot"] = _finish()
	# Победа.
	_new_buf(1.8)
	var win_notes := [392.0, 523.25, 659.25, 783.99, 1046.5, 1318.5]
	for k in win_notes.size():
		_wave(k * 0.13, 1.2, win_notes[k], win_notes[k], 0.20, 3.0, "triangle")
		_wave(k * 0.13, 1.0, win_notes[k] * 2.0, win_notes[k] * 2.0, 0.08, 4.0, "sine")
	_wave(0.78, 1.0, 261.63, 261.63, 0.12, 2.0, "sine")
	_wave(0.78, 1.0, 329.63, 329.63, 0.10, 2.0, "sine")
	_wave(0.78, 1.0, 392.0, 392.0, 0.10, 2.0, "sine")
	sounds["victory"] = _finish()
	# Поражение.
	_new_buf(1.5)
	var lose_notes := [440.0, 349.23, 293.66, 220.0, 164.81]
	for k in lose_notes.size():
		_wave(k * 0.16, 1.0, lose_notes[k], lose_notes[k] * 0.97, 0.22, 2.4, "triangle")
		_wave(k * 0.16, 0.8, lose_notes[k] * 0.5, lose_notes[k] * 0.5, 0.15, 3.0, "saw")
	sounds["defeat"] = _finish()

# ---------------------------------------------------------------------------
# Музыка: тёмный синтвейв, 8 тактов. Версия для босса — быстрее и плотнее.
# ---------------------------------------------------------------------------
func _make_music(boss: bool) -> AudioStreamWAV:
	var beat := 0.46 if boss else 0.60
	var bar_len := beat * 4.0
	var bars := 8
	var total := bar_len * float(bars)
	var count := int(total * RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	# Аккорды в D-миноре: Dm, Dm, Bb, Bb, Gm, Gm, A, A (MIDI).
	var prog: Array = [
		[50, 53, 57, 62], [50, 53, 57, 62],
		[46, 50, 53, 58], [46, 50, 53, 58],
		[43, 46, 50, 55], [43, 46, 50, 55],
		[45, 49, 52, 57], [45, 49, 52, 57]
	]
	var roots := [38, 38, 34, 34, 31, 31, 33, 33]
	var arp_patterns: Array = [
		[0, 2, 1, 3, 2, 1, 3, 2], [0, 1, 2, 3, 2, 3, 1, 2],
		[0, 2, 1, 3, 2, 1, 3, 2], [0, 1, 2, 3, 2, 3, 1, 2],
		[0, 2, 1, 3, 2, 1, 3, 2], [0, 1, 2, 3, 2, 3, 1, 2],
		[0, 2, 1, 3, 2, 1, 3, 2], [0, 1, 2, 3, 2, 3, 1, 2]
	]
	var noise_lp := 0.0
	for i in count:
		var t := float(i) / float(RATE)
		var beat_pos := t / beat
		var bar := int(beat_pos / 4.0) % bars
		var in_bar := fmod(beat_pos, 4.0)
		var chord: Array = prog[bar]
		var pad_env := pow(sin(PI * clampf(in_bar / 4.0, 0.0, 1.0)), 0.45)
		var s := 0.0
		# Тёплый пад из гармоник.
		for ni in chord.size():
			var f := _midi(float(chord[ni]))
			s += sin(TAU * f * t + ni * 0.7) * (0.075 if ni > 0 else 0.10)
			s += sin(TAU * f * 1.003 * t + ni * 1.3) * 0.035
		s *= pad_env
		# Арпеджио восьмыми.
		var sub := int(beat_pos * 2.0) % 8
		var sub_phase := fmod(t, beat / 2.0)
		var arp_note: int = chord[int(arp_patterns[bar][sub]) % chord.size()] + 12
		if boss and sub % 2 == 1:
			arp_note += 12
		var af := _midi(float(arp_note))
		var ap := TAU * af * t
		var arp_wave := sin(ap) + 0.35 * sin(ap * 2.0) + 0.12 * (1.0 if sin(ap) >= 0.0 else -1.0)
		var arp_env := exp(-sub_phase * (8.5 if not boss else 6.5)) * clampf(sub_phase * 140.0, 0.0, 1.0)
		s += arp_wave * arp_env * (0.115 if boss else 0.10)
		# Бас — пульсация по восьмым.
		var bass_f := _midi(float(roots[bar]))
		var bass_pulse := exp(-fmod(t, beat / 2.0) * 5.0)
		var bp := TAU * bass_f * t
		var bass_wave: float = sin(bp) + (0.32 * (2.0 * (bp / TAU - floor(bp / TAU + 0.5))) if boss else 0.18 * sin(bp * 2.0))
		s += bass_wave * (0.24 + 0.14 * bass_pulse) * 0.72
		# Ударные: мягкая бочка на каждой доле, хэт на восьмых.
		var kick_phase := fmod(t, beat)
		var kick_f := lerpf(120.0, 42.0, clampf(kick_phase / 0.12, 0.0, 1.0))
		var kick := sin(TAU * kick_f * kick_phase) * exp(-kick_phase * (20.0 if not boss else 15.0))
		s += kick * (0.38 if boss else 0.26)
		var hat_phase := fmod(t, beat / 2.0)
		var white := _rng.randf_range(-1.0, 1.0)
		noise_lp += (white - noise_lp) * 0.55
		s += (white - noise_lp) * exp(-hat_phase * 70.0) * (0.085 if boss else 0.045)
		if boss:
			# Индустриальный снейр на 2 и 4 доле и дополнительный бас-ритм.
			var snare_phase := fmod(t + beat, beat * 2.0)
			if snare_phase < beat * 0.5:
				noise_lp += (white - noise_lp) * 0.3
				s += noise_lp * exp(-snare_phase * 30.0) * 0.18
			var lead_f := _midi(float(chord[3] + 12))
			s += sin(TAU * lead_f * t + sin(TAU * 5.0 * t) * 0.6) * 0.035 * pad_env
		# Мягкая сатурация.
		buf[i] = tanh(s * (1.2 if boss else 1.05))
	# Плавное зацикливание: сшиваем последние 144 сэмпла с началом.
	var fade := 144
	for j in fade:
		var k := float(j) / float(fade)
		var a := buf[j]
		var b := buf[count - fade + j]
		buf[j] = lerpf(b, a, k)
	if boss:
		for i in count:
			buf[i] *= 0.92
	return _buf_to_wav(buf, true)

func _midi(note: float) -> float:
	return 440.0 * pow(2.0, (note - 69.0) / 12.0)
