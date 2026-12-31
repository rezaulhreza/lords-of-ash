extends Node3D
## Pooled particles, decals, lights and weapon trails. Nothing here allocates during a fight after warm-up.

var emit_pools := {}
var decals: Array[Decal] = []
var di := 0
var lights: Array[OmniLight3D] = []
var li := 0
var rings: Array[MeshInstance3D] = []
var ri := 0
var ray := PhysicsRayQueryParameters3D.new()
var trails := {}
var clat := {}

func _ready() -> void:
	for d in [["sparks", _sparks(), 8], ["blood", _blood(), 8], ["mist", _mist(), 5], ["dust", _dust(), 10], ["chips", _chips("stone"), 6], ["splinters", _chips("wood"), 5], ["embers", _embers(), 6], ["fire", _fire(), 6], ["splash", _splash(), 4], ["star", _star(), 5]]:
		var a := []
		for i in d[2]:
			var p: GPUParticles3D = d[1] if i == 0 else d[1].duplicate(); p.emitting = false; p.one_shot = true; add_child(p); a.append(p)
		emit_pools[d[0]] = [a, 0]
	for i in 36: var d := Decal.new(); d.visible = false; d.cull_mask = 1; d.upper_fade = 0.6; d.lower_fade = 0.6; d.distance_fade_enabled = true; d.distance_fade_begin = 22; d.distance_fade_length = 10; add_child(d); decals.append(d)
	for i in 6: var l := OmniLight3D.new(); l.visible = false; l.shadow_enabled = false; l.light_volumetric_fog_energy = 0.5; add_child(l); lights.append(l)
	var qm := PlaneMesh.new(); qm.size = Vector2(2, 2)
	for i in 5:
		var m := MeshInstance3D.new(); m.mesh = qm; var mt := StandardMaterial3D.new(); mt.albedo_texture = load("res://assets/fx/ring.png"); mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material_override = mt; m.visible = false; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); rings.append(m)

func _mat(tex: String, add := false, lit := false, stretch := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_texture = load("res://assets/fx/%s.png" % tex); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED if stretch else BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL if lit else BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if add: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if lit: m.roughness = 1.0; m.metallic_specular = 0.1
	if not stretch and not add: m.proximity_fade_enabled = true; m.proximity_fade_distance = 0.5
	return m

func _p(n: int, life: float, pm: ParticleProcessMaterial, mat: Material, sz: Vector2, explosive := 1.0, stretch := false) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = life; p.explosiveness = explosive; p.process_material = pm; var q := QuadMesh.new(); q.size = sz; q.material = mat; p.draw_pass_1 = q; p.visibility_aabb = AABB(Vector3(-7, -4, -7), Vector3(14, 12, 14)); p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.fixed_fps = 60; p.randomness = 0.3
	if stretch: p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	return p

func _pm(spread: float, v0: float, v1: float, grav: float, s0: float, s1: float, colors: Array, damp := 0.0, grow := []) -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new(); m.direction = Vector3(0, 0, 1); m.spread = spread; m.initial_velocity_min = v0; m.initial_velocity_max = v1; m.gravity = Vector3(0, grav, 0); m.scale_min = s0; m.scale_max = s1; m.damping_min = damp * 0.7; m.damping_max = damp
	var g := Gradient.new(); g.offsets = PackedFloat32Array(range(colors.size()).map(func(i): return float(i) / maxf(1, colors.size() - 1))); g.colors = PackedColorArray(colors); var t := GradientTexture1D.new(); t.gradient = g; t.use_hdr = true; m.color_ramp = t
	if not grow.is_empty():
		var c := Curve.new(); c.max_value = maxf(1.0, grow.max())
		for i in grow.size(): c.add_point(Vector2(float(i) / (grow.size() - 1), grow[i]))
		var ct := CurveTexture.new(); ct.curve = c; m.scale_curve = ct
	return m

func _sparks() -> GPUParticles3D:
	var pm := _pm(48, 2.5, 9.5, -13, 0.5, 1.3, [Color(9, 6, 3.2), Color(7, 2.9, 0.7), Color(2.6, 0.5, 0.05, 0.9), Color(0.5, 0.05, 0, 0)], 1.5, [1, 0.8, 0.2]); return _p(26, 0.55, pm, _mat("spark", true, false, true), Vector2(0.022, 0.20), 0.96, true)
func _blood() -> GPUParticles3D:
	var pm := _pm(26, 1.6, 6.2, -12, 0.35, 1.25, [Color(0.17, 0.006, 0.006, 1), Color(0.13, 0.004, 0.004, 1), Color(0.07, 0.002, 0.002, 0)], 0.6, [0.5, 1, 0.8]); return _p(30, 0.7, pm, _mat("drop", false, true, true), Vector2(0.030, 0.085), 0.9, true)
func _mist() -> GPUParticles3D:
	var pm := _pm(40, 0.4, 1.7, -1.2, 0.5, 1.1, [Color(0.16, 0.008, 0.008, 0.55), Color(0.10, 0.005, 0.005, 0)], 2.0, [0.4, 1.2]); return _p(6, 0.45, pm, _mat("smoke", false, true), Vector2(0.34, 0.34))
func _dust() -> GPUParticles3D:
	var pm := _pm(80, 0.5, 2.6, 0.12, 0.6, 1.6, [Color(0.36, 0.33, 0.30, 0.0), Color(0.36, 0.33, 0.30, 0.34), Color(0.33, 0.31, 0.29, 0.0)], 2.6, [0.4, 1.0, 1.6]); pm.angle_max = 360; pm.direction = Vector3(0, 0.35, 1); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.25; return _p(14, 1.7, pm, _mat("smoke", false, true), Vector2(0.8, 0.8), 0.95)
func _chips(kind: String) -> GPUParticles3D:
	var c := Color(0.20, 0.19, 0.18) if kind == "stone" else Color(0.5, 0.42, 0.34); var pm := _pm(55, 1.8, 6.0, -15, 0.4, 1.5, [c, c, Color(c, 0)], 0.3); pm.angle_max = 360; pm.angular_velocity_min = -500; pm.angular_velocity_max = 500
	var p := _p(18, 1.1, pm, _mat("splinter" if kind == "wood" else "drop", false, true), Vector2(0.05, 0.05) if kind == "stone" else Vector2(0.09, 0.16)); return p
func _embers() -> GPUParticles3D:
	var pm := _pm(80, 0.6, 3.2, 1.6, 0.5, 1.3, [Color(7, 2.6, 0.6), Color(5, 1.2, 0.15), Color(1.2, 0.12, 0, 0)], 1.2, [1, 0.9, 0.1]); pm.turbulence_enabled = true; pm.turbulence_noise_strength = 1.6; pm.turbulence_noise_scale = 3.0; return _p(30, 1.7, pm, _mat("soft", true), Vector2(0.045, 0.045), 0.85)
func _fire() -> GPUParticles3D:
	var pm := _pm(60, 0.8, 3.4, 2.4, 0.6, 1.5, [Color(3.4, 1.5, 0.5, 0.0), Color(3.2, 1.25, 0.35, 0.85), Color(1.6, 0.30, 0.04, 0.5), Color(0.05, 0.04, 0.04, 0)], 2.0, [0.5, 1, 1.3]); pm.angle_min = -40; pm.angle_max = 40; return _p(18, 0.7, pm, _mat("flame", true), Vector2(0.75, 0.9), 0.85)
func _star() -> GPUParticles3D:   # one bright cross of light where two blades meet
	var pm := _pm(0, 0, 0, 0, 0.85, 1.15, [Color(5, 4.2, 3.2, 1), Color(3, 1.7, 0.7, 0.9), Color(0.6, 0.2, 0.05, 0)], 0.0, [0.55, 1.0, 0.7]); pm.angle_max = 360; var p := _p(1, 0.11, pm, _mat("star", true), Vector2(1.6, 1.6)); p.randomness = 0.0; return p
func _splash() -> GPUParticles3D:
	var pm := _pm(35, 1, 3, -11, 0.4, 1.0, [Color(0.5, 0.55, 0.6, 0.5), Color(0.5, 0.55, 0.6, 0)]); return _p(12, 0.45, pm, _mat("drop", false, true, true), Vector2(0.02, 0.06), 0.95, true)

func burst(kind: String, pos: Vector3, dir := Vector3.UP, n := -1, scale := 1.0) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_squared_to(pos) > 3600.0: return
	var d: Array = emit_pools[kind]; var p: GPUParticles3D = d[0][d[1]]; d[1] = (d[1] + 1) % d[0].size()
	p.amount_ratio = 1.0 if n < 0 else clampf(float(n) / p.amount, 0.05, 1.0); var z := dir.normalized() if dir.length() > 0.01 else Vector3.UP; var x := (Vector3.UP if absf(z.y) < 0.9 else Vector3.RIGHT).cross(z).normalized()
	p.global_transform = Transform3D(Basis(x, z.cross(x), z).scaled(Vector3.ONE * scale), pos); p.restart(); p.emitting = true

func sparks(p: Vector3, n: Vector3, c := 16) -> void: burst("sparks", p, n, c); flash(p, Color(1.0, 0.72, 0.38), 1.6, 3.0, 0.10)
func star(p: Vector3, s := 0.5, metal := true) -> void:
	var c := get_viewport().get_camera_3d(); if c: p += (c.global_position - p).normalized() * 0.25   # in front of the armour it lands on
	burst("star", p, Vector3.UP, -1, s * (1.0 if metal else 0.6)); if metal: flash(p, Color(1.0, 0.78, 0.5), 1.8, 3.4, 0.13)
func chips(p: Vector3, n: Vector3, c := 8) -> void: burst("chips", p, n, c)
func dust(p: Vector3, s := 1.0, c := 14) -> void: burst("dust", p + Vector3.UP * 0.1, Vector3.UP, c, s)
func blood(p: Vector3, dir: Vector3, amount := 1.0) -> void:
	if Game.settings.gore == 0: burst("dust", p, dir, 4, 0.5); return
	burst("blood", p, dir + Vector3.UP * 0.25, int(12 * amount) if Game.settings.gore > 1 else 6, 0.9 + 0.15 * amount); burst("mist", p, dir, int(3 * amount))
	if Game.settings.gore > 1:
		var g := ground(p + dir * randf_range(0.3, 1.0) + Vector3.UP * 0.2, 3.0); if g: decal("blood%d" % (randi() % 3), g.position, g.normal, randf_range(0.5, 1.0) * clampf(amount, 0.7, 1.7), 45.0)

func flash(p: Vector3, c: Color, energy: float, reach: float, time: float) -> void:
	var l := lights[li]; li = (li + 1) % lights.size(); l.global_position = p; l.light_color = c; l.omni_range = reach; l.light_energy = energy; l.visible = true
	var t := create_tween(); t.tween_property(l, "light_energy", 0.0, time).set_ease(Tween.EASE_OUT); t.tween_callback(func(): l.visible = false)

func decal(tex: String, pos: Vector3, n: Vector3, size: float, time := 30.0, glow := 0.0) -> Decal:
	var d := decals[di]; di = (di + 1) % decals.size(); d.texture_albedo = load("res://assets/fx/%s.png" % tex); d.texture_emission = load("res://assets/fx/crack_glow.png") if glow > 0 else null; d.emission_energy = glow; d.size = Vector3(size, 0.7 + size * 0.15, size); d.visible = true; d.modulate.a = 1.0
	var y := n.normalized(); var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized(); d.global_transform = Transform3D(Basis(x, y, x.cross(y)).rotated(y, randf() * TAU), pos)
	if d.has_meta("tw") and is_instance_valid(d.get_meta("tw")): d.get_meta("tw").kill()
	var t := create_tween(); d.set_meta("tw", t)
	if glow > 0: t.tween_property(d, "emission_energy", 0.0, 3.5).set_ease(Tween.EASE_IN)
	t.tween_interval(time); t.tween_property(d, "modulate:a", 0.0, 4.0); t.tween_callback(func(): d.visible = false); return d

func ground(from: Vector3, dist: float) -> Dictionary:
	ray.from = from; ray.to = from + Vector3.DOWN * dist; ray.collision_mask = 1; return get_world_3d().direct_space_state.intersect_ray(ray)

func ring(pos: Vector3, radius: float, time: float, color := Color(0.5, 0.45, 0.4, 0.55)) -> void:
	var m := rings[ri]; ri = (ri + 1) % rings.size(); m.global_position = pos + Vector3.UP * 0.12; m.scale = Vector3.ONE * 0.3; m.visible = true; var mt: StandardMaterial3D = m.material_override; mt.albedo_color = color
	var t := create_tween().set_parallel(); t.tween_property(m, "scale", Vector3.ONE * radius, time); t.tween_property(mt, "albedo_color:a", 0.0, time).set_ease(Tween.EASE_IN); t.chain().tween_callback(func(): m.visible = false)

func impact_ground(pos: Vector3, n: Vector3, power: float, surface := "stone", hot := false) -> void:
	dust(pos, 0.8 + power, 14); burst("chips", pos, n, int(6 + 8 * power), 0.8 + power * 0.4); decal("crack", pos, n, 1.3 + power * 2.0, 40.0, 6.0 if hot else 0.0)
	Snd.play3d("slam", pos, -7.0 + power * 5.0, clampf(1.25 - power * 0.2, 0.6, 1.3))
	if surface == "stone" and power > 0.5: sparks(pos + n * 0.1, n, 12)
	if hot: burst("fire", pos, n, -1, 0.8 + power * 0.4); burst("embers", pos, n, -1, 1.0 + power * 0.3); flash(pos + n, Color(1, 0.45, 0.15), 5.0, 7.0 + power * 2.0, 0.5)

## Contact sounds for dropped weapons, debris and props.
func clatter(b: RigidBody3D, snd := "clang", db := -8.0) -> void:
	b.contact_monitor = true; b.max_contacts_reported = 2
	b.body_entered.connect(func(_o):
		var now := Time.get_ticks_msec(); var v := b.linear_velocity.length() + b.angular_velocity.length() * 0.2
		if v > 0.9 and now - clat.get(b.get_instance_id(), 0) > 130: clat[b.get_instance_id()] = now; Snd.play3d(snd, b.global_position, db + minf(v, 7.0) * 1.2 - 5.0, 1.0))

# ------------------------------------------------------------------ weapon trails
func trail_start(f: Node3D) -> void:
	if not trails.has(f) or not is_instance_valid(trails[f].node):
		var m := MeshInstance3D.new(); m.mesh = ImmediateMesh.new(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.top_level = true
		var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; s.vertex_color_use_as_albedo = true; s.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material_override = s; add_child(m); trails[f] = {node=m, pts=[]}
	trails[f].pts = []

func _physics_process(dt: float) -> void:
	for f in trails.keys():
		var t: Dictionary = trails[f]
		if not is_instance_valid(f): t.node.queue_free(); trails.erase(f); continue
		if f.tracing and f.rig.weapon and not f.move.get("shield", false): t.pts.append([f.weapon_base().lerp(f.weapon_tip(), 0.55), f.weapon_tip(), 0.0])
		if t.pts.is_empty(): continue
		for p in t.pts: p[2] += dt
		while not t.pts.is_empty() and t.pts[0][2] > 0.17: t.pts.pop_front()
		var im: ImmediateMesh = t.node.mesh; im.clear_surfaces()
		if t.pts.size() < 3: continue
		var hot: bool = f.fire_edge > 0.0 or f.move.get("fire", false) or f.get("molten") == true; var c := Color(2.6, 0.75, 0.12) if hot else Color(0.62, 0.68, 0.80); im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var n: int = t.pts.size(); var sub := 4
		for i in n - 1:
			for k in sub:
				var q := float(k) / sub; var a: Array = t.pts[maxi(i - 1, 0)]; var b: Array = t.pts[i]; var d: Array = t.pts[i + 1]; var e: Array = t.pts[mini(i + 2, n - 1)]; var al := (1.0 - lerpf(b[2], d[2], q) / 0.17) * (0.5 if hot else 0.15)
				im.surface_set_color(Color(c, 0.0)); im.surface_add_vertex((b[0] as Vector3).cubic_interpolate(d[0], a[0], e[0], q)); im.surface_set_color(Color(c, al)); im.surface_add_vertex((b[1] as Vector3).cubic_interpolate(d[1], a[1], e[1], q))
		im.surface_end()
