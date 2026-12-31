class_name Cape
extends MeshInstance3D
## Verlet cloth pinned to the shoulders. Collides with the body, reacts to movement and wind.

const W := 7
const H := 9
var rig: Rig
var width := 0.40
var flare := 0.16
var length := 1.12
var pts: PackedVector3Array = []
var old: PackedVector3Array = []
var con := []
var am := ArrayMesh.new()
var idx: PackedInt32Array = []
var uv: PackedVector2Array = []
var col: PackedColorArray = []
var t := 0.0
var color := Color(0.115, 0.011, 0.013)
var caps := [["Hips", "UpperChest", 0.20], ["LeftUpperLeg", "LeftLowerLeg", 0.125], ["RightUpperLeg", "RightLowerLeg", 0.125], ["LeftLowerLeg", "LeftFoot", 0.10], ["RightLowerLeg", "RightFoot", 0.10]]

func _ready() -> void:
	top_level = true; layers = 2; mesh = am; global_transform = Transform3D.IDENTITY; extra_cull_margin = 3.0; pts.resize(W * H); old.resize(W * H); var s := rig.size; var dy := length * s / (H - 1)
	for j in H:
		for i in W:
			uv.append(Vector2(float(i) / (W - 1), float(j) / (H - 1))); col.append(Color(1, 0, 0.5)); var w := (width + flare * j / (H - 1.0)) * s / (W - 1)
			if i < W - 1: con.append([j * W + i, j * W + i + 1, w])
			if j < H - 1: con.append([j * W + i, (j + 1) * W + i, dy])
			if j < H - 2 and i % 2 == 0: con.append([j * W + i, (j + 2) * W + i, dy * 1.96])
			if j < H - 1 and i < W - 1:
				var a := j * W + i; idx.append_array([a, a + 1, a + W, a + 1, a + W + 1, a + W])
				if (i + j) % 2 == 0: con.append([a, a + W + 1, sqrt(w * w + dy * dy)])
				else: con.append([a + 1, a + W, sqrt(w * w + dy * dy)])
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/cape.gdshader"); m.set_shader_parameter("weave", Mats.tex("denim_fabric_05_d")); m.set_shader_parameter("weave_n", Mats.tex("denim_fabric_05_n")); m.set_shader_parameter("noise_tex", Mats.noise); m.set_shader_parameter("tint", color); material_override = m; reset()

func pin(i: int, g: Transform3D) -> Vector3:
	var k := float(i) / (W - 1) - 0.5; return g * Vector3(-k * width * rig.size * 1.05, 0.05 * rig.size - absf(k) * 0.05, (-0.155 + absf(k) * 0.10) * rig.size)
func _anchor() -> Transform3D:
	var b := rig.pose("UpperChest"); var n := rig.pose("Neck").origin; var g := rig.skel.global_transform; var bs := g.basis.orthonormalized() * (b.basis * rig.skel.get_bone_global_rest(rig.mod.ids.UpperChest).basis.inverse()).orthonormalized(); return Transform3D(bs, g * n)
func reset() -> void:
	var g := _anchor()
	for j in H:
		for i in W: var p := pin(i, g) - Vector3.UP * j * length * rig.size / (H - 1) - g.basis.z * 0.03 * j; pts[j * W + i] = p; old[j * W + i] = p

func _physics_process(dt: float) -> void:
	if not rig.visible or not is_visible_in_tree(): visible = rig.visible; return
	visible = true; var c := get_viewport().get_camera_3d(); if c and c.global_position.distance_to(rig.global_position) > 28.0: return
	t += dt; var g := _anchor(); if g.origin.distance_to(pts[W / 2]) > 2.5: reset()
	var wnd := Vector3(sin(t * 0.7) * 0.5 + 0.8, 0.1, cos(t * 0.53) * 0.5 + 0.3) * (1.6 + sin(t * 2.3) * 0.8); var gy := -9.0 * rig.size
	for k in range(W, W * H):
		var p := pts[k]; var v := (p - old[k]) * 0.965; var gust := sin(t * 3.1 + p.x * 2.0 + k * 0.31) * 0.6; old[k] = p; pts[k] = p + v.limit_length(0.35 * rig.size) + (Vector3(0, gy, 0) + wnd * (0.7 + gust)) * dt * dt
	for i in W: pts[i] = pin(i, g); old[i] = pts[i]
	var cs := []; var gt := rig.skel.global_transform
	for q in caps: cs.append([gt * rig.pose(q[0]).origin, gt * rig.pose(q[1]).origin, q[2] * rig.size])
	var gy0 := rig.global_position.y + 0.03
	# an upright body keeps the cloth behind the spine, or a long drop can leave it trapped in front
	var up := g.basis.y.y > 0.5; var fwd := Vector3(g.basis.z.x, 0, g.basis.z.z).normalized(); var top := g.origin.dot(fwd) - 0.06 * rig.size; var low: float = (gt * rig.pose("Hips").origin).dot(fwd) - 0.02 * rig.size
	for it in 3:
		for q in con:
			var a: int = q[0]; var b: int = q[1]; var d := pts[b] - pts[a]; var l := d.length(); if l < 0.0001: continue
			d *= (l - q[2]) / l
			if a < W: pts[b] -= d
			else: d *= 0.5; pts[a] += d; pts[b] -= d
	for k in range(W, W * H):
		var p := pts[k]
		if up: var over := p.dot(fwd) - lerpf(top, low, minf(1.0, k / W / 4.0)); if over > 0.0: p -= fwd * over; old[k] -= fwd * over
		for q in cs:
			var n := Geometry3D.get_closest_point_to_segment(p, q[0], q[1]); var d := p - n; if d.length() >= q[2]: continue
			if up: d -= fwd * (maxf(0.0, d.dot(fwd)) + 0.01)   # slide out behind, never round to the front
			var l := d.length(); if l > 0.001: p = n + d / l * q[2]
		if p.y < gy0: p.y = gy0; old[k] = old[k].lerp(p, 0.5)
		pts[k] = p
	_draw_mesh()

func _draw_mesh() -> void:
	var n := PackedVector3Array(); n.resize(W * H)
	for j in H:
		for i in W: var k := j * W + i; n[k] = (pts[k + 1 if i < W - 1 else k] - pts[k - 1 if i > 0 else k]).cross(pts[k + W if j < H - 1 else k] - pts[k - W if j > 0 else k]).normalized()
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = pts; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_COLOR] = col; a[Mesh.ARRAY_INDEX] = idx; am.clear_surfaces(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
