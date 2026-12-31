class_name Builder
extends RefCounted
## Placement helpers: kit pieces, scanned props, floors, vaults, fires. Shapes are cached so repeats are cheap.

var root: Node3D
var kit := {}
var shapes := {}
var scans := {}
var fires: Array = []
var zone: Node3D

func _init(r: Node3D) -> void:
	root = r; zone = r
	for f in ["kit", "trees"]:
		var s: Node = load("res://assets/models/%s.glb" % f).instantiate()
		for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): kit[str(m.name)] = m.mesh
		s.free()

func group(n: String) -> Node3D: zone = Node3D.new(); zone.name = n; root.add_child(zone); return zone

func xf(p: Vector3, yaw := 0.0, s: Variant = 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled_local(s if s is Vector3 else Vector3.ONE * s), p)

func piece(n: String, p: Vector3, yaw := 0.0, s: Variant = 1.0, theme := "", solid := true, far := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = kit[n]; m.transform = xf(p, yaw, s); zone.add_child(m); Mats.dress_mesh(m, theme); if far > 0: m.visibility_range_end = far; m.visibility_range_end_margin = 4.0
	if solid:
		var b := collide(n, kit[n], m.transform)
		if n == "stairs": b.add_to_group("steps"); _ramp(m.transform)
	return m

## A step is taller than a body can walk over, so fighters pass through the steps and walk on this slope along their edges.
## Feet, ragdolls and loose things still meet the real steps.
func _ramp(t: Transform3D) -> void:
	var b := StaticBody3D.new(); b.collision_layer = 64; b.collision_mask = 0; b.transform = t; zone.add_child(b)
	for q in [[-3.05, 3.05, 0.0], [-3.6, -3.0, 0.95], [3.0, 3.6, 0.95]]:   # the slope, then a parapet on each side
		var pts := PackedVector3Array(); var h: float = q[2]
		for x in [q[0], q[1]]: pts.append_array([Vector3(x, -0.3, 0.42), Vector3(x, h, 0.42), Vector3(x, 3.0 + h, -4.62), Vector3(x, 3.0 + h, -5.04), Vector3(x, -0.3, -5.04)])
		var c := CollisionShape3D.new(); var s := ConvexPolygonShape3D.new(); s.points = pts; c.shape = s; b.add_child(c)

func collide(key: String, mesh: Mesh, t: Transform3D) -> StaticBody3D:
	if not shapes.has(key): shapes[key] = mesh.create_trimesh_shape()
	var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; b.transform = t; var c := CollisionShape3D.new(); c.shape = shapes[key]; b.add_child(c); zone.add_child(b); return b

func box(p: Vector3, size: Vector3, yaw := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new(); b.collision_layer = 1; b.transform = xf(p, yaw); var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = size; c.shape = s; b.add_child(c); zone.add_child(b); return b

func scan(id: String, p: Vector3, yaw := 0.0, s: Variant = 1.0, solid := "box", far := 70.0, only := "") -> Node3D:
	if not scans.has(id): scans[id] = load("res://assets/models/%s/%s.gltf" % [id, id])
	var n: Node3D = scans[id].instantiate(); n.transform = xf(p, yaw, s); zone.add_child(n); var bb := AABB(); var first := true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if only != "" and str(m.name) != only: m.queue_free(); continue
		if only != "": m.position = Vector3.ZERO
		m.visibility_range_end = far; m.lod_bias = 0.7; var b := _rel(m, n) * m.get_aabb(); bb = b if first else bb.merge(b); first = false
		if solid == "mesh": collide(id + str(m.name), m.mesh, n.transform * _rel(m, n))
	if solid == "box": var sb := StaticBody3D.new(); sb.collision_layer = 1; n.add_child(sb); var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = bb.size * 0.92; c.shape = sh; c.position = bb.get_center(); sb.add_child(c)
	return n
func _rel(m: Node3D, top: Node3D) -> Transform3D:
	var t := m.transform; var q := m.get_parent()
	while q != top and q is Node3D: t = q.transform * t; q = q.get_parent()
	return t

## Scanned prop as a loose rigid body, so furniture can be shoved around.
func loose(id: String, p: Vector3, yaw := 0.0, s := 1.0, mass := 8.0) -> RigidBody3D:
	if not scans.has(id): scans[id] = load("res://assets/models/%s/%s.gltf" % [id, id])
	var n: Node3D = scans[id].instantiate(); var b := RigidBody3D.new(); b.mass = mass; b.collision_layer = 8; b.collision_mask = 1 | 2 | 4 | 8 | 16; b.transform = xf(p + Vector3.UP * 0.02, yaw); n.scale = Vector3.ONE * s; b.add_child(n); var bb := AABB(); var first := true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): var q := Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO) * _rel(m, n) * m.get_aabb(); bb = q if first else bb.merge(q); first = false; m.visibility_range_end = 40
	var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = bb.size * 0.96; c.shape = sh; c.position = bb.get_center(); b.add_child(c); b.sleeping = true; b.angular_damp = 2.0; b.linear_damp = 0.6; zone.add_child(b); return b

## Masonry slab with metre-scaled UVs and slightly uneven edges.
func slab(x0: float, z0: float, x1: float, z1: float, y: float, mat: Material, thick := 0.6, under := false) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(mat); var nx := maxi(1, int((x1 - x0) / 2.0)); var nz := maxi(1, int((z1 - z0) / 2.0)); var h := func(x: float, z: float) -> float: return y + (sin(x * 1.9 + z * 0.7) + sin(z * 2.3 - x * 1.1)) * 0.008
	for j in nz + 1:
		for i in nx + 1:
			var x := lerpf(x0, x1, float(i) / nx); var z := lerpf(z0, z1, float(j) / nz); var e := 0.75 + 0.25 * float(i > 0 and i < nx and j > 0 and j < nz); st.set_color(Color(e, 0.12, fposmod(sin(x * 12.9 + z * 78.2) * 43758.5, 1.0))); st.set_uv(Vector2(x, z)); st.set_normal(Vector3.DOWN if under else Vector3.UP); st.set_tangent(Plane(1, 0, 0, 1)); st.add_vertex(Vector3(x, h.call(x, z), z))
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i; var q := [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]; if under: q.reverse()
			for k in q: st.add_index(k)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED; zone.add_child(m); box(Vector3((x0 + x1) * 0.5, y + (thick * 0.5 if under else -thick * 0.5), (z0 + z1) * 0.5), Vector3(x1 - x0, thick, z1 - z0))
	if not under:   # visible edges
		for s in [[x0, z0, x1, z0, Vector3.FORWARD], [x1, z1, x0, z1, Vector3.BACK], [x0, z1, x0, z0, Vector3.LEFT], [x1, z0, x1, z1, Vector3.RIGHT]]: wall_quad(Vector3(s[0], y - thick, s[1]), Vector3(s[2], y - thick, s[3]), thick, mat, s[4])

## A statue centred on a plinth that is wide enough for its trailing robes.
func statue(p: Vector3, yaw: float, s: float, ph: float) -> void:
	piece("pedestal", p, yaw, Vector3(s * 0.56, ph / 3.70, s * 0.56)); var o := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0.044, 0, 0.485) * s; scan("gothic_statue", p + o + Vector3.UP * (ph - 0.02 * s), yaw, s, "", 0.0)

func wall_quad(a: Vector3, b: Vector3, h: float, mat: Material, n: Vector3) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(mat); var L := a.distance_to(b); var up := Vector3.UP * h; var flip := (b - a).cross(up).dot(n) < 0
	for v in ([[a, 0, 0], [a + up, 0, 1], [b + up, 1, 1], [a, 0, 0], [b + up, 1, 1], [b, 1, 0]] if not flip else [[a, 0, 0], [b + up, 1, 1], [a + up, 0, 1], [a, 0, 0], [b, 1, 0], [b + up, 1, 1]]): st.set_color(Color(0.9, 0.2, 0.5)); st.set_uv(Vector2(v[1] * L, -v[2] * h)); st.set_normal(n); st.set_tangent(Plane((b - a).normalized(), 1)); st.add_vertex(v[0])
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED; zone.add_child(m); return m

## Pointed barrel vault running along z.
func vault(x: float, z0: float, z1: float, y: float, w: float, rise: float, mat: Material) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(mat); var P := []; var R := (rise * rise + w * w * 0.25) / w
	for i in 13:
		var a := acos(clampf((R - w * 0.5) / R, -1, 1)) * i / 12.0; P.append(Vector2(-w * 0.5 + R - R * cos(a), R * sin(a)))
	for i in range(11, -1, -1): P.append(Vector2(-P[i].x, P[i].y))
	var u := 0.0; var nz := maxi(1, int(absf(z1 - z0) / 3.0))
	for i in P.size():
		if i > 0: u += P[i].distance_to(P[i - 1])
		var t: Vector2 = (P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]).normalized(); var n := Vector3(t.y, -t.x, 0)
		for j in nz + 1: var z := lerpf(z0, z1, float(j) / nz); st.set_color(Color(0.8, 0.0, 0.5)); st.set_uv(Vector2(z, u)); st.set_normal(n); st.set_tangent(Plane(0, 0, 1, 1)); st.add_vertex(Vector3(x + P[i].x, y + P[i].y, z))
	for i in P.size() - 1:
		for j in nz: var a := i * (nz + 1) + j; for k in [a, a + 1, a + nz + 1, a + 1, a + nz + 2, a + nz + 1]: st.add_index(k)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); zone.add_child(m); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED

# ------------------------------------------------------------------ light and fire
static var _fire_mesh := {}
func fire(p: Vector3, s := 1.0, energy := 2.2, reach := 11.0, shadow := false, sound := true) -> Node3D:
	var f := Fire.new(); f.s = s; f.energy = energy; f.reach = reach; f.shadow = shadow; f.sound = sound; f.position = p; zone.add_child(f); fires.append(f); return f
func torch(p: Vector3, yaw: float, shadow := false) -> void:   # iron sconce: bracket, bowl and flame
	var h := Node3D.new(); h.transform = xf(p, yaw); zone.add_child(h); var im := Mats.get_mat("iron")
	for q in [[Vector3(0, -0.12, 0.02), Vector3(0.10, 0.42, 0.04), 0.0], [Vector3(0, -0.10, 0.18), Vector3(0.045, 0.045, 0.38), 0.45]]:
		var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = q[1]; m.mesh = b; m.material_override = im; m.position = q[0]; m.rotation.x = -q[2]; m.visibility_range_end = 45; h.add_child(m)
	var c := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.11; cm.bottom_radius = 0.05; cm.height = 0.20; cm.radial_segments = 10; c.mesh = cm; c.material_override = im; c.position = Vector3(0, 0.06, 0.34); c.visibility_range_end = 45; h.add_child(c)
	fire(h.transform * Vector3(0, 0.17, 0.34), 0.42, 1.9, 9.0, shadow)
func candles(p: Vector3, n := 5, light := true) -> void:
	var wax := StandardMaterial3D.new(); wax.albedo_color = Color(0.55, 0.47, 0.34); wax.roughness = 0.6; wax.emission_enabled = true; wax.emission = Color(0.5, 0.22, 0.06); wax.emission_energy_multiplier = 0.35
	for i in n:
		var h := randf_range(0.06, 0.26); var q := p + Vector3(randf_range(-0.28, 0.28), 0, randf_range(-0.28, 0.28)); var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.022; c.bottom_radius = 0.03; c.height = h; c.radial_segments = 8; m.mesh = c; m.material_override = wax; m.position = q + Vector3.UP * h * 0.5; m.visibility_range_end = 26; zone.add_child(m); var f := Fire.new(); f.s = 0.075; f.energy = 0.0; f.sound = false; f.far = 26.0; f.position = q + Vector3.UP * h; zone.add_child(f)
	if light: var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.62, 0.30); l.light_energy = 0.9; l.omni_range = 4.5; l.position = p + Vector3.UP * 0.55; l.distance_fade_enabled = true; l.distance_fade_begin = 24; l.distance_fade_length = 6; zone.add_child(l)

func banner(p: Vector3, yaw: float, w := 1.3, h := 4.2, tint := Color(0.13, 0.012, 0.014)) -> void:
	var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(w, h); q.orientation = PlaneMesh.FACE_Z; q.subdivide_depth = 14; q.subdivide_width = 5; q.center_offset = Vector3(0, -h * 0.5, 0); m.mesh = q; m.transform = xf(p, yaw); m.visibility_range_end = 80
	var k := "banner" + tint.to_html(); if not Mats.cache.has(k): var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/cloth.gdshader"); mt.set_shader_parameter("tint", tint); mt.set_shader_parameter("albedo_tex", Mats.tex("denim_fabric_05_d")); mt.set_shader_parameter("normal_tex", Mats.tex("denim_fabric_05_n")); mt.set_shader_parameter("noise_tex", Mats.noise); Mats.cache[k] = mt
	m.material_override = Mats.cache[k]; zone.add_child(m)

## Hanging chain with real links on joints; brush past it or hit it and it swings.
func chain(p: Vector3, links := 7) -> void:
	var prev: PhysicsBody3D = box(p, Vector3(0.1, 0.1, 0.1)); prev.collision_layer = 0; var im := Mats.get_mat("iron")
	for i in links:
		var b := RigidBody3D.new(); b.mass = 1.6; b.collision_layer = 8; b.collision_mask = 2 | 4; b.linear_damp = 0.5; b.angular_damp = 0.8; b.position = p - Vector3.UP * (0.16 + i * 0.30); var cs := CollisionShape3D.new(); var sh := CapsuleShape3D.new(); sh.radius = 0.05; sh.height = 0.30; cs.shape = sh; b.add_child(cs)
		for k in 2: var m := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 0.038; t.outer_radius = 0.062; t.rings = 10; t.ring_segments = 6; m.mesh = t; m.material_override = im; m.scale = Vector3(1, 1, 1.7); m.rotation = Vector3(PI / 2, 0, PI / 2 * k); m.position.y = 0.075 - 0.15 * k; m.visibility_range_end = 30; b.add_child(m)
		zone.add_child(b); var j := PinJoint3D.new(); j.position = b.position + Vector3.UP * 0.15; zone.add_child(j); j.node_a = j.get_path_to(prev); j.node_b = j.get_path_to(b); prev = b
