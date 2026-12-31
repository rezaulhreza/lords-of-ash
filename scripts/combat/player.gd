class_name Player
extends Fighter
## The knight. Every action is an animation state on the rig's clock; inputs are buffered and taken at the first legal moment.

signal hud_changed
signal prompt(text: String)

const WALK := 1.75
const RUN := 4.5
const SPRINT := 6.4
var stam := 100.0
var mana := 60.0
var stam_wait := 0.0
var buf := ""
var buf_t := 0.0
var combo := 0
var heavy_combo := 0
var sprinting := false
var sprint_t := 0.0
var dodge_t := -1.0
var crouch := false
var crouch_w := 0.0
var lock: Fighter
var lock_wait := 0.0
var charge := 0.0
var air_t := 0.0
var jump_cool := 0.0
var coyote := 0.0
var roll_dir := Vector3.ZERO
var ladder: Node3D
var near: Node3D
var vault_from := Vector3.ZERO
var vault_to := Vector3.ZERO
var use_id := ""
var drank := false
var parry_hold := false
var riposte: Fighter
var cape: Cape
var in_cine := false
var two_hand := false
var noise := 0.0            # how loudly the knight moves; enemies listen for this
var low_t := 0.0
var safe_pos := Vector3.ZERO
var stick_free := true
var input_dir := Vector3.ZERO
var bot := {}               # scripted input for automated runs: move vector plus held actions
var bot_prev := {}

func _init() -> void: team = 0; title = "Knight"; turn_rate = 11.0

func _ready() -> void:
	build("knight", 1.0, 0.33, 1.80); add_to_group("player"); Game.player = self
	cape = Cape.new(); cape.rig = rig; add_child(cape); refit(true)

## Applies whatever is equipped: models, weight, defence and stat-driven maximums.
func refit(full := false) -> void:
	arm_with(Game.data.weapon); if rig.weapon: weapon = weapon.duplicate(); weapon.dmg = Game.weapon_damage(weapon_id)
	two_hand = Game.data.shield == "none" or weapon.stance == "heavy"
	if shield_node and is_instance_valid(shield_node): shield_node.get_parent().queue_free(); shield_node = null; rig.offhand = null
	if not two_hand: shield_node = Items.kite(); rig.equip_shield(shield_node)
	elif weapon.stance == "light": rig.set_stance("heavy"); rig.mod.off_grip = [rig.weapon, -0.12, -0.10]; rig.mod.off_grip_w = 1.0; weapon.dmg *= 1.16; weapon.poise *= 1.2
	var ar: Dictionary = Items.ARMOUR[Game.data.armour]; defence = ar.def; fire_def = ar.fire; max_poise = ar.poise; poise = max_poise; rig.wear(ar.theme)
	max_hp = Game.max_hp()
	if full: hp = max_hp; stam = Game.max_stam(); mana = Game.max_mana()
	hp = minf(hp, max_hp); rig.inst("blood", blood); hud_changed.emit()

# ---------------------------------------------------------------- input
func held(a: String) -> bool: return bot.get(a, false) if Game.auto else Input.is_action_pressed(a)
func pressed(a: String) -> bool: return (bot.get(a, false) and not bot_prev.get(a, false)) if Game.auto else Input.is_action_just_pressed(a)
func released(a: String) -> bool: return (not bot.get(a, false) and bot_prev.get(a, false)) if Game.auto else Input.is_action_just_released(a)

func read_input(dt: float) -> void:
	buf_t -= dt; if buf_t <= 0: buf = ""
	if in_cine or Game.hud and Game.hud.blocking(): input_dir = Vector3.ZERO; dodge_t = -1; buf = ""; guarding = false; return
	var v: Vector2 = bot.get("move", Vector2.ZERO) if Game.auto else Game.stick("left", "right", "fwd", "back"); if v.length() > 1.0: v = v.normalized()
	var cy: float = Game.cam.yaw if is_instance_valid(Game.cam) else 0.0; input_dir = Vector3(-v.x, 0, -v.y).rotated(Vector3.UP, cy)
	if bot.has("dir"): input_dir = bot.dir
	for a in ["light", "heavy", "skill", "jump", "use", "magic"]: if pressed(a): buf = a; buf_t = 0.32
	# circle: tap to dodge, hold to sprint. Separate keys on the keyboard dodge at once.
	var shared: bool = Game.pad and str(Game.bind_of("dodge")[1]) == str(Game.bind_of("sprint")[1]) and not Game.auto
	if pressed("dodge"):
		if shared and input_dir.length() > 0.2: dodge_t = 0.0
		else: buf = "dodge"; buf_t = 0.30
	if dodge_t >= 0.0:
		dodge_t += dt
		if released("dodge"): if dodge_t < 0.24: buf = "dodge"; buf_t = 0.30
		if released("dodge") or dodge_t > 0.24: dodge_t = -1.0
	sprinting = held("sprint") and input_dir.length() > 0.55 and (not shared or dodge_t < 0.0) and stam > 0.0 and not guarding
	if pressed("lock"): toggle_lock()
	if pressed("crouch") and state == "free": crouch = not crouch
	if pressed("offhand") and state == "free" and weapon.stance != "heavy": Game.data.shield = "none" if Game.data.shield == "kite" else "kite"; Snd.play("clack"); rig.play("m/GadgetChange_back", 0.1); set_state("busy"); state_len = 0.45; refit()
	if pressed("next_weapon") and state == "free" and Game.data.weapons.size() > 1: var w: Array = Game.data.weapons; Game.data.weapon = w[(w.find(weapon_id) + 1) % w.size()]; Snd.play3d("clack", center()); rig.play("m/WeaponChange_hip", 0.1); set_state("busy"); state_len = 0.5; refit(); Game.say(Items.WEAPONS[weapon_id].name)
	if pressed("next_item"): cycle_item()
	if pressed("interact") and near and state == "free" and is_on_floor(): var n := near; near = null; n.use(self)

func cycle_item() -> void:
	var l := []; for k in Items.CONSUMABLES: if Game.data["items"].get(k, 0) > 0 or k == "flask": l.append(k)
	Game.data.item = l[(l.find(Game.data.item) + 1) % l.size()]; Snd.play("click"); hud_changed.emit()

# ---------------------------------------------------------------- lock-on
func candidates() -> Array:
	var o := []; var c: Camera3D = get_viewport().get_camera_3d()
	for f: Fighter in get_tree().get_nodes_in_group("fighters"):
		if f == self or f.team == team or f.dead or not f.visible or f.has_meta("hidden"): continue
		var d := f.global_position.distance_to(global_position); if d > 20.0 + f.size * 5.0: continue
		var p := f.center(); if not c.is_position_in_frustum(p): continue
		var q := PhysicsRayQueryParameters3D.create(c.global_position, p, 1); if get_world_3d().direct_space_state.intersect_ray(q): continue
		var s := c.unproject_position(p); var v := get_viewport().get_visible_rect().size; o.append([f, (s - v * 0.5).length() / v.y * 14.0 + d * 0.55, s.x])
	o.sort_custom(func(a, b): return a[1] < b[1]); return o
func toggle_lock() -> void:
	if lock: lock = null; return
	var c := candidates(); if not c.is_empty(): lock = c[0][0]; Snd.play("click", -4)
	else: Game.cam.recentre(yaw)
func switch_lock(side: float) -> void:
	var me: Camera3D = get_viewport().get_camera_3d(); var x := me.unproject_position(lock.center()).x; var best: Fighter; var bd := 1e9
	for c in candidates(): if c[0] != lock and signf(c[2] - x) == signf(side) and absf(c[2] - x) < bd: bd = absf(c[2] - x); best = c[0]
	if best: lock = best

# ---------------------------------------------------------------- main loop
func _physics_process(rdt: float) -> void:
	var dt := base_tick(rdt); read_input(rdt); RenderingServer.global_shader_parameter_set("player_pos", global_position)
	if dead: rag.drive(rdt); animate(rdt); bot_prev = bot.duplicate(); return
	lock_wait -= rdt; stam_wait -= dt; jump_cool -= dt; noise = move_toward(noise, 0.0, dt * 3.0)
	if lock and (lock.dead or not is_instance_valid(lock) or lock.global_position.distance_to(global_position) > 26.0 + lock.size * 6.0):
		var was := lock; lock = null; if was.dead: var c := candidates().filter(func(x): return x[0].global_position.distance_to(global_position) < 11.0); if not c.is_empty(): lock = c[0][0]
	var regen := 0.0 if stam_wait > 0 or sprinting and state == "free" else (15.0 if guarding else 42.0) * (1.0 if Game.load_ratio() < 0.7 else 0.78); stam = minf(Game.max_stam(), stam + regen * dt)
	match state:
		"free": _free(dt)
		"act": _act(dt)
		"charge": _charge(dt)
		"roll": _roll(dt)
		"parry": _parry(dt)
		"use": _use(dt)
		"cast": _cast(dt)
		"ladder": _ladder(dt)
		"vault": _vault(dt)
		"land": rig.act_t += dt * 1.4; vel_h = vel_h.move_toward(Vector3.ZERO, dt * 14); if state_t > 0.62 or (state_t > 0.3 and buf == "dodge"): _end()
		"stagger": rig.act_t += dt; vel_h = vel_h.move_toward(Vector3.ZERO, dt * 12); if state_t > state_len or (state_t > 0.34 and buf == "dodge" and stam > 0): _end()
		"blocked": rig.act_t += dt * 1.2; vel_h = vel_h.move_toward(Vector3.ZERO, dt * 12); if state_t > 0.26: _end()
		"busy": rig.act_t += dt * float(get_meta("rate", 1.0)); vel_h = vel_h.move_toward(Vector3.ZERO, dt * 16); if state_t > state_len: remove_meta("rate"); _end()
		"crit": _crit(dt)
		"down": _down(rdt)
		"rise": rig.act_t += dt * 1.55; vel_h = Vector3.ZERO; invuln = state_t < 0.8; if rig.act_t > rig.act_len - 0.12: invuln = false; _end()
		"sit": vel_h = Vector3.ZERO; rig.act_t = minf(rig.act_t + dt, rig.act_len * 0.5 + 0.10 * sin(state_t * 0.9))   # the clip stands up again at its end: stay down and breathe
		"cine": pass
	crouch_w = move_toward(crouch_w, 1.0 if crouch and state == "free" else 0.0, dt * 5.0); rig.tree.set("parameters/cr/blend_amount", smoothstep(0, 1, crouch_w))
	var cs: CapsuleShape3D = shape.shape; cs.height = lerpf(1.80, 1.25, crouch_w); shape.position.y = cs.height * 0.5 + 0.02
	if state not in ["ladder", "vault"]: integrate(rdt)
	else: rig.rotation.y = yaw
	_fall(dt); footsteps(rdt); _look(); animate(dt)
	if state == "down": rag.drive(rdt)
	if hp < max_hp * 0.28:
		low_t -= rdt; if low_t <= 0: low_t = 0.95; Snd.play("heart", -5); Game.rumble(0.28, 0.0, 0.10)
	if is_on_floor() and state == "free" and Fx.ground(global_position + Vector3.UP * 0.3, 0.7): safe_pos = global_position
	blood = maxf(0.0, blood - dt * 0.004); bot_prev = bot.duplicate()

func _end() -> void: set_state("free"); rig.stop(0.18); rig.mod.feet_on = true; parry_open = false; invuln = false; super_armour = 0.0

func _look() -> void:
	var g := Vector2.ZERO
	if lock and state in ["free", "blocked"]:
		var d := lock.center() - center(); g.x = clampf(angle_difference(yaw, atan2(d.x, d.z)), -1.0, 1.0); g.y = clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.8, 0.5)
	rig.mod.look_goal = g

func spend(n: float) -> void: stam -= n; stam_wait = 0.55 if stam > 0 else 1.05; stam = maxf(stam, -18.0)

func _free(dt: float) -> void:
	rig.mod.feet_on = is_on_floor() and vel_h.length() < 5.2
	guarding = held("block") and is_on_floor() and stam > -10.0; rig.mod.ease = 0.22 if guarding else 0.0; rig.guard_goal = 1.0 if guarding and not two_hand else 0.0
	if guarding: crouch = false
	if guarding and two_hand and rig.act_goal <= 0.0: rig.play("m/GuardParry", 0.14, 0.12)
	if guarding and two_hand: rig.act_t = 0.14
	elif two_hand and rig.act_name == "m/GuardParry" and rig.act_goal > 0.0: rig.stop(0.15)
	if _take_input(): return
	var m := input_dir.length(); var strafe: bool = lock != null and not sprinting; var heavy := clampf(1.12 - 0.22 * maxf(0.0, Game.load_ratio() - 0.35), 0.72, 1.06)
	var top := 0.0
	if m > 0.05: top = SPRINT if sprinting else lerpf(WALK, RUN, smoothstep(0.35, 0.85, m)) if m > 0.35 else WALK * clampf(m / 0.35, 0.4, 1.0)
	if guarding: top = minf(top, 1.95)
	if crouch: top = minf(top, 1.7); if sprinting: crouch = false
	if strafe: top = minf(top, 3.7)
	top *= heavy; if weapon.stance == "heavy": top *= 0.94
	if sprinting and is_on_floor(): spend_soft(13.0 * dt); sprint_t += dt; crouch = false
	else: sprint_t = maxf(0, sprint_t - dt * 3)
	var want := input_dir.normalized() * top if m > 0.05 else Vector3.ZERO; var acc := (22.0 if want.length() > vel_h.length() else 26.0) if is_on_floor() else 5.0; vel_h = vel_h.move_toward(want, acc * dt)
	if strafe: face(to(lock), dt, 9.0)
	elif m > 0.05: face(input_dir, dt, 12.0 if vel_h.length() < 5.0 else 7.0)
	else: rig.mod.lean_goal.z = 0.0
	rig.mod.lean_goal.x = clampf((want.length() - vel_h.length()) * 0.03, -0.10, 0.12)
	var l := vel_h.rotated(Vector3.UP, -yaw); var sp := l.length(); var k := 0.0
	if sp > 0.05: k = sp / WALK * 0.5 if sp < WALK else 0.5 + (sp - WALK) / (RUN - WALK) * 0.5 if sp < RUN else 1.0 + (sp - RUN) / (SPRINT - RUN) * 0.6
	var dir := Vector2(l.x, l.z).normalized() if sp > 0.05 else Vector2.ZERO; rig.loco = rig.loco.lerp(dir * k, minf(1.0, dt * 12.0)); rig.loco_rate = clampf(sp / maxf(0.4, _nominal(k)), 0.75, 1.3) if sp > 0.3 else 1.0
	noise = maxf(noise, sp * (0.35 if crouch else 1.0)); if state == "free" and rig.act_goal > 0.0 and not guarding and is_on_floor() and air_t <= 0: rig.stop(0.12)
	if m > 0.6 and is_on_floor() and vel_h.length() > 2.6 and not strafe: _try_vault()

func spend_soft(n: float) -> void: stam = maxf(0.0, stam - n); stam_wait = 0.35
func _nominal(k: float) -> float: return WALK * k / 0.5 if k < 0.5 else lerpf(WALK, RUN, (k - 0.5) / 0.5) if k < 1.0 else lerpf(RUN, SPRINT, (k - 1.0) / 0.6)

func _take_input() -> bool:
	if buf == "": return false
	var a := buf
	if not is_on_floor():
		if a in ["light", "heavy"] and air_t > 0.08: buf = ""; attack("jump"); return true
		return false
	if a in ["dodge", "light", "heavy", "jump"] and stam <= 0.0: return false
	buf = ""
	match a:
		"dodge": dodge()
		"jump": jump()
		"light":
			if not try_crit(): attack("bash" if guarding and not two_hand else "run" if sprint_t > 0.35 and vel_h.length() > 5.0 else "light")
		"heavy": if not try_crit(): start_charge()
		"skill": start_parry()
		"use": start_use()
		"magic": start_cast()
	return true

# ---------------------------------------------------------------- attacks
func aim_dir() -> Vector3:
	if lock: return to(lock)
	if input_dir.length() > 0.2: return input_dir
	return forward()

func soft_target() -> void:   # gentle help without lock-on: turn to an enemy already close and in front
	if lock: return
	var b: Fighter; var bd := 3.4
	for f: Fighter in get_tree().get_nodes_in_group("fighters"):
		if f.team == team or f.dead: continue
		var d := to(f); var dir := aim_dir(); if d.length() < bd + f.size and absf(angle_difference(atan2(dir.x, dir.z), atan2(d.x, d.z))) < 0.75: bd = d.length(); b = f
	if b: yaw = lerp_angle(yaw, atan2(to(b).x, to(b).z), 0.6)

func attack(kind: String) -> void:
	var s: String = weapon.set; var id := ""
	match kind:
		"light":
			var l := input_dir.rotated(Vector3.UP, -yaw)
			if s == "sword" and lock and input_dir.length() > 0.6 and combo == 0 and absf(l.x) > 0.75: id = "sword_side"
			elif s == "sword" and lock and input_dir.length() > 0.6 and combo == 0 and l.z > 0.8: id = "sword_stab"
			else: id = "%s_l%d" % [s, combo % 3 + 1]
			combo += 1
		"heavy": id = "%s_h%d" % [s, heavy_combo % 2 + 1]; heavy_combo += 1; combo = 0
		"charged": id = s + "_charge"; combo = 0
		"run": id = s + "_run"; combo = 1
		"jump": id = s + "_jump"
		"bash": id = "bash"
		"skill": id = "skill" if s == "sword" else "skill_great"
	var mv: Dictionary = Items.MOVES[id].duplicate()
	if s == "sword" and two_hand: mv.dmg *= 1.08
	spend(weapon.stam * mv.get("stam", 1.0)); guarding = false; rig.guard_goal = 0.0; crouch = false; noise = 5.0
	var d := aim_dir(); if d.length() > 0.1 and kind != "jump": yaw = lerp_angle(yaw, atan2(d.x, d.z), 0.75)
	soft_target(); begin_move(id, mv, 0.10 if state != "act" else 0.12); if mv.get("heavy", false): super_armour = 0.0; poise = max_poise * 1.5

func _act(dt: float) -> void:
	if move.get("air", false):
		rig.act_t = minf(rig.act_t + dt * (1.0 if rig.act_t < 0.2 or is_on_floor() or velocity.y < -1.0 else 0.25), rig.act_len); var a := rig.act_t; tracing = a > 0.18
		if tracing: if prev_tip == Vector3.ZERO or not get_meta("air_on", false): _seg(true); set_meta("air_on", true); on_swing()
		if tracing: _sweep()
		if is_on_floor() and a > 0.22: tracing = false; set_meta("air_on", false); on_slam(); rig.play("m/LandHard", 0.08, 0.35); set_state("land"); vel_h *= 0.2
		return
	var tr := clampf(1.0 - absf(rig.act_t - move.win[0][0]) * 0.8, 0.2, 1.0) if rig.act_t < move.win[0][0] else 0.0
	if tr > 0.0: var d := aim_dir(); if lock or input_dir.length() > 0.3: face(d, dt, 5.0 * tr)
	var done := step_move(dt)
	if lock and to(lock).length() < 0.85 + lock.size * 0.45: vel_h *= 0.15   # do not walk through the target
	if rig.act_t >= move.cancel:
		if buf == "dodge" and stam > 0: buf = ""; dodge(); return
		if buf == "light" and stam > 0: buf = ""; attack("light"); return
		if buf == "heavy" and stam > 0: buf = ""; start_charge(); return
		if buf in ["skill", "jump", "use", "magic"]: set_state("free"); if _take_input(): return
		if held("block") and rig.act_t > move.cancel + 0.05: _end(); combo = 0; return
		if input_dir.length() > 0.5 and rig.act_t > move.cancel + 0.14: _end(); combo = 0; heavy_combo = 0; return
	if done: _end(); combo = 0; heavy_combo = 0

func start_charge() -> void:
	set_state("charge"); charge = 0.0; guarding = false; rig.guard_goal = 0.0; crouch = false; rig.play("m/SlashCharge" if weapon.stance == "light" else "m/HeavyCharge", 0.12); rig.mod.feet_on = true; Snd.play3d("cloth", center(), 0)
func _charge(dt: float) -> void:
	rig.act_t = fmod(rig.act_t + dt * 0.6, rig.act_len); vel_h = vel_h.move_toward(input_dir * 0.7, dt * 14.0); face(aim_dir(), dt, 5.0); charge += dt
	if charge > 0.2 and charge - dt <= 0.2 and held("heavy"): Snd.play3d("charge", center(), -6)
	if charge >= 0.95 and charge - dt < 0.95: Fx.flash(weapon_tip(), Color(1, 0.8, 0.5), 3.0, 4.0, 0.25); Snd.play3d("ting", weapon_tip(), -6); Game.rumble(0.5, 0.2, 0.12)
	if buf == "dodge" and stam > 0: buf = ""; dodge(); return
	if not held("heavy") or charge > 1.7: attack("charged" if charge >= 0.95 else "heavy")

func on_slam() -> void:
	super.on_slam(); var p := weapon_tip()
	if move.get("fire", false) or move_id.ends_with("_charge") and fire_edge > 0:
		var quake: bool = weapon.skill == "quake"; Fx.ring(p, 4.6 if quake else 3.0, 0.5, Color(1.6, 0.6, 0.2, 0.8)); Fx.impact_ground(p, Vector3.UP, 1.3, surface, true); Game.shake(0.45, p); area(p, 4.2 if quake else 2.8, weapon.dmg * 0.9, 60.0, true)

func area(p: Vector3, r: float, dmg: float, ps: float, fire := false) -> void:
	for f: Fighter in get_tree().get_nodes_in_group("fighters"):
		if f.team == team or f.dead or hit_ids.has(f): continue
		var d := f.global_position - p; if absf(d.y) < 2.0 and Vector2(d.x, d.z).length() < r + f.size * 0.4: hit_ids[f] = true; var h := {by=self, dmg=dmg, poise=ps, dir=(d.normalized() + Vector3.UP * 0.2).normalized(), pos=f.center(), part="torso", heavy=true, kind="fire" if fire else "blast", fire=fire, power=3.0}; f.receive(h)
	for o in get_tree().get_nodes_in_group("breakable"): if o.global_position.distance_to(p) < r: o.smash((o.global_position - p).normalized() * 5.0 + Vector3.UP * 2, p, 200.0)

func on_hit_result(f: Fighter, hit: Dictionary, out: String) -> void:
	super.on_hit_result(f, hit, out)
	match out:
		"hit": Game.shake(0.16 if hit.heavy else 0.09); Game.rumble(0.3, 0.7 if hit.heavy else 0.4, 0.12); mana = minf(Game.max_mana(), mana + 2.5); if f.dead: Game.slowmo(0.35, 0.16)
		"block": Game.shake(0.10); Game.rumble(0.5, 0.2, 0.1)

# ---------------------------------------------------------------- criticals
func try_crit() -> bool:
	for f: Fighter in get_tree().get_nodes_in_group("fighters"):
		if f.team == team or f.dead or f.size > 1.6 or f.state in ["down", "rise"]: continue
		var d := to(f).length(); if d > 2.1 or absf(angle_difference(yaw, atan2(to(f).x, to(f).z))) > 1.0: continue
		var back: bool = absf(angle_difference(f.yaw, yaw)) < 0.75 and f.has_method("unaware") and f.unaware()
		if f.crit_open > 0.0 or back:
			riposte = f; set_state("crit"); hit_ids.clear(); f.crit_open = 0.0; f.tracing = false; invuln = true; spend(8); rig.play("m/Stab1" if weapon.stance == "light" else "m/HeavyRelease", 0.10, 0.10 if weapon.stance == "light" else 0.0); f.set_state("held"); f.vel_h = Vector3.ZERO; f.rig.play("m/HurtIdle", 0.15); rig.mod.feet_on = true; return true
	return false

func _crit(dt: float) -> void:
	var light: bool = weapon.stance == "light"; var hit := 0.50 if light else 0.50; var a := rig.act_t; var sp := 1.0
	if light: sp = 0.75 if a < 0.40 else (0.0 if state_t < 1.15 else 1.1) if a > hit else 1.5
	else: sp = 0.5 if a < 0.3 else 1.0
	rig.act_t = minf(a + dt * sp, rig.act_len); var ok := is_instance_valid(riposte) and not riposte.dead
	if is_instance_valid(riposte):
		var d := to(riposte); yaw = lerp_angle(yaw, atan2(d.x, d.z), minf(1.0, dt * 14.0)); var gap := 1.02 if light else 1.35; vel_h = d.normalized() * clampf((d.length() - gap) * 9.0, -3.0, 6.0) if state_t < 0.9 else Vector3.ZERO
	else: vel_h = Vector3.ZERO
	if ok and a < hit and rig.act_t >= hit and not hit_ids.has(riposte):
		hit_ids[riposte] = true; var p := riposte.center() + Vector3.UP * 0.12; var h := {by=self, dmg=weapon.dmg * (3.3 if light else 2.9), poise=999.0, dir=forward(), pos=p, part="torso", heavy=true, kind="crit", power=1.2, fire=fire_edge > 0}
		freeze = 0.10; Game.shake(0.28); Game.rumble(0.6, 1.0, 0.22); Snd.play3d("hit_metal", p, 3.0, 0.8); Snd.play3d("hit_flesh", p, 4.0, 0.7); Fx.blood(p, -forward(), 2.0); mana = minf(Game.max_mana(), mana + 14)
		if h.dmg * (1.0 - riposte.defence) >= riposte.hp: Game.slowmo(0.3, 0.45)
		riposte.set_state("stagger"); riposte.state_len = 1.5; riposte.receive(h)
	if rig.act_t >= rig.act_len - 0.12: riposte = null; _end()

# ---------------------------------------------------------------- defence
func on_block(h: Dictionary) -> String:
	var sh: Dictionary = Items.SHIELDS["none" if two_hand else "kite"]; var cost: float = h.poise * 0.62 * sh.stab * (1.0 - clampf((Game.data.attrs.strength - 10) * 0.012, 0.0, 0.35)); spend(cost)
	var p: Vector3 = h.pos if h.kind == "blade" else center() + forward() * 0.5; Fx.sparks(p, forward(), 26); Fx.star(p, 0.65); Fx.chips(p, forward(), 4); Snd.play3d("block", p, 1.0); Snd.play3d("clang", p, -3.0, 0.8); hp -= h.dmg * (1.0 - sh.block) * (1.0 - defence)
	push_vel += h.dir * clampf(h.poise * 0.11, 1.5, 9.0); rig.mod.flinch(h.dir, clampf(h.poise * 0.008, 0.18, 0.7)); Game.shake(clampf(h.poise * 0.006, 0.12, 0.5)); Game.rumble(0.7, 0.6, 0.15)
	if hp <= 0: die(h); return "block"
	if stam <= 0.0:   # guard broken
		guarding = false; rig.guard_goal = 0; set_state("stagger"); state_len = 1.05; rig.play("m/Parried", 0.06, 0.1); Snd.play3d("clang", p, 4, 0.55); Game.shake(0.35); crit_open = 0.8; Game.say("Guard broken"); return "block"
	set_state("blocked"); if not two_hand: rig.play("m/GuardBlocked", 0.05)
	return "block"

func start_parry() -> void:
	set_state("parry"); parry_hold = true; rig.play("m/GuardParry", 0.05); rig.mod.feet_on = true; Snd.play3d("whoosh", center(), -3, 1.2); guarding = false; rig.guard_goal = 0.0; spend(6)
func _parry(dt: float) -> void:
	rig.act_t = minf(rig.act_t + dt * 0.95, rig.act_len); vel_h = vel_h.move_toward(Vector3.ZERO, dt * 16); face(aim_dir(), dt, 6.0); parry_open = state_t > 0.03 and state_t < 0.24
	if not held("skill"): parry_hold = false
	if parry_hold and state_t > 0.30:
		parry_open = false
		if mana >= 16.0: mana -= 16.0; fire_edge = 14.0; attack("skill"); Snd.play3d("ignite", center(), 0); Fx.burst("embers", weapon_tip()); return
		parry_hold = false; Game.say("Not enough magic")
	if state_t > 0.30 and buf in ["light", "heavy"]: set_state("free"); if _take_input(): return
	if state_t > 0.50: _end()

func on_parry(by: Fighter, h: Dictionary) -> void:
	var p: Vector3 = h.pos.lerp(center() + forward() * 0.6, 0.5); Fx.sparks(p, forward(), 26); Fx.sparks(p, Vector3.UP, 26); Fx.star(p, 1.1); Fx.ring(p - Vector3.UP * 0.2, 1.4, 0.25, Color(1.2, 1.0, 0.7, 0.5)); Snd.play3d("parry", p, 3.0); Snd.play3d("clang", p, 2, 1.3); freeze = 0.12; Game.slowmo(0.35, 0.22); Game.shake(0.22); Game.rumble(1.0, 0.4, 0.2)
	stam = minf(Game.max_stam(), stam + 22.0); mana = minf(Game.max_mana(), mana + 8); parry_open = false; invuln = false; set_state("busy"); state_len = 0.22; by.rig.mod.flinch(forward(), 0.6)

func dodge() -> void:
	var r := Game.load_ratio(); spend(17.0 if r < 0.7 else 22.0); guarding = false; rig.guard_goal = 0; crouch = false; combo = 0; heavy_combo = 0; tracing = false; rig.mod.feet_on = false; set_state("roll"); noise = 3.0
	if input_dir.length() < 0.2 and vel_h.length() < 2.0 and is_on_floor(): roll_dir = -forward(); rig.play("m/Retreat", 0.05); set_meta("back", true)
	else:
		set_meta("back", false); roll_dir = input_dir.normalized() if input_dir.length() > 0.2 else forward(); var l := angle_difference(yaw, atan2(roll_dir.x, roll_dir.z)); var n := "Roll"
		if lock and not sprinting:
			if absf(l) > 2.1: yaw = atan2(roll_dir.x, roll_dir.z)
			elif absf(l) > 1.15: n = "RollBarrelL" if l > 0 else "RollBarrelR"; yaw = lerp_angle(yaw, atan2(roll_dir.x, roll_dir.z) - signf(l) * PI / 2, 1.0)
			elif absf(l) > 0.4: n = "Roll45L" if l > 0 else "Roll45R"; yaw = atan2(roll_dir.x, roll_dir.z) - signf(l) * PI / 4
			else: yaw = atan2(roll_dir.x, roll_dir.z)
		else: yaw = atan2(roll_dir.x, roll_dir.z)
		rig.play("m/" + n, 0.05)
	Snd.play3d("shuffle", global_position, 0, 0.8); Snd.play3d("cloth", center(), 3); Fx.dust(global_position, 0.6, 5)

func _roll(dt: float) -> void:
	var back: bool = get_meta("back"); var r := Game.load_ratio(); var rate := (1.12 if r < 0.4 else 1.0 if r < 0.7 else 0.84) * (1.35 if back else 1.0); rig.act_t = minf(rig.act_t + dt * rate, rig.act_len); var k := rig.act_t / rig.act_len
	invuln = state_t > 0.02 and k < (0.44 if back else 0.56) * (1.0 if r < 0.7 else 0.85); var sp := (6.4 if back else 7.4) * (1.0 if r < 0.7 else 0.8) * (1.0 - smoothstep(0.45, 0.92, k)); vel_h = roll_dir * sp
	if k > 0.68:
		if buf == "dodge" and stam > 0: buf = ""; invuln = false; dodge(); return
		if buf in ["light", "heavy", "skill"] and stam > 0: invuln = false; sprint_t = 1.0 if buf == "light" else 0.0; vel_h = roll_dir * 5.1; set_state("free"); if _take_input(): return
	if k > 0.86 and (input_dir.length() > 0.2 or guarding) or k >= 0.98: invuln = false; vel_h = roll_dir * minf(3.0, input_dir.length() * 3.4); _end()

func receive(h: Dictionary) -> String:
	if in_cine: return "none"
	var o := super.receive(h)
	if o == "hit" and not dead: Game.shake(clampf(h.dealt / 55.0, 0.14, 0.6)); Game.rumble(0.5, clampf(h.dealt / 40.0, 0.3, 1.0), 0.22); Snd.play3d("hurt", center() + Vector3.UP * 0.5, 0); if Game.hud: Game.hud.hurt(h.dealt / max_hp)
	elif o == "dodge" and not h.has("seen"): stam = minf(Game.max_stam(), stam + 4)
	return o

func stagger(h: Dictionary) -> void:
	super.stagger(h); guarding = false; rig.guard_goal = 0.0; combo = 0; state_len = 0.5 if not h.get("heavy", false) else 0.8; use_id = ""; parry_open = false; invuln = false
func knockdown(h: Dictionary) -> void: super.knockdown(h); guarding = false; rig.guard_goal = 0; tracing = false; combo = 0; use_id = ""
func _down(dt: float) -> void:
	vel_h = Vector3.ZERO; velocity = Vector3.ZERO; invuln = state_t > 0.05; global_position = global_position.lerp(rag.bodies.Hips.global_position - Vector3.UP * 0.3, minf(1.0, dt * 10))
	rig.act_t = minf(rig.act_t + dt, rig.act_len)
	if state_t > 1.0 and (rag.speed() < 1.0 or state_t > 2.4): rise()

func die(h: Dictionary) -> void:
	super.die(h); lock = null; Game.rumble(0.8, 1.0, 0.5); Game.slowmo(0.35, 0.8)

# ---------------------------------------------------------------- items and magic
func start_use() -> void:
	use_id = Game.data.item; if Game.data["items"].get(use_id, 0) <= 0: Snd.play("click", 0, 0.6); Game.say(Items.CONSUMABLES[use_id].name, "None left"); return
	guarding = false; rig.guard_goal = 0; drank = false; set_state("use"); rig.play("m/ThrowR" if use_id == "firepot" else "m/UsePotion", 0.15, 0.3 if use_id == "firepot" else 0.0); rig.mod.off_grip_w = 0.0
	if use_id == "flask": var f := Items.model("flask", "flask"); f.name = "Flask"; rig.equip(f, true); Snd.play3d("cork", center())
func _use(dt: float) -> void:
	rig.act_t = minf(rig.act_t + dt * 1.15, rig.act_len); vel_h = vel_h.move_toward(input_dir * 1.35, dt * 14); if input_dir.length() > 0.2: face(to(lock) if lock else input_dir, dt, 5)
	var at := 0.80 if use_id == "firepot" else 0.72
	if not drank and rig.act_t >= at:
		drank = true; Game.data["items"][use_id] -= 1
		match use_id:
			"flask": hp = minf(max_hp, hp + Game.flask_heal()); Snd.play3d("slosh", center(), 2); Snd.play3d("ignite", center(), -10, 1.4); Fx.burst("embers", center(), Vector3.UP, 16); Fx.flash(center(), Color(1, 0.55, 0.2), 1.8, 4, 0.5); burn_t = 0.0
			"resin": fire_edge = Items.CONSUMABLES.resin.time; Snd.play3d("ignite", center()); Fx.burst("embers", weapon_tip())
			"firepot": var b := Bolt.new(); get_parent().add_child(b); b.launch(self, center() + forward() * 0.5 + Vector3.UP * 0.4, _aim_at() - center(), "firepot")
		hud_changed.emit()
	if state_t > (1.0 if use_id == "flask" else 0.95): _drop_flask(); _end()
func _drop_flask() -> void:
	if is_instance_valid(rig.offhand) and rig.offhand != shield_node: rig.offhand.queue_free(); rig.offhand = shield_node
	if two_hand and rig.mod.off_grip.size() > 0: rig.mod.off_grip_w = 1.0
func set_state(s: String) -> void:
	if state == "use" and s != "use": _drop_flask()
	super.set_state(s)

func _aim_at() -> Vector3:
	if lock: return lock.center()
	var c := get_viewport().get_camera_3d(); var f := c.global_position - c.global_transform.basis.z * 30.0; var q := PhysicsRayQueryParameters3D.create(c.global_position, f, 1 | 4); q.exclude = [get_rid()]; var h := get_world_3d().direct_space_state.intersect_ray(q); return h.position if h else f
func start_cast() -> void:
	if not Game.data.spell: Game.say("No spell attuned"); return
	if mana < 22.0: Game.say("Not enough magic"); Snd.play("click", 0, 0.6); return
	mana -= 22.0; guarding = false; rig.guard_goal = 0; set_state("cast"); drank = false; rig.play("u/Spell_Simple_Shoot", 0.16); rig.mod.off_grip_w = 0; Snd.play3d("charge", center(), -8, 1.4)
func _cast(dt: float) -> void:
	rig.act_t = minf(rig.act_t + dt * 0.55 if state_t < 0.42 else rig.act_t + dt, rig.act_len); vel_h = vel_h.move_toward(Vector3.ZERO, dt * 14); var d := _aim_at() - center(); face(Vector3(d.x, 0, d.z), dt, 9)
	if not drank: Fx.burst("embers", rig.bone_pos("LeftHand"), Vector3.UP, 3, 0.5)
	if not drank and state_t > 0.42: drank = true; var b := Bolt.new(); get_parent().add_child(b); b.launch(self, rig.bone_pos("LeftHand") + forward() * 0.2, _aim_at() - rig.bone_pos("LeftHand"), "cinder"); Game.shake(0.12); Snd.play3d("ignite", center(), 1)
	if state_t > 0.85: if two_hand and not rig.mod.off_grip.is_empty(): rig.mod.off_grip_w = 1.0
	if state_t > 0.85: _end()

# ---------------------------------------------------------------- traversal
func jump() -> void:
	if jump_cool > 0 or not is_on_floor(): return
	spend(8); velocity.y = 6.6; crouch = false; guarding = false; rig.guard_goal = 0; air_t = 0.001; rig.play("m/Jump", 0.06); rig.mod.feet_on = false; Snd.play3d("cloth", center(), 3); Snd.play3d("shuffle", global_position, -3); floor_snap_length = 0.0
func _fall(dt: float) -> void:
	if state in ["ladder", "vault", "down", "rise", "cine", "sit"]: air_t = 0; fall_y = global_position.y; return
	if is_on_floor():
		if air_t > 0.0:
			var h := fall_y - global_position.y; floor_snap_length = 0.45; jump_cool = 0.12; on_step(6.0 if h > 1.0 else 3.5); Fx.dust(global_position, 0.7, 6)
			if h > 4.2 and state != "act":
				var dmg := maxf(0.0, (h - 4.5) * 11.0); hp -= dmg; Game.shake(0.3); if hp <= 0: die({dir=Vector3.DOWN, power=1.0, part="torso", dealt=dmg})
				else: set_state("land"); rig.play("m/LandHard", 0.06)
			elif state == "free": rig.stop(0.16); rig.mod.flinch(Vector3.DOWN + forward(), 0.12)
		air_t = 0.0; fall_y = global_position.y
	else:
		air_t += dt; fall_y = maxf(fall_y, global_position.y)
		if state == "free" and air_t > 0.16 and rig.act_name != "m/LightFalling": rig.play("m/LightFalling", 0.2); rig.mod.feet_on = false
		elif state == "free" and rig.act_name == "m/LightFalling": rig.act_t = fmod(rig.act_t + dt, rig.act_len)
		elif state == "free" and rig.act_name == "m/Jump": rig.act_t = minf(rig.act_t + dt, rig.act_len)

func _try_vault() -> void:
	var sp := get_world_3d().direct_space_state; var f := forward(); var a := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.55, global_position + Vector3.UP * 0.55 + f * 0.95, 1); var h := sp.intersect_ray(a)
	if not h or absf(h.normal.y) > 0.3 or f.dot(-h.normal) < 0.75: return
	var top := PhysicsRayQueryParameters3D.create(h.position + f * 0.25 + Vector3.UP * 1.6, h.position + f * 0.25 - Vector3.UP * 0.3, 1); var t := sp.intersect_ray(top); if not t or t.normal.y < 0.8: return
	var ht: float = t.position.y - global_position.y; if ht < 0.5 or ht > 1.35: return
	var land := PhysicsRayQueryParameters3D.create(h.position + f * 1.25 + Vector3.UP * (ht + 0.6), h.position + f * 1.25 - Vector3.UP * 1.5, 1); var l := sp.intersect_ray(land); if not l: return
	var room := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * (ht + 0.7), l.position + Vector3.UP * 1.3, 1 | 8); if sp.intersect_ray(room): return
	vault_from = global_position; vault_to = l.position; set_meta("vy", t.position.y); set_state("vault"); rig.play("m/Jump", 0.08); rig.mod.feet_on = false; Snd.play3d("cloth", center(), 4); spend(5)
func _vault(dt: float) -> void:
	var T := 0.52; var k := clampf(state_t / T, 0, 1); rig.act_t = minf(rig.act_t + dt * 0.35, rig.act_len); var p := vault_from.lerp(vault_to, smoothstep(0, 1, k)); var top: float = get_meta("vy") + 0.10; p.y = lerpf(vault_from.y, top, smoothstep(0, 0.45, k)) if k < 0.5 else lerpf(top, vault_to.y, smoothstep(0.55, 1.0, k)); global_position = p; rig.mod.lean_goal.x = 0.5 * sin(k * PI)
	if k >= 1.0: velocity = Vector3.ZERO; vel_h = forward() * 3.4; rig.mod.lean_goal.x = 0; on_step(4.0); _end()

## Ladder node: origin at the foot, faces the climber (+Z), metadata "height".
func climb(l: Node3D, from_top := false) -> void:
	ladder = l; set_state("ladder"); guarding = false; rig.guard_goal = 0; crouch = false; var z := l.global_transform.basis.z.normalized(); yaw = atan2(-z.x, -z.z); var h: float = l.get_meta("height"); global_position = l.global_position + z * 0.42 + Vector3.UP * ((h - 1.35) if from_top else 0.25); velocity = Vector3.ZERO; rig.play("m/LadderClimbing", 0.2); rig.mod.feet_on = false; rig.mod.off_grip_w = 0; if rig.weapon: rig.weapon.visible = false
func _ladder(dt: float) -> void:
	var v := input_dir.dot(forward()) if not Game.auto else float(bot.get("climb", 0.0)); if not Game.auto: v = -Game.stick("left", "right", "fwd", "back").y
	var sp := v * (1.5 if not held("sprint") else 2.4); global_position.y += sp * dt; rig.act_t = fposmod(rig.act_t + sp * dt * 0.92, rig.act_len); step_phase += absf(sp) * dt; if step_phase > 0.5: step_phase = 0; Snd.play3d("wood", global_position, -10, 1.3)
	var y := global_position.y - ladder.global_position.y; var h: float = ladder.get_meta("height"); var off := false
	if y > h - 1.0: global_position = ladder.global_position + Vector3.UP * (h + 0.06) - ladder.global_transform.basis.z.normalized() * 0.65; off = true
	elif y < 0.02 and v < 0: off = true
	elif buf in ["jump", "dodge"]: buf = ""; vel_h = -forward() * 2.0; off = true
	if off: if rig.weapon: rig.weapon.visible = true
	if off: ladder = null; velocity = Vector3.ZERO; if two_hand and not rig.mod.off_grip.is_empty(): rig.mod.off_grip_w = 1.0
	if off: _end()

func busy(clip: String, time: float, rate := 1.0) -> void: vel_h = Vector3.ZERO; guarding = false; rig.guard_goal = 0; crouch = false; set_state("busy"); state_len = time; set_meta("rate", rate); rig.play(clip, 0.16); rig.mod.feet_on = true
## First moment of a journey: the knight sits up out of the dark.
func wake() -> void: in_cine = false; busy("m/Spawn", 3.4, 0.55); rig.act_t = 0.0; rig.act_w = 1.0; rig.mod.feet_on = false
