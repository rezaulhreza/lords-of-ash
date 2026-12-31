extends Node3D
## Renders inventory icons from the real models. godot --path . res://tools/icons.tscn
func _ready() -> void:
	var vp := SubViewport.new(); vp.size = Vector2i(384, 384); vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X; vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.45, 0.48, 0.55); e.ambient_light_energy = 0.9; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.9; we.environment = e; vp.add_child(we)
	for q in [[Vector3(-35, 35, 0), Color(1, 0.90, 0.76), 5.0], [Vector3(-10, -120, 0), Color(0.6, 0.75, 1.0), 4.0]]: var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_color = q[1]; l.light_energy = q[2]; vp.add_child(l)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.position = Vector3(0, 0, 10); vp.add_child(c); RenderingServer.global_shader_parameter_set("wetness", 0.2)
	var L := [["longsword", 0], ["greatsword", 0], ["headsman", 0], ["tyrant_hammer", 0], ["ruinsword", 0], ["flask", 1], ["kite", 2], ["none", 3], ["firepot", 4], ["resin", 5], ["iron", 6], ["gravebound", 7], ["executioner", 7], ["tyrant", 7]]
	for q in L:
		var h := Node3D.new(); vp.add_child(h); var n: Node3D; var rot := Vector3.ZERO; var pad := 1.12; var focus := Vector3.INF; var sz := 0.0
		match q[1]:
			0: n = Items.model(q[0], ""); rot = Vector3(0, 90 if q[0] in ["x"] else 0, -45)
			1: n = Items.model("flask", "flask"); rot = Vector3(8, 20, -10)
			2: n = Items.kite(); rot = Vector3(0, -22, 0)
			3: n = Items.model("longsword"); rot = Vector3(0, 60, 0)
			4: var pr: Node3D = load("res://assets/models/props.glb").instantiate(); var pt: MeshInstance3D = pr.find_child("pot", true, false); pt.get_parent().remove_child(pt); Mats.dress_mesh(pt); n = pt; pt.position = Vector3.ZERO; rot = Vector3(12, 30, 0)
			5: n = load("res://assets/models/ceramic_vase_04/ceramic_vase_04.gltf").instantiate(); rot = Vector3(14, 30, 0); for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): m.material_override = Mats.get_mat("leather")
			6: n = load("res://assets/models/boulder_01/boulder_01.gltf").instantiate(); rot = Vector3(25, 40, 20); for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): m.material_override = Mats.get_mat("steel")
			7: var r := Rig.new(); n = r; h.add_child(r); r.setup("knight", 1.0); r.wear(Items.ARMOUR[q[0]].theme)
		if q[1] == 7: n.play("u/Sword_Idle", 0.001); for i in 6: await get_tree().physics_frame; n.advance(0.05)
		else: h.add_child(n)
		h.rotation_degrees = rot if q[1] != 7 else Vector3(0, 24, 0); await get_tree().process_frame
		if q[1] == 7: focus = Vector3(0, 1.36, 0); sz = 0.98
		else:
			var bb: AABB; var first := true; for m: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false): var b := m.global_transform * m.get_aabb(); b = _tight(m) if q[1] == 0 else b; bb = b if first else bb.merge(b); first = false
			focus = bb.get_center(); sz = maxf(bb.size.x, bb.size.y) * pad
		c.position = Vector3(focus.x, focus.y, 10); c.size = sz; for i in 4: await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.resize(192, 192, Image.INTERPOLATE_LANCZOS); im.save_png("res://assets/ui/%s.png" % q[0]); h.queue_free(); await get_tree().process_frame
	get_tree().quit()
func _tight(m: MeshInstance3D) -> AABB:
	var pts := m.mesh.get_faces(); var b := AABB(m.global_transform * pts[0], Vector3.ZERO)
	for v in pts: b = b.expand(m.global_transform * v)
	return b
