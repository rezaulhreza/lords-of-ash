extends RefCounted
static func weapon(n: String, theme := "") -> Node3D:
	var s: Node = load("res://assets/char/built/weapons.glb").instantiate(); var m: MeshInstance3D = s.find_child(n, true, false); m.get_parent().remove_child(m); m.owner = null; s.free(); m.position = Vector3.ZERO; var h := Node3D.new(); h.add_child(m); Mats.dress_mesh(m, theme if theme else n); return h
static func shield() -> Node3D:
	var s: Node3D = load("res://assets/models/kite_shield/kite_shield.gltf").instantiate(); var h := Node3D.new(); h.add_child(s); return h
static func arm(g: Rig, who: String) -> void:
	match who:
		"knight": g.equip(weapon("longsword")); g.equip_shield(shield())
		"soldier": g.equip(weapon("ruinsword"))
		"vorgan": g.equip(weapon("tyrant_hammer", "vorgan"), false, 0.0, -0.25)
		"executioner": g.equip(weapon("headsman", "executioner"), false, 0.0, -0.18)
		"castellan": g.equip(weapon("greatsword"), false, 0.0, 0.0)
