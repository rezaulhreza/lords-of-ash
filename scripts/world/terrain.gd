class_name Terrain
extends Node3D
## Valley heightfield from the cathedral down through the forest and village to the castle plateau, with splat colours, grass and trees.

const X0 := -112.0
const X1 := 112.0
const Z0 := -400.0
const Z1 := 112.0
const S := 2.0
var noise := FastNoiseLite.new()
var hs: PackedFloat32Array = []
var W := int((X1 - X0) / S) + 1
var D := int((Z1 - Z0) / S) + 1
const PROFILE := [[112.0, 0.0], [-14.0, 0.0], [-30.0, -1.2], [-52.0, -3.0], [-78.0, -1.0], [-98.0, 1.0], [-136.0, 1.0], [-153.0, 4.0], [-400.0, 4.0]]

func _init() -> void: noise.seed = 11; noise.frequency = 0.022; noise.fractal_octaves = 4

static func cx(z: float) -> float:
	if z > -12.0 or z < -96.0: return 0.0
	return 7.5 * sin((-12.0 - z) / 84.0 * TAU) * smoothstep(0.0, 0.08, (-12.0 - z) / 84.0) * smoothstep(0.0, 0.08, (z + 96.0) / 84.0)
static func half(z: float) -> float:
	if z > -12.0: return lerpf(10.0, 31.0, smoothstep(-12.0, -2.0, z))
	if z > -96.0: return 8.5 + 9.0 * exp(-pow((z + 54.0) / 11.0, 2.0)) + 2.0 * sin(z * 0.21)
	return lerpf(9.0, 28.0, smoothstep(-96.0, -106.0, z))
static func prof(z: float) -> float:
	for i in PROFILE.size() - 1:
		if z <= PROFILE[i][0] and z >= PROFILE[i + 1][0]: return lerpf(PROFILE[i][1], PROFILE[i + 1][1], smoothstep(0, 1, (PROFILE[i][0] - z) / (PROFILE[i][0] - PROFILE[i + 1][0])))
	return 4.0

func raw(x: float, z: float) -> float:
	var n := noise.get_noise_2d(x, z); var y := prof(z)
	if z > -156.0:
		var d := absf(x - cx(z)) - half(z)
		var spur := Vector2((x - 30.0) / 13.0, (z + 40.0) / 7.5).length(); d = minf(d, (spur - 1.0) * 9.0)                 # hidden clearing east of the road
		var gap := maxf(absf(z + 38.0 - 0.05 * x) - 2.2, maxf(8.0 - x, x - 22.0)); d = minf(d, gap); var apse := maxf(z - 52.0, 0.0); d = maxf(d, apse) if z > 44.0 else d
		y += smoothstep(0.0, 8.0, d) * (12.0 + 5.0 * n) + maxf(0.0, d - 8.0) * 0.16 + n * (0.9 if d > 0 else 0.35) * smoothstep(-3.0, 3.0, d + 4.0)
		var lip := smoothstep(-150.0, -156.0, z); y = lerpf(y, 4.0 + maxf(0.0, absf(x) - 40.0) * 0.4 + n * 0.5, lip)
	else:
		var ax := absf(x); y = 3.55 if ax < 44.0 else lerpf(3.55, -46.0, smoothstep(44.0, 58.0, ax)); y += smoothstep(74.0, 112.0, ax) * (62.0 + 16.0 * n)
		if z < -352.0: y = lerpf(y, -46.0, smoothstep(-352.0, -366.0, z))
	var c := smoothstep(-156.5, -162.0, z) * smoothstep(-200.0, -194.5, z); y = lerpf(y, -44.0 + n * 6.0, c)             # the chasm
	if absf(x) < 12.0 and z > -14.0 and z < 48.0 or absf(x) < 14.0 and z > 38.0 and z < 100.0 and false: y = -0.12
	return y

func h(x: float, z: float) -> float:
	var fx := clampf((x - X0) / S, 0, W - 1.001); var fz := clampf((z - Z0) / S, 0, D - 1.001); var i := int(fx); var j := int(fz); var u := fx - i; var v := fz - j; var a := j * W + i
	return lerpf(lerpf(hs[a], hs[a + 1], u), lerpf(hs[a + W], hs[a + W + 1], u), v)
func hole(x: float, z: float) -> bool: return absf(x) < 4.0 and z > 20.0 and z < 32.0

func build() -> void:
	hs.resize(W * D)
	for j in D: for i in W: hs[j * W + i] = raw(X0 + i * S, Z0 + j * S)
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/terrain.gdshader"); mat.set_shader_parameter("noise_tex", Mats.noise)
	for k in [["grass", "forrest_ground_01"], ["dirt", "mud_forest"], ["rock", "aerial_rocks_02"]]: mat.set_shader_parameter(k[0] + "_d", Mats.tex(k[1] + "_d")); mat.set_shader_parameter(k[0] + "_n", Mats.tex(k[1] + "_n"))
	mat.set_shader_parameter("burn_d", Mats.tex("burned_ground_01_d")); var C := 28
	for cj in range(0, D - 1, C):
		for ci in range(0, W - 1, C): _chunk(ci, cj, mini(C, W - 1 - ci), mini(C, D - 1 - cj), mat)

func splat(x: float, z: float) -> Color:
	var d := absf(x - cx(z)); var path := 0.0; var burn := 0.0; var mud := 0.0; var g := 1.0
	if z < -8.0 and z > -158.0: path = 1.0 - smoothstep(1.3, 3.0, d + noise.get_noise_2d(x * 3, z * 3) * 1.4)
	if z > -44.0 and z < -33.0 and x > 4 and x < 40: path = maxf(path, 0.45)
	if z < -98.0 and z > -146.0: burn = clampf(0.35 + noise.get_noise_2d(x * 2.0 + 90, z * 2.0) * 1.5, 0, 1) * smoothstep(30.0, 18.0, absf(x)); path = maxf(path, 0.65 * smoothstep(9.0, 3.0, Vector2(x + 3.0, z + 117.0).length()))
	mud = 0.6 if z < -20 and z > -98 else 0.4; g = 1.0 - maxf(path, burn * 0.85); if z < -156: g = 0.0
	return Color(path, burn, mud, g)

func _chunk(ci: int, cj: int, w: int, d: int, mat: Material) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(mat); var faces := PackedVector3Array()
	for j in d + 1:
		for i in w + 1:
			var a := ci + i; var b := cj + j; var x := X0 + a * S; var z := Z0 + b * S; var l := hs[b * W + maxi(a - 1, 0)]; var r := hs[b * W + mini(a + 1, W - 1)]; var u := hs[maxi(b - 1, 0) * W + a]; var o := hs[mini(b + 1, D - 1) * W + a]
			st.set_color(splat(x, z)); st.set_uv(Vector2(x, z) * 0.33); st.set_normal(Vector3(l - r, 2 * S, u - o).normalized()); st.set_tangent(Plane(1, 0, 0, 1)); st.add_vertex(Vector3(x, hs[b * W + a], z))
	for j in d:
		for i in w:
			var x := X0 + (ci + i + 0.5) * S; var z := Z0 + (cj + j + 0.5) * S; if hole(x, z): continue
			var a := j * (w + 1) + i; for k in [a, a + 1, a + w + 1, a + 1, a + w + 2, a + w + 1]: st.add_index(k)
			var p := func(q: int, e: int) -> Vector3: return Vector3(X0 + (ci + i + q) * S, hs[(cj + j + e) * W + ci + i + q], Z0 + (cj + j + e) * S)
			faces.append_array([p.call(0, 0), p.call(1, 0), p.call(0, 1), p.call(1, 0), p.call(1, 1), p.call(0, 1)])
	var m := MeshInstance3D.new(); m.mesh = st.commit(); add_child(m)
	if absf(X0 + (ci + w * 0.5) * S) < 70 and not faces.is_empty(): var b := StaticBody3D.new(); b.collision_layer = 1; var c := CollisionShape3D.new(); var s := ConcavePolygonShape3D.new(); s.set_faces(faces); c.shape = s; b.add_child(c); add_child(b); b.set_meta("surface", "grass")

# ------------------------------------------------------------------ grass and trees
func tuft() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 5
	for i in 9:
		var a := r.randf() * TAU; var o := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.02, 0.20); var ht := r.randf_range(0.22, 0.52); var ln := Vector3(cos(a + r.randf_range(-1, 1)), 0, sin(a + r.randf_range(-1, 1))) * r.randf_range(0.05, 0.24); var sd := Vector3(-ln.z, 0, ln.x).normalized() * 0.013; var c := Color(1, 1, r.randf())
		var P := []; for k in 3: var t := k / 2.0; P.append([o + ln * t * t + Vector3.UP * ht * t - sd * (1 - t * 0.6), o + ln * t * t + Vector3.UP * ht * t + sd * (1 - t * 0.6), t])
		var tip := o + ln * 1.45 + Vector3.UP * ht * 1.28
		for k in 2: for v in [[P[k][0], P[k][2]], [P[k][1], P[k][2]], [P[k + 1][0], P[k + 1][2]], [P[k][1], P[k][2]], [P[k + 1][1], P[k + 1][2]], [P[k + 1][0], P[k + 1][2]]]: st.set_color(c); st.set_uv(Vector2(0, v[1] * 0.8)); st.set_normal(Vector3.UP); st.add_vertex(v[0])
		for v in [[P[2][0], 0.8], [P[2][1], 0.8], [tip, 1.0]]: st.set_color(c); st.set_uv(Vector2(0, v[1])); st.set_normal(Vector3.UP); st.add_vertex(v[0])
	return st.commit()

func scatter(b: Builder, avoid: Array) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 77; var mesh := tuft(); var gm := ShaderMaterial.new(); gm.shader = load("res://shaders/grass.gdshader"); mesh.surface_set_material(0, gm); var cell := 14.0; var z := -154.0
	while z < 56.0:
		var x := -44.0
		while x < 50.0:
			var xs := []
			for i in 520:
				var p := Vector2(x + r.randf() * cell, z + r.randf() * cell); var g := splat(p.x, p.y).a; var y := h(p.x, p.y); var sl := absf(h(p.x + 0.8, p.y) - y) + absf(h(p.x, p.y + 0.8) - y)
				if r.randf() > g * clampf(0.75 + noise.get_noise_2d(p.x * 2.5, p.y * 2.5) * 1.6, 0.05, 1.0) or sl > 1.1 or absf(p.x) < 9.6 and p.y > -11 and p.y < 46: continue
				xs.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(1, r.randf_range(0.7, 1.35), 1) * r.randf_range(0.65, 1.15)), Vector3(p.x, y - 0.03, p.y)))
			if xs.size() > 8:
				var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = xs.size()
				var o := Vector3(x + cell / 2, h(x + cell / 2, z + cell / 2), z + cell / 2); for i in xs.size(): mm.set_instance_transform(i, xs[i].translated(-o)); mm.set_instance_custom_data(i, Color(r.randf(), 0, 0, 0))
				var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.position = o; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 46.0; mi.visibility_range_end_margin = 6.0; mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF; mi.add_to_group("grass"); add_child(mi)
			x += cell
		z += cell
	# trees: thick on the slopes, thinning toward the road, dead ones near the village
	var put := []; var tries := 0
	while put.size() < 300 and tries < 5200:
		tries += 1; var tz := r.randf_range(-150, 74); var side := 1.0 if r.randf() < 0.5 else -1.0; var hw := half(tz); var tx := cx(tz) + side * (hw + (r.randf_range(-3.2, 5.0) if tz < -14 and tz > -97 and r.randf() < 0.62 else r.randf_range(4.0, 46.0)))
		if absf(tx) < 5.0 and tz < -8 and tz > -100 or absf(tx) > 100 or tz > 44 and absf(tx) < 16 or Vector2((tx - 30) / 11, (tz + 40) / 6.5).length() < 1.0 or absf(tz + 38) < 3.2 and tx > 6 and tx < 24 or absf(tx - cx(tz)) < 4.0: continue
		var ok := true; for q in put: if q.distance_squared_to(Vector2(tx, tz)) < 7.5: ok = false; break
		for q in avoid: if Vector2(tx, tz).distance_to(q) < 6.0: ok = false
		if not ok: continue
		put.append(Vector2(tx, tz)); var dead: bool = r.randf() < (0.75 if tz < -94 or tz > -14 else 0.16); var n := "dead_%d" % (r.randi() % 4) if dead else "fir_%d" % (r.randi() % 4); var y := h(tx, tz) - 0.25; var near := absf(tx - cx(tz)) < hw + 7
		var m := b.piece(n, Vector3(tx, y, tz), r.randf() * 360, r.randf_range(0.8, 1.35), "", false); m.lod_bias = 0.45 if near else 0.2; if not near: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if near: var c := StaticBody3D.new(); c.collision_layer = 1; c.position = Vector3(tx, y + 1.5, tz); var s := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = 0.34; cy.height = 4; s.shape = cy; c.add_child(s); b.zone.add_child(c)
