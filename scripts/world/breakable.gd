class_name Breakable
extends RigidBody3D
## A prop that is whole until hit hard enough, then becomes its own modelled pieces with inherited momentum.

const DEF := {"barrel": [26.0, 0.0, 0.45, "wood", 12.0], "crate": [22.0, 0.0, 0.5, "wood", 12.0], "pot": [7.0, 0.35, 0.32, "clay", 3.0], "door": [30.0, 1.1, 0.75, "wood", 26.0], "scaffold": [60.0, 1.5, 1.3, "wood", 26.0], "pillar": [900.0, 3.0, 1.1, "stone", 170.0]}
static var lib := {}
static var debris: Array = []
var kind := "barrel"
var broken := false
var tough := 10.0
var loot := []
signal smashed

static func _load() -> void:
	if not lib.is_empty(): return
	var s: Node = load("res://assets/models/props.glb").instantiate()
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		var base := m.name.get_slice("_p", 0); if not lib.has(base): lib[base] = {"whole": null, "bits": []}
		if "_p" in m.name: var cs := ConvexPolygonShape3D.new(); var sh := m.mesh.create_convex_shape(true, true); lib[base].bits.append([m.mesh, m.transform, sh])
		else: lib[base].whole = [m.mesh, m.transform, m.mesh.create_convex_shape(true, true)]
	s.free()

static func make(parent: Node, k: String, xf: Transform3D, p_loot := []) -> Breakable:
	_load(); var b := Breakable.new(); b.kind = k; b.loot = p_loot; parent.add_child(b); b.global_transform = xf; return b

func _ready() -> void:
	var d: Array = DEF[kind]; mass = d[0]; tough = d[4]; set_meta("cy", d[1]); set_meta("rad", d[2]); add_to_group("breakable"); var w: Array = lib[kind].whole; var m := MeshInstance3D.new(); m.mesh = w[0]; add_child(m); Mats.dress_mesh(m); m.visibility_range_end = 70.0 if kind != "pillar" else 0.0
	var c := CollisionShape3D.new(); c.shape = w[2]; add_child(c); collision_layer = 8 if kind not in ["pillar", "door", "scaffold"] else 1; collision_mask = 1 | 2 | 4 | 8 | 16; freeze = kind in ["door", "scaffold", "pillar"]; freeze_mode = RigidBody3D.FREEZE_MODE_STATIC; sleeping = true; linear_damp = 0.3; angular_damp = 1.5; center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; center_of_mass = Vector3(0, d[1] * 0.85 - (0.08 if d[1] == 0.0 else 0.0), 0)

func smash(push: Vector3, at: Vector3, force: float) -> void:
	if broken: return
	if force < tough:
		if not freeze: apply_impulse(push * mass * 0.35, at - global_position)
		Snd.play3d("wood" if DEF[kind][3] != "stone" else "clang", at, -3); return
	broken = true; remove_from_group("breakable"); var stuff: String = DEF[kind][3]; collision_layer = 0
	debris = debris.filter(func(x): return is_instance_valid(x)); while debris.size() > 64: var x = debris.pop_front(); x.queue_free()
	for b in lib[kind].bits:
		var r := RigidBody3D.new(); var m := MeshInstance3D.new(); m.mesh = b[0]; Mats.dress_mesh(m); r.add_child(m); var c := CollisionShape3D.new(); c.shape = b[2]; r.add_child(c); r.mass = clampf(mass / lib[kind].bits.size(), 0.6, 90.0); r.collision_layer = 16; r.collision_mask = 1 | 8 | 16; r.angular_damp = 1.0; r.linear_damp = 0.15; r.continuous_cd = stuff != "stone"
		get_parent().add_child(r); r.global_transform = global_transform * b[1]; var ctr: Vector3 = r.global_transform * m.mesh.get_aabb().get_center(); var away := (ctr - at); var k := 1.0 / (1.0 + away.length() * (0.8 if stuff == "stone" else 0.5)); r.linear_velocity = linear_velocity + push * randf_range(0.35, 0.9) * k + away.normalized() * randf_range(0.6, 2.4) * (0.5 if stuff == "stone" else 1.0) + Vector3.UP * randf_range(0.2, 1.6); r.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * (1.2 if stuff == "stone" else 5.0)
		debris.append(r); if randf() < 0.45: Fx.clatter(r, "wood" if stuff != "stone" else "stone_drop", -6.0)
		if stuff == "stone": _hurt_by(r)
		var tm := get_tree().create_timer(randf_range(16, 26)); tm.timeout.connect(func(): if is_instance_valid(r): _settle(r))
	var mid := global_position + Vector3.UP * float(get_meta("cy")); Fx.burst("splinters" if stuff == "wood" else "chips", mid, push + Vector3.UP); Fx.dust(mid, 2.4 if stuff == "stone" else 1.0, 14); Snd.play3d("smash" if stuff != "stone" else "collapse", mid, 2, 1.0 if stuff != "clay" else 1.6)
	if stuff == "stone": Game.shake(0.5, mid); for i in 3: Fx.dust(global_position + Vector3(randf_range(-2, 2), i * 1.8, randf_range(-2, 2)), 2.5, 14)
	for l in loot: Pickup.drop(get_parent(), global_position + Vector3.UP * 0.3, l[0], l[1], l[2] if l.size() > 2 else 1)
	smashed.emit(); queue_free()

func _hurt_by(r: RigidBody3D) -> void:   # falling masonry hurts whoever it lands on, including kings
	r.contact_monitor = true; r.max_contacts_reported = 2; r.collision_mask |= 2 | 4
	r.body_entered.connect(func(o):
		if o is Fighter and not o.dead and r.linear_velocity.length() > 3.4 and Time.get_ticks_msec() - int(o.get_meta("rock", 0)) > 700: o.set_meta("rock", Time.get_ticks_msec()); o.receive({by=null, dmg=22.0 if o.team == 0 else 55.0, poise=30.0 if o.team == 0 else 90.0, dir=(o.global_position - r.global_position).normalized(), pos=o.center(), part="torso", heavy=true, kind="blast", power=1.5}))
func _settle(r: RigidBody3D) -> void:
	r.freeze = true; r.collision_layer = 0; var t := r.create_tween(); t.tween_property(r, "position:y", r.position.y - 0.9, 5.0); t.tween_callback(r.queue_free)
