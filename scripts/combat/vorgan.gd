class_name Vorgan
extends Fighter
## Vorgan, the Iron Tyrant. Five metres of king on a broken throne. Two phases, one intro, one very long memory.

const ATK := {   # wind-ups hang, strikes fall: every blow is readable from the shoulders
	"sweep": {anim="Heavy2", t0=0.0, win=[[0.50, 0.84]], reach=[0, 7.6], end=1.36, dmg=1.0, poise=2.2, warp=[[0, 0.30], [0.34, 0.16], [0.41, 0.66], [0.9, 0.45]], heavy=true, knock=0.7, next=["back", 0.4]},
	"back": {anim="HeavySpin", t0=0.44, win=[[0.84, 1.34]], reach=[0, 8.0], end=2.05, dmg=0.95, poise=2.0, warp=[[0, 0.36], [0.76, 0.62], [1.4, 0.55]], heavy=true, knock=0.8, next=["slam", 0.35]},
	"slam": {anim="Heavy1", t0=0.08, win=[[0.82, 0.98]], reach=[2.0, 8.4], end=1.82, dmg=1.35, poise=3.0, warp=[[0, 0.48], [0.62, 0.13], [0.71, 0.82], [0.98, 0.32], [1.15, 0.6]], heavy=true, slam=true, knock=1.0},
	"rise": {anim="HeavyUppercut", t0=0.42, win=[[1.08, 1.38]], reach=[0, 6.0], end=2.05, dmg=1.05, poise=2.4, root=0.7, warp=[[0, 0.52], [0.94, 0.70], [1.4, 0.6]], heavy=true, knock=1.0, next=["slam", 0.3]},
	"leap": {anim="HeavyRelease", t0=0.0, win=[[0.38, 0.55]], reach=[8.5, 19.0], end=1.5, dmg=1.4, poise=3.2, warp=[[0, 0.17], [0.20, 0.30], [0.36, 0.66], [0.56, 0.40]], heavy=true, slam=true, knock=1.0, leap=true},
	"quake": {anim="Heavy1", t0=0.08, win=[[0.82, 0.98]], reach=[5.0, 22.0], end=1.80, dmg=1.2, poise=3.0, warp=[[0, 0.55], [0.62, 0.17], [0.72, 0.9], [0.98, 0.28], [1.15, 0.6]], heavy=true, slam=true, knock=1.0, wave=true, p2=true}}
var phase := 1
var brain := "sleep"
var target: Player
var cool := 1.0
var hist: Array = []
var molten := false
var t := 0.0
var leap_v := Vector3.ZERO
var charge_t := 0.0
var charge_hit := false
var rage := 0.0
var prop_hammer: Node3D
var heat: OmniLight3D
var embers: GPUParticles3D
var waves: Array = []
var marks: Array = []
var cine_t := 0.0
var guard_cd := 3.0
var cam: Camera3D
var skipping := false
var eyes: OmniLight3D
var stuck := 0.0
var hurt_snd := 0.0

func _ready() -> void:
	title = "VORGAN, THE IRON TYRANT"; build("vorgan", 2.75, 1.2, 4.9, "heavy"); max_hp = 1650; hp = max_hp; max_poise = 230; poise = max_poise; defence = 0.24; fire_def = 0.6; turn_rate = 2.3; arm_with("tyrant_hammer"); weapon = weapon.duplicate(); weapon.dmg = 40.0; weapon.poise = 22.0; weapon.rate = 1.0; body_kind = "metal"; surface = "stone"
	eyes = OmniLight3D.new(); eyes.light_color = Color(1, 0.35, 0.1); eyes.omni_range = 3.5; eyes.light_energy = 0.0; var at := BoneAttachment3D.new(); rig.skel.add_child(at); at.bone_name = "Head"; at.add_child(eyes); eyes.position = Vector3(0, 0.1, 0.25)
	heat = OmniLight3D.new(); heat.light_color = Color(1, 0.36, 0.1); heat.omni_range = 13; heat.light_energy = 0.0; var ch := BoneAttachment3D.new(); rig.skel.add_child(ch); ch.bone_name = "UpperChest"; ch.add_child(heat); heat.position = Vector3(0, 0.1, 0.3)
	embers = GPUParticles3D.new(); embers.amount = 40; embers.lifetime = 1.6; var pm := Fx._pm(60, 0.4, 1.8, 1.4, 0.4, 1.2, [Color(6, 2.0, 0.4), Color(4, 0.8, 0.1), Color(1, 0.1, 0, 0)], 0.5, [1, 0.8, 0.1]); pm.direction = Vector3.UP; pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.4; pm.turbulence_enabled = true; pm.turbulence_noise_strength = 1.0; var q := QuadMesh.new(); q.size = Vector2(0.06, 0.06); q.material = Fx._mat("soft", true); embers.draw_pass_1 = q; embers.process_material = pm; embers.local_coords = false; embers.emitting = false; ch.add_child(embers); set_meta("hidden", true)

func seat() -> void:
	brain = "sleep"; global_position = Vector3(0, 7.93, -330.05); yaw = 0.0; rig.rotation.y = 0.0; set_state("cine"); rig.play("u/Sitting_Idle", 0.001); rig.mod.feet_on = false; rig.mod.off_grip_w = 0.0; rig.weapon.visible = false; rig.mod.lean_goal = Vector3(0.30, 0, 0); rig.mod.look_goal = Vector2(0, 0.55); collision_layer = 0; rig.inst("molten", 0.0)
	prop_hammer = Items.model("tyrant_hammer", "vorgan"); get_parent().add_child(prop_hammer); prop_hammer.scale = Vector3.ONE * 2.75; prop_hammer.global_position = Vector3(3.6, 7.0 + 1.42 * 2.75 + 0.05, -328.4); prop_hammer.rotation = Vector3(PI, 0.3, 0.10)
## The hammer hangs from one hand and its head scrapes along the floor behind him.
var drag_y := 1.0
func _drag_pose() -> void:
	if not has_meta("dragging") or not is_instance_valid(rig.weapon): return
	drag_y = lerpf(drag_y, 1.0 if global_position.z < -325.4 else 0.0, 0.10); var h := rig.bone_pos("RightHand"); var L: float = (weapon.y1 + 0.25) * 2.75; var drop := h.y - global_position.y - 0.55 - drag_y; var back := -forward() * sqrt(maxf(0.1, L * L - drop * drop)) - Vector3(0.7, 0, 0); var y := (back + Vector3.DOWN * drop).normalized(); var x := y.cross(Vector3.UP).normalized(); var bs := Basis(x, y, x.cross(y)).scaled(Vector3.ONE * 2.75)
	rig.weapon.top_level = true; rig.weapon.global_transform = Transform3D(bs, h + y * 0.25 * 2.75)
func _process(dt: float) -> void: super._process(dt); _drag_pose()
func _undrag() -> void:
	if not has_meta("dragging"): return
	remove_meta("dragging"); rig.weapon.top_level = false; rig.weapon.transform = get_meta("held"); rig.set_stance("heavy")

func _exit_tree() -> void: if is_instance_valid(prop_hammer): prop_hammer.queue_free()

func unaware() -> bool: return false
func dist() -> float: return to(target).length()

# ---------------------------------------------------------------- intro
func say_(s: String) -> void: Snd.voice(s, self)
func intro(p: Player) -> void:
	target = p; brain = "intro"; cine_t = 0.0; skipping = false; p.in_cine = true; p.set_state("cine"); p.rig.stop(0.4); Game.hud.letterbox(true); cam = Game.cam.cam; Game.cam.cine = true; Snd.set_mood("", 2.0); Snd.voice("whisper_02", null, 0.8)
	var fired := {}; var once := func(k: String, at: float) -> bool:
		if cine_t < at or fired.has(k): return false
		fired[k] = true; return true
	var c: CameraRig = Game.cam; var head := func() -> Vector3: return rig.bone_pos("Head")
	while cine_t < 21.0 and not skipping:
		var dt := get_physics_process_delta_time(); await get_tree().physics_frame; if not is_inside_tree(): return
		cine_t += dt; var T := cine_t
		if Game.hud.skip_pressed(): skipping = true
		p.rig.loco = Vector2(0, 0.5) if T < 3.4 else p.rig.loco.lerp(Vector2.ZERO, dt * 4); if T < 3.4: p.global_position.z -= 1.55 * dt
		if T < 5.0: _shot(c, Vector3(1.9, 8.1, -286.4 - T * 1.15), Vector3(0, 9.6 - T * 0.02, -331), 46)
		elif T < 9.2: var k := (T - 5.0) / 4.2; _shot(c, Vector3(2.5 - k * 0.7, 8.9 + k * 0.5, -323.6 - k * 1.0), head.call() + Vector3(0, -0.15, 0), 36)
		elif T < 12.6: var k := (T - 9.2) / 3.4; _shot(c, Vector3(-4.6 + k, 7.7, -321.0 + k * 1.4), Vector3(0, 9.4 + 1.6 * smoothstep(0, 1, k), -329.5), 58)
		elif T < 16.6: var h := weapon_tip(); var k := (T - 12.6) / 4.0; var kk := smoothstep(0.25, 0.95, k); _shot(c, Vector3(-6.4 + k * 0.6, 7.5 + k * 0.7, global_position.z - 1.6 + k * 5.6), Vector3(lerpf(h.x, 0.0, kk), lerpf(7.7, 9.9, kk), lerpf(h.z, global_position.z, kk)), 50)
		else: var k := (T - 16.6) / 4.4; _shot(c, Vector3(-2.6 + k * 1.4, 7.8 + k * 0.4, global_position.z + 10.5 - k * 1.5), global_position + Vector3(0, 3.1, 0), 52)
		if once.call("eyes", 6.2): create_tween().tween_property(eyes, "light_energy", 3.2, 1.6); create_tween().tween_method(func(v): rig.inst("molten", v), 0.0, 0.16, 2.0); Snd.play3d("growl", head.call(), 5, 0.45)
		if T > 5.8: rig.mod.look_goal = Vector2(0, -0.12); rig.mod.lean_goal = Vector3(0.05 if T < 9.4 else 0.0, 0, 0)
		if once.call("v1", 7.0): say_("vorgan_01")
		if once.call("stand", 9.5): rig.play("u/Sitting_Exit", 0.35); set_meta("st", 1); Snd.play3d("collapse", center(), -4, 0.8)
		if has_meta("st") and T < 12.4: rig.act_t = minf(rig.act_t + dt * 0.42, rig.act_len - 0.02); var sk := smoothstep(9.9, 12.2, T); global_position = Vector3(0, lerpf(7.93, 7.05, smoothstep(0.35, 1.0, sk)), lerpf(-330.05, -328.2, sk)); if int(T * 10) % 3 == 0: Game.shake(0.05); if randf() < 0.12: Fx.dust(Vector3(randf_range(-5, 5), 7.1, -329 + randf_range(-3, 3)), 1.6, 8)
		if once.call("grab", 12.3): _take_hammer(); set_meta("held", rig.weapon.transform); set_meta("dragging", 1); rig.set_stance("light"); rig.stop(0.5); Snd.play3d("clang", weapon_tip(), 4, 0.45); set_meta("drag", Snd.loop3d("drag", rig.weapon, 2, 12))
		if T > 12.4 and T < 16.4: _walk_drag(dt)
		if once.call("mus", 12.7): Snd.set_mood("vorgan1", 1.5)
		if once.call("v2", 16.7): _undrag(); say_("vorgan_02"); if is_instance_valid(get_meta("drag", null)): get_meta("drag").queue_free()
		if T > 16.5: rig.loco = rig.loco.lerp(Vector2.ZERO, dt * 3); rig.mod.lean_goal = Vector3.ZERO; rig.mod.twist = lerpf(rig.mod.twist, 0, dt * 3)
		if once.call("name", 18.0): Snd.play3d("roar", center(), 6, 0.8); Game.shake(0.5); Game.hud.boss_title("VORGAN", "THE IRON TYRANT")
		rig.rotation.y = yaw
	_begin()

func _shot(c: CameraRig, at: Vector3, look: Vector3, fov: float) -> void:
	c.trauma = maxf(0, c.trauma - 0.02); var s := c.trauma * c.trauma; c.global_position = at + Vector3(sin(t * 47), sin(t * 53), 0) * s * 0.12; c.look_at(look); c.cam.fov = fov
func _take_hammer() -> void:
	if is_instance_valid(prop_hammer): prop_hammer.queue_free()
	rig.weapon.visible = true; rig.mod.off_grip_w = 0.0
func _walk_drag(dt: float) -> void:
	rig.loco = rig.loco.lerp(Vector2(0, 0.42), dt * 3); rig.loco_rate = 0.55; global_position.z += 1.9 * dt; velocity = Vector3(0, 0, 1.9); rig.mod.twist = lerpf(rig.mod.twist, -0.35, dt * 2); rig.mod.lean_goal = Vector3(0.12, 0, -0.10); step_phase += 1.9 * dt; if step_phase > 1.9: step_phase = 0; on_step(2.4)
	var h := weapon_tip(); if Engine.get_physics_frames() % 4 == 0: Fx.sparks(Vector3(h.x, 7.05 + drag_y * 0.9, h.z), Vector3(0.2, 0.6, -1), 12)

func _begin() -> void:
	_undrag(); _take_hammer(); if has_meta("drag") and is_instance_valid(get_meta("drag")): get_meta("drag").queue_free()
	rig.stop(0.3); rig.mod.look_goal = Vector2.ZERO; rig.mod.lean_goal = Vector3.ZERO; rig.mod.twist = 0; rig.mod.off_grip_w = 1.0; eyes.light_energy = 3.0; rig.inst("molten", 0.16); if global_position.z < -324: global_position = Vector3(0, 7.05, -320)
	collision_layer = 4; brain = "fight"; remove_meta("hidden"); set_state("free"); cool = 1.4; Game.hud.boss(self); Game.hud.letterbox(false); Snd.set_mood("vorgan1", 1.0); velocity = Vector3.ZERO
	var c: CameraRig = Game.cam; c.cine = false; c.focus = c._want(); c.yaw = PI; c.pitch = 0.0; target.in_cine = false; target._end(); target.lock = self; Game.save_game()

# ---------------------------------------------------------------- fight
func _physics_process(rdt: float) -> void:
	t += rdt; if not is_instance_valid(Game.player): return
	if brain == "sleep":
		if Game.player.global_position.z > -262: rig.visible = false; return
		rig.visible = true; rig.act_t = fmod(rig.act_t + rdt * 0.35, rig.act_len); rig.rotation.y = yaw; animate(rdt); return
	if brain == "intro": if rig.act_name == "u/Sitting_Idle": rig.act_t = fmod(rig.act_t + rdt * 0.35, rig.act_len)
	if brain == "intro": animate(rdt); return
	if brain == "dying": return
	var dt := base_tick(rdt); cool -= dt; guard_cd -= dt; hurt_snd -= dt; _waves(rdt); _marks(rdt); if dead: return
	if target != Game.player: target = Game.player
	if target.dead: vel_h = vel_h.move_toward(Vector3.ZERO, dt * 5); if state == "free": rig.loco = rig.loco.lerp(Vector2.ZERO, dt * 2); integrate(rdt); animate(dt); return
	match state:
		"free": _think(dt)
		"act": _swing(dt)
		"charge": _charge(dt)
		"guard": rig.act_t = minf(rig.act_t + dt * 0.4, 0.2); face(to(target), dt, 1.6); vel_h = vel_h.move_toward(Vector3.ZERO, dt * 6); if state_t > 1.3: _free(); cool = 0.0
		"blocked": rig.act_t += dt * 0.7; if state_t > 0.35: _free(); cool = 0.0
		"stagger": rig.act_t = minf(rig.act_t + dt * 0.45, rig.act_len); vel_h = vel_h.move_toward(Vector3.ZERO, dt * 8); if state_t > state_len: _free(); cool = 0.7; super_armour = 5.0
		"erupt": _erupt(dt)
		"turn": _transform(dt)
	integrate(rdt); footsteps(rdt)
	if state in ["free", "guard"]: var d := target.center() - rig.bone_pos("Head"); rig.mod.look_goal = Vector2(clampf(angle_difference(yaw, atan2(d.x, d.z)), -0.9, 0.9), clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.3, 0.7))
	else: rig.mod.look_goal = Vector2.ZERO
	animate(dt); if molten: heat.light_energy = 3.4 + 0.6 * sin(t * 9.0) + 0.5 * sin(t * 23.0)

func _free() -> void: set_state("free"); rig.stop(0.35); rig.mod.feet_on = true; rig.mod.off_grip_w = 1.0; guarding = false; move = {}
func _think(dt: float) -> void:
	var d := to(target); var L := d.length(); var ang := angle_to_node(target); face(d, dt, 2.2 if phase == 1 else 3.0); rig.mod.feet_on = true
	if target.state == "use" and cool > 0.25 and randf() < 0.05: cool = 0.0       # punishes a drink taken in the open
	if guard_cd <= 0 and phase == 1 and L < 5.5 and target.state == "act" and ang < 0.8: guard_cd = randf_range(6, 11); if randf() < 0.6: set_state("guard"); guarding = true; rig.play("m/GuardParry", 0.16, 0.08); return
	if cool <= 0.0:
		if ang > 1.1 and L < 6.5: _start("back"); return                              # someone is behind the king
		if ang < 0.55:
			if L > 9.0 and randf() < (0.030 if phase == 1 else 0.022) and "charge" != (hist[-1] if hist else ""): _begin_charge(); return
			if phase == 2 and rage <= 0.0: rage = randf_range(13, 19); _begin_erupt(); return
			var k := _choose(L); if k != "": _start(k); return
	rage -= dt; var want := Vector3.ZERO; if L > 4.6: want = d.normalized() * (3.1 if phase == 1 else 4.0) * smoothstep(1.5, 0.6, ang)
	vel_h = vel_h.move_toward(want, dt * 5.0); var sp := vel_h.length(); var l := vel_h.rotated(Vector3.UP, -yaw); rig.loco = rig.loco.lerp(Vector2(l.x, l.z).normalized() * (0.5 if sp > 0.4 else 0.0), dt * 4.0); rig.loco_rate = clampf(sp / 4.8, 0.5, 0.95)

func _choose(L: float) -> String:
	var o := []; var tot := 0.0
	for k in ATK:
		var a: Dictionary = ATK[k]; if a.has("p2") and phase == 1: continue
		if L >= a.reach[0] and L <= a.reach[1]: var w := 1.0 / (1.0 + hist.count(k) * 1.8); o.append([k, w]); tot += w
	var r := randf() * tot; for x in o: r -= x[1]; if r <= 0: return x[0]
	return ""

func _start(k: String) -> void:
	hist.append(k); if hist.size() > 4: hist.pop_front()
	var a: Dictionary = ATK[k].duplicate(); a["rate"] = 1.0 if phase == 1 else 1.26; a["radius"] = 0.16; a["fire"] = phase == 2; begin_move(k, a, 0.28); set_meta("chained", false); if a.has("leap"): leap_v = Vector3.ZERO
	Snd.play3d("growl", center() + Vector3.UP * 2, 2, 0.5); if phase == 2: Snd.play3d("charge", center(), -2, 0.6)

func _swing(dt: float) -> void:
	var a := rig.act_t; var w0: float = move.win[0][0]; if a < w0 - 0.10: face(to(target), dt, (2.4 if phase == 1 else 3.2) if a < w0 * 0.75 else 0.8)
	var done := step_move(dt)
	if move.has("leap"):
		if a > 0.18 and a < 0.42:
			if leap_v == Vector3.ZERO: var d := to(target); leap_v = d.normalized() * maxf(0.0, d.length() - 4.2) / 0.62; velocity.y = 6.4; floor_snap_length = 0.0; Snd.play3d("slam", global_position, 0, 0.8); Fx.dust(global_position, 3.0, 14)
			vel_h = leap_v
		elif a >= 0.42: vel_h = Vector3.ZERO; floor_snap_length = 0.45; if not is_on_floor(): velocity.y = minf(velocity.y, -16)
	elif to(target).length() < 2.8: vel_h *= 0.1
	if rig.act_t > move.win[-1][1] + 0.16 and move.has("next") and not get_meta("chained"):
		set_meta("chained", true); if randf() < float(move.next[1]) * (1.0 if phase == 1 else 1.9) and dist() < 8.5: _start(move.next[0]); return
	if done: _free(); cool = randf_range(0.9, 1.7) if phase == 1 else randf_range(0.35, 0.9)

func on_swing() -> void: super.on_swing(); Snd.play3d("whoosh_heavy", weapon_tip(), 7, 0.55)
func on_slam() -> void:
	var p := weapon_tip(); p.y = 7.03; var big := 1.4 if phase == 1 else 1.7; Fx.impact_ground(p, Vector3.UP, big, "stone", phase == 2); Snd.play3d("shock", p, 3, 1.0); Fx.ring(p, 6.5, 0.45); Game.shake(0.75, p); Game.rumble(0.6, 1.0, 0.35); _near(p, 3.6 if phase == 1 else 4.2, 22.0)
	for o in get_tree().get_nodes_in_group("breakable"): if o.global_position.distance_to(p) < 3.6: o.smash((o.global_position - p).normalized() * 5 + Vector3.UP, p, 900)
	if phase == 2: FirePatch.make(get_parent(), p, 2.0, 7.0, self); if move.has("wave"): waves.append([p, 1.0, false, 0.0]); Fx.ring(p, 26.0, 2.0, Color(2.0, 0.6, 0.15, 0.95))

func _near(p: Vector3, r: float, dmg: float) -> void:   # ground shock around the hammer head
	var d := target.global_position - p; d.y = 0; if d.length() < r and not hit_ids.has(target) and target.is_on_floor(): hit_ids[target] = true; target.receive({by=self, dmg=dmg, poise=60.0, dir=(d.normalized() if d.length() > 0.1 else forward()), pos=target.center(), part="leg_l", heavy=true, kind="blast", power=3.5, knock=0.5, fire=phase == 2})

func _waves(dt: float) -> void:   # travelling shockwave: jump it or roll through it
	for w in waves.duplicate():
		w[1] += dt * 12.5; w[3] -= dt; if w[1] > 27: waves.erase(w); continue
		if w[3] <= 0: w[3] = 0.07; var n := 10; for i in n: if randf() < 0.55: var a := TAU * (i + randf()) / n; Fx.burst("fire", w[0] + Vector3(cos(a), 0.05, sin(a)) * w[1], Vector3.UP, 5, 0.7)
		var d: Vector3 = target.global_position - w[0]; var fl := Vector2(d.x, d.z).length()
		if not w[2] and absf(fl - w[1]) < 0.7 and d.y < 0.55: w[2] = true; target.receive({by=null, dmg=27.0, poise=60.0, dir=d.normalized(), pos=target.center(), part="leg_l", heavy=true, kind="blast", power=3.0, knock=0.6, fire=true})

# ---- armoured charge. Lead him into a pillar and the pillar wins.
func _begin_charge() -> void:
	hist.append("charge"); if hist.size() > 4: hist.pop_front()
	set_state("charge"); charge_t = 0.0; rig.stop(0.3); Snd.play3d("growl", center() + Vector3.UP * 2, 7, 0.4); Fx.dust(global_position, 2.0, 14)
func _charge(dt: float) -> void:
	if state_t < 1.15:
		face(to(target), dt, 2.6); vel_h = vel_h.move_toward(Vector3.ZERO, dt * 8); rig.mod.lean_goal = Vector3(0.38, 0, 0); rig.loco = rig.loco.lerp(Vector2.ZERO, dt * 5); return
	if charge_t == 0.0: Snd.play3d("roar", center(), 4, 0.9); charge_hit = false
	charge_t += dt; face(to(target), dt, 0.55 if charge_t < 0.9 else 0.1); vel_h = vel_h.move_toward(forward() * (10.5 if phase == 1 else 12.5), dt * 22); rig.loco = rig.loco.lerp(Vector2(0, 1.0), dt * 6); rig.loco_rate = 0.85; rig.mod.lean_goal = Vector3(0.42, 0, 0)
	var d := to(target); if not charge_hit and d.length() < 2.3 and d.normalized().dot(forward()) > 0.0:
		charge_hit = true; target.receive({by=self, dmg=36.0, poise=90.0, dir=(forward() + d.normalized() * 0.5).normalized(), pos=target.center(), part="torso", heavy=true, kind="blast", power=5.0, knock=1.0}); Game.shake(0.6)
	for o in get_tree().get_nodes_in_group("breakable"):
		var q: Vector3 = o.global_position - global_position; q.y = 0
		if q.length() < 2.9 and q.normalized().dot(forward()) > 0.1: o.smash(forward() * 7.0, o.global_position + Vector3.UP * 3, 900); Game.shake(0.9); _end_charge(); hp = maxf(1.0, hp - 60); crit_open = 3.0; set_state("stagger"); state_len = 3.0; rig.play("m/Parried", 0.15); Snd.play3d("roar", center(), 2, 1.1); return
	if is_on_wall() and charge_t > 0.25: Game.shake(0.8); Snd.play3d("shock", center(), 2, 1.2); Fx.dust(center() + forward() * 1.2, 3.0, 14); _end_charge(); set_state("stagger"); state_len = 1.7; rig.play("m/Hurt1", 0.15); return
	if charge_t > 1.9 or charge_t > 0.5 and d.dot(forward()) < -3.0: _end_charge(); _free(); cool = 0.55
func _end_charge() -> void: rig.mod.lean_goal = Vector3.ZERO; vel_h = Vector3.ZERO; charge_t = 0.0

# ---- eruptions: he plants the hammer and the court answers
func _begin_erupt() -> void: set_state("erupt"); rig.play("m/HeavyRelease", 0.3); vel_h = Vector3.ZERO; set_meta("n", 0); set_meta("nt", 0.0); Snd.play3d("charge", center(), 6, 0.45)
func _erupt(dt: float) -> void:
	var a := rig.act_t; rig.act_t = minf(a + dt * (0.22 if a < 0.36 else 0.9 if a < 0.56 else 0.0), 0.60); vel_h = Vector3.ZERO; if a < 0.3: face(to(target), dt, 1.5)
	if a < 0.52 and rig.act_t >= 0.52: var p := weapon_tip(); p.y = 7.03; Fx.impact_ground(p, Vector3.UP, 1.8, "stone", true); Snd.play3d("molten", p, 6); Game.shake(0.8, p); say_("vorgan_06")
	if a >= 0.56:
		set_meta("nt", float(get_meta("nt")) - dt); var n: int = get_meta("n")
		if float(get_meta("nt")) <= 0 and n < 7: set_meta("n", n + 1); set_meta("nt", 0.36); var lead := target.global_position + target.vel_h * 0.55; if n % 3 == 2: lead += Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)); _mark(Vector3(lead.x, 7.04, lead.z))
		if n >= 7 and float(get_meta("nt")) < -0.7: _free(); cool = 1.3
func _mark(p: Vector3) -> void: var d := Fx.decal("crack", p, Vector3.UP, 4.4, 6.0, 5.0); marks.append([p, 0.95, d]); Fx.burst("embers", p, Vector3.UP, 14); Snd.play3d("ignite", p, -4, 0.7)
func _marks(dt: float) -> void:
	for m in marks.duplicate():
		m[1] -= dt; if m[1] > 0: continue
		marks.erase(m); var p: Vector3 = m[0]; Fx.burst("fire", p, Vector3.UP, -1, 1.7); Fx.burst("fire", p + Vector3.UP * 1.2, Vector3.UP, -1, 1.4); Fx.burst("embers", p, Vector3.UP, -1, 1.6); Fx.burst("chips", p, Vector3.UP, 12, 1.3); Fx.flash(p + Vector3.UP, Color(1, 0.45, 0.15), 8, 10, 0.4); Snd.play3d("molten", p, 1, 1.3); Game.shake(0.3, p)
		var d := target.global_position - p; if Vector2(d.x, d.z).length() < 2.0 and d.y < 2.0: target.receive({by=null, dmg=30.0, poise=70.0, dir=(d.normalized() + Vector3.UP * 0.4).normalized(), pos=target.center(), part="torso", heavy=true, kind="fire", power=3.0, knock=0.7, fire=true})

# ---------------------------------------------------------------- being hurt
func on_block(h: Dictionary) -> String:
	Fx.sparks(h.pos, -h.dir, 26); Fx.star(h.pos, 0.8); Snd.play3d("clang", h.pos, 3, 0.6); poise -= h.poise * 0.5; hp -= h.dmg * 0.12; rig.mod.flinch(h.dir, 0.05); set_state("blocked"); return "block"
func parried() -> void: pass
func receive(h: Dictionary) -> String:
	if brain != "fight" or state == "turn": return "none"
	h["knock"] = 0.0; if state in ["act", "charge", "erupt"]: h.poise *= 0.65
	var o := super.receive(h); push_vel = Vector3.ZERO
	if o == "hit" and not dead: if phase == 1 and hp < max_hp * 0.56: hp = maxf(hp, max_hp * 0.54); _begin_turn()
	return o
func stagger(_h: Dictionary) -> void:
	tracing = false; vel_h = Vector3.ZERO; if state == "charge": _end_charge()
	set_state("stagger"); state_len = 3.4; crit_open = 3.4; rig.play("m/Parried", 0.2); rig.mod.off_grip_w = 0.0; Snd.play3d("roar", center(), 3, 1.15); Game.shake(0.4); Fx.dust(global_position, 3, 14)

# ---- the armour breaks
func _begin_turn() -> void:
	tracing = false; end_all(); set_state("turn"); vel_h = Vector3.ZERO; rig.play("m/Parried", 0.25); rig.mod.off_grip_w = 0.0; Snd.play3d("roar", center(), 6, 0.7); Game.slowmo(0.4, 0.5); Snd.set_mood("", 0.6); rig.mod.lean_goal = Vector3.ZERO
func end_all() -> void: charge_t = 0.0; rig.mod.lean_goal = Vector3.ZERO; guarding = false
func _transform(dt: float) -> void:
	rig.act_t = minf(rig.act_t + dt * 0.40, rig.act_len - 0.05); face(to(target), dt, 0.8); var k := state_t; var m := clampf(k / 3.2, 0, 1); rig.inst("molten", lerpf(0.16, 1.0, m * m)); heat.light_energy = m * 4.0; if Engine.get_physics_frames() % 6 == 0: Game.shake(0.06 + 0.10 * m)
	if k > 1.0 and not has_meta("v3"): set_meta("v3", 1); say_("vorgan_03")
	if k > 3.2 and not molten:
		molten = true; phase = 2; defence = 0.06; max_poise = 260; poise = max_poise; embers.emitting = true; _shed(); Fx.ring(global_position, 13, 0.7, Color(2.4, 0.8, 0.2, 0.9)); for i in 3: Fx.burst("fire", center() + Vector3(randf_range(-1, 1), i * 0.8, randf_range(-1, 1)), Vector3.UP, -1, 2.4)
		Fx.flash(center() + Vector3.UP, Color(1, 0.5, 0.2), 14, 26, 1.2); Snd.play3d("molten", center(), 8, 0.8); Snd.play3d("shock", center(), 6); Snd.set_mood("vorgan2", 0.4); Game.shake(1.0); Game.rumble(1, 1, 0.6); var d := to(target); if d.length() < 5.5: target.receive({by=null, dmg=14.0, poise=80.0, dir=d.normalized(), pos=target.center(), part="torso", heavy=true, kind="blast", power=4.0, knock=0.8, fire=true})
		for i in 5: var a := TAU * i / 5.0 + 0.4; FirePatch.make(get_parent(), global_position + Vector3(cos(a), 0, sin(a)) * 8.5, 1.7, 14.0, self)
	if k > 4.6: _free(); cool = 0.3; rage = 6.0
func _shed() -> void:   # pauldrons burst off as real bodies
	for m in rig.meshes.duplicate():
		if not str(m.name).begins_with("Pauldron"): continue
		var left: bool = str(m.name).ends_with("L"); var at := rig.bone_pos("LeftUpperArm" if left else "RightUpperArm"); m.visible = false; rig.meshes.erase(m)
		var body := RigidBody3D.new(); body.mass = 60; body.collision_layer = 16; body.collision_mask = 1 | 8; var c := MeshInstance3D.new(); c.mesh = _bake(m); c.material_override = Mats.get_mat("iron", "vorgan"); var bb := c.mesh.get_aabb(); c.position = -bb.get_center() * 2.75; c.scale = Vector3.ONE * 2.75; body.add_child(c); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = bb.size * 2.75 * 0.8; cs.shape = bx; body.add_child(cs); get_parent().add_child(body); body.global_position = at + Vector3.UP * 0.3; var o := forward().cross(Vector3.UP) * (-1.0 if left else 1.0); body.linear_velocity = o * 6.0 + Vector3.UP * 5.0; body.angular_velocity = Vector3(randf_range(-5, 5), randf_range(-3, 3), randf_range(-5, 5)); Fx.clatter(body, "clang", 4); Fx.sparks(at, o, 26)
func _bake(m: MeshInstance3D) -> ArrayMesh:
	var a := ArrayMesh.new(); for i in m.mesh.get_surface_count(): var s := m.mesh.surface_get_arrays(i); s[Mesh.ARRAY_BONES] = null; s[Mesh.ARRAY_WEIGHTS] = null; a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s)
	return a

# ---------------------------------------------------------------- the end of a king
func die(_h: Dictionary) -> void:
	if dead: return
	dead = true; hp = 0; brain = "dying"; tracing = false; end_all(); waves.clear(); marks.clear(); collision_layer = 0; Game.world.vorgan_dead(); for f in FirePatch.live: if is_instance_valid(f): f.life = minf(f.life, 0.7)
	Game.slowmo(0.22, 1.3); Snd.set_mood("", 0.8); Snd.play3d("roar", center(), 7, 0.62); rig.mod.off_grip_w = 0.0; rig.mod.feet_on = false; vel_h = Vector3.ZERO; rig.play("m/Parried", 0.3); var p := target; p.lock = null; died.emit(self); _finale(p)

func _finale(p: Player) -> void:
	var T := 0.0; var said := false; var fell := false; var ash := false; Game.hud.letterbox(true); p.invuln = true; var c: CameraRig = Game.cam; await get_tree().create_timer(0.5).timeout; p.in_cine = true; p.vel_h = Vector3.ZERO; c.cine = true; var side := (p.global_position - global_position); side.y = 0; side = side.normalized().rotated(Vector3.UP, 0.55)
	while T < 11.5:
		var dt := get_physics_process_delta_time(); await get_tree().physics_frame; if not is_inside_tree(): return
		T += dt; t += dt; var k := clampf(T / 11.0, 0, 1); _shot(c, global_position + side * (8.6 - 2.4 * k) + Vector3.UP * (1.5 + 1.0 * k), global_position + Vector3.UP * lerpf(3.4, 1.5, smoothstep(2.4, 4.6, T)), 50)
		if T < 2.6: rig.act_t = minf(rig.act_t + dt * 0.35, rig.act_len - 0.02); rig.inst("molten", 1.0 + 0.5 * sin(T * 14))
		elif not fell: fell = true; rig.play("u/Death01", 0.5, 0.1); Snd.play3d("clang", weapon_tip(), 5, 0.4)
		else: rig.act_t = minf(rig.act_t + dt * 0.55, rig.act_len - 0.02)
		if fell and T > 4.2 and not has_meta("thud"): set_meta("thud", 1); Fx.impact_ground(global_position + forward() * 1.0, Vector3.UP, 1.6, "stone"); Snd.play3d("shock", global_position, 5, 0.8); Game.shake(0.9)
		if T > 5.0 and not said: said = true; say_("vorgan_05")
		if T > 7.4 and not ash: ash = true; Snd.play("bell", -3, 0.55); Snd.play3d("ignite", center(), 4, 0.5)
		if ash: var q := clampf((T - 7.4) / 3.6, 0, 1); rig.inst("dissolve", q); heat.light_energy = 5.0 * (1.0 - q); eyes.light_energy = 3.0 * (1.0 - q); if Engine.get_physics_frames() % 5 == 0: Fx.burst("embers", rig.bone_pos(["Hips", "Chest", "Head", "LeftUpperLeg", "RightUpperLeg"].pick_random()), Vector3.UP, 20, 1.6)
		else: heat.light_energy = 4.0 + 2.0 * sin(T * 11)
		animate(dt)
	embers.emitting = false; rig.visible = false; Game.hud.letterbox(false); c.cine = false; c.focus = c._want(); p.in_cine = false; p.invuln = false
	var at := global_position; Pickup.drop(get_parent(), at + Vector3(0.9, 0.5, 0), "weapon", "tyrant_hammer"); Pickup.drop(get_parent(), at + Vector3(-0.9, 0.5, 0.4), "armour", "tyrant"); Pickup.drop(get_parent(), at + Vector3(0, 0.5, 1.1), "iron", "", 3); Game.add_ash(1200)
	Snd.set_mood("victory", 0.3); Game.hud.banner("THE IRON TYRANT HAS FALLEN", "The throne of iron is empty", 7.0); Snd.voice("nar_win", null, 5.0); await get_tree().create_timer(24).timeout; if is_inside_tree(): Game.world.fight = ""; Snd.mood = "?"; Game.hud.ending(); queue_free()
