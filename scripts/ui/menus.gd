class_name Menus
extends Control
## Title, pause, equipment, character, map, settings, controls, sanctuary and ending. One list widget, one detail panel.

var hud: Hud
var page := ""
var shrine: Node3D
var list: VBoxContainer
var side: VBoxContainer
var head: Label
var foot: Label
var tabs: HBoxContainer
var stack: Array = []
var waiting := ""
var scroll: ScrollContainer
var map: MapView
var shade := 0.0
var sel := {}
var hold := 0.0
const TABS := [["gear", "Equipment"], ["stats", "Character"], ["map", "Map"], ["settings", "Settings"], ["controls", "Controls"], ["pause", "Rest"]]

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; visible = false
	tabs = HBoxContainer.new(); tabs.set_anchors_preset(PRESET_TOP_WIDE); tabs.offset_top = 44; tabs.offset_left = 90; tabs.offset_right = -90; tabs.offset_bottom = 84; tabs.add_theme_constant_override("separation", 40); tabs.alignment = BoxContainer.ALIGNMENT_CENTER; add_child(tabs)
	head = Look.label("", 40, Look.BONE, Look.caps(6)); head.position = Vector2(110, 116); add_child(head)
	scroll = ScrollContainer.new(); scroll.set_anchors_preset(PRESET_LEFT_WIDE); scroll.offset_left = 100; scroll.offset_right = 660; scroll.offset_top = 190; scroll.offset_bottom = -110; scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; scroll.follow_focus = true; add_child(scroll)
	list = VBoxContainer.new(); list.size_flags_horizontal = SIZE_EXPAND_FILL; list.add_theme_constant_override("separation", 2); scroll.add_child(list)
	side = VBoxContainer.new(); side.set_anchors_preset(PRESET_RIGHT_WIDE); side.offset_left = -640; side.offset_right = -110; side.offset_top = 190; side.offset_bottom = -110; side.add_theme_constant_override("separation", 8); side.mouse_filter = MOUSE_FILTER_IGNORE; add_child(side)
	map = MapView.new(); map.set_anchors_preset(PRESET_FULL_RECT); map.offset_top = 110; map.offset_bottom = -90; map.visible = false; map.mouse_filter = MOUSE_FILTER_IGNORE; add_child(map)
	foot = Look.label("", 19, Look.DIM, Look.body(), HORIZONTAL_ALIGNMENT_RIGHT); foot.set_anchors_preset(PRESET_BOTTOM_WIDE); foot.offset_top = -64; foot.offset_left = 110; foot.offset_right = -110; add_child(foot); Game.device_changed.connect(func(): if page != "": _foot())

func busy() -> bool:
	if waiting != "" or Engine.get_process_frames() - shut_at < 3: return true   # the press that closed a menu must not reopen it
	if page in ["title", "shrine", "ending", "reforge", "travel", "level"] or page != "" and not stack.is_empty(): return true
	return page == "" and (hud.black.color.a > 0.5 or not is_instance_valid(hud.p) or hud.p.dead or hud.p.in_cine or hud.p.state == "sit" or Game.world.dying)
func toggle(n: String) -> void:
	if Game.cam.photo: _photo(false); return
	if page != "": close()
	else: Snd.play("click", -4); open("gear" if n == "pause" else n)
func open(n: String, keep := 0) -> void:
	page = n; visible = true; for c in list.get_children(): list.remove_child(c); c.queue_free()
	_clear_side(); for c in tabs.get_children(): tabs.remove_child(c); c.queue_free()
	map.visible = n == "map"; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; var tabbed := TABS.any(func(t): return t[0] == n) and stack.is_empty() and Game.playing; get_tree().paused = tabbed; head.position = Vector2(110, 116); scroll.offset_top = 190; scroll.offset_right = 660
	if tabbed: for t in TABS: var b := Look.label(t[1], 21, Look.GOLD if t[0] == n else Look.DIM, Look.caps(2)); b.mouse_filter = MOUSE_FILTER_STOP; b.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: open(t[0])); tabs.add_child(b)
	head.text = ""; call("_p_" + n); _foot(); queue_redraw(); await get_tree().process_frame; var rows := list.get_children().filter(func(c): return c is Row and not c.disabled); if rows and page == n: rows[clampi(keep, 0, rows.size() - 1)].grab_focus()
var shut_at := -9
func close() -> void: shut_at = Engine.get_process_frames(); page = ""; stack.clear(); visible = false; map.visible = false; get_tree().paused = false; if Game.playing: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func back() -> void:
	Snd.play("click", -6, 0.8)
	if not stack.is_empty(): open(stack.pop_back())
	elif page == "shrine": _leave()
	elif page == "ending" or Game.playing: close()
func push(n: String) -> void: stack.append(page); open(n)
func _foot() -> void: foot.text = ("✕ Select      ○ Back" if Game.pad else "ENTER Select      ESC Back") + (("      L1 R1 Page" if Game.pad else "      Q E Page") if tabs.get_child_count() else ""); foot.visible = page not in ["title", "ending"]

func _input(e: InputEvent) -> void:
	if page == "": return
	if waiting != "":
		if e is InputEventMouseMotion or not e.is_pressed() and not e is InputEventJoypadMotion: return
		get_viewport().set_input_as_handled(); if e is InputEventKey and e.physical_keycode == KEY_ESCAPE: waiting = ""; open(page, sel.get("i", 0)); return
		if Game.rebind(waiting, e): waiting = ""; Snd.play("clack", -6); open(page, sel.get("i", 0))
		return
	if e.is_action_pressed("ui_cancel"): get_viewport().set_input_as_handled(); if page != "title" or not stack.is_empty(): back()
	elif tabs.get_child_count() and (e is InputEventJoypadButton and e.pressed and e.button_index in [9, 10] or e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_Q, KEY_E]):
		var i := 0; for k in TABS.size(): if TABS[k][0] == page: i = k
		var d := 1 if e is InputEventJoypadButton and e.button_index == 10 or e is InputEventKey and e.physical_keycode == KEY_E else -1; Snd.play("cloth", -4); open(TABS[wrapi(i + d, 0, TABS.size())][0]); get_viewport().set_input_as_handled()
	elif e.is_action_pressed("menu") and tabs.get_child_count(): get_viewport().set_input_as_handled(); close()

func _process(dt: float) -> void:
	var g := 0.0 if page == "" else 0.0 if page == "title" and stack.is_empty() else 0.62 if page in ["shrine", "ending"] else 0.86; if absf(shade - g) > 0.001: shade = move_toward(shade, g, dt * 4.0 / maxf(Engine.time_scale, 0.01)); queue_redraw()
func _draw() -> void:
	if page == "title": Look.wash(self, Rect2(0, 0, size.x * 0.6, size.y), Color(0.005, 0.006, 0.009, 0.80), 1.6)
	if page == "shrine": Look.wash(self, Rect2(0, 0, size.x * 0.75, size.y), Color(0.005, 0.006, 0.009, 0.90), 1.3)
	elif shade > 0 and page != "title": draw_rect(Rect2(Vector2.ZERO, size), Color(0.010, 0.011, 0.015, shade))
	if tabs.get_child_count(): Look.rule(self, Vector2(size.x * 0.12, 96), Vector2(size.x * 0.88, 96), Color(Look.GOLD, 0.6))
	if page == "title": var y := size.y * 0.30; draw_string(Look.caps(12), Vector2(104, y), "LORDS OF ASH", HORIZONTAL_ALIGNMENT_LEFT, -1, 86, Look.BONE); Look.rule(self, Vector2(60, y + 34), Vector2(840, y + 34), Color(Look.GOLD, 0.9)); draw_string(Look.body(true), Vector2(108, y + 74), "The Iron Tyrant", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Look.GOLD)

# ------------------------------------------------------------------ rows
class Row extends Button:
	var value := ""; var bar := -1.0; var on_side := Callable(); var show := Callable(); var big := false; var mark := false; var glow := 0.0; var icon_id := ""; var warn := false
	func _init() -> void: flat = true; focus_mode = FOCUS_ALL; custom_minimum_size.y = 42; for s in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
	func _ready() -> void: mouse_entered.connect(func(): if not disabled: grab_focus()); focus_entered.connect(func(): Snd.play("click", -16, 1.5); if show.is_valid(): show.call())
	func _process(dt: float) -> void: var g := move_toward(glow, 1.0 if has_focus() else 0.0, minf(dt, 0.03) * 7.0); if g != glow: glow = g; queue_redraw()
	func _gui_input(e: InputEvent) -> void:
		if on_side.is_valid():
			if e.is_action_pressed("ui_left", true): on_side.call(-1); accept_event(); queue_redraw()
			elif e.is_action_pressed("ui_right", true): on_side.call(1); accept_event(); queue_redraw()
	func _draw() -> void:
		var w := size.x; var h := size.y; if glow > 0: Look.wash(self, Rect2(0, 0, w, h), Color(0.55, 0.36, 0.14, 0.34 * glow), 1.4)
		if glow > 0: draw_rect(Rect2(0, 4, 2.5, h - 8), Color(Look.GOLD, glow))
		var f := Look.caps(2) if big else Look.body(); var fs := 27 if big else 23; var col := Look.DIM.darkened(0.3) if disabled else Look.BONE.lerp(Color(1, 0.94, 0.80), glow); var x := 16.0 + 6.0 * glow
		if icon_id != "" and Look.icon(icon_id): draw_texture_rect(Look.icon(icon_id), Rect2(x, 2, h - 4, h - 4), false); x += h + 8
		draw_string(f, Vector2(x, h * 0.5 + fs * 0.33), tooltip_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col); if mark: Look.lozenge(self, Vector2(w - 20, h * 0.5), 5, Look.GOLD)
		if value != "": draw_string(Look.body(), Vector2(w - 330, h * 0.5 + 7), ("‹  %s  ›" % value) if on_side.is_valid() and glow > 0.5 else value, HORIZONTAL_ALIGNMENT_RIGHT, 296, 22, Look.BLOOD.lightened(0.35) if warn else Look.GOLD)
		if bar >= 0: var bx := w - 210.0; draw_line(Vector2(bx, h * 0.5), Vector2(bx + 170, h * 0.5), Color(Look.GOLD, 0.25), 2); draw_line(Vector2(bx, h * 0.5), Vector2(bx + 170 * bar, h * 0.5), Look.GOLD, 2); Look.lozenge(self, Vector2(bx + 170 * bar, h * 0.5), 6)
	func _make_custom_tooltip(_t: String) -> Object: return null
	func _get_tooltip(_p: Vector2) -> String: return ""

func row(t: String, act := Callable(), value := "", big := false) -> Row:
	var r := Row.new(); r.tooltip_text = t; r.value = value; r.big = big; r.custom_minimum_size.y = 52 if big else 42
	if act.is_valid(): r.pressed.connect(func(): Snd.play("clack", -10, 1.2); act.call())
	list.add_child(r); return r
func title(t: String) -> void: var l := Look.label(t, 17, Look.GOLD, Look.caps(3)); l.custom_minimum_size.y = 38; l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; list.add_child(l)
func index_of(r: Row) -> int: return list.get_children().filter(func(c): return c is Row and not c.disabled).find(r)

# ------------------------------------------------------------------ detail panel
func _clear_side() -> void: for c in side.get_children(): side.remove_child(c); c.queue_free()
func detail(id: String, name_: String, desc: String, stats := []) -> void:
	_clear_side(); if Look.icon(id): var i := TextureRect.new(); i.texture = Look.icon(id); i.custom_minimum_size = Vector2(230, 230); i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; side.add_child(i)
	side.add_child(Look.label(name_, 28, Look.GOLD, Look.caps(2), HORIZONTAL_ALIGNMENT_CENTER)); var d := Look.label(desc, 20, Look.BONE, Look.body(true), HORIZONTAL_ALIGNMENT_CENTER); d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; side.add_child(d)
	for s in stats:   # [name, new, old, higher is better]
		var h := HBoxContainer.new(); var a := Look.label(s[0], 20, Look.DIM); a.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(a); var same: bool = s.size() < 3 or is_equal_approx(s[1], s[2]); var t := _n(s[1]) if same else "%s  →  %s" % [_n(s[2]), _n(s[1])]; var good: bool = not same and (s[1] > s[2]) == (s.size() < 4 or s[3]); h.add_child(Look.label(t, 20, Look.BONE if same else Color(0.62, 0.74, 0.46) if good else Color(0.80, 0.32, 0.26))); side.add_child(h)
func _n(v: float) -> String: return str(int(v)) if absf(v - roundf(v)) < 0.05 else "%.1f" % v

# ------------------------------------------------------------------ pages
func _p_title() -> void:
	scroll.offset_top = get_viewport_rect().size.y * 0.30 + 118; if Game.has_save(): row("Continue", func(): Game.world.get_parent().begin(false), "", true)
	row("New journey", func(): _fresh(), "", true); row("Settings", func(): push("settings"), "", true); row("Controls", func(): push("controls"), "", true); row("Quit", func(): get_tree().quit(), "", true)
func _p_confirm() -> void: head.text = "Begin again?"; var l := Look.label("The knight in your saved journey will be forgotten.", 22, Look.DIM, Look.body(true)); list.add_child(l); row("Keep my journey", back, "", true); row("Begin again", func(): stack.clear(); Game.world.get_parent().begin(true), "", true)
func _p_pause() -> void: head.text = "Rest a moment"; row("Return", close, "", true); row("Photo mode", func(): _photo(true), "", true); row("Save and return to title", func(): Game.save_game(); Game.world.get_parent().to_title(), "", true); row("Save and quit", func(): Game.save_game(); get_tree().quit(), "", true); detail("", "The journey so far", "Played %d min    Fallen %d times" % [int(Game.data.time / 60), Game.data.deaths])
func _p_map() -> void: map.queue_redraw()
func wstats(id: String) -> Array: var w: Dictionary = Items.WEAPONS[id]; var o: Dictionary = Items.WEAPONS[Game.data.weapon]; return [["Damage", Game.weapon_damage(id), Game.weapon_damage(Game.data.weapon)], ["Poise damage", w.poise, o.poise], ["Stamina per blow", w.stam, o.stam, false], ["Weight", w.weight, o.weight, false], ["Reforged", Game.upgrade(id)]]
func _p_gear() -> void:
	head.text = "Equipment"; title("Arms"); var d := Game.data
	for id in d.weapons: var w: Dictionary = Items.WEAPONS[id]; var r := row(w.name + (" +%d" % Game.upgrade(id) if Game.upgrade(id) else "")); r.icon_id = id; r.mark = d.weapon == id; r.show = func(): detail(id, w.name, w.desc, wstats(id)); r.pressed.connect(func(): d.weapon = id; _equip(index_of(r)))
	title("Off hand"); for id in ["kite", "none"]: if id == "none" or id in d.shields: var s: Dictionary = Items.SHIELDS[id]; var r := row(s.name); r.icon_id = id; r.mark = d.shield == id; r.show = func(): detail(id, s.name, s.desc, [["Damage blocked %", s.block * 100, Items.SHIELDS[d.shield].block * 100], ["Weight", s.weight, Items.SHIELDS[d.shield].weight, false]]); r.pressed.connect(func(): d.shield = id; _equip(index_of(r)))
	title("Armour"); for id in d.armours: var a: Dictionary = Items.ARMOUR[id]; var o: Dictionary = Items.ARMOUR[d.armour]; var r := row(a.name); r.icon_id = id; r.mark = d.armour == id; r.show = func(): detail(id, a.name, a.desc, [["Physical defence %", a.def * 100, o.def * 100], ["Fire defence %", a.fire * 100, o.fire * 100], ["Poise", a.poise, o.poise], ["Weight", a.weight, o.weight, false]]); r.pressed.connect(func(): d.armour = id; _equip(index_of(r)))
	title("Carried"); for id in d["items"]: var c: Dictionary = Items.CONSUMABLES[id]; var r := row(c.name, Callable(), str(d["items"][id])); r.icon_id = id; r.mark = false; r.show = func(): detail(id, c.name, c.desc, [["Restores", Game.flask_heal()], ["Carried at most", d.flask_max]] if id == "flask" else []); r.pressed.connect(func(): d.item = id; hud.p.hud_changed.emit())
	if d.spell: var r := row("Cinder Lance", Callable(), "22 magic"); r.icon_id = "spell"; r.show = func(): detail("spell", "Cinder Lance", Pickup.text_of("spell", ""))
	if d.iron: var r := row("Star-iron Shard", Callable(), str(d.iron)); r.icon_id = "iron"; r.show = func(): detail("iron", "Star-iron Shard", Pickup.text_of("iron", ""))
func _equip(i: int) -> void: Snd.play("hit_metal", -10, 0.8); hud.p.refit(); open("gear", i)
func _stats(at: Dictionary) -> Array: var keep: Dictionary = Game.data.attrs; var a := [Game.max_hp(), Game.max_stam(), Game.max_mana(), Game.load_cap(), Game.weapon_damage(Game.data.weapon)]; Game.data.attrs = at; var b := [Game.max_hp(), Game.max_stam(), Game.max_mana(), Game.load_cap(), Game.weapon_damage(Game.data.weapon)]; Game.data.attrs = keep; var n := ["Health", "Stamina", "Magic", "Equipment load", "Weapon damage"]; return range(5).map(func(i): return [n[i], b[i], a[i]])
func _p_stats() -> void: head.text = "Level %d" % Game.data.level; for k in Game.ATTRS: var r := row(Game.ATTRS[k][0], Callable(), str(Game.data.attrs[k])); r.show = func(): detail("", Game.ATTRS[k][0], Game.ATTRS[k][1], _stats(Game.data.attrs) + [["Carried weight", Game.load_now()], ["Ash", Game.data.ash], ["Ash for next level", Game.level_cost()]])
func _p_level() -> void:
	head.text = "Level %d" % Game.data.level; var c := Game.level_cost(); var can: bool = Game.data.ash >= c; title("Ash %d    Next level %d" % [Game.data.ash, c])
	for k in Game.ATTRS: var r := row(Game.ATTRS[k][0], Callable(), "%d" % Game.data.attrs[k] + ("  →  %d" % (Game.data.attrs[k] + 1) if can else "")); r.warn = not can; r.show = func(): var a: Dictionary = Game.data.attrs.duplicate(); a[k] += 1; detail("", Game.ATTRS[k][0], Game.ATTRS[k][1] + ("" if can else ".\nYou need %d more ash." % (c - Game.data.ash)), _stats(a if can else Game.data.attrs)); r.pressed.connect(_raise.bind(k, c, can, r))
	row("Done", back)
func _raise(k: String, c: int, can: bool, r: Row) -> void:
	if not can: Snd.play("clack", -4, 0.6); return
	Game.data.ash -= c; Game.data.attrs[k] += 1; Game.data.level += 1; hud.p.refit(true); Snd.play("ignite", -4, 1.2); Game.save_game(); open("level", index_of(r))
func _forge(id: String, c: Array, n: int, can: bool, r: Row) -> void:
	if not can: Snd.play("clack", -4, 0.6); return
	Game.data.iron -= c[0]; Game.data.ash -= c[1]; Game.data.upg[id] = n + 1; hud.p.refit(); Snd.play("clang", -2, 0.8); Game.save_game(); open("reforge", index_of(r))
func _fresh() -> void:
	if Game.has_save(): push("confirm")
	else: Game.world.get_parent().begin(true)
func _p_reforge() -> void:
	head.text = "Reforge"; title("Star-iron %d    Ash %d" % [Game.data.iron, Game.data.ash])
	for id in Game.data.weapons: var c := Game.upgrade_cost(id); var n := Game.upgrade(id); var can: bool = n < 5 and Game.data.iron >= c[0] and Game.data.ash >= c[1]; var w: Dictionary = Items.WEAPONS[id]; var r := row("%s +%d" % [w.name, n], Callable(), "%d iron  %d ash" % c if n < 5 else "Perfected"); r.icon_id = id; r.warn = not can; r.show = func(): detail(id, w.name, w.desc, [["Damage", Game.weapon_damage(id) * (1.0 + 0.10 * (n + 1)) / (1.0 + 0.10 * n) if n < 5 else Game.weapon_damage(id), Game.weapon_damage(id)]]); r.pressed.connect(_forge.bind(id, c, n, can, r))
	row("Done", back)
func _p_travel() -> void:
	head.text = "Follow the flame"; for id in Game.data.shrines: if Game.world.shrines.has(id): var s: Node3D = Game.world.shrines[id]; if s != shrine: row(s.title, func(): stack.clear(); close(); Game.world.travel(s), "", true)
	row("Stay", back, "", true)
func _p_shrine() -> void:
	head.text = shrine.title; row("Raise attributes", func(): push("level"), "%d ash" % Game.data.ash, true); row("Reforge arms", func(): push("reforge"), "%d iron" % Game.data.iron, true); if Game.data.shrines.size() > 1: row("Follow the flame", func(): push("travel"), "", true)
	row("Rise", _leave, "", true)
func _leave() -> void: close(); Game.world.rise()
func _p_ending() -> void:
	head.text = "The first throne is empty"; var l := Look.label("Four lords still sit upon the thrones of ash.\nThis chapter ends here. The valley stays open to you.", 24, Look.BONE, Look.body(true)); list.add_child(l); var s := Look.label("Time  %d min\nFallen  %d\nLevel  %d" % [int(Game.data.time / 60), Game.data.deaths, Game.data.level], 24, Look.GOLD); list.add_child(s); row("Walk the valley", close, "", true); row("Return to title", func(): Game.save_game(); Game.world.get_parent().to_title(), "", true)

func _picked(k: String, n: int) -> void:   # a picture mode changes other rows, so draw the page again
	if k == "preset": Game.use_preset(n)
	Game.save_settings()
	if k == "preset": open.call_deferred("settings")
func _opt(t: String, k: String, vals: Array, names: Array) -> void:
	var r := row(t); var i: int = 0; for j in vals.size(): if typeof(vals[j]) == typeof(Game.settings[k]) and is_equal_approx(float(vals[j]), float(Game.settings[k])): i = j
	r.value = names[i]; r.set_meta("i", i); r.on_side = func(d: int): var n: int = wrapi(int(r.get_meta("i")) + d, 0, vals.size()); r.set_meta("i", n); Game.settings[k] = vals[n]; r.value = names[n]; Snd.play("click", -10); _picked(k, n)
	r.pressed.connect(func(): r.on_side.call(1); r.queue_redraw())
func _slide(t: String, k: String, lo: float, hi: float, st: float) -> void:
	var r := row(t); r.bar = inverse_lerp(lo, hi, Game.settings[k]); r.on_side = func(d: int): Game.settings[k] = clampf(snappedf(Game.settings[k] + d * st, st), lo, hi); r.bar = inverse_lerp(lo, hi, Game.settings[k]); Snd.play("click", -10); Game.save_settings()
func _p_settings() -> void:
	head.text = "Settings"; scroll.offset_right = 900; var yn := ["Off", "On"]; title("Picture"); _opt("Mode", "preset", [0, 1], ["Performance", "Quality"]); _opt("Resolution scale", "scale", [0.0, 0.42, 0.5, 0.58, 0.67, 0.77, 1.0], ["Automatic", "42%", "50%", "58%", "67%", "77%", "Native"]); _opt("Shadows and foliage", "shadows", [0, 1, 2], ["Low", "Medium", "High"]); _opt("Volumetric fog", "fog", [false, true], yn); _opt("Ambient occlusion", "ssao", [false, true], yn); _opt("Vertical sync", "vsync", [false, true], yn); _opt("Frame limit", "fps_cap", [30, 60, 120], ["30", "60", "120"]); _opt("Full screen", "fullscreen", [false, true], yn); _opt("Frame counter", "show_fps", [false, true], yn)
	title("Camera"); _slide("Stick sensitivity", "sens", 0.3, 2.5, 0.1); _slide("Mouse sensitivity", "mouse", 0.2, 3.0, 0.1); _opt("Invert vertical", "invert_y", [false, true], yn); _slide("Camera distance", "cam_dist", 0.75, 1.5, 0.05); _slide("Field of view", "fov", 50, 80, 1); _slide("Camera shake", "shake", 0, 1.5, 0.1)
	title("Controller"); _slide("Inner dead zone", "dead_in", 0.02, 0.4, 0.02); _slide("Outer dead zone", "dead_out", 0.7, 1.0, 0.02); _slide("Vibration", "rumble", 0, 1.5, 0.1)
	title("Sound"); _slide("Master", "master", 0, 1, 0.05); _slide("Music", "music", 0, 1, 0.05); _slide("Effects", "sfx", 0, 1, 0.05); _slide("Voices", "voice", 0, 1, 0.05); _opt("Subtitles", "subtitles", [false, true], yn); title("Violence"); _opt("Blood", "gore", [0, 1, 2], ["None", "Reduced", "Full"])
func _p_controls() -> void:
	head.text = "Controls"; scroll.offset_right = 900
	for a in Game.LABELS: var b := Game.bind_of(a); var k := OS.get_keycode_string(int(b[0])) if not b[0] is String else {"m1": "Left mouse", "m2": "Right mouse", "m3": "Middle mouse"}.get(b[0], b[0]); var r := row(Game.LABELS[a], Callable(), "%s     %s" % [k, Game.PAD.get(b[1], b[1])]); r.pressed.connect(func(): waiting = a; sel["i"] = index_of(r); r.value = "Press a key or button"; r.queue_redraw())
	row("Restore defaults", func(): Game.settings.binds = {}; Game.bind_all(); Game.save_settings(); open("controls"))

func _photo(on: bool) -> void:
	if on: page = "photo"; visible = false; hud.hidden = true; get_tree().paused = true; Game.cam.photo = true; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; page = ""
	else: hud.hidden = false; Game.cam.photo = false; Game.cam.cam.fov = Game.settings.fov; get_tree().paused = false; close()

# ------------------------------------------------------------------ the map, inked as you walk it
class MapView extends Control:
	func at(p: Vector3) -> Vector2: return Vector2(lerpf(size.x * 0.05, size.x * 0.95, inverse_lerp(104.0, -346.0, p.z)), size.y * 0.5 + p.x * (size.x * 0.9 / 450.0) * 1.0)
	func box(x0: float, z0: float, x1: float, z1: float, on: bool) -> void: var a := at(Vector3(x0, 0, z0)); var b := at(Vector3(x1, 0, z1)); var r := Rect2(a, b - a).abs(); draw_rect(r, Color(Look.GOLD, 0.10 if on else 0.02)); draw_rect(r, Color(Look.GOLD, 0.75 if on else 0.14), false, 1.4)
	func name_(t: String, z: float, x: float, on: bool) -> void: var c := at(Vector3(x, 0, z)); draw_string(Look.caps(2), c - Vector2(150, 0), t if on else "?", HORIZONTAL_ALIGNMENT_CENTER, 300, 17, Color(Look.BONE, 0.9 if on else 0.25))
	func _draw() -> void:
		var Z: Array = Game.data.zones; var s := func(k: String) -> bool: return k in Z
		var pts := PackedVector2Array(); var up := PackedVector2Array(); var dn := PackedVector2Array(); for i in 60: var z := -12.0 - i * 2.4; pts.append(at(Vector3(Terrain.cx(z), 0, z))); up.append(at(Vector3(Terrain.cx(z) - Terrain.half(z), 0, z))); dn.append(at(Vector3(Terrain.cx(z) + Terrain.half(z), 0, z)))
		var f := 1.0 if s.call("forest") else 0.18; draw_polyline(up, Color(Look.GOLD, 0.35 * f), 1.2, true); draw_polyline(dn, Color(Look.GOLD, 0.35 * f), 1.2, true); draw_dashed(pts, Color(Look.BONE, 0.5 * f))
		box(-5, 97, 5, 47, s.call("crypt")); box(-9.4, 46, 9.4, -11, s.call("cathedral")); if s.call("village"): for q in [[-17, -112], [16, -110], [19, -124], [-18, -127], [-13, -140], [12, -139]]: var c := at(Vector3(q[0], 0, q[1])); draw_rect(Rect2(c - Vector2(7, 6), Vector2(14, 12)), Color(Look.GOLD, 0.6), false, 1.2)
		box(-3, -155, 3, -196, s.call("bridge")); box(-14, -200, 14, -218, s.call("bridge")); box(-12.4, -219, 12.4, -285, s.call("castle")); box(-36, -230, -12.4, -256, s.call("castle") and Game.data.zones.size() > 4); box(-26, -286, 26, -338, s.call("court")); if Game.flag("postern"): draw_dashed([at(Vector3(-20, 0, -155)), at(Vector3(-20, 0, -230))], Color(Look.BONE, 0.7))
		for q in [["crypt", "Crypt", 72, -16], ["cathedral", "Saint Aldren's", 18, -16], ["forest", "Weeping Wood", -54, -34], ["village", "Aldren's Hollow", -124, -36], ["bridge", "Oathkeeper's Bridge", -180, -20], ["castle", "Castle Valdreth", -246, -42], ["court", "Broken Throne", -312, -32]]: name_(q[1], q[2], q[3], s.call(q[0]))
		for id in Game.world.shrines: var n: Node3D = Game.world.shrines[id]; if n.lit: Look.lozenge(self, at(n.global_position), 7, Color(1, 0.55, 0.2))
		var d: Dictionary = Game.data.drop; if not d.is_empty(): draw_arc(at(Vector3(d.x, 0, d.z)), 8, 0, TAU, 20, Color(1, 0.35, 0.12), 2, true)
		if is_instance_valid(Game.player): var c := at(Game.player.global_position); var a: float = Game.player.yaw; var v := Vector2(-cos(a), sin(a)); var r := v.orthogonal(); draw_colored_polygon([c + v * 13, c - v * 8 + r * 7, c - v * 4, c - v * 8 - r * 7], Look.BONE)
	func draw_dashed(p: Array, col: Color) -> void: for i in p.size() - 1: draw_dashed_line(p[i], p[i + 1], col, 1.5, 6.0)
