class_name Fighter
extends CharacterBody3D
## Shared body for the player and every enemy: motion, attacks with swept-blade collision, damage, poise and death.

signal died(who: Fighter)
signal struck(who: Fighter, hit: Dictionary)

const HURT := [["Head", "", 0.13, "head"], ["UpperChest", "Neck", 0.20, "torso"], ["Spine", "UpperChest", 0.19, "torso"], ["Hips", "Spine", 0.18, "torso"], ["LeftUpperArm", "LeftLowerArm", 0.09, "arm_l"], ["LeftLowerArm", "LeftHand", 0.08, "arm_l"], ["RightUpperArm", "RightLowerArm", 0.09, "arm_r"], ["RightLowerArm", "RightHand", 0.08, "arm_r"], ["LeftUpperLeg", "LeftLowerLeg", 0.11, "leg_l"], ["LeftLowerLeg", "LeftFoot", 0.09, "leg_l"], ["RightUpperLeg", "RightLowerLeg", 0.11, "leg_r"], ["RightLowerLeg", "RightFoot", 0.09, "leg_r"]]
const GRAV := 19.0

var title := ""
var team := 1
var rig: Rig
var rag: Ragdoll
var weapon := {}
var weapon_id := ""
var size := 1.0
var max_hp := 100.0
var hp := 100.0
var max_poise := 30.0
var poise := 30.0
var poise_wait := 0.0
var defence := 0.0
var fire_def := 0.0
var dmg_mult := 1.0
var dead := false
var state := "free"
var state_t := 0.0
var move := {}
var move_id := ""
var hit_ids := {}
var prev_tip := Vector3.ZERO
var prev_base := Vector3.ZERO
var tracing := false
var freeze := 0.0
var invuln := false
var guarding := false
var parry_open := false
var shield_node: Node3D
var super_armour := 0.0
var yaw := 0.0
var turn_rate := 9.0
var vel_h := Vector3.ZERO
var push_vel := Vector3.ZERO
var crit_open := 0.0
var fire_edge := 0.0
var step_len := 0.0
var step_phase := 0.0
var fall_y := 0.0
var surface := "stone"
var trail: MeshInstance3D
var shape: CollisionShape3D
var env_ping := 0.0
var blood := 0.0
var shade: Decal
var burn_t := 0.0
var body_kind := "metal"

func build(who: String, p_size: float, radius: float, height: float, stance := "light") -> void:
	size = p_size; shape = CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = radius; c.height = height; shape.shape = c; shape.position.y = height * 0.5 + 0.02; add_child(shape)
	rig = Rig.new(); add_child(rig); rig.setup(who, size, stance); rag = Ragdoll.new().setup(rig); add_child(rag); rig.mod.ragdoll = rag
	collision_layer = 2 if team == 0 else 4; collision_mask = 1 | 2 | 4 | 8 | 64; floor_snap_length = 0.45; floor_max_angle = deg_to_rad(50); add_to_group("fighters"); max_slides = 5
	for o in get_tree().get_nodes_in_group("steps"): add_collision_exception_with(o)   # they walk on the slope instead
	# soft contact shadow: keeps feet planted where no lamp is casting one
	var blot := Decal.new(); blot.size = Vector3(1.5, 1.2, 1.5) * size; blot.texture_albedo = _blot(); blot.albedo_mix = 0.85; blot.cull_mask = 1; blot.upper_fade = 0.6; blot.lower_fade = 0.6; blot.distance_fade_enabled = true; blot.distance_fade_begin = 18.0 * size; blot.distance_fade_length = 6.0; rig.hand_r.get_parent().add_child(blot); shade = blot; blot.top_level = true
	for m in rig.meshes: m.layers = 2

static var _blot_tex: ImageTexture
static func _blot() -> ImageTexture:
	if _blot_tex: return _blot_tex
	var im := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64: var r := Vector2(x - 31.5, y - 31.5).length() / 31.5; im.set_pixel(x, y, Color(0, 0, 0, pow(clampf(1.0 - r, 0, 1), 1.4)))
	im.generate_mipmaps(); _blot_tex = ImageTexture.create_from_image(im); return _blot_tex
func _process(_dt: float) -> void:
	if not shade: return
	var h := rig.bone_pos("Hips"); shade.visible = rig.visible; shade.global_position = Vector3(h.x, minf(global_position.y, h.y), h.z)

func arm_with(id: String) -> void:
	weapon_id = id; weapon = Items.WEAPONS[id]; rig.equip(Items.model(weapon.model, "vorgan" if rig.theme == "vorgan" else ""), false, 0.0, weapon.grip); rig.set_stance(weapon.stance)
	if weapon.has("off"): rig.mod.off_grip = [rig.weapon, weapon.off[0], weapon.off[1]]; rig.mod.off_grip_w = 1.0
	else: rig.mod.off_grip_w = 0.0

func forward() -> Vector3: return Vector3(sin(yaw), 0, cos(yaw))
func center() -> Vector3: return global_position + Vector3.UP * 1.05 * size
func to(o: Node3D) -> Vector3: var d := o.global_position - global_position; d.y = 0; return d
func angle_to_node(o: Node3D) -> float: return absf(angle_difference(yaw, atan2(to(o).x, to(o).z)))

func face(dir: Vector3, dt: float, rate := -1.0) -> void:
	if dir.length_squared() < 0.0004: return
	var want := atan2(dir.x, dir.z); var r := turn_rate if rate < 0 else rate; var d := angle_difference(yaw, want); var s := clampf(d, -r * dt, r * dt) if absf(d) > 0.6 else d * minf(1.0, r * dt * 1.4)
	yaw = wrapf(yaw + s, -PI, PI); rig.mod.lean_goal.z = clampf(-s / maxf(dt, 0.001) * 0.03 * minf(1.0, vel_h.length() / 4.0), -0.22, 0.22)

func set_state(s: String) -> void:
	state = s; state_t = 0.0

# ---------------------------------------------------------------- tick shared by everyone
func base_tick(dt: float) -> float:
	if freeze > 0.0:
		freeze -= dt; return dt * 0.04
	state_t += dt; crit_open = maxf(0, crit_open - dt); fire_edge = maxf(0, fire_edge - dt); env_ping = maxf(0, env_ping - dt); super_armour = maxf(0, super_armour - dt)
	if poise_wait > 0: poise_wait -= dt
	else: poise = minf(max_poise, poise + max_poise * dt * 0.5)
	if burn_t > 0.0:
		burn_t -= dt; hp -= 4.0 * dt
		if hp <= 0 and not dead: die({dir=-forward(), power=2.0, part="torso", dmg=1.0, kind="fire"})
	return dt

func integrate(dt: float) -> void:
	if freeze > 0.0: return
	push_vel = push_vel.move_toward(Vector3.ZERO, dt * 16.0)
	velocity.x = vel_h.x + push_vel.x; velocity.z = vel_h.z + push_vel.z
	if is_on_floor(): velocity.y = maxf(velocity.y, -1.0) if velocity.y <= 0 else velocity.y
	else: velocity.y -= GRAV * dt
	var was := global_position; move_and_slide(); _step_up(was, dt); rig.position.y = move_toward(rig.position.y, 0.0, dt * maxf(1.2, absf(rig.position.y) * 14.0))
	for i in get_slide_collision_count():
		var c := get_slide_collision(i); var o := c.get_collider()
		if o is RigidBody3D and not o.freeze: o.apply_impulse(-c.get_normal() * minf(o.mass, 60.0) * 0.12 * size * maxf(1.0, vel_h.length() * 0.35), c.get_position() - o.global_position)
	rig.rotation.y = yaw

## Walks over a low edge that would stop the body dead. The visible body follows a moment later, so it rises instead of jumping.
const STEP := 0.36
func _step_up(was: Vector3, dt: float) -> void:
	if not is_on_wall() or not is_on_floor() or vel_h.length() < 0.6: return
	var gone := global_position - was; gone.y = 0; if gone.length() > vel_h.length() * dt * 0.6: return
	var f := vel_h.normalized(); var up := Vector3.UP * STEP * maxf(1.0, size); var c := KinematicCollision3D.new(); var t := global_transform
	if test_move(t, f * 0.1, c) and not c.get_collider() is StaticBody3D or test_move(t, up): return
	t.origin += up; if test_move(t, f * 0.18): return
	t.origin += f * 0.18; if not test_move(t, -up, c) or c.get_normal().y < 0.7 or not c.get_collider() is StaticBody3D: return
	var y := t.origin.y + c.get_travel().y - global_position.y; if y < 0.02: return
	global_position = t.origin + c.get_travel(); rig.position.y -= y

func animate(dt: float) -> void:
	_pose_shield(dt); rig.advance(dt); rag.track(maxf(dt, 0.001))

var _guard_k := 0.0
func _pose_shield(dt: float) -> void:
	if not shield_node or not is_instance_valid(shield_node): return
	var want := 1.0 if (guarding or rig.act_name in ["m/GuardBlocked", "m/GuardParry", "m/ShieldBash"] and rig.act_goal > 0.0) and not dead else 0.0
	_guard_k = move_toward(_guard_k, want, dt * 7.0); var rest := rig.skel.get_bone_global_rest(rig.mod.ids.LeftLowerArm)
	var carry := rest.affine_inverse() * Transform3D(Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)), Vector3(0.63, rest.origin.y + 0.075, rest.origin.z))
	if _guard_k > 0.0:
		var b := rig.skel.get_bone_global_pose(rig.mod.ids.LeftLowerArm); var h := rig.skel.get_bone_global_pose(rig.mod.ids.LeftHand).origin; var mid := b.origin.lerp(h, 0.62)
		var out := Vector3(0.10, 0.0, 1.0).normalized(); var gb := Basis(Vector3.UP.cross(out).normalized(), Vector3.UP, out); var g := b.affine_inverse() * Transform3D(gb, mid + out * 0.10 + Vector3(0.0, -0.06, 0)); carry = carry.interpolate_with(g, smoothstep(0, 1, _guard_k))
	shield_node.transform = carry

func footsteps(dt: float) -> void:
	var sp := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor() or sp < 0.4 or state in ["roll", "dead", "down"]: return
	step_phase += sp * dt; var stride := (0.78 if sp < 2.5 else 1.15 if sp < 5.0 else 1.5) * size
	if step_phase > stride: step_phase = 0.0; on_step(sp)

func on_step(sp: float) -> void:
	Snd.step(global_position, surface, sp, size, body_kind)

# ---------------------------------------------------------------- attacks
func begin_move(id: String, mv: Dictionary, fade := 0.09) -> void:
	move_id = id; move = mv; hit_ids.clear(); tracing = false; set_state("act"); rig.play(("m/" if not mv.anim.contains("/") else "") + mv.anim, fade, mv.get("t0", 0.0)); rig.mod.feet_on = false

func move_speed() -> float:
	var s: float = weapon.get("rate", 1.0) * float(move.get("rate", 1.0))
	if move.has("warp"):
		var k := 1.0
		for w in move.warp: if rig.act_t >= w[0]: k = w[1]
		s *= k
	return s

## Advances the running move. Returns true when it has finished.
func step_move(dt: float) -> bool:
	var a := rig.act_t; var b := minf(a + dt * move_speed(), rig.act_len); rig.act_t = b
	var d := rig.root_delta(rig.act_name, a, b) * float(move.get("root", 1.0)); d = d.rotated(Vector3.UP, yaw)
	if dt > 0.0001: vel_h = Vector3(d.x, 0, d.z) / dt if freeze <= 0 else Vector3.ZERO
	var on := false
	for w in move.win: if b >= w[0] and a <= w[1]: on = true
	if on:
		if not tracing: tracing = true; _seg(true); on_swing()
		_sweep()
	elif tracing: tracing = false; end_trail()
	if move.get("slam", false) and not move.get("_slammed", false) and b >= move.win[-1][1] - 0.03:
		move = move.duplicate(); move["_slammed"] = true; on_slam()
	return b >= move.get("end", rig.act_len)

func on_swing() -> void:
	Snd.play3d("whoosh_heavy" if weapon.get("stance", "") == "heavy" or move.get("heavy", false) else "whoosh", rig.weapon.global_position if rig.weapon else center(), 0.0, 1.0 / sqrt(size))
	Fx.trail_start(self)
func end_trail() -> void: pass
func on_slam() -> void:
	var p := weapon_tip(); var g := Fx.ground(p + Vector3.UP * 0.8, 3.0)
	if g: Fx.impact_ground(g.position, g.normal, 0.7 * size, surface); Game.shake(0.22 * size, g.position)

func weapon_tip() -> Vector3: return rig.weapon.global_transform * Vector3(0, weapon.y1 - weapon.grip * 0.0, 0) if rig.weapon else center()
func weapon_base() -> Vector3: return rig.weapon.global_transform * Vector3(0, weapon.y0, 0) if rig.weapon else center()

func _seg(reset := false) -> void:
	if move.get("shield", false): prev_base = rig.bone_pos("LeftLowerArm"); prev_tip = prev_base + forward() * 0.45
	else: prev_base = weapon_base(); prev_tip = weapon_tip()

func _sweep() -> void:
	var pb := prev_base; var pt := prev_tip; _seg(); var r: float = move.get("radius", 0.11 if team == 0 else 0.05) * maxf(1.0, size * 0.9)
	for f: Fighter in get_tree().get_nodes_in_group("fighters"):
		if f == self or f.team == team or f.dead or hit_ids.has(f) or f.global_position.distance_to(global_position) > 5.0 * size + f.size * 1.5: continue
		var res := f.test_blade(pb, pt, prev_base, prev_tip, r)
		if res: hit_ids[f] = true; _connect(f, res)
	for o in get_tree().get_nodes_in_group("breakable"):
		if hit_ids.has(o): continue
		var c: Vector3 = o.global_position + Vector3.UP * o.get_meta("cy", 0.5); var q := Geometry3D.get_closest_point_to_segment(c, prev_base, prev_tip)
		if q.distance_to(c) < o.get_meta("rad", 0.55) + r and center().distance_to(c) < 4.5 * size: hit_ids[o] = true; o.smash((prev_tip - pt).normalized() * (4.0 + 2.0 * size), q, weapon.get("poise", 20.0) * move.get("poise", 1.0) * size)
	if env_ping <= 0.0 and not move.get("shield", false):
		var q := PhysicsRayQueryParameters3D.create(prev_base, prev_tip, 1); var h := get_world_3d().direct_space_state.intersect_ray(q)
		if h and h.normal.y < 0.7:
			env_ping = 0.35; Fx.sparks(h.position, h.normal, 14); Fx.chips(h.position, h.normal, 5); Snd.play3d("clang", h.position, -6.0, 0.9 / sqrt(size))
			if team == 0: Game.shake(0.10, h.position); Game.rumble(0.25, 0.1, 0.08); rig.mod.flinch(h.normal, 0.16)

func _connect(f: Fighter, res: Dictionary) -> void:
	var dir: Vector3 = (prev_tip - res.from); dir.y *= 0.4; dir = (dir.normalized() * 0.55 + to(f).normalized() * 0.75).normalized()
	var hit := {by=self, dmg=weapon.get("dmg", 20.0) * move.get("dmg", 1.0) * dmg_mult * (1.18 if fire_edge > 0 else 1.0), poise=weapon.get("poise", 15.0) * move.get("poise", 1.0), dir=dir, pos=res.pos, part=res.part, heavy=move.get("heavy", false), knock=move.get("knock", 0.0), unblock=move.get("unblock", false), fire=move.get("fire", false) or fire_edge > 0.0, power=(3.2 if move.get("heavy", false) else 2.0) * sqrt(size), kind="blade", bash=move.get("shield", false)}
	if res.part == "head": hit.dmg *= 1.25
	var out := f.receive(hit); on_hit_result(f, hit, out)

func on_hit_result(_f: Fighter, hit: Dictionary, out: String) -> void:
	match out:
		"hit": freeze = maxf(freeze, 0.085 if hit.heavy else 0.055)
		"block": freeze = maxf(freeze, 0.06); rig.mod.flinch(-hit.dir, 0.22)
		"parry": parried()

## Swept test of a moving blade against bone capsules, so contact is where the steel really passes.
func test_blade(a0: Vector3, a1: Vector3, b0: Vector3, b1: Vector3, r: float) -> Dictionary:
	var g := rig.skel.global_transform; var best := {}; var bd := 1e9
	for h in HURT:
		if h[3] == "head" and rig.theme == "castellan": continue
		var p: Vector3 = g * rig.skel.get_bone_global_pose(rig.mod.ids[h[0]]).origin; var q: Vector3 = g * rig.skel.get_bone_global_pose(rig.mod.ids[h[1]]).origin if h[1] != "" else p + Vector3.UP * 0.1 * size
		for i in 5:
			var k := (i + 1) / 5.0; var s0 := a0.lerp(b0, k); var s1 := a1.lerp(b1, k); var c := Geometry3D.get_closest_points_between_segments(s0, s1, p, q); var d: float = c[0].distance_to(c[1]) - h[2] * size - r
			if d < 0.0 and d < bd: bd = d; best = {pos=c[0].lerp(c[1], 0.5), part=h[3], from=a1}
	return best

# ---------------------------------------------------------------- taking damage
func receive(h: Dictionary) -> String:
	if dead: return "none"
	if invuln: return "dodge"
	var by: Fighter = h.get("by"); var front := by != null and absf(angle_difference(yaw, atan2(-h.dir.x, -h.dir.z))) < 1.25 if h.kind != "blade" or by == null else angle_to_node(by) < 1.3
	if parry_open and front and by and h.kind == "blade" and not h.unblock and by.size < 3.5: on_parry(by, h); return "parry"
	if guarding and front and not h.unblock:
		var r := on_block(h); if r != "": return r
	var armour := (fire_def if h.get("fire", false) and h.kind != "blade" else defence); var crit := 1.0
	if crit_open > 0.0 and h.kind == "blade": crit = 1.35
	var amount: float = h.dmg * (1.0 - armour) * crit; hp -= amount; h["dealt"] = amount
	rig.mod.flinch(h.dir, clampf(0.25 + h.poise * 0.010, 0.2, 0.75) / sqrt(size), 0.95 if h.part == "head" else 0.35 if h.part.begins_with("leg") else 0.8)
	freeze = maxf(freeze, 0.085 if h.get("heavy", false) else 0.05); push_vel += h.dir * h.get("power", 2.0) * (0.9 if size < 1.5 else 0.08)
	blood = minf(1.0, blood + amount / max_hp * 0.34); rig.inst("blood", blood); hit_fx(h); struck.emit(self, h)
	if h.get("fire", false): burn_t = maxf(burn_t, 1.5)
	if hp <= 0.0: die(h); return "hit"
	if super_armour <= 0.0:
		poise -= h.poise; poise_wait = 2.2
		if h.get("knock", 0.0) > 0.0 and size < 2.0: poise = max_poise; knockdown(h)
		elif poise <= 0.0: poise = max_poise; stagger(h)
	return "hit"

func hit_fx(h: Dictionary) -> void:
	Fx.star(h.pos, 0.55 if h.get("heavy", false) else 0.38, body_kind == "metal")
	if body_kind == "metal": Fx.sparks(h.pos, -h.dir, 26 if h.get("heavy", false) else 18); Snd.play3d("hit_metal", h.pos, 0.0, 1.0 / sqrt(size))
	Fx.blood(h.pos, h.dir, clampf(h.dealt / 24.0, 0.4, 2.0)); Snd.play3d("hit_flesh", h.pos, -2.0, 0.95)

func on_block(_h: Dictionary) -> String: return ""
func on_parry(_by: Fighter, _h: Dictionary) -> void: pass
func parried() -> void:
	tracing = false; crit_open = 2.4; set_state("stagger"); rig.play("m/Parried", 0.06); vel_h = Vector3.ZERO; rig.mod.feet_on = true; state_len = 1.9
var state_len := 0.6

func stagger(h: Dictionary) -> void:
	tracing = false; vel_h = Vector3.ZERO; set_state("stagger"); state_len = 0.62 if not h.get("heavy", false) else 0.95; rig.play("m/Hurt1" if randf() < 0.5 else "m/Hurt2", 0.06); rig.mod.feet_on = true

func knockdown(h: Dictionary) -> void:
	tracing = false; vel_h = Vector3.ZERO; set_state("down"); rig.play("u/Hit_Chest", 0.05); rig.mod.feet_on = false
	rag.start((h.dir + Vector3.UP * 0.45) * (55.0 + 60.0 * h.knock), "UpperChest", 0.6, 0.5); shape.disabled = true

## Finds the ground under the ragdoll, moves the body there and blends from the sprawl into the get-up clip.
func rise() -> void:
	var hips: Vector3 = rag.bodies.Hips.global_position; var g := Fx.ground(hips + Vector3.UP * 0.7, 4.0); var chest: Vector3 = rag.bodies.UpperChest.global_position - hips; chest.y = 0
	rig.mod.ragdoll = null
	global_position = g.position if g else hips; yaw = atan2(chest.x, chest.z) if chest.length() > 0.1 else yaw
	rig.rotation.y = yaw; rig.force_update_transform(); rag.write_pose(rig.skel); rig.mod.capture(); rag.finish(); rig.mod.ragdoll = rag; rig.mod.blend_w = 1.0; rig.mod.blend_time = 0.55; shape.disabled = false; velocity = Vector3.ZERO
	set_state("rise"); rig.play("m/Spawn", 0.01, 0.15); rig.act_w = 1.0

func die(h: Dictionary) -> void:
	dead = true; hp = 0; tracing = false; guarding = false; rig.guard_goal = 0; set_state("dead"); vel_h = Vector3.ZERO; collision_layer = 0; collision_mask = 1; shape.set_deferred("disabled", true)
	rig.mod.feet_on = false; rig.mod.off_grip_w = 0.0; rig.play("m/Die1", 0.08, 0.25); rag.start(h.dir * (26.0 + 22.0 * h.get("power", 2.0)) + Vector3.UP * 12.0, {"head": "Head", "arm_l": "LeftUpperArm", "arm_r": "RightUpperArm", "leg_l": "LeftUpperLeg", "leg_r": "RightUpperLeg"}.get(h.get("part", ""), "UpperChest"), 0.7, 1.0)
	drop_gear(h.dir); died.emit(self)

func drop_gear(dir: Vector3) -> void:
	for n in [rig.weapon, shield_node]:
		if not is_instance_valid(n) or not n.is_inside_tree(): continue
		var t: Transform3D = n.global_transform; var body := RigidBody3D.new(); body.mass = 3.0 * pow(size, 2.0); body.collision_layer = 16; body.collision_mask = 1 | 8; body.angular_damp = 1.2; body.continuous_cd = true
		var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); var is_sh: bool = n == shield_node; bx.size = (Vector3(0.38, 0.95, 0.07) if is_sh else Vector3(0.10, weapon.get("y1", 1.0) + 0.2, 0.06)) * size; cs.shape = bx; cs.position.y = 0.0 if is_sh else bx.size.y * 0.5 - 0.15 * size; body.add_child(cs)
		get_parent().add_child(body); var sc := t.basis.get_scale(); body.global_transform = Transform3D(t.basis.orthonormalized(), t.origin); n.reparent(body, false); n.transform = Transform3D(Basis.from_scale(sc), Vector3.ZERO)
		body.linear_velocity = dir * 2.0 + Vector3.UP * 1.6 + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)); body.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4)); Fx.clatter(body); get_tree().create_timer(40.0).timeout.connect(func(): if is_instance_valid(body): body.queue_free())
	rig.weapon = null; shield_node = null; rig.offhand = null
