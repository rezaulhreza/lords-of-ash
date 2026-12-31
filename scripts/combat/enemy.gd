class_name Enemy
extends Fighter
## Fallen soldiers and their betters. They see, hear, lose track, search, talk to each other and take turns.

const KINDS := {
	"soldier": {name="Fallen Soldier", hp=74.0, poise=22.0, def=0.10, weapon="ruinsword", dmg=1.0, ash=[14, 22], walk=1.25, run=3.9, sight=17.0, guard=0.45, set=["s1", "s2", "s3", "s4"]},
	"thrall": {name="Ashen Thrall", hp=50.0, poise=12.0, def=0.0, weapon="hatchet", dmg=0.9, ash=[9, 15], walk=0.95, run=4.7, sight=13.0, guard=0.0, set=["t1", "t2", "t3"], kind="flesh"},
	"crossbow": {name="Fallen Arbalist", hp=54.0, poise=14.0, def=0.06, weapon="crossbow", dmg=1.0, ash=[16, 24], walk=1.2, run=3.7, sight=26.0, guard=0.0, set=["kick"], ranged=true},
	"executioner": {name="Iron Executioner", hp=290.0, poise=70.0, def=0.20, weapon="headsman", dmg=0.80, ash=[140, 140], walk=1.15, run=3.3, sight=16.0, guard=0.0, set=["e1", "e2", "e3", "e4"], size=1.16, elite=true},
	"castellan": {name="The Headless Castellan", hp=560.0, poise=62.0, def=0.16, weapon="greatsword", dmg=0.78, ash=[320, 320], walk=1.5, run=4.3, sight=20.0, guard=0.0, set=["c1", "c2", "c3", "c4", "c5", "c6"], size=1.14, boss=true}}
const EXTRA := {"hatchet": {name="Woodcutter's axe", stance="light", dmg=15.0, poise=14.0, weight=2.0, y0=0.30, y1=0.62, grip=0.0, rate=1.0, set="sword"}, "crossbow": {name="Arbalest", stance="light", dmg=13.0, poise=24.0, weight=3.0, y0=0.0, y1=0.5, grip=0.0, rate=1.0, set="sword"}}
## reach: distances where the attack is chosen. warp keys slow the wind-up so it can be read, then let the strike go at full speed.
const ATK := {
	"s1": {anim="Slash1", t0=0.05, win=[[0.55, 0.71]], reach=[0, 2.7], end=1.1, dmg=1.0, poise=1.0, warp=[[0, 0.62], [0.46, 1.05]], next=["s2", 0.6]},
	"s2": {anim="Slash2", t0=0.05, win=[[0.38, 0.54]], reach=[0, 2.6], end=1.1, dmg=1.0, poise=1.0, warp=[[0, 0.60], [0.30, 1.05]], next=["s3", 0.3]},
	"s3": {anim="Slash3", t0=0.20, win=[[0.90, 1.12]], reach=[0.8, 3.0], end=1.75, dmg=1.45, poise=2.0, warp=[[0, 0.72], [0.80, 1.1], [1.2, 0.8]], heavy=true},
	"s4": {anim="SlashRelease", t0=0.0, win=[[0.48, 0.67]], reach=[2.4, 4.6], end=1.3, dmg=1.3, poise=1.8, root=1.8, warp=[[0, 0.5], [0.42, 1.05], [0.8, 0.7]], heavy=true},
	"t1": {anim="SlashL1", t0=0.0, win=[[0.41, 0.55]], reach=[0, 2.2], end=1.05, dmg=0.95, poise=0.8, warp=[[0, 0.72], [0.32, 1.2]], next=["t2", 0.65]},
	"t2": {anim="Slash2", t0=0.10, win=[[0.38, 0.54]], reach=[0, 2.2], end=1.05, dmg=0.9, poise=0.8, warp=[[0, 0.75], [0.30, 1.2]], next=["t1", 0.4]},
	"t3": {anim="SlashRelease", t0=0.0, win=[[0.48, 0.67]], reach=[2.6, 5.2], end=1.33, dmg=1.4, poise=1.8, root=2.2, warp=[[0, 0.52], [0.42, 1.15], [0.8, 0.55]], heavy=true},
	"kick": {anim="ShieldBash", t0=0.0, win=[[0.32, 0.56]], reach=[0, 1.7], end=0.98, dmg=0.7, poise=2.0, warp=[[0, 0.7], [0.28, 1.1]], shield=true},
	"e1": {anim="Heavy2", t0=0.0, win=[[0.49, 0.82]], reach=[0, 3.3], end=1.4, dmg=1.0, poise=1.3, warp=[[0, 0.42], [0.42, 1.0], [0.9, 0.8]], heavy=true, next=["e3", 0.45]},
	"e2": {anim="Heavy1", t0=0.12, win=[[0.82, 0.98]], reach=[0, 3.6], end=1.85, dmg=1.35, poise=2.2, warp=[[0, 0.62], [0.66, 0.34], [0.76, 1.15], [1.0, 0.75]], heavy=true, slam=true},
	"e3": {anim="HeavySpin", t0=0.20, win=[[0.82, 1.34]], reach=[0, 3.8], end=2.15, dmg=1.15, poise=1.7, warp=[[0, 0.7], [0.78, 0.95], [1.4, 0.8]], heavy=true, knock=0.6},
	"e4": {anim="HeavyRelease", t0=0.0, win=[[0.38, 0.55]], reach=[3.2, 6.8], end=1.5, dmg=1.3, poise=2.2, leap=1.0, warp=[[0, 0.36], [0.36, 1.0], [0.6, 0.62]], heavy=true, slam=true, knock=0.8},
	"c1": {anim="Heavy2", t0=0.0, win=[[0.49, 0.82]], reach=[0, 3.5], end=1.3, dmg=0.9, poise=1.0, warp=[[0, 0.52], [0.42, 1.1]], next=["c2", 0.7], heavy=true},
	"c2": {anim="HeavySpin", t0=0.42, win=[[0.82, 1.34]], reach=[0, 3.9], end=2.0, dmg=1.0, poise=1.2, warp=[[0, 0.8], [0.78, 1.1], [1.4, 0.95]], next=["c3", 0.35], heavy=true},
	"c3": {anim="Heavy1", t0=0.12, win=[[0.82, 0.98]], reach=[0, 3.7], end=1.8, dmg=1.4, poise=2.0, warp=[[0, 0.72], [0.66, 0.30], [0.75, 1.25], [1.0, 0.8]], heavy=true, slam=true},
	"c4": {anim="HeavyUppercut", t0=0.55, win=[[1.10, 1.36]], reach=[1.2, 4.2], end=2.05, dmg=1.2, poise=1.8, root=1.5, warp=[[0, 0.85], [1.0, 1.15]], heavy=true, knock=0.5},
	"c5": {anim="Stab1", t0=0.0, win=[[0.40, 0.62]], reach=[3.0, 6.4], end=1.0, dmg=1.25, poise=1.6, root=2.6, warp=[[0, 0.38], [0.34, 1.05], [0.66, 0.7]], heavy=true},
	"c6": {anim="HeavyRelease", t0=0.0, win=[[0.38, 0.55]], reach=[4.5, 9.5], end=1.5, dmg=1.45, poise=2.4, leap=1.0, warp=[[0, 0.40], [0.36, 1.0], [0.6, 0.7]], heavy=true, slam=true, knock=0.9, spectral=true}}
const LOOT := {"soldier": [["item", "resin", 0.06], ["iron", "", 0.10]], "thrall": [["item", "firepot", 0.07]], "crossbow": [["item", "firepot", 0.10], ["iron", "", 0.08]], "executioner": [["weapon", "headsman", 1.0], ["armour", "executioner", 1.0], ["iron", "", 1.0]], "castellan": [["weapon", "greatsword", 1.0], ["iron", "", 1.0]]}
static var tokens := {}

var who := "soldier"
var kd := {}
var uid := ""
var ai := "idle"             # idle patrol suspicious chase circle search return
var ai_t := 0.0
var aware := 0.0
var target: Fighter
var last_seen := Vector3.ZERO
var heard := Vector3.ZERO
var home := Vector3.ZERO
var home_yaw := 0.0
var route: Array = []
var route_i := 0
var think := 0.0
var sees := false
var cool := 0.0
var side := 1.0
var want := Vector3.ZERO
var pace := 0.0
var aggr := 1.0              # personality: rolled once, colours pacing and nerve
var nerve := 1.0
var lost := 0.0
var leash := 30.0
var atk_hist: Array = []
var guard_t := 0.0
var aim := 0.0
var aim_line: MeshInstance3D
var lod := 0
var asleep := false          # plays dead or sits until disturbed
var flee_t := 0.0
var enraged := false
var flame: GPUParticles3D
var fall_t := 0.0
var bark := 0.0
var skip := 0

static func spawn(parent: Node, p_who: String, at: Vector3, p_yaw := 0.0, p_uid := "", p_route := []) -> Enemy:
	var e := Enemy.new(); e.who = p_who; e.uid = p_uid; e.route = p_route; parent.add_child(e); e.global_position = at; e.home = at; e.yaw = p_yaw; e.home_yaw = p_yaw; e.rig.rotation.y = p_yaw; return e

func _ready() -> void:
	kd = KINDS[who]; title = kd.name; var sz: float = kd.get("size", 1.0) * (randf_range(0.97, 1.05) if not kd.has("size") else 1.0); body_kind = kd.get("kind", "metal"); build(who, sz, 0.33 * sz, 1.8 * sz)
	max_hp = kd.hp; hp = max_hp; max_poise = kd.poise; poise = max_poise; defence = kd.def; dmg_mult = kd.dmg; aggr = randf_range(0.75, 1.3); nerve = randf(); side = 1.0 if randf() < 0.5 else -1.0; turn_rate = 6.0 if not kd.has("elite") else 4.2; think = randf() * 0.2
	if kd.weapon == "hatchet":
		weapon_id = "hatchet"; weapon = EXTRA.hatchet; var h := Node3D.new(); var s: Node3D = load("res://assets/models/wooden_axe_02/wooden_axe_02.gltf").instantiate(); h.add_child(s); _fit_axe(s); rig.equip(h, false, 0.0, 0.0)
	elif kd.weapon == "crossbow": weapon_id = "crossbow"; weapon = EXTRA.crossbow; rig.equip(Items.model("crossbow"), false, 1.45, 0.0)
	else: arm_with(kd.weapon)
	if who == "castellan": _neck_flame()
	shape.position.y = 0.9 * sz + 0.02

func _fit_axe(s: Node3D) -> void:   # the scanned axe lies on its side: stand the haft along +Y with the grip near the end
	var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]; var bb := mi.get_aabb(); var ax := bb.size.max_axis_index(); var L := bb.size[ax]; var k := 0.68 / L; var b := Basis.IDENTITY
	if ax == 0: b = Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1))
	elif ax == 2: b = Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	s.transform = Transform3D(b.scaled(Vector3.ONE * k), Vector3.ZERO); var c := s.transform * (mi.transform * bb.get_center()); s.position -= c - Vector3(0, 0.68 * 0.5 - 0.12, 0)

func _neck_flame() -> void:
	flame = GPUParticles3D.new(); flame.amount = 26; flame.lifetime = 0.9; var pm := Fx._pm(14, 0.4, 1.3, 1.2, 0.4, 1.0, [Color(0.5, 1.1, 2.6, 0.0), Color(0.35, 0.9, 2.4, 0.75), Color(0.08, 0.25, 1.1, 0.4), Color(0.01, 0.03, 0.2, 0)], 0.6, [0.4, 1, 0.3]); pm.direction = Vector3.UP; pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.06; var q := QuadMesh.new(); q.size = Vector2(0.24, 0.36); q.material = Fx._mat("smoke", true); flame.draw_pass_1 = q; flame.process_material = pm; flame.local_coords = false
	var at := BoneAttachment3D.new(); rig.skel.add_child(at); at.bone_name = "Neck"; at.add_child(flame); var l := OmniLight3D.new(); l.light_color = Color(0.35, 0.6, 1.0); l.light_energy = 1.6; l.omni_range = 5; at.add_child(l); l.position.y = 0.25

func unaware() -> bool: return ai in ["idle", "patrol", "suspicious"] and aware < 1.0 and not kd.has("boss")
func fighting() -> bool: return ai in ["chase", "circle"] and not dead

# ---------------------------------------------------------------- senses
func sense(dt: float) -> void:
	var p := target; if not p or p.dead: aware = maxf(0, aware - dt * 0.4); sees = false; return
	var d := p.global_position - global_position; var dist := d.length(); var rng: float = kd.sight * (0.55 if p.crouch else 1.0) * (1.35 if fighting() else 1.0); sees = false
	if dist < rng:
		var ang := absf(angle_difference(yaw + rig.mod.look.x, atan2(d.x, d.z))); if ang < (1.15 if not fighting() else 1.9) or dist < 1.3 and not p.crouch:
			var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.6 * size, p.center() + Vector3.UP * 0.35, 1); sees = get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	if sees: aware += dt * lerpf(4.5, 0.65, clampf(dist / rng, 0, 1)); last_seen = p.global_position; lost = 0.0
	else:
		var loud: float = p.noise * 1.9; if dist < loud and absf(d.y) < 4: heard = p.global_position; aware = minf(maxf(aware, 0.55), aware + dt * 0.8) if aware < 0.95 else aware
		if ai == "suspicious" or not fighting(): aware = maxf(0.0, aware - dt * 0.10)
		lost += dt

func alert(at: Vector3, chain := true) -> void:
	if dead: return
	last_seen = at; lost = 0.0; aware = 1.3; asleep = false
	if not fighting():
		set_ai("chase"); cool = randf_range(0.2, 0.7) / aggr; Snd.play3d("growl", center(), -2, (1.15 if who == "thrall" else 0.95) / size)
		if chain: for e in get_tree().get_nodes_in_group("fighters"): if e is Enemy and e != self and e.global_position.distance_to(global_position) < 13.0 and not e.kd.has("boss"): get_tree().create_timer(randf_range(0.25, 0.8)).timeout.connect(func(): if is_instance_valid(e): e.alert(at, false))

func set_ai(s: String) -> void: ai = s; ai_t = 0.0; if s not in ["chase", "circle"]: drop_token()
func take_token() -> bool:
	for k in tokens.keys(): if not is_instance_valid(k) or k.dead or not k.fighting() or not k.kd.has("ranged") and k.target and k.to(k.target).length() > 7.0 * k.size: tokens.erase(k)   # nobody holds a turn from across the yard
	if tokens.has(self) or tokens.size() < (2 if kd.has("ranged") else 1 + int(tokens.size() < 2 and randf() < 0.12)): tokens[self] = true; return true
	return false
func drop_token() -> void: tokens.erase(self)

# ---------------------------------------------------------------- main loop
func _physics_process(rdt: float) -> void:
	var cam := Game.cam; var cd: float = cam.global_position.distance_to(global_position) if is_instance_valid(cam) else 0.0; lod = 0 if cd < 26 else 1 if cd < 52 else 2
	if dead: _dead_tick(rdt); return
	if lod == 2 and not fighting(): rig.visible = false; return
	rig.visible = true; skip += 1; if lod == 1 and skip % 2 == 0 and not fighting(): return
	if lod == 1 and not fighting(): rdt *= 2.0
	var dt := base_tick(rdt); if dead: return
	if not is_instance_valid(target): target = Game.player as Fighter
	ai_t += dt; cool -= dt; think -= dt; bark -= dt; flee_t -= dt
	if think <= 0.0: think = 0.12; sense(0.12)
	match state:
		"free": _brain(dt); _locomote(dt)
		"act": _attack_tick(dt)
		"aim": _aim_tick(dt)
		"guard": _guard_tick(dt)
		"blocked": rig.act_t += dt; vel_h = vel_h.move_toward(Vector3.ZERO, dt * 12); if state_t > 0.28: _free()
		"stagger": rig.act_t += dt; vel_h = vel_h.move_toward(Vector3.ZERO, dt * 12); if state_t > state_len: _free(); cool = randf_range(0.1, 0.5)
		"held": rig.act_t = fmod(rig.act_t + dt, rig.act_len); vel_h = Vector3.ZERO; if state_t > 1.6: _free()
		"down": rag.drive(rdt); vel_h = Vector3.ZERO; velocity = Vector3.ZERO; global_position = global_position.lerp(rag.bodies.Hips.global_position - Vector3.UP * 0.3, minf(1, dt * 10)); if state_t > 1.3 and (rag.speed() < 0.8 or state_t > 3.0): rise()
		"rise": rig.act_t += dt * 1.35; vel_h = Vector3.ZERO; if rig.act_t > rig.act_len - 0.1: _free()
		"dodge": rig.act_t = minf(rig.act_t + dt * 1.2, rig.act_len); vel_h = want * (4.6 * (1.0 - smoothstep(0.3, 0.7, state_t))); if state_t > 0.68: _free()
		"cine": pass
	if state != "down": integrate(rdt)
	if global_position.y < home.y - 14.0: fall_t += dt; if fall_t > 0.8: die({dir=Vector3.DOWN, power=0.5, part="torso", dealt=99.0, kind="fall"}); return
	footsteps(rdt); _look(); animate(dt)

func _free() -> void: set_state("free"); rig.stop(0.2); rig.mod.feet_on = true; guarding = false; rig.guard_goal = 0.0; parry_open = false; move = {}
func _look() -> void:
	var g := Vector2.ZERO
	if target and not dead and (fighting() or ai == "suspicious") and state in ["free", "guard", "aim"]: var p := target.center() if sees else (heard if ai == "suspicious" else last_seen) + Vector3.UP; var d := p - center(); g.x = clampf(angle_difference(yaw, atan2(d.x, d.z)), -1.1, 1.1); g.y = clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.7, 0.5)
	elif ai == "idle": g.x = sin(ai_t * 0.31 + home.x) * 0.5 * float(sin(ai_t * 0.17) > 0.2)
	rig.mod.look_goal = g

func _brain(dt: float) -> void:
	want = Vector3.ZERO; pace = 0.0
	if asleep:
		if aware > 0.7 or target and target.global_position.distance_to(global_position) < 3.2: asleep = false; set_state("rise"); rig.play("m/Spawn", 0.2, 0.0); alert(target.global_position, false)
		return
	match ai:
		"idle", "patrol":
			if aware >= 1.0: alert(last_seen); return
			if aware > 0.4: set_ai("suspicious"); if heard == Vector3.ZERO or sees: heard = last_seen
			if ai == "patrol" and not route.is_empty():
				var t: Vector3 = route[route_i]; if _flat(t).length() < 0.8: set_ai("idle"); route_i = (route_i + 1) % route.size()
				else: want = _flat(t).normalized(); pace = kd.walk
			elif not route.is_empty() and ai_t > 2.5 + home.x - floorf(home.x): set_ai("patrol")
			elif route.is_empty() and _flat(home).length() > 1.0: want = _flat(home).normalized(); pace = kd.walk
			elif route.is_empty(): yaw = lerp_angle(yaw, home_yaw, dt * 1.5)
		"suspicious":   # turn, wait, then go and look
			if aware >= 1.0: alert(last_seen); return
			var d := _flat(heard); if ai_t < 1.1: face(d, dt, 3.0)
			elif d.length() > 1.4 and ai_t < 9.0: want = d.normalized(); pace = kd.walk * 1.15
			else: yaw += sin(ai_t * 1.4) * dt * 1.1
			if ai_t > 12.0 and aware < 0.35: aware = 0; heard = Vector3.ZERO; set_ai("return")
		"search":
			if sees and aware >= 1.0: alert(last_seen); return
			var d := _flat(last_seen); if d.length() > 1.2 and ai_t < 5.0: want = d.normalized(); pace = kd.run * 0.7
			else: yaw += sin(ai_t * 1.7) * dt * 1.5
			if ai_t > 9.0: aware = 0.3; set_ai("return")
		"return":
			if aware >= 1.0 and sees: alert(last_seen); return
			var d := _flat(home); if d.length() < 1.0 or ai_t > 25: set_ai("idle"); hp = minf(max_hp, hp + max_hp * 0.5)
			else: want = d.normalized(); pace = kd.walk * 1.2
		_: _fight(dt)

func _flat(p: Vector3) -> Vector3: var d := p - global_position; d.y = 0; return d

func _fight(dt: float) -> void:
	if not target or target.dead: set_ai("return"); aware = 0; return
	if lost > (5.0 if not kd.has("boss") else 1e9): set_ai("search"); return
	if not kd.has("boss") and global_position.distance_to(home) > leash and target.global_position.distance_to(home) > leash: aware = 0; set_ai("return"); return
	var d := _flat(target.global_position if sees else last_seen); var L := d.length(); var dir := d.normalized() if L > 0.01 else forward()
	if kd.has("ranged"): _fight_ranged(dt, d, L, dir); return
	# nerve: some of them back off when they are nearly finished and still have friends
	if hp < max_hp * 0.3 and nerve < 0.35 and flee_t < -6.0 and _allies() > 0: flee_t = 2.2; drop_token()
	if flee_t > 0.0: want = -dir; pace = kd.run * 0.75; return
	# react to a swing: raise the blade, or hop away
	if sees and L < 3.4 and target.state == "act" and target.rig.act_t < target.move.win[0][0] and guard_t <= 0.0 and angle_to_node(target) < 1.0:
		guard_t = randf_range(0.7, 1.6)
		if randf() < kd.guard: set_state("guard"); guarding = true; rig.play("m/GuardParry", 0.09, 0.10); return
		if who != "thrall" and not kd.has("elite") and randf() < 0.14: set_state("dodge"); want = -dir; rig.play("m/Retreat", 0.05); return
	guard_t -= dt
	var mine := take_token() if cool <= 0.4 else tokens.has(self); var ring := 2.3 * size if mine else 3.9 + 0.8 * sin(home.x * 3.0)
	if cool <= 0.0 and mine and sees:
		var pick := _choose(L); if pick != "" and angle_to_node(target) < 0.7: _start(pick); return
	if L > ring + 0.5: want = dir; pace = kd.run if L > 5.0 or mine and L > 3.0 else kd.walk * 1.4
	elif L < ring - 0.7 and not mine: want = -dir * 0.8 + dir.cross(Vector3.UP) * side * 0.4; pace = kd.walk * 1.2
	elif mine and cool > 0.0 or not mine:
		want = dir.cross(Vector3.UP) * side; pace = kd.walk * 0.9; if ai_t > 2.2 + absf(side): ai_t = 0; if randf() < 0.45: side = -side
	elif mine: want = dir; pace = kd.walk * 1.3
	if who == "thrall" and mine and L > 2.2: pace = kd.run
	# keep apart from each other
	for e in get_tree().get_nodes_in_group("fighters"): if e != self and e.team == team and not e.dead: var s: Vector3 = global_position - e.global_position; s.y = 0; if s.length() < 1.7: want += s.normalized() * (1.7 - s.length()) * 0.9
	if want.length() > 1: want = want.normalized()

func _allies() -> int:
	var n := 0; for e in get_tree().get_nodes_in_group("fighters"): if e is Enemy and e != self and e.fighting(): n += 1
	return n

func _choose(L: float) -> String:
	var opts := []; var tot := 0.0
	for k in kd.set:
		var a: Dictionary = ATK[k]; if a.has("spectral") and not enraged: continue
		if L >= a.reach[0] * size and L <= a.reach[1] * size: var w := 1.0 / (1.0 + atk_hist.count(k) * 1.6); opts.append([k, w]); tot += w
	if opts.is_empty(): return ""
	var r := randf() * tot
	for o in opts: r -= o[1]; if r <= 0: return o[0]
	return opts[-1][0]

func _start(k: String) -> void:
	atk_hist.append(k); if atk_hist.size() > 4: atk_hist.pop_front()
	var a: Dictionary = ATK[k].duplicate(); if enraged: a["rate"] = 1.13
	begin_move(k, a, 0.16); guarding = false; rig.guard_goal = 0
	if a.has("leap"): velocity.y = 0.0; set_meta("leap", _flat(target.global_position))
	Snd.play3d("growl" if randf() < 0.4 else "cloth", center(), -5, 1.0 / size)

func _attack_tick(dt: float) -> void:
	var a := rig.act_t; var w0: float = move.win[0][0]
	if a < w0 - 0.05 and target: face(to(target), dt, (4.6 if a < w0 * 0.7 else 1.4) * (0.8 if kd.has("elite") else 1.0))
	var done := step_move(dt)
	if move.has("leap") and a > w0 - 0.20 and a < w0 + 0.06: var l: Vector3 = get_meta("leap"); vel_h = l.normalized() * clampf(l.length() - 1.6 * size, 0.0, 7.5) / 0.26
	elif target and to(target).length() < 0.95 * size: vel_h *= 0.2
	if rig.act_t > move.win[-1][1] + 0.12 and move.has("next") and not has_meta("chained"):
		set_meta("chained", true); if randf() < float(move.next[1]) * aggr * (1.3 if enraged else 1.0) and to(target).length() < 3.6 * size: remove_meta("chained"); _start(move.next[0]); return
	if done: remove_meta("chained"); _free(); cool = randf_range(0.7, 1.7) / aggr * (0.6 if enraged or kd.has("boss") else 1.0); if randf() < 0.55: drop_token()

func on_slam() -> void:
	super.on_slam()
	if who == "castellan" and target and not target.dead:
		var p := weapon_tip(); Fx.flash(p + Vector3.UP, Color(0.35, 0.6, 1), 5, 8, 0.4); Fx.ring(p, 3.2 if enraged else 2.2, 0.4, Color(0.4, 0.8, 2.0, 0.7)); if enraged and target.global_position.distance_to(p) < 2.7 and not hit_ids.has(target) and target.is_on_floor(): hit_ids[target] = true; target.receive({by=self, dmg=16.0, poise=24.0, dir=to(target).normalized(), pos=target.center(), part="legs", heavy=true, kind="blast", power=2.0})

func _guard_tick(dt: float) -> void:
	rig.act_t = minf(rig.act_t + dt * 0.5, 0.18); vel_h = vel_h.move_toward(Vector3.ZERO, dt * 10); if target: face(to(target), dt, 6)
	if state_t > guard_t: _free(); cool = minf(cool, 0.15)

func on_block(h: Dictionary) -> String:
	poise -= h.poise * 0.85; poise_wait = 2.0; Fx.sparks(h.pos, -h.dir, 26); Fx.star(h.pos, 0.6); Snd.play3d("clang", h.pos, 1, 0.95); push_vel += h.dir * 2.6; rig.mod.flinch(h.dir, 0.3); hp -= h.dmg * 0.15
	if poise <= 0 or h.bash: poise = max_poise; guarding = false; crit_open = 1.6; set_state("stagger"); state_len = 1.5; rig.play("m/Parried", 0.06); Snd.play3d("clang", h.pos, 3, 0.6); return "block"
	set_state("blocked"); rig.act_t = 0.12; return "block"

# ---------------------------------------------------------------- arbalist
func _fight_ranged(dt: float, d: Vector3, L: float, dir: Vector3) -> void:
	if L < 1.9 and cool <= 0.6: _start("kick"); cool = 1.6; return
	if L < 5.0: want = -dir; pace = kd.run * 0.8
	elif L > 17.0 or not sees: want = dir; pace = kd.walk * 1.7
	else: want = dir.cross(Vector3.UP) * side * 0.6; pace = kd.walk * 0.8; if ai_t > 2.5: ai_t = 0; side = -side
	if cool <= 0 and sees and L > 3.2 and take_token(): set_state("aim"); aim = 0.0; rig.play("u/Pistol_Aim_Neutral", 0.3); Snd.play3d("ratchet", center(), -4, 1.2)
func _aim_tick(dt: float) -> void:
	aim += dt; vel_h = vel_h.move_toward(Vector3.ZERO, dt * 10); rig.act_t = fmod(rig.act_t + dt, rig.act_len); if target and aim < 1.15: face(to(target), dt, 5.0)
	if aim >= 1.35 and not has_meta("shot"):
		set_meta("shot", true); var from := rig.weapon.global_position + forward() * 0.35 if rig.weapon else center(); var lead := target.global_position + target.vel_h * clampf(to(target).length() / 27.0, 0, 0.6) * 0.55 + Vector3.UP * 1.05; var b := Bolt.new(); get_parent().add_child(b); b.launch(self, from, lead - from, "bolt"); rig.mod.flinch(-forward(), 0.3); Snd.play3d("clack", from, 4, 0.8)
	if aim > 1.8: remove_meta("shot"); drop_token(); cool = randf_range(1.8, 3.2) / aggr; _free()

# ---------------------------------------------------------------- movement
## Pushed against a cart or a fence for a moment: commit to going round it, one side at a time.
var stuck := 0.0
var detour := 0.0
var detour_a := 1.3
func _locomote(dt: float) -> void:
	var w := want
	stuck = stuck + dt if pace > 0.5 and w.length() > 0.3 and get_real_velocity().length() < pace * 0.3 else 0.0; detour -= dt
	if stuck > 0.45: stuck = 0.0; detour = 1.5; detour_a = -detour_a
	if detour > 0.0 and w.length() > 0.05: w = w.rotated(Vector3.UP, detour_a)
	if w.length() > 0.05: w = _steer(w.normalized())
	var goal := w * pace; vel_h = vel_h.move_toward(goal, dt * 13.0); var sp := vel_h.length()
	if fighting() and pace < kd.run * 0.8 and target and flee_t <= 0: face(to(target), dt)
	elif sp > 0.2: face(vel_h, dt)
	var l := vel_h.rotated(Vector3.UP, -yaw); var k := 0.0; if sp > 0.08: k = sp / size / 1.75 * 0.5 if sp < 1.75 * size else 0.5 + (sp / size - 1.75) / 2.75 * 0.5
	var dir := Vector2(l.x, l.z).normalized() if sp > 0.08 else Vector2.ZERO; rig.loco = rig.loco.lerp(dir * k, minf(1, dt * 9)); rig.loco_rate = 1.0 if who != "thrall" else 1.12
	if who == "thrall": rig.mod.lean_goal = Vector3(0.28, 0, sin(ai_t * 1.7) * 0.07)
	rig.mod.feet_on = lod == 0 and sp < 3.5

func _steer(d: Vector3) -> Vector3:
	var sp := get_world_3d().direct_space_state; var best := d; var bs := -9.0; var o := global_position + Vector3.UP * 0.6 * size
	for a in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
		var v := d.rotated(Vector3.UP, a); var q := PhysicsRayQueryParameters3D.create(o, o + v * 1.7 * size, 1 | 8); var h := sp.intersect_ray(q); var s := cos(a); if h: s -= 1.6 * (1.0 - (h.position - o).length() / (1.7 * size))
		var e := o + v * 1.1 * size; var g := PhysicsRayQueryParameters3D.create(e, e + Vector3.DOWN * 2.6, 1); if not sp.intersect_ray(g): s -= 4.0
		if s > bs: bs = s; best = v
		if a == 0.0 and s > 0.98: break
	return best if bs > -1.5 else Vector3.ZERO

# ---------------------------------------------------------------- damage
func receive(h: Dictionary) -> String:
	if state == "guard": guarding = true
	var o := super.receive(h)
	if o == "hit" and not dead and target:
		if not fighting(): alert(target.global_position)
		if h.kind == "crit" and state != "stagger": stagger(h)
		if kd.has("boss") and not enraged and hp < max_hp * 0.5: enraged = true; _rage()
	return o
func _rage() -> void:
	flame.amount_ratio = 1.0; Fx.ring(global_position, 4.0, 0.6, Color(0.4, 0.8, 2.2, 0.9)); Fx.flash(center() + Vector3.UP, Color(0.35, 0.6, 1), 9, 14, 0.8); Snd.play3d("roar", center(), 3, 1.25); Game.shake(0.4, global_position)
	var pm: ParticleProcessMaterial = flame.process_material; pm.scale_max = 2.0; pm.initial_velocity_max = 2.4
func stagger(h: Dictionary) -> void:
	if state == "held": return
	super.stagger(h); drop_token(); remove_meta("shot"); remove_meta("chained"); if kd.has("elite") or kd.has("boss"): state_len = 2.0; crit_open = 2.0; super_armour = 7.0; rig.play("m/Parried", 0.08); Snd.play3d("clang", center(), 2, 0.5)
func parried() -> void: super.parried(); drop_token(); remove_meta("chained")

func die(h: Dictionary) -> void:
	drop_token(); super.die(h); if flame: flame.emitting = false; flame.get_parent().get_child(1).visible = false
	remove_from_group("fighters"); Game.add_ash(int(randf_range(kd.ash[0], kd.ash[1] + 1))); if uid != "" and (kd.has("boss") or kd.has("elite")): Game.set_flag(uid)
	for l in LOOT[who]:
		if randf() > l[2] or (l[0] == "weapon" and l[1] in Game.data.weapons) or (l[0] == "armour" and l[1] in Game.data.armours): continue
		Pickup.drop(get_parent(), global_position + Vector3(randf_range(-0.5, 0.5), 0.3, randf_range(-0.5, 0.5)), l[0], l[1])

var settle := 0.0
var gone := false
func _dead_tick(dt: float) -> void:
	if gone: return
	rig.act_t = minf(rig.act_t + dt, rig.act_len); if rag.active and settle < 0.6: rag.drive(dt); rig.mod.dt = dt; rig.advance(dt)
	settle = settle + dt if state_t > 1.2 and rag.speed() < 0.22 else 0.0; state_t += dt
	if rag.active and (settle > 0.6 or state_t > 7.0):   # freeze the final pose into the skeleton and drop the physics cost
		rag.write_pose(rig.skel); rig.mod.active = false; rag.finish(); gone = true; get_tree().create_timer(28.0).timeout.connect(_dissolve)
func _dissolve() -> void:
	if not is_inside_tree(): return
	var t := create_tween(); t.tween_method(func(v): rig.inst("dissolve", v), 0.0, 1.0, 3.0); t.tween_callback(queue_free)
