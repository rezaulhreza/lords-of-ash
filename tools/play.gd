extends Node
## Scripted playthrough of the real main scene for visual checks. Uses save slot 9, never the player's own save.
## godot --path . res://tools/play.tscn -- --auto <out dir> <scenario>
var m: Node3D
var out := ""
var shots := 0
var tag := ""
var p: Player
var w: World
var immortal := true

func _ready() -> void:
	var a := OS.get_cmdline_user_args(); out = a[1]; tag = a[2]; Game.slot = 9; Game.settings.vsync = false; DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED); get_window().size = Vector2i(1280, 800)
	if tag != "load" and Game.has_save(): DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.save_path()))
	Game.apply_settings(); m = load("res://main.tscn").instantiate(); add_child(m)
	while not m.on_title: await get_tree().process_frame
	p = Game.player; w = Game.world; await secs(0.6)
	await call("s_" + tag); print("LOG done %s shots %d" % [tag, shots]); get_tree().quit()

func secs(s: float) -> void: await get_tree().create_timer(s, true).timeout
func snap(label := "") -> void:
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%s_%02d%s.png" % [out, tag, shots, "_" + label if label else ""]); shots += 1
func start(at: Vector3, yaw: float) -> void:
	Game.new_data(); m.on_title = false; Snd.hush(); await m._resume(); put(at, yaw); w.zone = ""; await secs(1.6)
func put(at: Vector3, yaw: float) -> void: p.global_position = at; p.velocity = Vector3.ZERO; p.yaw = yaw; m.cam.yaw = yaw; m.cam.snap()
func tap(k: String) -> void:
	p.bot[k] = true; await get_tree().physics_frame; await get_tree().physics_frame; p.bot[k] = false; await get_tree().physics_frame
func film(n: int, gap: float, label := "") -> void:
	for i in n: await secs(gap); await snap(label)
func heal() -> void: if immortal and is_instance_valid(p) and not p.dead: p.hp = p.max_hp; p.stam = 100

func lit() -> void:
	while m.hud.black.color.a > 0.04: await get_tree().process_frame
func key(k: int) -> void:
	for on in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e); await secs(0.08)
func s_title() -> void:   # title, options, narration, skip, waking, then save and continue from the title
	await secs(1.5); await lit(); await snap("title"); var hud: Hud = m.hud
	for g in ["settings", "controls"]: hud.menus.open(g); await secs(0.6); await snap(g)
	hud.menus.open("title"); m.set_meta("narrate", 1); m.begin(true); await secs(3.6); await snap("narration"); await key(KEY_ESCAPE); await secs(1.6); await lit(); await snap("wake"); await secs(3.0); await snap("hud")
	Game.data.shrines.append("aldren"); Game.data.shrine = "aldren"; Game.data.ash = 77; Game.save_game(); Game.new_data(); print("LOG load ", Game.load_game(), " ash ", Game.data.ash); m.title(); await secs(2.0); await lit(); await snap("title2"); m.begin(false); await secs(2.0); await lit(); await snap("continued"); print("LOG at ", p.global_position, " playing ", Game.playing)
func s_menus() -> void:
	await start(Vector3(0, 0.05, 11.6), PI); var hud: Hud = m.hud; Game.data.zones = ["crypt", "cathedral", "forest"]; await snap("hud")
	for g in ["gear", "stats", "map"]: hud.menus.open(g); await secs(0.5); await snap(g)
	hud.menus.close(); Game.give("weapon", "greatsword"); Game.give("armour", "tyrant"); Game.data.ash = 900; Game.data.iron = 4; hud.menus.open("gear", 1); await secs(0.5); await snap("gear2")
	for g in ["shrine", "level", "reforge", "travel", "ending"]: hud.menus.shrine = w.shrines.aldren; hud.menus.open(g); await secs(0.5); await snap(g)
	hud.menus.close(); hud.loot("Star-iron Shard", "A sliver of fallen metal.", "iron", 1); hud.death(); await secs(1.2); await snap("death")

func s_intro() -> void:
	await start(Vector3(0, 7.05, -283.0), PI); await snap("before"); w.enter_court(p)
	for i in 14: await secs(1.95); await snap()
	await secs(1.0); await snap("fight")

func bot_fight(f: Fighter, time: float, gap: float) -> void:
	var t := 0.0; var g := 0.0
	while t < time and is_instance_valid(f) and not f.dead:
		await get_tree().physics_frame; var dt := 1.0 / 60.0; t += dt; g += dt; heal(); p.lock = f; var d := f.global_position - p.global_position; d.y = 0; var L: float = d.length() - (f.shape.shape as CapsuleShape3D).radius
		p.bot = {dir = d.normalized() if L > 1.6 else Vector3.ZERO, light = L < 2.2 and fmod(t, 0.7) < 0.1, dodge = fmod(t, 4.1) < 0.05, block = fmod(t, 9.0) > 7.5}
		if g > gap: g = 0.0; await snap(str(f.state))
	p.bot = {}

func s_vorgan() -> void:
	await start(Vector3(0, 7.05, -300.0), PI); w.enter_court(p); await secs(3.0); var v: Vorgan = w.vorgan; v.skipping = true; await secs(1.2); await bot_fight(v, 22.0, 1.6); v.hp = v.max_hp * 0.57; await bot_fight(v, 26.0, 1.5)
	print("LOG vorgan phase %d hp %.0f" % [v.phase, v.hp])
func s_end() -> void:
	await start(Vector3(0, 7.05, -300.0), PI); w.enter_court(p); await secs(3.0); var v: Vorgan = w.vorgan; v.skipping = true; await secs(1.2); v.hp = v.max_hp * 0.55; v._begin_turn(); await film(5, 1.0, "turn"); await bot_fight(v, 3.0, 1.5); v.hp = 1; await bot_fight(v, 25.0, 6.0); await film(9, 1.6, "end")
	for i in 3: await use_near(); await secs(1.2)
	await snap("loot"); Game.data.weapon = "tyrant_hammer" if Game.data.weapons.has("tyrant_hammer") else Game.data.weapon
	print("LOG flags ", Game.data.flags.keys(), " weapons ", Game.data.weapons, " ash ", Game.data.ash)

func s_throne() -> void:
	await start(Vector3(0, 7.05, -300.0), PI); var v: Vorgan = w.vorgan; m.cam.cine = true; m.hud.hidden = true
	for q in [[Vector3(5, 9.5, -322), 50], [Vector3(7.5, 8.6, -330.4), 55], [Vector3(-1.5, 11.5, -324), 40]]:
		m.cam.global_position = q[0]; m.cam.look_at(Vector3(0, 9.6, -330.6)); m.cam.cam.fov = q[1]; await secs(0.6); await snap()
	print("LOG hips %s foot %s head %s origin %s" % [v.rig.bone_pos("Hips"), v.rig.bone_pos("LeftFoot"), v.rig.bone_pos("Head"), v.global_position])
	v.intro(p)
	while v.cine_t < 9.4: v.cine_t += 0.05; await get_tree().physics_frame
	await film(8, 0.95)

func use_near() -> void: await secs(0.3); print("LOG near ", p.near.label if p.near else "nothing"); await tap("interact")
func walk_to(at: Vector3, limit := 6.0) -> void:
	var t := 0.0
	while t < limit:
		var d := at - p.global_position; d.y = 0; if d.length() < 0.5: break
		p.bot = {dir = d.normalized()}; await get_tree().physics_frame; t += 1.0 / 60.0
	p.bot = {}

func s_castellan() -> void:
	await start(Vector3(0, 4.05, -199.4), PI); await walk_to(Vector3(0, 4, -203.5)); await film(2, 0.8, "wake"); await bot_fight(w.castellan, 22.0, 2.2); w.castellan.hp = 1; await bot_fight(w.castellan, 12.0, 4.0); await film(5, 1.0, "after")
	print("LOG castellan flag %s gate %s" % [Game.flag("castellan"), w.plaza_gate.on if "on" in w.plaza_gate else "?"])

func s_death() -> void:   # die with ash, return, take it back; then rest and reload the save
	await start(Vector3(0, 0.05, 11.6), PI); w.shrines.aldren.set_lit(true); Game.data.shrine = "aldren"; Game.data.shrines = ["aldren"]; Game.data.ash = 340; put(Vector3(0, 0.05, 3.0), PI); await secs(0.5); p.hp = 1; p.receive({by = null, dmg = 50.0, poise = 90.0, dir = Vector3(0.3, 0, 1).normalized(), pos = p.center(), part = "torso", heavy = true, kind = "blast", power = 3.0, knock = 1.0})
	await film(4, 0.7, "fall"); await secs(5.0); p = Game.player; await snap("back"); print("LOG after death ash %d drop %s hp %.0f at %s" % [Game.data.ash, Game.data.drop, p.hp, p.global_position]); await secs(1.5)
	await walk_to(Vector3(0, 0, 3.2), 5.0); await use_near(); await secs(1.0); await snap("ash"); print("LOG ash back %d drop %s" % [Game.data.ash, Game.data.drop])
	put(Vector3(0, 0.05, 11.6), PI); await use_near(); await secs(1.6); await snap("rest"); m.hud.menus._leave(); await secs(0.8); await snap("rise"); Game.data.level = 7; Game.save_game(); Game.new_data(); print("LOG reload ok %s level %d ash %d" % [Game.load_game(), Game.data.level, Game.data.ash])

func s_things() -> void:   # chest, lever, gate, ladder, vault, Maren, breakables
	await start(Vector3(0, 0.05, 11.6), PI); Game.set_flag("castellan"); w.castellan.queue_free()
	for c in get_tree().get_nodes_in_group("interact"):
		if c is Things.Ladder: put(c.global_position + c.global_basis.z.normalized() * 0.7 + Vector3.UP * 0.1, atan2(-c.global_basis.z.x, -c.global_basis.z.z)); await use_near(); p.bot = {climb = 1.0}; await film(3, 0.8, "ladder"); await secs(3.0); p.bot = {}; await snap("top"); print("LOG ladder y %.2f state %s" % [p.global_position.y, p.state]); break
	for c in get_tree().get_nodes_in_group("interact"):
		if c is Things.Chest: put(c.global_position + c.global_basis.z.normalized() * 1.2 + Vector3.UP * 0.1, atan2(-c.global_basis.z.x, -c.global_basis.z.z)); await use_near(); await film(2, 1.0, "chest"); break
func s_things2() -> void:
	await start(Vector3(0, 0.05, 11.6), PI); Game.set_flag("castellan"); w.castellan.queue_free()
	for c in get_tree().get_nodes_in_group("interact"):
		if c is Things.Lever: put(c.global_position + c.global_basis.z.normalized() * 1.1 + Vector3.UP * 0.1, atan2(-c.global_basis.z.x, -c.global_basis.z.z)); await use_near(); await film(2, 0.9, "lever"); break
	var mr := w.maren; put(mr.global_position + mr.global_basis.z.normalized() * 1.7 + Vector3.UP * 0.1, atan2(-mr.global_basis.z.x, -mr.global_basis.z.z)); m.cam.yaw = p.yaw + 0.9; await use_near(); await film(3, 1.2, "maren")
	var n := 0
	for o in get_tree().get_nodes_in_group("breakable"):
		if not is_instance_valid(o) or o.global_position.z > -90: continue
		if n == 4: break
		if n < 4: n += 1; put(o.global_position + Vector3(0, 0.3, 1.5), PI); await secs(0.4); await tap("heavy"); await secs(0.7); await snap("break"); await secs(0.5)

func s_group() -> void:   # a real group fight in the village, then criticals, spell and fire pot
	await start(Vector3(0, 1.2, -108.0), PI); Game.data.spell = true; Game.give("item", "firepot", 3); var t := 0.0; var g := 0.0
	while t < 20.0:
		await get_tree().physics_frame; t += 1.0 / 60.0; g += 1.0 / 60.0; heal(); p.mana = 60; var best: Enemy; var bd := 99.0
		for e in w.foes: if is_instance_valid(e) and not e.dead and e.global_position.distance_to(p.global_position) < bd: bd = e.global_position.distance_to(p.global_position); best = e
		if not best: break
		p.lock = best if bd < 14 else null; var d := best.global_position - p.global_position; d.y = 0; p.bot = {dir = d.normalized() if bd > 1.8 else Vector3.ZERO, light = bd < 2.4 and fmod(t, 0.66) < 0.1, magic = bd > 7 and fmod(t, 3.0) < 0.05, skill = bd < 2.5 and fmod(t, 5.0) < 0.05, dodge = fmod(t, 6.3) < 0.05}
		if g > 1.3: g = 0; await snap(); print("LOG %.0f %s ai %s %s aware %.1f d %.1f cool %.1f tok %d sees %s" % [t, best.who, best.ai, best.state, best.aware, bd, best.cool, Enemy.tokens.size(), best.sees])
	p.bot = {}; print("LOG alive ", w.foes.filter(func(e): return is_instance_valid(e) and not e.dead).size())

func s_corpse() -> void:   # ragdolls and get-ups seen from the side
	await start(Vector3(0, 0.05, 3.0), PI); m.hud.hidden = true; m.cam.cine = true; var i := 0
	for d in [Vector3(0.3, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0.1)]:
		put(Vector3(0, 0.05, 3.0), PI); p.receive({by = null, dmg = 5.0, poise = 200.0, dir = d.normalized(), pos = p.center(), part = "torso", heavy = true, kind = "blast", power = 3.0, knock = 1.0})
		for k in 6:
			var h := p.rig.bone_pos("Hips"); m.cam.global_position = h + Vector3(2.6, 1.0, 0.8); m.cam.look_at(h); m.cam.cam.fov = 55; await secs(0.05); await snap("s%d" % i); await secs(0.45)
		await secs(0.4); heal(); i += 1

func s_perf() -> void:   # frame times at the default settings and the full laptop resolution
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN); await secs(2.0)   # the way it is played
	await start(Vector3(0, 0.05, 11.6), PI); Engine.max_fps = 0; var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	print("LOG texture %s scale %.2f shadows %d fog %s" % [get_viewport().get_texture().get_size(), Game.settings.scale, Game.settings.shadows, Game.settings.fog]); print("LOG drawn %s x %.2f" % [DisplayServer.window_get_size(), get_viewport().scaling_3d_scale])
	for q in [["crypt", Vector3(0, -11.9, 88), PI], ["cathedral", Vector3(0, 0.05, 11.6), PI], ["forest", Vector3(0, 1.5, -60), PI], ["village", Vector3(0, 1.2, -108), PI], ["bridge", Vector3(0, 1.5, -165), PI], ["castle", Vector3(0, 7.1, -245), PI], ["court", Vector3(0, 7.05, -300), PI]]:
		var at: Vector3 = q[1]; var h := w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 5, at - Vector3.UP * 12, 1)); if h and q[0] != "crypt": at.y = h.position.y + 0.05
		put(at, q[2]); await secs(1.2); var ft := []; var cpu := []; var phys := []; var T := Time.get_ticks_usec(); var t0 := T
		while Time.get_ticks_usec() - t0 < 2500000:
			await get_tree().process_frame; heal(); var n := Time.get_ticks_usec(); ft.append((n - T) / 1000.0); T = n; cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp)); phys.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000)
		var c := ft.size(); ft.sort(); cpu.sort(); phys.sort(); print("LOG %-9s avg %5.1f fps  frame ms best10%% %5.1f median %5.1f p95 %5.1f  render-cpu %4.1f  physics best %4.1f median %4.1f  draws %d  tris %dk" % [q[0], c / 2.5, ft[c / 10], ft[c / 2], ft[int(c * 0.95)], cpu[c / 10], phys[c / 10], phys[c / 2], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000]); await snap(q[0])

func s_cost() -> void:   # what each effect costs, one switched off at a time, in full screen
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN); await secs(2.0); await start(Vector3(0, 0.05, 11.6), PI); Engine.max_fps = 0; var vp := get_viewport(); var env := w.env; var omnis := w.find_children("*", "OmniLight3D", true, false)
	var tests := {
		"scale .5": func(on: bool) -> void: vp.scaling_3d_scale = 0.67 if on else 0.42,
		"fog": func(on: bool) -> void: env.volumetric_fog_enabled = on, "ssao": func(on: bool) -> void: env.ssao_enabled = on, "glow": func(on: bool) -> void: env.glow_enabled = on,
		"sun shadow": func(on: bool) -> void: w.sun.shadow_enabled = on, "lamp shadows": func(on: bool) -> void: for o in omnis: if is_instance_valid(o): if not on: o.set_meta("s", o.shadow_enabled); o.shadow_enabled = on and o.get_meta("s", false),
		"lamps": func(on: bool) -> void: for o in omnis: if is_instance_valid(o): o.light_cull_mask = 0xFFFFF if on else 0, "hero+fill": func(on: bool) -> void: w.hero.visible = on; w.fill.visible = on, "rain+ash": func(on: bool) -> void: w.rain.visible = on; w.ash.visible = on}
	for q in [["crypt", Vector3(0, -11.9, 88)], ["cathedral", Vector3(0, 0.05, 11.6)], ["castle", Vector3(0, 7.1, -245)]]:
		put(q[1], PI); await secs(1.5); var line := "LOG %s " % q[0]
		for k in tests:   # on, off, on, off: neighbours share the same load from other programs
			var r := {true: [], false: []}
			for on in [true, false, true, false, true, false]:
				tests[k].call(on); await secs(0.12); var T := Time.get_ticks_usec(); var t0 := T
				while Time.get_ticks_usec() - t0 < 260000: await get_tree().process_frame; heal(); var n := Time.get_ticks_usec(); r[on].append((n - T) / 1000.0); T = n
			tests[k].call(true); for on in r: r[on].sort()
			var a: float = r[true][r[true].size() / 3]; var b: float = r[false][r[false].size() / 3]; line += " | %s %.1f of %.1f" % [k, a - b, a]
		print(line)

func s_kneel() -> void:   # the kneel must hold, on the title and at a sanctuary
	await lit(); print("LOG clip ", p.rig.act_len); await snap("a"); await secs(9.0); await snap("b"); await secs(9.0); await snap("c")
	await start(Vector3(0, 0.05, 11.6), PI); await use_near(); await secs(3.0); await snap("rest"); await secs(9.0); await snap("rest2")

## Another Godot window drawing at the same time makes any number here meaningless.
func rivals() -> bool:
	var o := []; OS.execute("/bin/sh", ["-c", "ps -Ao command | grep -E '^(/[^ ]*/)?godot ' | grep -v -e headless -e play.tscn | grep -c ."], o); return int(o[0]) > 0
func s_quiet() -> void:   # frame times at full laptop size, only counted while nothing else is drawing
	await start(Vector3(0, 0.05, 11.6), PI); Engine.max_fps = 0; m.hud.hidden = true; var small := get_window().size; var t0 := Time.get_ticks_msec()
	for q in [["forest", Vector3(0, 1.5, -60)], ["crypt", Vector3(0, -11.9, 88)], ["cathedral", Vector3(0, 0.05, 11.6)], ["castle", Vector3(0, 7.1, -245)], ["court", Vector3(0, 7.05, -300)]]:
		p = Game.player; var at: Vector3 = q[1]; if q[0] == "forest": at = Vector3(Terrain.cx(-60.0), 1.5, -60); at.y = w.land.h(at.x, at.z) + 0.1
		put(at, PI); await secs(1.0)
		while Time.get_ticks_msec() - t0 < 100000:
			while rivals() and Time.get_ticks_msec() - t0 < 100000: await secs(1.0)
			get_window().size = Vector2i(3420, 2140); Game.ease = 1.0; await secs(1.0); var ft := []; var T := Time.get_ticks_usec(); var a := T
			while T - a < 1500000: await get_tree().process_frame; heal(); var n := Time.get_ticks_usec(); ft.append((n - T) / 1000.0); T = n
			await snap(q[0]); var size := get_window().size; var sc := get_viewport().scaling_3d_scale; get_window().size = small
			if rivals(): await secs(1.0); continue
			ft.sort(); print("LOG quiet %-9s %5.1f fps  median %4.1f ms  p95 %4.1f ms  at %s x %.2f" % [q[0], ft.size() / 1.5, ft[ft.size() / 2], ft[int(ft.size() * 0.95)], size, sc]); break

func s_full() -> void:   # which full-screen step costs the most, in on/off pairs at laptop size
	await start(Vector3(0, 0.05, 11.6), PI); Engine.max_fps = 0; var vp := get_viewport(); var env := w.env; get_window().size = Vector2i(3420, 2140); await secs(1.2); var fx: Array = m.find_children("*", "ColorRect", true, false).filter(func(c): return c.material is ShaderMaterial); print("LOG screen passes ", fx.size(), " rivals ", rivals())
	var omnis := w.find_children("*", "OmniLight3D", true, false).filter(func(o): return o.shadow_enabled)
	var grass := get_tree().get_nodes_in_group("grass"); var hf: Node3D = w.find_children("*", "GPUParticlesCollisionHeightField3D", true, false)[0]
	var f := Vector3(Terrain.cx(-60.0), 0, -60); f.y = w.land.h(f.x, f.z) + 0.1; put(f, PI); await secs(1.0)
	var trees := w.find_children("*", "MeshInstance3D", true, false).filter(func(g): return g.mesh and g.mesh.get_faces().size() > 60000 and not g is Cape) if false else []
	while rivals(): await secs(1.0)
	var tests := {"land": func(on: bool) -> void: w.land.visible = on, "grass": func(on: bool) -> void: for g in grass: g.visible = on, "rain": func(on: bool) -> void: w.rain.visible = on, "sun shadow": func(on: bool) -> void: w.sun.shadow_enabled = on, "fog": func(on: bool) -> void: env.volumetric_fog_enabled = on}
	for k in tests:
		var r := {true: [], false: []}
		for on in [true, false, true, false]:
			tests[k].call(on); await secs(0.3); var T := Time.get_ticks_usec(); var t0 := T
			while Time.get_ticks_usec() - t0 < 400000: await get_tree().process_frame; heal(); var n := Time.get_ticks_usec(); r[on].append((n - T) / 1000.0); T = n
		tests[k].call(true); for on in r: r[on].sort()
		if rivals(): print("LOG polluted")
		print("LOG %-20s with %4.1f  without %4.1f" % [k, r[true][r[true].size() / 2], r[false][r[false].size() / 2]])
	print("LOG rivals ", rivals())
func s_cape() -> void:   # the cape must survive long jumps, including real fast travel
	await start(Vector3(0, 0.05, 11.6), PI)
	for q in [Vector3(0, -11.9, 88), Vector3(0, 7.1, -245), Vector3(0, 6.5, -245)]:
		p = Game.player; put(q, PI)
		for i in 4:
			await secs(0.4); p = Game.player; var c := p.cape; var bad := 0; for v in c.pts: if not v.is_finite(): bad += 1
			print("LOG cape at %s nan %d visible %s tip off %s cam %.1f hp %.0f state %s" % [p.global_position.snapped(Vector3.ONE * 0.1), bad, c.is_visible_in_tree(), (c.pts[59] - p.global_position).snapped(Vector3.ONE * 0.1), m.cam.global_position.distance_to(p.global_position), p.hp, p.state])
		await snap("cape")
	p.bot = {dir = Vector3(0, 0, -1), sprint = true}; await secs(0.5); await snap("run"); await secs(0.4); await snap("run"); p.bot = {}; await secs(0.5); await tap("dodge"); await secs(0.25); await snap("roll"); await secs(0.8); await snap("after")
	await tap("light"); await secs(0.25); await snap("swing"); await secs(0.8); m.cam.yaw = PI / 2; await secs(0.3); await snap("side")
func s_continue() -> void:   # the cape in the seconds after Continue, a rest and a fall
	await secs(1.0); await lit(); await snap("title"); m.begin(true); await key(KEY_ESCAPE); await secs(2.0); Game.data.shrines.append("aldren"); Game.data.shrine = "aldren"; Game.save_game(); Game.load_game(); m.title(); await secs(1.0); await lit(); m.begin(false)
	await secs(1.2); await lit(); await snap("cont")
	p = Game.player
	put(p.global_position + Vector3.UP * 3.5, p.yaw)
	for i in 4: await secs(0.4); await snap("fall")

func trek(name_: String, pts: Array) -> void:   # walk from point to point; a stop of 1.2 s with no progress is a block
	put(pts[0] + Vector3.UP * 0.1, 0.0); await secs(0.4); var bad := 0
	for i in range(1, pts.size()):
		var at: Vector3 = pts[i]; var best := 1e9; var still := 0.0
		while true:
			var d := at - p.global_position; d.y = 0; var l := d.length(); if l < 0.5 and absf(at.y - p.global_position.y) < 1.2: break
			if l < best - 0.05: best = l; still = 0.0
			still += 1.0 / 60.0
			if still > 1.2: bad += 1; print("LOG BLOCKED %s, leg %d to %s: stopped at %s, state %s, touching %s" % [name_, i, at, p.global_position, p.state, range(p.get_slide_collision_count()).map(func(k): var c := p.get_slide_collision(k); return "%s %s n %.2v at %.2v" % [c.get_collider().get_class(), str(c.get_collider().collision_layer), c.get_normal(), c.get_position()])]); put(at + Vector3.UP * 0.1, 0.0); await secs(0.4); break
			heal(); p.bot = {dir = d.normalized()}; await get_tree().physics_frame
		p.bot = {}
	print("LOG %s: %s, %d legs" % [name_, "OK" if bad == 0 else "%d BLOCKED" % bad, pts.size() - 1])
func g(x: float, z: float) -> Vector3: return Vector3(x, w.land.h(x, z), z)
func empty(slot: int) -> void:   # the world with no enemies, no breakables and every gate open
	Game.slot = slot; w.posts.clear(); await start(Vector3(0, -11.95, 89.6), PI); await w.populate()
	for o in get_tree().get_nodes_in_group("breakable"): if o.global_position.z > -286: o.queue_free()
	w.gate_main.setup(true); for o in get_tree().get_nodes_in_group("interact"): if o is Things.SwingGate: o._swing()

func s_walk_a() -> void:   # crypt, its side rooms and stairs, the nave and the graveyard
	await empty(11)
	await trek("crypt", [Vector3(0, -12, 89.6), Vector3(0, -12, 82), Vector3(0, -12, 69), Vector3(0, -12, 46), Vector3(0, 0, 17)])
	for x in [-2.4, 2.4]: await trek("crypt stairs at x %.1f" % x, [Vector3(x, -12, 44), Vector3(x, 0, 18), Vector3(x, -12, 44)])
	await trek("crypt east room", [Vector3(0, -12, 69), Vector3(8, -12, 69), Vector3(12, -12, 70), Vector3(0, -12, 69)])
	await trek("crypt west chapel", [Vector3(0, -12, 85), Vector3(-8, -12, 85), Vector3(-10, -12, 87), Vector3(0, -12, 85)])
	await trek("nave", [Vector3(0, 0, 18), Vector3(3.2, 0, 12), Vector3(3.2, 0, 6), Vector3(0, 0, 0), Vector3(0, 0, -9), g(0, -15)])
	await trek("nave back wall", [Vector3(0, 0, 18), Vector3(-7.6, 0, 19), Vector3(-7.6, 0, 36), Vector3(-3, 0, 37.5), Vector3(5, 0, 40)])
func s_walk_d() -> void:   # down the crypt stairs in five lines
	await empty(16)
	for x in [0.0, -1.2, 1.2, -2.4, 2.4]: await trek("crypt stairs down at x %.1f" % x, [Vector3(x, 0, 18), Vector3(x, -12, 44)])
func s_walk_b() -> void:   # forest, clearing, village and both bridges
	await empty(12); var f := []; for i in 21: var z := -15.0 - i * 4.0; f.append(g(Terrain.cx(z), z))
	await trek("forest", f + [g(0, -100), g(-2, -108)])
	await trek("hidden clearing", [g(Terrain.cx(-38), -38), g(18, -38), g(26, -39), g(33, -40)])
	await trek("village", [g(-2, -108), g(-2, -119), g(-1, -130), g(0, -140), g(0, -148), Vector3(0, 4, -157)])
	await trek("bridge", [Vector3(0, 4, -157), Vector3(0, 4, -178), Vector3(0, 4, -197), Vector3(0, 4, -203), Vector3(6, 4, -214)])
	await trek("second bridge", [g(-12, -148), g(-20, -152), Vector3(-20, 4, -158), Vector3(-20, 4, -178), Vector3(-20, 4, -202), Vector3(-20, 4, -217), Vector3(-20, 4, -225)])
func s_walk_c() -> void:   # plaza, castle, chapel, the stair to the king and his court
	await empty(13)
	await trek("castle", [Vector3(0, 4, -203), Vector3(0, 4, -216), Vector3(0, 4, -223), Vector3(0, 4, -240), Vector3(0, 4, -264), Vector3(0, 7, -275), Vector3(0, 7, -283)])
	for x in [-2.4, 2.4]: await trek("castle stair at x %.1f" % x, [Vector3(x, 4, -264), Vector3(x, 7, -275), Vector3(x, 4, -264)])
	await trek("chapel and postern", [Vector3(0, 4, -240.4), Vector3(-10, 4, -240.4), Vector3(-20, 4, -242), Vector3(-20, 4, -232), Vector3(-20, 4, -224), Vector3(-20, 4, -216)])
	await trek("court", [Vector3(0, 7, -289), Vector3(0, 7, -300), Vector3(0, 7, -318)])

func s_arms() -> void:   # both arms in every movement, for each way of holding a weapon, from the front and the side
	Game.slot = 14; w.posts.clear(); get_window().size = Vector2i(560, 640); await start(Vector3(0, 0.05, 6.0), PI); m.hud.hidden = true; m.cam.cine = true; m.cam.cam.fov = 40
	for kit in [["longsword", "none"], ["longsword", "kite"], ["greatsword", "none"]]:
		if kit[0] not in Game.data.weapons: Game.data.weapons.append(kit[0])
		Game.data.weapon = kit[0]; Game.data.shield = kit[1]; p.refit(); await secs(0.6)
		for q in [["idle", 0.0, {}], ["walk", 0.45, {}], ["run", 1.0, {}], ["sprint", 1.0, {sprint = true}], ["block", 0.0, {block = true}], ["guardwalk", 0.6, {block = true}], ["crouch", 0.6, {crouch = true}]]:
			put(Vector3(0, 0.05, 36.0), PI); await secs(0.35); var t := 0.0; var shot := 0
			while t < 1.7:
				p.bot = {dir = Vector3(0, 0, -1) * float(q[1])}; p.bot.merge(q[2]); if q[0] == "crouch" and t > 0.1: p.bot.crouch = false
				var side := shot % 2 == 1; var c := p.global_position + Vector3.UP * 1.05; m.cam.global_position = c + (Vector3(-3.6, 0.2, -0.6) if side else Vector3(1.0, 0.25, -3.6)); m.cam.look_at(c)
				await get_tree().physics_frame; t += 1.0 / 60.0
				if t > 1.0 + shot * 0.17 and shot < 4: await snap("%s_%s_%s" % [kit[0].left(5), kit[1], q[0]]); shot += 1
			if q[0] == "crouch": p.crouch = false
			p.bot = {}

func s_dry() -> void:
	for b in ["Music", "Ambience"]: AudioServer.set_bus_mute(AudioServer.get_bus_index(b), true)   # the duel with nothing but the fight itself
	await s_duel()
func s_duel() -> void:   # swings in the air, hits, a heavy, a block and a parry, close up; run it with --write-movie to check the sound as well
	Game.slot = 15; w.posts.clear(); get_window().size = Vector2i(960, 600); await start(Vector3(0, 0.05, 6.0), PI); m.hud.hidden = true; put(Vector3(0, 0.05, 3.0), PI); await secs(0.5)
	var e := Enemy.spawn(w, "soldier", Vector3(0, 0.1, -3.4), 0.0, "duel", []); w.foes.append(e); e.hp = 900; e.max_hp = 900; e.asleep = true; m.cam.cine = true; m.cam.cam.fov = 46; var t := 0.0; var was := ""; var acts := [[0.3, "light"], [0.9, "light"], [2.0, "heavy"], [4.0, "light"], [4.6, "light"], [5.2, "light"], [6.6, "heavy"], [8.2, "light"], [8.8, "light"]]
	while t < 17.0:
		var d := e.global_position - p.global_position; d.y = 0; heal(); e.poise = 200; p.bot = {}
		if t > 3.2 and d.length() > 1.55: p.bot.dir = d.normalized() * 0.6
		if t > 3.2: p.lock = e
		if t > 9.6: e.asleep = false; p.bot = {block = t < 13.0}; if t > 13.0 and e.tracing and p.state == "free": p.start_parry()
		for a in acts: if t >= a[0] and t < a[0] + 0.05: p.bot[a[1]] = true
		var mid := p.global_position.lerp(e.global_position, 0.5 if t > 3.2 else 0.15) + Vector3.UP * 1.15; m.cam.global_position = mid + Vector3(3.1, 0.35, 0.9); m.cam.look_at(mid)
		if p.state != was: was = p.state; print("LOG t %.2f %s hp %.0f" % [t, was, e.hp])
		await get_tree().physics_frame; t += 1.0 / 60.0

func s_stairs() -> void:   # what the player sees on the stairs, at the bridge end and in the two-handed stances
	await empty(17); get_window().size = Vector2i(960, 600); m.hud.hidden = true
	put(Vector3(0, -11.9, 43), PI); await secs(0.3); var t := 0.0; var n := 0
	while p.global_position.z > 18.0 and t < 9.0:
		p.bot = {dir = Vector3(0, 0, -1)}; await get_tree().physics_frame; t += 1.0 / 60.0
		if t > 0.55 + n * 0.75: n += 1; await snap("up")
	m.cam.cine = true; m.cam.cam.fov = 45; put(Vector3(0, -8, 33.4), PI); await secs(0.6)
	for i in 4:
		var c := p.global_position + Vector3.UP * 0.7; m.cam.global_position = c + Vector3(2.3, 0.5, -0.9); m.cam.look_at(c); p.bot = {dir = Vector3(0, 0, -0.5)} if i > 0 else {}; await secs(0.05 if i == 0 else 0.21); await snap("feet")
	p.bot = {}; m.cam.cine = false; put(Vector3(0, 4.1, -188), PI); await secs(0.8); await snap("bridge"); put(Vector3(-20, 4.1, -189), PI); await secs(0.8); await snap("postern"); m.cam.cine = true
	for kit in ["longsword", "greatsword"]:
		if kit not in Game.data.weapons: Game.data.weapons.append(kit)
		Game.data.weapon = kit; Game.data.shield = "none"; p.refit(); put(Vector3(0, 0.05, 6.0), PI); await secs(0.4)
		for a in [{block = true}, {light = true}]:
			p.bot = a; await secs(0.7 if a.has("block") else 0.05); if a.has("light"): p.bot = {}
			for i in 4:
				var c := p.global_position + Vector3.UP * 1.05; m.cam.global_position = c + (Vector3(1.0, 0.25, -3.6) if i % 2 == 0 else Vector3(-3.6, 0.2, -0.6)); m.cam.look_at(c); await get_tree().physics_frame; await snap(kit.left(5) + "_" + a.keys()[0]); await secs(0.10)
			p.bot = {}; await secs(1.0)
