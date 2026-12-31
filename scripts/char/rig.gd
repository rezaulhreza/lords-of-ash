class_name Rig
extends Node3D
## Skeleton, animation blending and procedural layers for one humanoid.
## Full-body actions run on this rig's own clock, so hit-stop, time-warped wind-ups and attack windows are frame exact.

const UPPER := ["Spine", "Chest", "UpperChest", "Neck", "Head", "Jaw", "LeftEye", "RightEye", "LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand"]
static var libs := {}

var model: Node3D
var skel: Skeleton3D
var player: AnimationPlayer
var tree: AnimationTree
var mod: BodyMod
var theme := ""
var size := 1.0
var stance := "light"
var loco := Vector2.ZERO
var loco_rate := 1.0
var guard := 0.0
var guard_goal := 0.0
var act_name := ""
var act_t := 0.0
var act_len := 0.0
var act_w := 0.0
var act_goal := 0.0
var act_fade := 0.12
var slot := 0
var xf := 0.0
var xf_goal := 0.0
var slot_nodes: Array[AnimationNodeAnimation] = []
var hold: Array[float] = [0.0, 0.0]
var weapon: Node3D
var offhand: Node3D
var hand_r: BoneAttachment3D
var hand_l: BoneAttachment3D
var meshes: Array[MeshInstance3D] = []
var worn := ""

static func _load_libs() -> void:
	if not libs.is_empty(): return
	libs["m"] = load("res://assets/char/MeleeLib.res")
	var u: Node = load("res://assets/char/ual.gltf").instantiate()
	var ap: AnimationPlayer = u.find_children("*", "AnimationPlayer", true, false)[0]
	libs["u"] = ap.get_animation_library(ap.get_animation_library_list()[0]); u.free()
	for a in ["LightIdle", "LightWalking", "LightRunning", "LightStrafeL", "LightStrafeR", "LightStrafeLwalk", "LightStrafeRwalk", "LightStrafe45L", "LightStrafe45R", "HeavyIdle", "HeavyWalking", "HeavyRunning", "HeavyStrafeL", "HeavyStrafeR", "HeavyStrafeLWalk", "HeavyStrafeRWalk", "HeavyStrafe45L", "HeavyStrafe45R", "Sprint", "Guarding", "LadderClimbing", "Ladder_idle", "LightFalling", "HeavyFalling"]:
		libs["m"].get_animation(a).loop_mode = Animation.LOOP_LINEAR
	for a in libs["u"].get_animation_list(): if a.ends_with("Loop"): libs["u"].get_animation(a).loop_mode = Animation.LOOP_LINEAR

static func clip(n: String) -> Animation:
	_load_libs(); var p := n.split("/"); return libs[p[0]].get_animation(p[1])

func setup(who: String, p_size := 1.0, p_stance := "light") -> Rig:
	theme = who; size = p_size; stance = p_stance; _load_libs()
	model = load("res://assets/char/built/%s.glb" % who).instantiate(); add_child(model); model.scale = Vector3.ONE * size
	skel = model.find_children("*", "Skeleton3D", true, false)[0]; Mats.dress(model, who)
	for m in model.find_children("*", "MeshInstance3D", true, false): meshes.append(m)
	player = AnimationPlayer.new(); skel.get_parent().add_child(player); player.root_node = player.get_path_to(skel.get_parent())
	skel.owner = skel.get_parent(); skel.unique_name_in_owner = true
	for k in libs: player.add_animation_library(k, libs[k])
	_build_tree()
	mod = BodyMod.new(); mod.rig = self; skel.add_child(mod); mod.setup()
	hand_r = BoneAttachment3D.new(); skel.add_child(hand_r); hand_r.bone_name = "RightHand"
	hand_l = BoneAttachment3D.new(); skel.add_child(hand_l); hand_l.bone_name = "LeftHand"
	return self

## Swaps the visible body for another character's armour. Every character shares this skeleton, so skins bind directly.
func wear(who: String) -> void:
	if worn == who or worn == "" and who == theme: return
	worn = who; for m in meshes: m.queue_free()
	meshes.clear(); var o: Node3D = load("res://assets/char/built/%s.glb" % who).instantiate()
	for m: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false): m.get_parent().remove_child(m); m.owner = null; skel.add_child(m); m.skeleton = NodePath(".."); meshes.append(m); m.layers = 2; Mats.dress_mesh(m, who)
	o.free()

func _anim(n: String, back := false) -> AnimationNodeAnimation:
	var a := AnimationNodeAnimation.new(); a.animation = n
	if back: a.play_mode = AnimationNodeAnimation.PLAY_MODE_BACKWARD
	return a

func _space(h: bool) -> AnimationNodeBlendSpace2D:
	var s := AnimationNodeBlendSpace2D.new(); s.min_space = Vector2(-2, -2); s.max_space = Vector2(2, 2); s.sync = true; s.auto_triangles = true
	var p := "m/Heavy" if h else "m/Light"; var w := "Walk" if h else "walk"
	s.add_blend_point(_anim(p + "Idle"), Vector2.ZERO, -1, "p1")
	s.add_blend_point(_anim(p + "Walking"), Vector2(0, 0.5), -1, "p2"); s.add_blend_point(_anim(p + "Running"), Vector2(0, 1), -1, "p3"); s.add_blend_point(_anim("m/Sprint"), Vector2(0, 1.6), -1, "p4")
	s.add_blend_point(_anim(p + "StrafeL" + w), Vector2(0.5, 0), -1, "p5"); s.add_blend_point(_anim(p + "StrafeR" + w), Vector2(-0.5, 0), -1, "p6")
	s.add_blend_point(_anim(p + "StrafeL"), Vector2(1, 0), -1, "p7"); s.add_blend_point(_anim(p + "StrafeR"), Vector2(-1, 0), -1, "p8")
	s.add_blend_point(_anim(p + "Strafe45L"), Vector2(0.75, 0.75), -1, "p9"); s.add_blend_point(_anim(p + "Strafe45R"), Vector2(-0.75, 0.75), -1, "p10")
	s.add_blend_point(_anim(p + "Walking", true), Vector2(0, -0.5), -1, "p11"); s.add_blend_point(_anim(p + "Running", true), Vector2(0, -1), -1, "p12")
	s.add_blend_point(_anim(p + "Strafe45R", true), Vector2(0.75, -0.75), -1, "p13"); s.add_blend_point(_anim(p + "Strafe45L", true), Vector2(-0.75, -0.75), -1, "p14")
	return s

func _build_tree() -> void:
	var b := AnimationNodeBlendTree.new()
	b.add_node("light", _space(false)); b.add_node("heavy", _space(true)); b.add_node("crouch", _crouch())
	b.add_node("st", AnimationNodeBlend2.new()); b.connect_node("st", 0, "light"); b.connect_node("st", 1, "heavy")
	b.add_node("cr", AnimationNodeBlend2.new()); b.connect_node("cr", 0, "st"); b.connect_node("cr", 1, "crouch")
	b.add_node("rate", AnimationNodeTimeScale.new()); b.connect_node("rate", 0, "cr")
	b.add_node("guard_a", _anim("m/Guarding"))
	var g := AnimationNodeBlend2.new(); g.filter_enabled = true
	for n in UPPER: g.set_filter_path(NodePath("%GeneralSkeleton:" + n), true)
	for s in ["Left", "Right"]:
		for f in ["ThumbMetacarpal", "ThumbProximal", "ThumbDistal", "IndexProximal", "IndexIntermediate", "IndexDistal", "MiddleProximal", "MiddleIntermediate", "MiddleDistal", "RingProximal", "RingIntermediate", "RingDistal", "LittleProximal", "LittleIntermediate", "LittleDistal"]: g.set_filter_path(NodePath("%GeneralSkeleton:" + s + f), true)
	b.add_node("guard", g); b.connect_node("guard", 0, "rate"); b.connect_node("guard", 1, "guard_a")
	for i in 2:
		var a := _anim("m/LightIdle"); slot_nodes.append(a); b.add_node("a%d" % i, a)
		b.add_node("sk%d" % i, AnimationNodeTimeSeek.new()); b.connect_node("sk%d" % i, 0, "a%d" % i)
	b.add_node("xf", AnimationNodeBlend2.new()); b.connect_node("xf", 0, "sk0"); b.connect_node("xf", 1, "sk1")
	b.add_node("act", AnimationNodeBlend2.new()); b.connect_node("act", 0, "guard"); b.connect_node("act", 1, "xf")
	b.connect_node("output", 0, "act")
	tree = AnimationTree.new(); tree.tree_root = b; tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.get_parent().add_child(tree); tree.anim_player = tree.get_path_to(player); tree.active = true
	tree.set("parameters/st/blend_amount", 1.0 if stance == "heavy" else 0.0)

func _crouch() -> AnimationNodeBlendSpace1D:
	var s := AnimationNodeBlendSpace1D.new(); s.min_space = 0; s.max_space = 1; s.add_blend_point(_anim("u/Crouch_Idle"), 0.0, -1, "p15"); s.add_blend_point(_anim("u/Crouch_Fwd"), 1.0, -1, "p16"); return s

func set_stance(s: String) -> void:
	stance = s; tree.set("parameters/st/blend_amount", 1.0 if s == "heavy" else 0.0)

func play(n: String, fade := 0.12, from := 0.0) -> void:
	if act_w > 0.02 or act_goal > 0.0:
		hold[slot] = act_t; slot = 1 - slot; xf_goal = float(slot)
	else: xf_goal = float(slot); xf = xf_goal
	slot_nodes[slot].animation = n; act_name = n; act_t = from; act_len = clip(n).length; act_fade = maxf(fade, 0.001); act_goal = 1.0

func stop(fade := 0.18) -> void:
	act_goal = 0.0; act_fade = maxf(fade, 0.001)

func advance(dt: float) -> void:
	if act_goal > 0.0 or act_w > 0.0:
		act_w = move_toward(act_w, act_goal, dt / act_fade); xf = move_toward(xf, xf_goal, dt / act_fade)
		tree.set("parameters/sk%d/seek_request" % slot, clampf(act_t, 0.0, act_len - 0.002)); tree.set("parameters/sk%d/seek_request" % (1 - slot), hold[1 - slot])
	guard = move_toward(guard, guard_goal, dt * 7.0)
	tree.set("parameters/light/blend_position", loco); tree.set("parameters/heavy/blend_position", loco); tree.set("parameters/crouch/blend_position", minf(1.0, loco.length() * 2.0))
	tree.set("parameters/rate/scale", loco_rate); tree.set("parameters/guard/blend_amount", smoothstep(0.0, 1.0, guard))
	tree.set("parameters/xf/blend_amount", smoothstep(0.0, 1.0, xf)); tree.set("parameters/act/blend_amount", smoothstep(0.0, 1.0, act_w))
	mod.dt = dt; tree.advance(dt)

var _root_cache := {}
## Displacement authored into the "root-" version of a clip between two times, in rig space (x left, z forward).
func root_delta(n: String, a: float, b: float) -> Vector3:
	var k := n.replace("m/", "m/root-")
	if not _root_cache.has(k):
		var tr := -1; var an: Animation = null
		if libs["m"].has_animation(k.substr(2)):
			an = clip(k)
			for i in an.get_track_count():
				if an.track_get_type(i) == Animation.TYPE_POSITION_3D and str(an.track_get_path(i)).ends_with(":Root"): tr = i
		_root_cache[k] = [an, tr]
	var c: Array = _root_cache[k]
	if c[1] < 0: return Vector3.ZERO
	return (c[0].position_track_interpolate(c[1], b) - c[0].position_track_interpolate(c[1], a)) * size

## Puts a weapon in the fist. Weapon models have the grip at the origin and the blade along +Y, edge along X.
func equip(node: Node3D, left := false, tilt := 0.0, grip_y := 0.0) -> void:
	var at := hand_l if left else hand_r; var old := offhand if left else weapon
	if old and is_instance_valid(old) and (not left or old.get_parent() == hand_l): old.queue_free()
	at.add_child(node)
	var s := 1.0 if left else -1.0; var b := Basis(Vector3(s, 0, 0), Vector3(0, sin(tilt), cos(tilt)), Vector3(s, 0, 0).cross(Vector3(0, sin(tilt), cos(tilt))))
	var rest := skel.get_bone_global_rest(skel.find_bone("LeftHand" if left else "RightHand"))
	node.transform = rest.affine_inverse() * Transform3D(b, Vector3(s * 0.808, rest.origin.y - 0.030, rest.origin.z + 0.004) - b.y * grip_y)
	if left: offhand = node
	else: weapon = node

func equip_shield(node: Node3D, face_offset := 0.075) -> void:
	if offhand: offhand.queue_free()
	var at := BoneAttachment3D.new(); skel.add_child(at); at.bone_name = "LeftLowerArm"; at.add_child(node); offhand = node
	var rest := skel.get_bone_global_rest(skel.find_bone("LeftLowerArm"))
	# strapped to the outer forearm: shield top points past the elbow side, face away from the arm
	node.transform = rest.affine_inverse() * Transform3D(Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)) , Vector3(0.63, rest.origin.y + face_offset, rest.origin.z))

func bone_pos(n: String) -> Vector3:
	return skel.global_transform * pose(n).origin
func pose(n: String) -> Transform3D: return mod.live[n] if mod.live.has(n) else skel.get_bone_global_pose(mod.ids[n])

func inst(p: String, v: Variant) -> void:
	for m in meshes: m.set_instance_shader_parameter(p, v)
	for w in [weapon, offhand]:
		if is_instance_valid(w): for m in w.find_children("*", "MeshInstance3D", true, false): m.set_instance_shader_parameter(p, v)
