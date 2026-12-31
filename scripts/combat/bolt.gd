class_name Bolt
extends Node3D
## Projectile: crossbow bolt, cinder lance, firepot or falling masonry. Swept against bone capsules and the world.

var by: Fighter
var vel := Vector3.ZERO
var kind := "bolt"
var life := 6.0
var grav := 0.0
var stuck := false
var glow: OmniLight3D

func launch(who: Fighter, from: Vector3, dir: Vector3, k: String) -> void:
	by = who; kind = k; global_position = from
	match kind:
		"bolt": vel = dir.normalized() * 27.0; grav = 3.0; add_child(_bolt_model()); Snd.play3d("whoosh", from, 0, 1.4)
		"cinder":
			vel = dir.normalized() * 21.0; var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.09; s.height = 0.5; m.mesh = s; m.rotation.x = PI / 2; m.material_override = Mats.get_mat("ember"); add_child(m); glow = OmniLight3D.new(); glow.light_color = Color(1, 0.45, 0.15); glow.light_energy = 3.0; glow.omni_range = 7; add_child(glow)
		"firepot": var d := Vector2(dir.x, dir.z).length(); var T := clampf(d / 13.0, 0.35, 1.2); grav = 14.0; vel = Vector3(dir.x, 0, dir.z) / T + Vector3.UP * (dir.y / T + 0.5 * grav * T); var p: Node3D = load("res://assets/models/props.glb").instantiate(); var o: MeshInstance3D = p.find_child("pot", true, false); o.get_parent().remove_child(o); p.free(); o.position = Vector3.ZERO; o.scale = Vector3.ONE * 0.28; Mats.dress_mesh(o); add_child(o); glow = OmniLight3D.new(); glow.light_color = Color(1, 0.5, 0.2); glow.light_energy = 1.4; glow.omni_range = 4; add_child(glow)
	if vel.length() > 0.1: look_at(global_position + vel, Vector3.UP if absf(vel.normalized().y) < 0.95 else Vector3.RIGHT, true)

func _bolt_model() -> Node3D:
	var h := Items.model("bolt"); h.rotation.x = PI / 2; h.scale = Vector3.ONE * 1.2; return h

func _physics_process(dt: float) -> void:
	life -= dt
	if life <= 0: queue_free(); return
	if stuck: return
	vel.y -= grav * dt; var a := global_position; var b := a + vel * dt
	if kind == "firepot": rotate_x(dt * 9.0)
	elif vel.length() > 1.0: look_at(a + vel, Vector3.UP if absf(vel.normalized().y) < 0.95 else Vector3.RIGHT, true)
	if kind != "bolt": Fx.burst("embers", a, -vel, 3, 0.6) if Engine.get_physics_frames() % 3 == 0 else null
	var team := by.team if is_instance_valid(by) else 1
	for f: Fighter in get_tree().get_nodes_in_group("fighters"):
		if f.team == team or f.dead or f.center().distance_to(a) > 2.5 * f.size + 1.0: continue
		var r := f.test_blade(a, a - vel.normalized() * 0.3, b, b - vel.normalized() * 0.3, 0.09 if kind == "bolt" else 0.22)
		if r: _hit(f, r); return
	var q := PhysicsRayQueryParameters3D.create(a, b, 1 | 8); var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h:
		if h.collider.has_method("smash"): h.collider.smash(vel.normalized() * 6.0, h.position, 40.0)
		elif h.collider is RigidBody3D: h.collider.apply_impulse(vel * 0.4, h.position - h.collider.global_position)
		_land(h.position, h.normal); return
	global_position = b

func _hit(f: Fighter, r: Dictionary) -> void:
	var base: float = 17.0 * (by.dmg_mult if is_instance_valid(by) else 1.0) if kind == "bolt" else (46.0 * (1.0 + (Game.data.attrs.intellect - 10) * 0.05) if kind == "cinder" else 30.0)
	var o := f.receive({by=by if is_instance_valid(by) else null, dmg=base, poise=14.0 if kind == "bolt" else 34.0, dir=vel.normalized(), pos=r.pos, part=r.part, heavy=kind != "bolt", kind="bolt", fire=kind != "bolt", power=1.6})
	if o == "dodge": return
	if kind == "bolt":
		if o == "hit" and f.size < 3:
			var bone: String = {"head": "Head", "torso": "UpperChest", "arm_l": "LeftUpperArm", "arm_r": "RightUpperArm", "leg_l": "LeftUpperLeg", "leg_r": "RightUpperLeg"}[r.part]; var at := BoneAttachment3D.new(); f.rig.skel.add_child(at); at.bone_name = bone; var m := _bolt_model(); var g := global_transform; at.add_child(m); m.global_transform = Transform3D(g.basis, r.pos - vel.normalized() * 0.22) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO); get_tree().create_timer(14.0).timeout.connect(func(): if is_instance_valid(at): at.queue_free())
		queue_free()
	else: _land(r.pos, -vel.normalized())

func _land(p: Vector3, n: Vector3) -> void:
	match kind:
		"bolt": global_position = p - vel.normalized() * 0.12; stuck = true; life = 12.0; Snd.play3d("wood", p, -2, 1.6); Fx.chips(p, n, 4)
		"cinder": Fx.burst("fire", p, n, 10, 0.7); Fx.burst("embers", p, n); Fx.flash(p + n * 0.3, Color(1, 0.5, 0.2), 6, 8, 0.35); Fx.decal("scorch", p, n, 1.3); Snd.play3d("slam", p, -8, 1.4); _blast(p, 1.7, 16); queue_free()
		"firepot": Fx.burst("fire", p, n, -1, 1.5); Fx.burst("fire", p + Vector3.RIGHT * 0.6, n, -1, 1.2); Fx.burst("embers", p, n, -1, 1.5); Fx.flash(p + n, Color(1, 0.5, 0.2), 8, 10, 0.6); Fx.decal("scorch", p, n, 3.2); Snd.play3d("slam", p, -2, 1.2); Snd.play3d("clack", p, 3); Game.shake(0.25, p); _blast(p, 3.0, Items.CONSUMABLES.firepot.dmg); FirePatch.make(get_parent(), p, 1.7, 5.0, by); queue_free()

func _blast(p: Vector3, r: float, dmg: float) -> void:
	for f: Fighter in get_tree().get_nodes_in_group("fighters"):
		if f.dead or is_instance_valid(by) and f == by: continue
		var d := f.center() - p; if d.length() < r + 0.4 * f.size: f.receive({by=null, dmg=dmg * (1.0 - 0.5 * d.length() / (r + 1.0)), poise=30.0, dir=(d.normalized() + Vector3.UP * 0.2).normalized(), pos=f.center(), part="torso", heavy=true, kind="fire", fire=true, power=2.0})
	for o in get_tree().get_nodes_in_group("breakable"): if o.global_position.distance_to(p) < r + 0.3: o.smash((o.global_position - p).normalized() * 5.0 + Vector3.UP * 2.5, p, 100.0)
