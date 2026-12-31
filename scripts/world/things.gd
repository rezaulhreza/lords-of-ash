class_name Things
extends RefCounted
## Interactive objects: sanctuary flames, levers, portcullises, doors, chests, ladders and people.

class Shrine extends Node3D:
	var id := ""; var title := ""; var label := "Rest"; var fire: Fire; var lit := false
	func _ready() -> void:
		add_to_group("interact"); add_to_group("shrines"); fire = Fire.new(); fire.s = 0.9; fire.energy = 2.6; fire.reach = 13; fire.shadow = true; fire.position = Vector3(0, 0.55, 0); add_child(fire); set_lit(Game.data.shrines.has(id))
	func set_lit(v: bool) -> void: lit = v; fire.visible = v; fire.set_process(v); label = "Rest at %s" % title if v else "Kindle the flame"
	func can_use() -> bool: return true
	func spot() -> Vector3: return global_position + global_transform.basis.z.normalized() * 2.0
	func use(p: Player) -> void:
		if not lit:
			p.busy("u/Interact", 1.0); await get_tree().create_timer(0.5).timeout; set_lit(true); Game.data.shrines.append(id); Game.data.shrine = id; Snd.play3d("ignite", global_position, 6, 0.8); Snd.play3d("bell", global_position, -10, 1.0); Fx.burst("embers", global_position + Vector3.UP * 0.7); Fx.burst("fire", global_position + Vector3.UP * 0.6); Fx.flash(global_position + Vector3.UP, Color(1, 0.6, 0.25), 7, 14, 1.0); Game.hud.banner("SANCTUARY KINDLED", title); Game.save_game(); return
		Game.data.shrine = id; Game.world.rest(self)

class Lever extends Node3D:
	var flag := ""; var label := "Pull the lever"; var arm: Node3D; var on := false; signal pulled
	func _ready() -> void: add_to_group("interact"); on = Game.flag(flag); arm.rotation.x = 0.7 if on else -0.7
	func can_use() -> bool: return not on
	func use(p: Player) -> void:
		on = true; var d := global_position - p.global_position; p.yaw = atan2(d.x, d.z); p.busy("m/OpenLeverFloor30Deg", 1.5); await get_tree().create_timer(0.55).timeout; Snd.play3d("ratchet", global_position, 3); var t := create_tween(); t.tween_property(arm, "rotation:x", 0.7, 0.5).set_trans(Tween.TRANS_BACK); await t.finished; Game.set_flag(flag); pulled.emit()

class Gate extends Node3D:   # portcullis
	var flag := ""; var rise := 5.6; var body: StaticBody3D; var m: Node3D
	func setup(open: bool) -> void: if open: m.position.y = rise; body.collision_layer = 0
	func open() -> void:
		Snd.play3d("gate", global_position, 5); Snd.play3d("chain", global_position, 2); var t := create_tween(); t.tween_property(m, "position:y", rise, 3.0).set_trans(Tween.TRANS_SINE); t.parallel().tween_callback(func(): body.collision_layer = 0).set_delay(1.4); await t.finished; Snd.play3d("slam", global_position + Vector3.UP * 4, -4, 1.3); Game.shake(0.2, global_position)
	func shut() -> void: body.collision_layer = 1; var t := create_tween(); t.tween_property(m, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); await t.finished; Snd.play3d("slam", global_position, 3); Snd.play3d("clang", global_position, 2, 0.5); Game.shake(0.35, global_position); Fx.dust(global_position, 2.0, 14)

class SwingGate extends Node3D:   # barred from the far side: opens only from +Z local
	var flag := ""; var label := "Open"; var leaf: Node3D; var body: StaticBody3D; var on := false; var said := false
	func _ready() -> void: add_to_group("interact"); on = Game.flag(flag); if on: _swing()
	func _swing() -> void: leaf.rotation.y = -1.75; body.collision_layer = 0
	func can_use() -> bool: return not on
	func use(p: Player) -> void:
		var side := global_transform.basis.z.dot(p.global_position - global_position)
		if side < 0.0: Game.say("Barred from the other side"); Snd.play3d("clang", global_position, -4, 0.6); return
		on = true; Game.set_flag(flag); p.busy("m/OpenGate", 1.6, 1.2); Snd.play3d("creak", global_position, 5, 0.6); Snd.play3d("gate", global_position, -3, 1.3); var t := create_tween(); t.tween_property(leaf, "rotation:y", -1.75, 1.6).set_trans(Tween.TRANS_SINE); t.tween_callback(func(): body.collision_layer = 0); Game.hud.banner("SHORTCUT OPENED", "The Postern"); Game.save_game()

class Chest extends Node3D:
	var flag := ""; var label := "Open"; var loot := []; var lid: Node3D; var on := false
	func _ready() -> void: add_to_group("interact"); on = Game.flag(flag); if on and lid: lid.rotation.x = -1.6
	func can_use() -> bool: return not on
	func use(p: Player) -> void:
		on = true; Game.set_flag(flag); var d := global_position - p.global_position; p.yaw = atan2(d.x, d.z); p.busy("m/OpenChest", 1.3); Snd.play3d("creak", global_position, 2, 0.8); if lid: create_tween().tween_property(lid, "rotation:x", -1.6, 0.9).set_trans(Tween.TRANS_SINE).set_delay(0.3)
		await get_tree().create_timer(1.0).timeout; for l in loot: Game.give(l[0], l[1], l[2] if l.size() > 2 else 1); Game.hud.loot(Pickup.title_of(l[0], l[1]), Pickup.text_of(l[0], l[1]), l[0], l[2] if l.size() > 2 else 1)
		Snd.play("pickup", -3); Game.save_game()

class Ladder extends Node3D:
	var label := "Climb"; var top := false; var base: Node3D
	func _ready() -> void: add_to_group("interact")
	func can_use() -> bool: return true
	func use(p: Player) -> void: p.climb(base, top)

class Maren extends Node3D:
	var label := "Talk"; var rig: Rig; var step := 0; var busy := false; var t := 0.0; var talk := 0.0
	const FIRST := ["maren_01", "maren_02", "maren_03", "maren_04"]
	func _ready() -> void:
		add_to_group("interact"); rig = Rig.new(); add_child(rig); rig.setup("maren", 0.96); rig.play("u/Idle_Talking", 0.01); rig.mod.feet_on = true
	func can_use() -> bool: return not busy
	func _physics_process(dt: float) -> void:
		if not is_instance_valid(Game.player) or Game.player.global_position.distance_to(global_position) > 45: return
		t += dt; talk -= dt; var d: Vector3 = Game.player.global_position - global_position; rig.act_t = fmod(rig.act_t + dt * (1.0 if talk > 0 else 0.35), rig.act_len); var l := d.rotated(Vector3.UP, -global_rotation.y); rig.mod.look_goal = Vector2(clampf(atan2(l.x, l.z), -1.0, 1.0), 0.05 * sin(t * 5.0) if talk > 0 else 0.0) if d.length() < 9 else Vector2.ZERO; rig.advance(dt)
	func use(_p: Player) -> void:
		busy = true; var lines := []
		if Game.flag("vorgan") and not Game.flag("maren_end"): lines = ["maren_06"]; Game.set_flag("maren_end")
		elif not Game.flag("maren"): lines = FIRST
		else: lines = ["maren_05"]
		for n in lines:
			Snd.voice(n, self); talk = load("res://assets/voice/%s.mp3" % n).get_length(); var w := 0.0
			while w < talk + 0.5: await get_tree().physics_frame; w += 1.0 / 60; if global_position.distance_to(Game.player.global_position) > 14: break
			if n == "maren_04" and not Game.flag("maren"): Game.set_flag("maren"); Game.give("flask", ""); Game.hud.loot(Pickup.title_of("flask", ""), Pickup.text_of("flask", ""), "flask", 1); Snd.play("pickup", -3)
		busy = false
