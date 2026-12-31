extends Node3D
## Combat test floor. godot --path . res://tools/arena.tscn -- --auto out_dir scenario
var out := ""; var sc := ""; var t := 0.0; var shots := []; var script_ := []; var i := 0; var j := 0; var p: Player; var foes := []; var cam_mode := ""; var c2: Camera3D; var side := 3.2; var ang := 1.2; var logt := 0.0
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); out = a[1]; sc = a[2]; DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED); get_window().size = Vector2i(960, 600)
	var env := WorldEnvironment.new(); var e := Environment.new(); var sky := ProceduralSkyMaterial.new(); sky.sky_top_color = Color(0.16, 0.18, 0.22); sky.sky_horizon_color = Color(0.45, 0.42, 0.40); sky.ground_bottom_color = Color(0.1, 0.1, 0.1); sky.ground_horizon_color = Color(0.3, 0.28, 0.27); var sk := Sky.new(); sk.sky_material = sky; e.sky = sk; e.background_mode = Environment.BG_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.ssao_enabled = true; e.glow_enabled = true; e.glow_intensity = 0.4; env.environment = e; add_child(env)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-38, 40, 0); l.light_energy = 2.0; l.light_color = Color(1, 0.88, 0.75); l.shadow_enabled = true; add_child(l)
	var fl := StaticBody3D.new(); var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(80, 1, 80); cs.shape = b; cs.position.y = -0.5; fl.add_child(cs); var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(80, 80); mi.mesh = pm; mi.material_override = Mats.stone("cobblestone_floor_08" if ResourceLoader.exists("res://assets/tex/cobblestone_floor_08_d.jpg") else "medieval_blocks_03", Color(0.7, 0.7, 0.7), 0.35, 0.2, 0.4, 1.0); fl.add_child(mi); add_child(fl)
	p = Player.new(); add_child(p); p.global_position = Vector3(0, 0.05, 0)
	var cr := CameraRig.new(); add_child(cr); cr.target = p; cr.snap()
	match sc:
		"move": script_ = [[0.3, {move=Vector2(0, -0.4)}], [1.6, {move=Vector2(0, -1)}], [2.8, {move=Vector2(1, -0.2)}], [3.6, {move=Vector2(0, -1), sprint=true}], [4.8, {move=Vector2(0, -1), dodge=true}], [4.9, {move=Vector2(0, -1)}], [5.8, {jump=true, move=Vector2(0, -1)}], [6.8, {}], [7.6, {crouch=true}], [7.7, {move=Vector2(0, -0.6)}], [8.8, {block=true}], [9.8, {block=true, move=Vector2(1, 0)}], [10.8, {}]]; shots = range(0, 24).map(func(k): return 0.5 + k * 0.45)
		"swing": script_ = [[0.3, {light=true}], [0.4, {}], [0.8, {light=true}], [0.9, {}], [1.4, {light=true}], [1.5, {}], [3.2, {heavy=true}], [4.4, {}], [6.0, {block=true}], [6.4, {block=true, light=true}], [6.5, {}], [7.6, {skill=true}], [8.4, {}], [9.6, {use=true}], [9.7, {}]]; shots = range(0, 32).map(func(k): return 0.42 + k * 0.33)
		"fight": foes = [Enemy.spawn(self, "soldier", Vector3(0, 0.05, 4.5), PI)]; script_ = [[0.6, {lock=true}], [0.7, {}]]; shots = range(0, 30).map(func(k): return 0.8 + k * 0.4)
		"cast": var x := -4.0; for w in ["soldier", "thrall", "crossbow", "executioner", "castellan"]: foes.append(Enemy.spawn(self, w, Vector3(x, 0.05, 6), PI)); x += 2.0
		"rag": foes = [Enemy.spawn(self, "soldier", Vector3(-3.2, 0.05, 3.5), PI), Enemy.spawn(self, "thrall", Vector3(0, 0.05, 3.5), PI), Enemy.spawn(self, "executioner", Vector3(3.6, 0.05, 3.5), PI)]; shots = [0.8, 1.1, 2.0, 2.03, 2.06, 2.4, 2.43, 2.46, 2.5]
	if sc == "cast": shots = [0.6, 1.4, 2.4]
	if sc in ["move", "swing", "fight"]: c2 = Camera3D.new(); add_child(c2); c2.fov = 40
func _physics_process(dt: float) -> void:
	t += dt
	while i < script_.size() and t >= script_[i][0]: p.bot = script_[i][1].duplicate(); i += 1
	if sc == "fight" and t > 0.8 and not p.dead:
		var f: Enemy = foes[0]; p.bot = {}; var d := p.to(f).length()
		if not f.dead:
			if not p.lock and int(t * 4) % 2 == 0: p.bot["lock"] = true
			var threat: bool = f.state == "act" and f.rig.act_t < f.move.win[0][1]
			if threat: p.bot["block"] = true
			elif d > 2.3: p.bot["move"] = Vector2(0, -1)
			elif int(t * 10) % 4 == 0: p.bot["light"] = true
		logt -= dt; if logt < 0: logt = 0.5; print("LOG %.1f php %d st %s stam %d | ehp %d %s/%s %s d %.2f" % [t, p.hp, p.state, p.stam, f.hp, f.state, f.ai, f.rig.act_name, d])
	if sc == "rag" and t > 0.5 and not has_meta("k"):
		set_meta("k", 1); for f in foes: f.hp = 1; f.receive({by=p, dmg=80.0, poise=50.0, dir=Vector3(0.2, 0.1, 1).normalized(), pos=f.center(), part="torso", heavy=true, kind="blade", power=3.4})
	if c2 and (sc != "fight" or int(t / 0.4) % 2 == 0): var o := p.global_position + Vector3(0, 0.95, 0); c2.global_position = o + Vector3(sin(p.yaw + ang), 0.18, cos(p.yaw + ang)) * 3.6; c2.look_at(o); c2.make_current()
	elif c2: Game.cam.cam.make_current()
	if sc == "rag": Game.cam.cine = true; var f0: Enemy = foes[(j / 3) % 3]; var tp: Vector3 = f0.rag.bodies.Hips.global_position if f0.rag.active else f0.rig.bone_pos("Hips"); Game.cam.global_position = tp + Vector3(1.9, 1.7, 1.7); Game.cam.look_at(tp)
	if sc == "cast": Game.cam.cine = true; Game.cam.global_position = Vector3(0, 1.5, 0.6); Game.cam.look_at(Vector3(0, 1.0, 6)); for f in foes: f.set_state("cine")
	if j < shots.size() and t >= shots[j]: snap("%s/%s_%02d.png" % [out, sc, j]); j += 1
	elif j >= shots.size(): set_physics_process(false); await get_tree().create_timer(0.3).timeout; get_tree().quit()
func snap(f: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(f)
