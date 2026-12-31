extends Node
## Spatial sound, surface footsteps, voice lines with subtitles, ambience beds and layered adaptive music.

const SETS := {   # name: [file prefix or list, db, pitch, pitch spread]
	"whoosh": ["cut", 0, 1.0, 0.07], "whoosh_heavy": ["cleave", 1, 1.0, 0.06], "clang": ["steel", 0, 1.0, 0.06], "block": ["shield", 1, 1.0, 0.06], "hit_metal": ["armour", 2, 1.0, 0.06], "hit_flesh": ["flesh", 2, 1.0, 0.08], "hit_blunt": ["shield", 0, 1.0, 0.08],
	"step": ["step", -9, 1.0, 0.09], "shuffle": ["shuffle", -10, 1.0, 0.1], "cloth": ["cloth", -9, 1.0, 0.1], "cork": ["cork", -3, 1.0, 0.05], "slosh": ["slosh", -4, 1.0, 0.08], "click": ["click", -8, 1.0, 0.05], "clack": ["clack", -4, 1.0, 0.1], "creak": ["creak", -3, 0.9, 0.1], "ratchet": ["ratchet", 0, 0.9, 0.05], "hurt": ["voice_hurt", -4, 0.88, 0.05], "wood": ["clack", 3, 0.6, 0.12], "bash": ["shield", 3, 0.80, 0.05]}
var cache := {}
var pool: Array[AudioStreamPlayer3D] = []
var flat: Array[AudioStreamPlayer] = []
var pi := 0
var fi := 0
var last := {}
var music := {}          # layer name -> player
var goal := {}
var mood := ""
var amb := {}
var amb_goal := {}
var voice_p: AudioStreamPlayer
var verb: AudioEffectReverb
var verb_goal := 0.12
var duck := 0.0
signal line(text: String, who: String, secs: float)
const LINES := {"nar_01": ["In Valdreth, the kings could not die. So the kingdom died in their place.", ""], "nar_02": ["Five still sit upon the thrones of ash. Their armies march for no one. Their bells have stopped.", ""], "nar_03": ["You were a knight, once. They buried you beneath the cathedral, so your name would be forgotten with your bones.", ""], "nar_04": ["But the ash remembers. Rise.", ""], "nar_win": ["The Iron Tyrant is broken. Four thrones remain, and the ash is still falling.", ""],
	"maren_01": ["A knight? No. No, they stopped sending knights a long time ago.", "Maren"], "maren_02": ["I am Maren. I rang the bell here, until Vorgan took it down and hammered it into his crown.", "Maren"], "maren_03": ["The castle gate has a keeper. The Castellan lost his head to the king's own hammer, and he guards the bridge still. Watch his shoulders. They tell you when he means to swing.", "Maren"], "maren_04": ["Take this. My husband carried it to the wall, and only the flask came home.", "Maren"], "maren_05": ["When you see him, do not run from the hammer. Run toward it. He is slow to turn, and he hates to be close to anything living.", "Maren"], "maren_06": ["I heard it. The whole valley heard it. Thank you, knight. I will ring something for you, if I can find a bell.", "Maren"],
	"vorgan_01": ["Another grave that would not stay shut.", "Vorgan"], "vorgan_02": ["Kneel. Or be made to.", "Vorgan"], "vorgan_03": ["You break the armour. You do not break the king!", "Vorgan"], "vorgan_04": ["Return to the ash.", "Vorgan"], "vorgan_05": ["At last. The bell is quiet.", "Vorgan"], "vorgan_06": ["Enough!", "Vorgan"], "whisper_01": ["He is still sitting there. He is still sitting there.", "whisper"], "whisper_02": ["Do not wake the king.", "whisper"], "whisper_03": ["The door was never locked. We were afraid to open it.", "whisper"]}

func _enter_tree() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for b in ["Hall", "SFX", "Music", "Voice", "Ambience"]:
		AudioServer.add_bus(); var i := AudioServer.bus_count - 1; AudioServer.set_bus_name(i, b); AudioServer.set_bus_send(i, "Master")
	verb = AudioEffectReverb.new(); verb.room_size = 0.8; verb.damping = 0.45; verb.wet = 0.12; verb.dry = 1.0; verb.predelay_msec = 34; AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), verb)
	var cp := AudioEffectCompressor.new(); cp.threshold = -8; cp.ratio = 2.5; cp.attack_us = 2000; cp.release_ms = 120; cp.gain = 4.0; AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), cp)
	for q in [["Music", -7.0], ["Ambience", -8.0]]:   # the score and the wind sit under the fight, and dip for a moment at every blow
		var dip := AudioEffectCompressor.new(); dip.sidechain = "SFX"; dip.threshold = -26; dip.ratio = 4.0; dip.attack_us = 2000; dip.release_ms = 260; dip.gain = q[1]; AudioServer.add_bus_effect(AudioServer.get_bus_index(q[0]), dip)
	var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -0.6; AudioServer.add_bus_effect(0, lim)
	for i in 30:
		var p := AudioStreamPlayer3D.new(); p.bus = "SFX"; p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; p.unit_size = 10.0; p.max_db = 6.0; p.max_distance = 75.0; p.attenuation_filter_cutoff_hz = 6500; p.panning_strength = 0.8; add_child(p); pool.append(p)
	for i in 8: var p := AudioStreamPlayer.new(); p.bus = "SFX"; add_child(p); flat.append(p)
	voice_p = AudioStreamPlayer.new(); voice_p.bus = "Voice"; add_child(voice_p)

func find(n: String) -> Array:
	if cache.has(n): return cache[n]
	var pre: String = SETS[n][0] if SETS.has(n) else n; var out := []
	for i in range(1, 10):
		for f in ["%s_%d", "%s_%02d"]:
			for e in [".wav", ".ogg"]:
				var p: String = "res://assets/sfx/" + f % [pre, i] + e
				if ResourceLoader.exists(p): out.append(load(p))
	for e in [".ogg", ".wav"]: if ResourceLoader.exists("res://assets/sfx/" + pre + e): out.append(load("res://assets/sfx/" + pre + e))
	if out.is_empty(): push_warning("no sound " + n)
	cache[n] = out; return out

func _pick(n: String) -> AudioStream:
	var a := find(n); if a.is_empty(): return null
	var i := randi() % a.size(); if a.size() > 1 and last.get(n, -1) == i: i = (i + 1) % a.size()
	last[n] = i; return a[i]

func play3d(n: String, pos: Vector3, db := 0.0, pitch := 1.0) -> AudioStreamPlayer3D:
	var s := _pick(n); if not s: return null
	var c := get_viewport().get_camera_3d(); if c and c.global_position.distance_to(pos) > 80.0: return null
	var p := pool[pi]
	for i in pool.size(): var q := pool[(pi + i) % pool.size()]; if not q.playing: p = q; pi = (pi + i) % pool.size(); break
	pi = (pi + 1) % pool.size(); var d: Array = SETS.get(n, ["", 0, 1.0, 0.04]); p.stream = s; p.global_position = pos; p.volume_db = db + d[1]; p.pitch_scale = maxf(0.05, pitch * d[2] * (1.0 + randf_range(-d[3], d[3]))); p.play(); return p

func play(n: String, db := 0.0, pitch := 1.0) -> void:
	var s := _pick(n); if not s: return
	var p := flat[fi]; fi = (fi + 1) % flat.size(); var d: Array = SETS.get(n, ["", 0, 1.0, 0.0]); p.stream = s; p.volume_db = db + d[1]; p.pitch_scale = pitch * d[2]; p.play()

func loop3d(n: String, parent: Node3D, db := 0.0, reach := 6.0, pitch := 1.0) -> AudioStreamPlayer3D:
	var s := _pick(n); if not s: return null
	if s is AudioStreamWAV: s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length() * s.mix_rate)
	elif s is AudioStreamOggVorbis: s.loop = true
	var p := AudioStreamPlayer3D.new(); p.stream = s; p.bus = "SFX"; p.unit_size = reach; p.max_distance = reach * 6.0; p.volume_db = db; p.pitch_scale = pitch; parent.add_child(p); p.play(randf() * s.get_length()); return p

func step(pos: Vector3, surface: String, speed: float, size: float, kind := "metal") -> void:
	if size > 1.8:
		play3d("stomp", pos, clampf(speed * 1.5 - 5.0, -5, 2), randf_range(0.9, 1.05)); Fx.dust(pos, 1.2 * size, 10); Game.shake(0.10 + 0.02 * speed, pos); return
	var db := clampf(-8.0 + speed * 1.7, -9.0, 1.0)
	match surface:
		"grass", "mud": play3d("shuffle", pos, db + 1.0, 0.78)
		"wood": play3d("wood", pos, db - 13.0, 1.1); play3d("step", pos, db - 3.0, 0.8)
		_: play3d("step", pos, db, 0.95 / sqrt(size))
	if kind == "metal" and randf() < 0.6: play3d("cloth", pos, db - 3.0, 1.25)

func voice(n: String, at: Node3D = null, delay := 0.0) -> float:
	var s: AudioStream = load("res://assets/voice/%s.mp3" % n); var l: Array = LINES[n]
	if delay > 0.0: await get_tree().create_timer(delay).timeout
	if at and is_instance_valid(at):
		var p := AudioStreamPlayer3D.new(); p.stream = s; p.bus = "Voice"; p.unit_size = 14.0; p.max_distance = 90; at.add_child(p); p.play(); p.finished.connect(p.queue_free)
	else: voice_p.stream = s; voice_p.play()
	duck = s.get_length(); line.emit(l[0], l[1], s.get_length() + 0.6); return s.get_length()
func hush() -> void: voice_p.stop(); duck = 0.0; line.emit("", "", 0.0)

## Moods name the stems that should sound. Stems of one piece share a clock, so layers fade in on the beat.
const MOODS := {"": [], "title": ["title"], "crypt": ["crypt"], "explore": ["explore"], "village": ["village"], "castle": ["castle"], "combat": ["combat"], "castellan": ["castellan"], "vorgan1": ["vorgan1"], "vorgan2": ["vorgan2"], "victory": ["victory"], "sanctuary": ["sanctuary"]}
func set_mood(m: String, fade := 2.5) -> void:
	if m == mood: return
	mood = m
	for k in goal: goal[k] = [0.0, fade]
	for k in MOODS.get(m, []):
		if not music.has(k):
			var path := "res://assets/music/%s.ogg" % k
			if not ResourceLoader.exists(path): continue
			var p := AudioStreamPlayer.new(); p.stream = load(path); p.stream.loop = k != "victory"; p.bus = "Music"; p.volume_db = -60; add_child(p); music[k] = p
		if not music[k].playing: music[k].play()
		goal[k] = [1.0, fade]

func set_ambience(d: Dictionary, reverb: float, room := 0.8) -> void:
	verb_goal = reverb; verb.room_size = room
	for k in amb_goal: amb_goal[k] = 0.0
	for k in d:
		if not amb.has(k):
			var s := _pick(k); if not s: continue
			if s is AudioStreamOggVorbis: s.loop = true
			var p := AudioStreamPlayer.new(); p.stream = s; p.bus = "Ambience"; p.volume_db = -60; add_child(p); p.play(); amb[k] = p
		amb_goal[k] = d[k]

func _process(dt: float) -> void:
	dt = dt / maxf(Engine.time_scale, 0.001); duck = maxf(0.0, duck - dt); var dk := -6.0 if duck > 0.3 else 0.0
	for k in goal:
		var p: AudioStreamPlayer = music[k]; var cur := db_to_linear(p.volume_db); cur = move_toward(cur, goal[k][0] * db_to_linear(dk), dt / maxf(0.05, goal[k][1])); p.volume_db = linear_to_db(maxf(cur, 0.001))
		if cur < 0.002 and goal[k][0] <= 0.0 and p.playing: p.stop()
	for k in amb: var p: AudioStreamPlayer = amb[k]; p.volume_db = linear_to_db(maxf(0.0006, move_toward(db_to_linear(p.volume_db), amb_goal.get(k, 0.0), dt * 0.35)))
	verb.wet = move_toward(verb.wet, verb_goal, dt * 0.12)
