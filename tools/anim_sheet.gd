extends Node3D
## Visual check: renders frames of clips on a character. godot --path . res://tools/anim_sheet.tscn -- who out clip,clip n
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var who := a[0]; var out := a[1]; var clips := a[2].split(","); var n := int(a[3]); var yaw := float(a[4]) if a.size() > 4 else 35.0; var sz := float(a[5]) if a.size() > 5 else 1.0
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.16, 0.17, 0.19); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6, 0.65, 0.75); e.ambient_light_energy = 0.8; e.tonemap_mode = Environment.TONE_MAPPER_AGX; env.environment = e; add_child(env)
	var sky := ProceduralSkyMaterial.new(); var sk := Sky.new(); sk.sky_material = sky; e.sky = sk; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	RenderingServer.global_shader_parameter_set("wetness", 0.0)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 30, 0); l.light_energy = 2.2; l.shadow_enabled = true; l.light_color = Color(1, 0.9, 0.78); add_child(l)
	var l2 := DirectionalLight3D.new(); l2.rotation_degrees = Vector3(-20, 200, 0); l2.light_energy = 1.0; l2.light_color = Color(0.6, 0.75, 1); add_child(l2)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); fl.mesh = pm; add_child(fl); var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.13, 0.13, 0.14); fl.material_override = sm
	var cam := Camera3D.new(); add_child(cam); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; get_window().size = Vector2i(1800, 230 * clips.size())
	var rows := clips.size(); var W := 2.3; cam.size = W * rows; cam.position = Vector3((n - 1) * W * 0.5, 0.95 - (rows - 1) * W * 0.5, 14); cam.far = 60; fl.position.y = 0 if rows == 1 else -999
	await get_tree().process_frame
	for r in rows:
		for i in n:
			var g := Rig.new(); add_child(g); g.setup(who, sz, "heavy" if clips[r].contains("Heavy") else "light"); g.position = Vector3(i * W, -r * W, 0); g.rotation_degrees.y = yaw; load("res://tools/arm.gd").arm(g, who)
			g.mod.feet_on = false; g.play(clips[r], 0.001); g.act_t = g.act_len * float(i) / maxf(1, n - 1); g.advance(0.05); g.advance(0.0)
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out); get_tree().quit()
