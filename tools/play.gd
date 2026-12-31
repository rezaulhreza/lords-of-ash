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

func s_title() -> void:
	await secs(0.6); await snap("title"); var hud: Hud = m.hud
	for g in ["settings", "controls"]: hud.menus.open(g); await secs(0.5); await snap(g)
	hud.menus.open("title"); m.set_meta("narrate", 1); m.begin(true); await secs(3.6); await snap("narration"); Input.action_press("menu"); await secs(0.1); Input.action_release("menu"); await secs(2.4); await snap("wake"); await secs(4.5); await snap("hud")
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
	await start(Vector3(0, 7.05, -300.0), PI); w.enter_court(p); await secs(3.0); var v: Vorgan = w.vorgan; v.skipping = true; await secs(1.2); v.hp = v.max_hp * 0.55; v._begin_turn(); await film(5, 1.0, "turn"); await bot_fight(v, 3.0, 1.5); v.hp = 1; await bot_fight(v, 25.0, 6.0); await film(14, 1.2, "end")
	print("LOG flags ", Game.data.flags.keys(), " weapons ", Game.data.weapons, " ash ", Game.data.ash)

func s_throne() -> void:
	await start(Vector3(0, 7.05, -300.0), PI); var v: Vorgan = w.vorgan; m.cam.cine = true; m.hud.hidden = true
	for q in [[Vector3(5, 9.5, -322), 50], [Vector3(7.5, 8.6, -330.4), 55], [Vector3(-1.5, 11.5, -324), 40]]:
		m.cam.global_position = q[0]; m.cam.look_at(Vector3(0, 9.6, -330.6)); m.cam.cam.fov = q[1]; await secs(0.6); await snap()
	print("LOG hips %s foot %s head %s origin %s" % [v.rig.bone_pos("Hips"), v.rig.bone_pos("LeftFoot"), v.rig.bone_pos("Head"), v.global_position])
	v.intro(p)
	while v.cine_t < 9.4: v.cine_t += 0.05; await get_tree().physics_frame
	await film(8, 0.95)
