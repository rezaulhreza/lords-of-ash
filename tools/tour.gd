extends Node3D
## Scripted sight-seeing for visual checks. godot --path . res://tools/tour.tscn -- --auto <out> <zone|all>
const V := {
	"crypt": [[Vector3(0, -10.3, 95.5), Vector3(0, -10.8, 80)], [Vector3(2.5, -10.2, 78), Vector3(-1, -10.8, 60)], [Vector3(-9, -10.2, 84), Vector3(-10, -11, 90)], [Vector3(0, -10.2, 55), Vector3(0, -8.5, 36)], [Vector3(0, -6.0, 32), Vector3(0, 2.0, 16)]],
	"cathedral": [[Vector3(1.5, 1.8, 18.5), Vector3(0, 2.2, 4)], [Vector3(-6, 2.0, -4), Vector3(4, 5, 40)], [Vector3(0, 2.0, 0), Vector3(0, 6, -40)], [Vector3(-26, 3.5, 2), Vector3(-9, 5, 26)], [Vector3(24, 2.4, 34), Vector3(8, 4, 8)]],
	"forest": [[Vector3(0, 1.8, -16), Vector3(7, 0.5, -34)], [Vector3(11, 1.0, -40), Vector3(3, 0, -56)], [Vector3(-9, -0.8, -62), Vector3(-11, -1, -80)], [Vector3(24, 1.0, -39), Vector3(38, 0, -42)], [Vector3(0, 4, -92), Vector3(0, 4, -125)]],
	"village": [[Vector3(-2, 3, -99), Vector3(2, 2, -122)], [Vector3(-8.2, 2.4, -100.6), Vector3(-10.2, 1.7, -102.6)], [Vector3(8, 2.6, -116), Vector3(-12, 2.5, -128)], [Vector3(12, 3.2, -138), Vector3(22, 6, -147)], [Vector3(0, 5.5, -146), Vector3(0, 12, -200)]],
	"bridge": [[Vector3(-2.0, 6, -158), Vector3(0, 12, -210)], [Vector3(9, 5.6, -203), Vector3(-1, 8, -219)], [Vector3(-20, 6, -196), Vector3(-20, 7, -219)], [Vector3(0, 6.0, -214), Vector3(0, 8, -160)], [Vector3(34, 16, -170), Vector3(-5, 6, -205)]],
	"castle": [[Vector3(0, 6, -222), Vector3(0, 9, -262)], [Vector3(8, 6, -258), Vector3(-10, 8, -230)], [Vector3(-14, 6, -243), Vector3(-30, 7, -250)], [Vector3(0, 6, -262), Vector3(0, 9, -286)], [Vector3(6, 8.8, -274), Vector3(-5, 9.5, -286)]],
	"debug": [[Vector3(3, 8, -240), Vector3(12, 22, -250)], [Vector3(0, 60, -205), Vector3(0, 20, -250)], [Vector3(-8.0, 2.6, -99.6), Vector3(-10.6, 2.0, -102.4)], [Vector3(2.4, 5.2, -205.8), Vector3(0, 5.0, -210)], [Vector3(-20, 6, -240), Vector3(-24, 5.4, -246)]],
	"court": [[Vector3(0, 9, -289), Vector3(0, 12, -331)], [Vector3(-16, 9, -300), Vector3(14, 14, -334)], [Vector3(3, 8.6, -321), Vector3(0, 10, -331)], [Vector3(10, 9, -326), Vector3(-6, 12, -290)], [Vector3(20, 26, -340), Vector3(-6, 6, -296)]]}
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var out := a[1]; var zs: Array = V.keys() if a[2] == "all" else Array(a[2].split(",")); DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED); get_window().size = Vector2i(1120, 700); Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var hud := Hud.new(); add_child(hud); hud.black.color.a = 0; hud.hidden = true; hud.black.visible = false; var t0 := Time.get_ticks_msec(); var w := World.new(); add_child(w); await w.build(); print("LOG built in %d ms" % (Time.get_ticks_msec() - t0)); var p := Player.new(); w.add_child(p); p.in_cine = true; p.set_state("cine"); var c := CameraRig.new(); add_child(c); c.target = p; c.cine = true; await w.populate(); Game.playing = true; Game.data.zones = V.keys()
	for z in zs:
		for i in V[z].size():
			var q: Array = V[z][i]; p.global_position = q[0] + Vector3(0, -0.3, 1.2); p.rig.visible = false; c.global_position = q[0]; c.look_at(q[1]); c.cam.fov = 62; w.zone = ""; var n := 0
			for k in 26: p.global_position = q[0] + Vector3(0, -0.3, 1.2); p.velocity = Vector3.ZERO; await get_tree().process_frame
			var t := Time.get_ticks_usec(); for k in 8: p.global_position = q[0] + Vector3(0, -0.3, 1.2); p.velocity = Vector3.ZERO; await get_tree().process_frame
			var ms := (Time.get_ticks_usec() - t) / 8000.0; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [out, z, i]); print("LOG %s_%d %.1f ms draws %d prims %dk" % [z, i, ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
		if z == "debug":
			for e in w.foes:
				p.global_position = e.global_position + Vector3(3, 0, 0)
				for k in 20: await get_tree().physics_frame
				print("LOG FEET %s %s y %.3f floor %s Lfoot %.3f Rfoot %.3f gnd %.3f" % [e.uid if "uid" in e else "?", e.who if "who" in e else "", e.global_position.y, e.is_on_floor(), e.rig.bone_pos("LeftFoot").y - e.global_position.y, e.rig.bone_pos("RightFoot").y - e.global_position.y, e.global_position.y - Fx.ground(e.global_position + Vector3.UP, 5).position.y])
	get_tree().quit()
