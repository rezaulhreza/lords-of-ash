extends Node3D
## Prints when the weapon tip is moving fast in each attack clip (used to author damage windows).
func _ready() -> void:
	for job in [["knight", "longsword", 0.0, 1.0, ["Slash1", "Slash2", "Slash3", "SlashL1", "SlashUppercut", "SlashRelease", "Stab1", "LightJumpAttack", "ShieldBash", "ThrowR"]], ["knight", "tyrant_hammer", -0.25, 1.25, ["Heavy1", "Heavy2", "HeavySpin", "HeavyUppercut", "HeavyRelease", "HeavyJumpAttack"]]]:
		var g := Rig.new(); add_child(g); g.setup(job[0]); g.mod.feet_on = false; g.equip(load("res://tools/arm.gd").weapon(job[1]), false, 0.0, job[2]); await get_tree().process_frame
		for c in job[4]:
			var n: String = "m/" + c; g.play(n, 0.001); var L := g.act_len; var last := Vector3.ZERO; var out := []; var root := g.root_delta(n, 0, L)
			var t := 0.0
			while t < L:
				g.act_t = t; g.advance(0.034); g.skel.force_update_all_bone_transforms(); await get_tree().process_frame
				var p := g.weapon.global_transform * Vector3(0, job[3], 0) if c != "ShieldBash" else g.bone_pos("LeftHand"); var v := (p - last).length() / 0.034 if t > 0 else 0.0; last = p; out.append("%.2f:%d/%.1f" % [t, v, p.y]); t += 0.034
			var hot := []; for o in out: if int(o.split(":")[1].split("/")[0]) >= (6 if c != "ShieldBash" else 2): hot.append(o)
			print("LOG ", c, " len ", snappedf(L, 0.01), " root ", root.snapped(Vector3.ONE * 0.01), " hot ", " ".join(hot))
	get_tree().quit()
