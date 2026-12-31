extends Node
## Session state: input map, settings, saves, progression and the small global effects everything shares.

signal notice(text: String, sub: String)
signal device_changed
signal progress_changed

const DEFAULTS := {
	"fwd": [KEY_W, "a1-"], "back": [KEY_S, "a1+"], "left": [KEY_A, "a0-"], "right": [KEY_D, "a0+"],
	"cam_u": [0, "a3-"], "cam_d": [0, "a3+"], "cam_l": [0, "a2-"], "cam_r": [0, "a2+"],
	"light": ["m1", "b10"], "heavy": [KEY_Q, "a5+"], "block": ["m2", "b9"], "skill": [KEY_V, "a4+"],
	"dodge": [KEY_SPACE, "b1"], "sprint": [KEY_SHIFT, "b1"], "jump": [KEY_F, "b0"], "use": [KEY_R, "b2"], "interact": [KEY_E, "b3"],
	"crouch": [KEY_C, "b7"], "lock": [KEY_TAB, "b8"], "magic": [KEY_1, "b11"], "next_item": [KEY_2, "b12"], "offhand": [KEY_3, "b13"], "next_weapon": [KEY_4, "b14"],
	"map": [KEY_M, "b20"], "menu": [KEY_ESCAPE, "b6"]}
const LABELS := {"fwd": "Move forward", "back": "Move back", "left": "Move left", "right": "Move right", "light": "Light attack", "heavy": "Heavy attack (hold to charge)", "block": "Block", "skill": "Parry (hold: weapon ability)", "dodge": "Dodge", "sprint": "Sprint (hold)", "jump": "Jump", "use": "Use item", "interact": "Interact", "crouch": "Crouch", "lock": "Lock on", "magic": "Cast spell", "next_item": "Next item", "offhand": "Shield / two hands", "next_weapon": "Next weapon", "map": "Map", "menu": "Menu"}
const PAD := {"b0": "✕", "b1": "○", "b2": "□", "b3": "△", "b6": "OPTIONS", "b7": "L3", "b8": "R3", "b9": "L1", "b10": "R1", "b11": "D-PAD ↑", "b12": "D-PAD ↓", "b13": "D-PAD ←", "b14": "D-PAD →", "b20": "TOUCHPAD", "a4+": "L2", "a5+": "R2", "a0-": "L ←", "a0+": "L →", "a1-": "L ↑", "a1+": "L ↓"}
const ATTRS := {"vigour": ["Vigour", "Health"], "endurance": ["Endurance", "Stamina and equipment load"], "strength": ["Strength", "Damage with heavy arms, guard stability"], "agility": ["Agility", "Damage with light arms, faster recovery"], "intellect": ["Intellect", "Magic reserve and cinder damage"]}

var settings := {"preset": 0, "scale": 0.0, "shadows": 1, "fog": true, "ssao": false, "vsync": true, "fps_cap": 60, "fullscreen": true, "gore": 2, "master": 0.9, "music": 0.75, "sfx": 0.9, "voice": 1.0, "sens": 1.0, "mouse": 1.0, "invert_y": false, "dead_in": 0.16, "dead_out": 0.94, "rumble": 1.0, "shake": 1.0, "cam_dist": 1.0, "fov": 62.0, "subtitles": true, "show_fps": false, "binds": {}}
var data := {}
var player: Node3D
var cam: Node3D
var hud: CanvasLayer
var world: Node3D
var pad := false
var slow := 0.0
var slow_scale := 1.0
var rumble_t := 0.0
var auto := false            # scripted tests drive the player instead of a person
var playing := false
var slot := 0

func _ready() -> void:
	get_window().size_changed.connect(func() -> void: if settings.scale <= 0.0: get_viewport().scaling_3d_scale = auto_scale())   # full screen arrives a moment later
	process_mode = PROCESS_MODE_ALWAYS; load_settings(); bind_all(); new_data(); auto = "--auto" in OS.get_cmdline_user_args()

func new_data() -> void:
	data = {"level": 1, "ash": 0, "attrs": {"vigour": 10, "endurance": 10, "strength": 10, "agility": 10, "intellect": 10}, "weapons": ["longsword"], "weapon": "longsword", "upg": {}, "shields": ["kite"], "shield": "kite", "armours": ["gravebound"], "armour": "gravebound", "items": {"flask": 3}, "flask_max": 3, "flask_power": 0, "item": "flask", "iron": 0, "spell": false, "flags": {}, "shrine": "", "shrines": [], "drop": {}, "time": 0.0, "deaths": 0, "zones": []}

# ------------------------------------------------------------------ progression
func level_cost() -> int: return int(90 + 32 * data.level + 3.2 * pow(data.level, 2))
func max_hp() -> float: return 100.0 + (data.attrs.vigour - 10) * 8.5
func max_stam() -> float: return 100.0 + (data.attrs.endurance - 10) * 4.5
func max_mana() -> float: return 60.0 + (data.attrs.intellect - 10) * 7.0
func load_cap() -> float: return 34.0 + (data.attrs.endurance - 10) * 1.6 + (data.attrs.strength - 10) * 0.5
func load_now() -> float: return Items.WEAPONS[data.weapon].weight + Items.SHIELDS[data.shield].weight + Items.ARMOUR[data.armour].weight
func load_ratio() -> float: return load_now() / load_cap()
func upgrade(id: String) -> int: return int(data.upg.get(id, 0))
func upgrade_cost(id: String) -> Array: var n := upgrade(id); return [n + 1, 120 + 140 * n]
func weapon_damage(id: String, at := {}) -> float:
	var w: Dictionary = Items.WEAPONS[id]; var a: Dictionary = data.attrs if at.is_empty() else at
	return w.dmg * (1.0 + 0.10 * upgrade(id)) * (1.0 + w.str * (a.strength - 10) * 0.035 + w.agi * (a.agility - 10) * 0.035)
func flask_heal() -> float: return Items.CONSUMABLES.flask.heal + 14.0 * data.flask_power
func add_ash(n: int) -> void: data.ash += n; progress_changed.emit()
func flag(k: String) -> bool: return data.flags.has(k)
func set_flag(k: String) -> void: data.flags[k] = true
func give(kind: String, id: String, n := 1) -> void:
	match kind:
		"weapon": if id not in data.weapons: data.weapons.append(id)
		"armour": if id not in data.armours: data.armours.append(id)
		"item": data["items"][id] = data["items"].get(id, 0) + n
		"iron": data.iron += n
		"flask": data.flask_max += 1; data["items"]["flask"] = data["items"].get("flask", 0) + 1
		"flask_power": data.flask_power += 1
		"spell": data.spell = true
	progress_changed.emit()

# ------------------------------------------------------------------ saves
func save_path() -> String: return "user://save_%d.json" % slot
func has_save() -> bool: return FileAccess.file_exists(save_path())
func save_game() -> void:
	var tmp := save_path() + ".tmp"; var f := FileAccess.open(tmp, FileAccess.WRITE)
	if not f: push_error("save failed: %s" % error_string(FileAccess.get_open_error())); return
	f.store_string(JSON.stringify(data)); f.close(); DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(save_path()))
func load_game() -> bool:
	if not has_save(): return false
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path()))
	if not d is Dictionary: push_error("save file is damaged"); return false
	new_data(); data.merge(d, true)
	for k in ["level", "ash", "iron", "flask_max", "flask_power", "deaths"]: data[k] = int(data[k])
	for k in data.attrs: data.attrs[k] = int(data.attrs[k])
	for k in data["items"]: data["items"][k] = int(data["items"][k])
	return true

# ------------------------------------------------------------------ settings and input
func load_settings() -> void:
	var c := ConfigFile.new()
	if c.load("user://settings.cfg") == OK: for k in c.get_section_keys("s"): if settings.has(k): settings[k] = c.get_value("s", k)
	apply_settings()
func save_settings() -> void:
	var c := ConfigFile.new(); for k in settings: c.set_value("s", k, settings[k])
	c.save("user://settings.cfg"); apply_settings()

## Performance aims for 60 frames a second. Quality keeps every effect and holds an even 30.
func use_preset(n: int) -> void: settings.preset = n; settings.ssao = n == 1; settings.fps_cap = [60, 30][n]; settings.scale = 0.0; ease = 1.0
## Automatic resolution: 1.15 or 1.85 million drawn pixels whatever the display, then smaller steps if frames keep arriving late.
var ease := 1.0
var late := 0.0
var late_n := 0
func auto_scale() -> float:
	var px := DisplayServer.window_get_size(); return maxf(0.38, clampf(sqrt((1.15e6 if settings.preset == 0 else 1.85e6) / maxf(1.0, px.x * px.y)), 0.38, 0.77) * ease)
func watch_frames(dt: float) -> void:
	if settings.scale > 0.0 or not playing or get_tree().paused or Engine.time_scale < 1.0 or dt > 0.25: late = 0.0; late_n = 0; return
	late += dt; late_n += 1
	if late < 3.0: return
	if late / late_n > (0.0195 if settings.fps_cap >= 60 else 0.036) and ease > 0.75: ease *= 0.88; get_viewport().scaling_3d_scale = auto_scale()
	late = 0.0; late_n = 0
func apply_settings() -> void:
	var vp := get_viewport(); var s: float = settings.scale if settings.scale > 0.0 else auto_scale()
	vp.scaling_3d_mode = (Viewport.SCALING_3D_MODE_METALFX_TEMPORAL if settings.preset == 1 else Viewport.SCALING_3D_MODE_METALFX_SPATIAL) if s < 0.99 and OS.has_feature("macos") else Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = s
	vp.mesh_lod_threshold = 5.0 if settings.preset == 0 else 2.5
	vp.use_taa = s >= 0.99 and settings.preset == 1; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if settings.preset == 0 else Viewport.SCREEN_SPACE_AA_DISABLED; vp.texture_mipmap_bias = -0.4 if s < 0.99 else 0.0
	RenderingServer.directional_shadow_atlas_set_size([2048, 3072, 4096][settings.shadows], true); vp.positional_shadow_atlas_size = [1024, 2048, 4096][settings.shadows]
	RenderingServer.directional_soft_shadow_filter_set_quality([1, 2, 4][settings.shadows]); RenderingServer.positional_soft_shadow_filter_set_quality([1, 2, 3][settings.shadows])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED); Engine.max_fps = settings.fps_cap if settings.vsync else 0
	if not OS.has_feature("editor") and DisplayServer.get_name() != "headless": DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	for b in [["Master", "master"], ["Music", "music"], ["SFX", "sfx"], ["Ambience", "sfx"], ["Voice", "voice"]]:
		var i := AudioServer.get_bus_index(b[0]); if i >= 0: AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, settings[b[1]])))
	if world and world.has_method("apply_quality"): world.apply_quality()

func make_event(v: Variant) -> InputEvent:
	if v is String and v.begins_with("m"): var e := InputEventMouseButton.new(); e.button_index = int(v.substr(1)); return e
	if v is String and v.begins_with("b"): var e := InputEventJoypadButton.new(); e.button_index = int(v.substr(1)); e.device = -1; return e
	if v is String and v.begins_with("a"): var e := InputEventJoypadMotion.new(); e.axis = int(v.substr(1, 1)); e.axis_value = -1.0 if v.ends_with("-") else 1.0; e.device = -1; return e
	if int(v) == 0: return null
	var k := InputEventKey.new(); k.physical_keycode = int(v); return k
func bind_of(a: String) -> Array: return settings.binds.get(a, DEFAULTS[a])
func bind_all() -> void:
	for a in DEFAULTS:
		if InputMap.has_action(a): InputMap.erase_action(a)
		InputMap.add_action(a, 0.35 if a in ["heavy", "skill"] else 0.05)
		for v in bind_of(a): var e := make_event(v); if e: InputMap.action_add_event(a, e)
func rebind(a: String, e: InputEvent) -> bool:
	var b: Array = bind_of(a).duplicate()
	if e is InputEventKey: b[0] = e.physical_keycode
	elif e is InputEventMouseButton: b[0] = "m%d" % e.button_index
	elif e is InputEventJoypadButton: b[1] = "b%d" % e.button_index
	elif e is InputEventJoypadMotion and absf(e.axis_value) > 0.6: b[1] = "a%d%s" % [e.axis, "+" if e.axis_value > 0 else "-"]
	else: return false
	for o in DEFAULTS:   # swap with whatever used it, so no action is left unbound
		if o == a or (o in ["dodge", "sprint"] and a in ["dodge", "sprint"]): continue
		var c: Array = bind_of(o).duplicate(); for i in 2: if typeof(c[i]) == typeof(b[i]) and c[i] == b[i] and typeof(b[i]) == typeof(bind_of(a)[i]) and b[i] != bind_of(a)[i]: c[i] = bind_of(a)[i]; settings.binds[o] = c
	settings.binds[a] = b; bind_all(); save_settings(); return true
func glyph(a: String) -> String:
	var b := bind_of(a)
	if pad: return PAD.get(b[1], str(b[1]).to_upper())
	if b[0] is String: return {"m1": "LMB", "m2": "RMB", "m3": "MMB"}.get(b[0], str(b[0]))
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(int(b[0]))).to_upper() if DisplayServer.get_name() != "headless" else OS.get_keycode_string(int(b[0])).to_upper()

## Radial dead zone with a gentle response curve.
func stick(l: String, r: String, u: String, d: String) -> Vector2:
	var v := Vector2(Input.get_action_raw_strength(r) - Input.get_action_raw_strength(l), Input.get_action_raw_strength(d) - Input.get_action_raw_strength(u)); var m := v.length()
	if m < settings.dead_in: return Vector2.ZERO
	return v / m * clampf((m - settings.dead_in) / (settings.dead_out - settings.dead_in), 0.0, 1.0)

func _input(e: InputEvent) -> void:
	var p := pad
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4): p = true
	elif e is InputEventKey or e is InputEventMouseButton or (e is InputEventMouseMotion and e.relative.length() > 3.0): p = false
	if p != pad: pad = p; device_changed.emit()

# ------------------------------------------------------------------ shared feedback
func _process(dt: float) -> void:
	var real := dt / maxf(Engine.time_scale, 0.001); watch_frames(real)
	if slow > 0.0:
		slow -= real; Engine.time_scale = slow_scale if slow > 0.0 else 1.0
	if playing and not get_tree().paused: data.time += dt
func slowmo(scale: float, time: float) -> void: slow_scale = scale; slow = time; Engine.time_scale = scale
func shake(power: float, at := Vector3.INF) -> void:
	if not is_instance_valid(cam): return
	var k := 1.0 if at == Vector3.INF else clampf(1.0 - cam.global_position.distance_to(at) / 34.0, 0.0, 1.0); cam.add_shake(power * k * settings.shake)
func rumble(weak: float, strong: float, time: float) -> void:
	if not pad or settings.rumble <= 0.0: return
	for j in Input.get_connected_joypads(): Input.start_joy_vibration(j, weak * settings.rumble, strong * settings.rumble, time)
func say(text: String, sub := "") -> void: notice.emit(text, sub)
