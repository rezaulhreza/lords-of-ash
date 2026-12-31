class_name BodyMod
extends SkeletonModifier3D
## Procedural layer over the animation: flinch springs, lean, look-at, foot placement, off-hand grip and ragdoll read-back.

var rig: Rig
var dt := 0.016
var ids := {}
var springs := {}          # bone -> [offset axis-angle, velocity]
var lean := Vector3.ZERO   # x pitch, z roll, applied through the spine
var lean_goal := Vector3.ZERO
var look := Vector2.ZERO   # yaw, pitch in radians
var look_goal := Vector2.ZERO
var twist := 0.0
var feet_on := true
var feet_w := 1.0
var ground := [0.0, 0.0]
var ground_n := [Vector3.UP, Vector3.UP]
var hip_drop := 0.0
var off_grip: Array = []   # [node, y_min, y_max]: haft segment the left hand holds
var off_grip_w := 0.0
var ease := 0.0           # raised while a pose is known to hold the haft with both hands
var reach := 0.0          # how far the left hand has closed on the haft; it lets go when the haft swings out of comfortable reach
var ragdoll: Ragdoll
var blend_pose: Array[Transform3D] = []
var blend_w := 0.0
var blend_time := 0.4
var bone_scale := {}
var ray: PhysicsRayQueryParameters3D

func setup() -> void:
	for i in rig.skel.get_bone_count(): ids[rig.skel.get_bone_name(i)] = i
	for b in ["Spine", "Chest", "UpperChest", "Head", "LeftUpperArm", "RightUpperArm", "Hips"]: springs[b] = [Vector3.ZERO, Vector3.ZERO]
	ray = PhysicsRayQueryParameters3D.new(); ray.collision_mask = 1

## World-space push at a height; bones near the blow take more of it.
func flinch(dir: Vector3, power: float, height := 0.75) -> void:
	var l := (rig.global_transform.basis.orthonormalized().inverse() * dir).normalized(); var ax := Vector3.UP.cross(l) * power
	var w := {"Hips": 0.35 * (1.0 - height), "Spine": 0.6, "Chest": 0.9, "UpperChest": 1.0 * height, "Head": 1.5 * height, "LeftUpperArm": 0.8, "RightUpperArm": 0.5}
	for b in w: springs[b][1] += ax * w[b] * 9.0 + Vector3.UP * randf_range(-1, 1) * power * 2.0

func rot_model(b: int, q: Quaternion) -> void:
	var s := rig.skel; var g := s.get_bone_global_pose(b); var p := s.get_bone_parent(b); var pr := s.get_bone_global_pose(p).basis.get_rotation_quaternion() if p >= 0 else Quaternion.IDENTITY
	s.set_bone_pose_rotation(b, (pr.inverse() * q * g.basis.get_rotation_quaternion()).normalized())

func aa(v: Vector3) -> Quaternion:
	var l := v.length(); return Quaternion(v / l, l) if l > 0.0005 else Quaternion.IDENTITY

## The pose as drawn. Outside this callback the skeleton only reports the raw animation, so anything that follows the body reads this copy.
const KEEP := ["Hips", "Chest", "UpperChest", "Neck", "Head", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot", "LeftUpperArm", "RightUpperArm", "LeftHand", "RightHand", "LeftLowerArm"]
var live := {}
func _process_modification_with_delta(_d: float) -> void:
	_modify(); for b in KEEP: live[b] = rig.skel.get_bone_global_pose(ids[b])

func _modify() -> void:
	var s := rig.skel
	for b in bone_scale: s.set_bone_pose_scale(ids[b], bone_scale[b])
	if ragdoll and ragdoll.active:
		ragdoll.write_pose(s); return
	if blend_w > 0.0 and not blend_pose.is_empty():
		var k := smoothstep(0.0, 1.0, blend_w)
		for i in s.get_bone_count():
			var a := blend_pose[i]; s.set_bone_pose_rotation(i, s.get_bone_pose_rotation(i).slerp(a.basis.get_rotation_quaternion(), k)); s.set_bone_pose_position(i, s.get_bone_pose_position(i).lerp(a.origin, k))
		blend_w = maxf(0.0, blend_w - dt / blend_time)
	lean = lean.lerp(lean_goal, minf(1.0, dt * 8.0)); look = look.lerp(look_goal, minf(1.0, dt * 6.0))
	for b in ["Hips", "Spine", "Chest", "UpperChest", "Head", "LeftUpperArm", "RightUpperArm"]:
		var sp: Array = springs[b]; sp[1] += (-sp[0] * 190.0 - sp[1] * 17.0) * dt; sp[0] = (sp[0] + sp[1] * dt).limit_length(0.65)
		var v: Vector3 = sp[0]
		if b in ["Spine", "Chest", "UpperChest"]: v += lean * 0.34 + Vector3.UP * (look.x * 0.12 + twist * 0.33)
		if b == "Head": v += Vector3.UP * look.x * 0.6 + Vector3.RIGHT * look.y * 0.8 - lean * 0.5
		if v.length_squared() > 0.000001: rot_model(ids[b], aa(v))
	_feet(s)
	if off_grip_w > 0.01 and not off_grip.is_empty() and is_instance_valid(off_grip[0]): _grip(s)

func ik(s: Skeleton3D, a: int, b: int, c: int, target: Vector3, w: float, pole: Vector3) -> void:
	var pa := s.get_bone_global_pose(a).origin; var pb := s.get_bone_global_pose(b).origin; var pc := s.get_bone_global_pose(c).origin
	var end := s.get_bone_global_pose(c).basis.get_rotation_quaternion(); target = pc.lerp(target, w)
	var l1 := pa.distance_to(pb); var l2 := pb.distance_to(pc); var d := clampf(pa.distance_to(target), absf(l1 - l2) + 0.01, (l1 + l2) * 0.9985)
	var dir := (target - pa).normalized(); var mid := pb - pa; var bend := (mid - dir * mid.dot(dir)); bend = (bend + pole * 0.02).normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d); var h := sqrt(maxf(0.0, l1 * l1 - x * x)); var nb := pa + dir * x + bend * h; var nc := pa + dir * d
	rot_model(a, Quaternion((pb - pa).normalized(), (nb - pa).normalized()))
	pb = s.get_bone_global_pose(b).origin; pc = s.get_bone_global_pose(c).origin
	rot_model(b, Quaternion((pc - pb).normalized(), (nc - pb).normalized()))
	var p := s.get_bone_global_pose(s.get_bone_parent(c)).basis.get_rotation_quaternion(); s.set_bone_pose_rotation(c, (p.inverse() * end).normalized())

func _feet(s: Skeleton3D) -> void:
	feet_w = move_toward(feet_w, 1.0 if feet_on else 0.0, dt * 6.0)
	if feet_w < 0.01 or not is_inside_tree(): hip_drop = 0.0; return
	var gt := s.global_transform; var base := rig.global_position.y; var sp := get_world_3d().direct_space_state; var tg := []; var lo := 0.0
	for i in 2:
		var side := "Left" if i == 0 else "Right"; var f: Vector3 = gt * s.get_bone_global_pose(ids[side + "Foot"]).origin; var toe: Vector3 = gt * s.get_bone_global_pose(ids[side + "Toes"]).origin
		var c := (f + toe) * 0.5; ray.from = Vector3(c.x, base + 0.55 * rig.size, c.z); ray.to = Vector3(c.x, base - 0.55 * rig.size, c.z)
		var h := sp.intersect_ray(ray); var y := 0.0; var n := Vector3.UP
		if h and h.normal.y > 0.5: y = clampf(h.position.y - base, -0.42 * rig.size, 0.42 * rig.size); n = h.normal
		ground[i] = lerpf(ground[i], y, minf(1.0, dt * 14.0)); ground_n[i] = ground_n[i].lerp(n, minf(1.0, dt * 10.0)).normalized(); lo = minf(lo, ground[i])
	hip_drop = lerpf(hip_drop, lo, minf(1.0, dt * 12.0))
	if absf(hip_drop) + absf(ground[0]) + absf(ground[1]) < 0.004: return
	var hp := s.get_bone_global_pose(ids.Hips); var up := gt.basis.inverse() * Vector3.UP
	for i in 2: tg.append(s.get_bone_global_pose(ids[("Left" if i == 0 else "Right") + "Foot"]).origin + up * ground[i] * feet_w)
	s.set_bone_global_pose(ids.Hips, Transform3D(hp.basis, hp.origin + up * hip_drop * feet_w))
	for i in 2:
		var side := "Left" if i == 0 else "Right"; ik(s, ids[side + "UpperLeg"], ids[side + "LowerLeg"], ids[side + "Foot"], tg[i], 1.0, Vector3(0, 0, 1))
		var ln: Vector3 = (gt.basis.orthonormalized().inverse() * ground_n[i]).normalized(); var ax := Vector3.UP.cross(ln)
		if ax.length() > 0.01: rot_model(ids[side + "Foot"], aa(ax.normalized() * asin(clampf(ax.length(), 0, 1)) * 0.8 * feet_w))

func _grip(s: Skeleton3D) -> void:
	var w: Node3D = off_grip[0]; var rh := s.get_bone_global_pose(ids.RightHand); var wt: Transform3D = rh * w.transform
	var a: Vector3 = wt * Vector3(0, off_grip[1], 0); var b: Vector3 = wt * Vector3(0, off_grip[2], 0); var hg := s.get_bone_global_pose(ids.LeftHand); var rest := s.get_bone_global_rest(ids.LeftHand)
	var palm := rest.affine_inverse() * Vector3(0.808, rest.origin.y - 0.030, rest.origin.z); var p := hg * palm
	var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0); var q := a.lerp(b, t)
	# measured from the chest: forward of it is easy, across the body needs more room, beside or behind it is impossible
	var ch := s.get_bone_global_pose(ids.UpperChest); var turn := ch.basis.orthonormalized() * s.get_bone_global_rest(ids.UpperChest).basis.orthonormalized().inverse(); var d := q - ch.origin; var ahead := d.dot(turn.z); var left := d.dot(turn.x)
	var far := q.distance_to(s.get_bone_global_pose(ids.LeftUpperArm).origin)
	var ok := smoothstep(0.10 - ease, 0.24 - ease, ahead + 0.35 * minf(0.0, left)) * (1.0 - smoothstep(0.62, 0.74, far))
	reach = move_toward(reach, ok, dt * 6.0); var w2 := off_grip_w * smoothstep(0.0, 1.0, reach); if w2 < 0.01: return
	ik(s, ids.LeftUpperArm, ids.LeftLowerArm, ids.LeftHand, hg.origin + (q - p), w2, Vector3(0, -1, -0.5))

func capture() -> void:
	blend_pose.clear()
	for i in rig.skel.get_bone_count(): blend_pose.append(rig.skel.get_bone_pose(i))
