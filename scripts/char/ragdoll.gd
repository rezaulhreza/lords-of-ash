class_name Ragdoll
extends Node3D
## Active ragdoll. Rigid bodies take over from the last animated pose with its real velocities;
## muscles keep steering toward the falling animation and give out over time.

const PARTS := {   # bone: [parent, end bone, radius, mass, joint kind, limits in degrees]
	"Hips": ["", "Spine", 0.125, 14.0, "", []], "Chest": ["Hips", "UpperChest", 0.13, 11.0, "cone", [24, 18]], "UpperChest": ["Chest", "Neck", 0.145, 12.0, "cone", [16, 14]], "Head": ["UpperChest", "", 0.105, 5.0, "cone", [38, 30]],
	"LeftUpperArm": ["UpperChest", "LeftLowerArm", 0.058, 3.2, "cone", [82, 45]], "LeftLowerArm": ["LeftUpperArm", "LeftHand", 0.048, 2.6, "hinge", [-2, 135]], "RightUpperArm": ["UpperChest", "RightLowerArm", 0.058, 3.2, "cone", [82, 45]], "RightLowerArm": ["RightUpperArm", "RightHand", 0.048, 2.6, "hinge", [-2, 135]],
	"LeftUpperLeg": ["Hips", "LeftLowerLeg", 0.080, 8.0, "cone", [62, 22]], "LeftLowerLeg": ["LeftUpperLeg", "LeftFoot", 0.062, 5.0, "hinge", [-2, 130]], "RightUpperLeg": ["Hips", "RightLowerLeg", 0.080, 8.0, "cone", [62, 22]], "RightLowerLeg": ["RightUpperLeg", "RightFoot", 0.062, 5.0, "hinge", [-2, 130]]}

var rig: Rig
var active := false
var time := 0.0
var muscle := 0.0
var muscle_time := 0.8
var bodies := {}
var offs := {}
var joints: Array[Joint3D] = []
var prev := {}
var target := {}

func setup(r: Rig) -> Ragdoll:
	rig = r; top_level = true; name = "Ragdoll"; return self

## Called each tick while animated so take-over velocities are known.
func track(dt: float) -> void:
	if active or dt <= 0.0: return
	var g := rig.skel.global_transform
	for b in PARTS:
		var t := g * rig.skel.get_bone_global_pose(rig.mod.ids[b]); var o: Array = prev.get(b, [t.origin, Vector3.ZERO]); prev[b] = [t.origin, (t.origin - o[0]) / dt]

func start(impulse: Vector3, at := "UpperChest", strength := 0.75, m_time := 0.8) -> void:
	if active: push(impulse, at); return
	active = true; time = 0.0; muscle = strength; muscle_time = m_time; global_transform = Transform3D.IDENTITY
	var s := rig.skel; var g := s.global_transform; var sc := rig.size; var mass_k := pow(sc, 2.2)
	for b in PARTS:
		var d: Array = PARTS[b]; var bt := g * s.get_bone_global_pose(rig.mod.ids[b]); var rot := bt.basis.orthonormalized(); var body := RigidBody3D.new(); var a := bt.origin
		var e: Vector3 = g * s.get_bone_global_pose(rig.mod.ids[d[1]]).origin if d[1] != "" else a + rot.y * 0.20 * sc
		var r: float = d[2] * sc; var dir := (e - a); var L := dir.length(); dir = dir.normalized(); var xb := _basis_y(dir, rot)
		var cs := CollisionShape3D.new()
		if b == "Head": var sp := SphereShape3D.new(); sp.radius = r; cs.shape = sp
		elif b == "Hips": var bx := BoxShape3D.new(); bx.size = Vector3(0.30, 0.20, 0.22) * sc; cs.shape = bx
		else: var cp := CapsuleShape3D.new(); cp.radius = r; cp.height = maxf(L + r * 0.6, r * 2.02); cs.shape = cp
		body.add_child(cs); body.mass = d[3] * mass_k; body.collision_layer = 16; body.collision_mask = 1 | 8 | 16; body.linear_damp = 0.12; body.angular_damp = 2.6; body.continuous_cd = true
		var pm := PhysicsMaterial.new(); pm.friction = 0.9; pm.bounce = 0.02; body.physics_material_override = pm
		add_child(body); body.global_transform = Transform3D(xb, a + dir * L * 0.5); body.linear_velocity = (prev[b][1] as Vector3).limit_length(9.0) if prev.has(b) else Vector3.ZERO
		bodies[b] = body; offs[b] = body.global_transform.affine_inverse() * Transform3D(rot, a)
	for b in PARTS:
		var d: Array = PARTS[b]
		if d[0] == "": continue
		var A: RigidBody3D = bodies[d[0]]; var B: RigidBody3D = bodies[b]; var pos: Vector3 = (B.global_transform * offs[b]).origin; var j: Joint3D; var ya: Vector3 = B.global_transform.basis.y
		if d[4] == "hinge":
			var h := HingeJoint3D.new(); var leg: bool = b.contains("Leg"); var bx: Vector3 = _hinge_axis(b, A, B, leg)
			h.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
			var bent := A.global_transform.basis.y.angle_to(ya); h.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, -deg_to_rad(d[5][1]) + bent); h.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, bent + deg_to_rad(3)); j = h; add_child(j)
			var zx := ya - bx * ya.dot(bx); zx = zx.normalized(); j.global_transform = Transform3D(Basis(zx, bx.cross(zx), bx), pos)
		else:
			var c := ConeTwistJoint3D.new(); c.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, deg_to_rad(d[5][0])); c.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, deg_to_rad(d[5][1])); j = c; add_child(j)
			var y := B.global_transform.basis.x; j.global_transform = Transform3D(Basis(ya, y, ya.cross(y)).orthonormalized(), pos)
		j.node_a = j.get_path_to(A); j.node_b = j.get_path_to(B); j.exclude_nodes_from_collision = true; joints.append(j)
	for l in ["LeftUpperLeg", "RightUpperLeg"]: bodies[l].add_collision_exception_with(bodies.Chest)
	bodies.LeftUpperLeg.add_collision_exception_with(bodies.RightUpperLeg)
	for l in ["LeftUpperArm", "RightUpperArm"]: bodies[l].add_collision_exception_with(bodies.Chest); bodies[l].add_collision_exception_with(bodies.Head)
	bodies.Head.add_collision_exception_with(bodies.Chest)
	push(impulse, at)

func _basis_y(y: Vector3, ref: Basis) -> Basis:
	var x := ref.x - y * ref.x.dot(y); if x.length() < 0.05: x = ref.z - y * ref.z.dot(y)
	x = x.normalized(); return Basis(x, y, x.cross(y))

func _hinge_axis(b: String, A: RigidBody3D, B: RigidBody3D, leg: bool) -> Vector3:
	# bend plane from the current pose when the limb is bent, otherwise from the body's facing
	var u := A.global_transform.basis.y; var v := B.global_transform.basis.y; var c := u.cross(v)
	if c.length() > 0.12: return c.normalized()
	var hips: Basis = bodies.Hips.global_transform.basis; var side: Vector3 = (bodies.LeftUpperLeg.global_position - bodies.RightUpperLeg.global_position).normalized() if bodies.has("RightUpperLeg") else hips.x
	var ax: Vector3 = side if leg else -u.cross(side.cross(Vector3.UP)).normalized(); ax = ax - v * ax.dot(v); return ax.normalized() if ax.length() > 0.1 else c.normalized()

func push(impulse: Vector3, at := "UpperChest") -> void:
	if not active: return
	var b: RigidBody3D = bodies.get(at, bodies.UpperChest); var mk := pow(rig.size, 2.2); b.apply_central_impulse(impulse * mk); bodies.Hips.apply_central_impulse(impulse * mk * 0.55); b.apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * impulse.length() * 0.05 * mk)
	for k in bodies: bodies[k].sleeping = false

## Reads the animated pose as the muscle target. Call after the animation has advanced, before write_pose.
func drive(dt: float) -> void:
	time += dt; var k := muscle * clampf(1.0 - time / muscle_time, 0.0, 1.0)
	if k <= 0.01: return
	for b in target:
		var body: RigidBody3D = bodies[b]; var want: Basis = target[b] * (offs[b].basis as Basis).inverse(); var q := (want * body.global_transform.basis.inverse()).get_rotation_quaternion(); if q.w < 0.0: q = -q
		var ang := q.get_angle(); if ang > 0.01: body.angular_velocity = body.angular_velocity.lerp(q.get_axis() * minf(ang * 11.0, 9.0), k * 0.35)

func write_pose(s: Skeleton3D) -> void:
	var g := s.global_transform; var gi := g.affine_inverse(); var gr := g.basis.orthonormalized()
	if muscle * (1.0 - time / muscle_time) > 0.01: for b in PARTS: target[b] = gr * s.get_bone_global_pose(rig.mod.ids[b]).basis.orthonormalized()
	for b in PARTS:
		var t: Transform3D = bodies[b].global_transform * offs[b]; s.set_bone_global_pose(rig.mod.ids[b], Transform3D(gr.inverse() * t.basis, gi * t.origin))

func speed() -> float:
	var v := 0.0
	for b in bodies: v = maxf(v, bodies[b].linear_velocity.length())
	return v

func freeze_bodies() -> void:
	for b in bodies: bodies[b].freeze = true; bodies[b].collision_layer = 0; bodies[b].collision_mask = 0

func finish() -> void:
	active = false
	for j in joints: j.queue_free()
	for b in bodies: bodies[b].queue_free()
	joints.clear(); bodies.clear(); offs.clear(); target.clear(); prev.clear()
