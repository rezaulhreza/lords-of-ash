extends Node3D
## Boot, title, new journey, continue. The title screen is the real world: a knight kneeling at the first flame.

static var after := ""        # what to do once the world has been rebuilt: "new" or ""
var hud: Hud
var world: World
var cam: CameraRig
var t := 0.0
var on_title := false
var built_flags := 0

func _ready() -> void:
	get_tree().paused = false; Engine.time_scale = 1.0; Game.playing = false; hud = Hud.new(); add_child(hud); cam = CameraRig.new()
	if after == "new": Game.new_data()
	elif not Game.load_game(): Game.new_data()
	built_flags = Game.data.flags.size() + Game.data.shrines.size(); await get_tree().process_frame; await get_tree().process_frame
	world = World.new(); add_child(world); await world.build(); var p := Player.new(); world.add_child(p); add_child(cam); cam.target = p; hud.bind(p); world.place(p); cam.snap(); await world.populate(); world.drop_ash()
	if after == "new": after = ""; _new(); return
	title()

func title() -> void:
	on_title = true; var p: Player = Game.player; cam.cine = true; p.global_position = Vector3(0, 0.05, 11.6); p.yaw = PI; p.set_state("sit"); p.in_cine = true; p.rig.play("u/Fixing_Kneeling", 0.01); p.rig.mod.feet_on = false; world.shrines.aldren.set_lit(true); Snd.set_mood("title", 3.0); hud.menus.open("title"); await get_tree().create_timer(0.8).timeout; hud.fade(0.0, 2.5)

func _process(dt: float) -> void:
	if not on_title: return
	t += dt; var a := sin(t * 0.06) * 0.10; cam.global_position = Vector3(1.9 + a * 4.0, 1.35, 16.0 + a); cam.look_at(Vector3(-1.55 + a, 2.5, 4.0)); cam.cam.fov = 52

func begin(fresh: bool) -> void:
	hud.menus.page = "wait"; hud.menus.visible = false; Snd.set_mood("", 1.5); await hud.fade(1.0, 1.2); on_title = false
	if fresh:
		if built_flags > 0: after = "new"; get_tree().reload_current_scene(); return
		Game.new_data(); _new(); return
	world.shrines.aldren.set_lit(Game.data.shrines.has("aldren")); _resume()

func _resume() -> void:
	var p: Player = Game.player; p._end(); p.in_cine = false; world.place(p); p.refit(true); cam.cine = false; cam.snap(); Game.playing = true; hud.menus.close(); await get_tree().create_timer(0.5).timeout; hud.fade(0.0, 1.5)

func _new() -> void:
	hud.menus.page = "wait"; world.shrines.aldren.set_lit(false); var p: Player = Game.player; p.in_cine = true; hud.load_k = -1; hud.load_s.text = ""; var card := Look.label("", 30, Look.BONE, Look.body(true), HORIZONTAL_ALIGNMENT_CENTER); card.set_anchors_preset(Control.PRESET_FULL_RECT); card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; hud.black.add_child(card); hud.sub.visible = false; var skip := Game.auto and not has_meta("narrate")
	for n in ["nar_01", "nar_02", "nar_03", "nar_04"]:
		if skip: break
		card.text = Snd.LINES[n][0]; card.modulate.a = 0; create_tween().tween_property(card, "modulate:a", 1.0, 0.8); Snd.voice(n); var w: float = load("res://assets/voice/%s.mp3" % n).get_length() + 1.1; var k := 0.0
		while k < w: await get_tree().process_frame; k += get_process_delta_time(); if k > 0.4 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("menu")): skip = Input.is_action_just_pressed("menu"); break
		var o := create_tween(); o.tween_property(card, "modulate:a", 0.0, 0.5); await o.finished
	Snd.hush(); hud.sub.visible = true; card.queue_free(); world.zone = ""; world.place(p); p.refit(true); cam.cine = false; cam.snap(); hud.menus.close(); Game.playing = true; p.wake(); Snd.play("bell", -8, 0.6); hud.fade(0.0, 3.0); await get_tree().create_timer(4.5).timeout; tips()

func tips() -> void:
	for q in [["fwd", "Move", "Walk to the light"], ["light", "Light attack", "%s  Heavy attack, hold to charge" % Game.glyph("heavy")], ["block", "Block", "%s  Parry just before a blow lands" % Game.glyph("skill")], ["dodge", "Dodge", "Hold %s to sprint     %s  Lock on" % [Game.glyph("sprint"), Game.glyph("lock")]]]:
		if not is_inside_tree(): return
		hud.note("%s  %s" % [Game.glyph(q[0]) if q[0] != "fwd" else ("L STICK" if Game.pad else "W A S D"), q[1]], q[2]); await get_tree().create_timer(3.4).timeout

func to_title() -> void: hud.menus.close(); hud.menus.page = "wait"; Snd.set_mood("", 1.0); Snd.set_ambience({}, 0.1); await hud.fade(1.0, 0.8); get_tree().reload_current_scene()
