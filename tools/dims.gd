extends SceneTree
func _init():
	for f in ["kit", "props", "trees"]:
		var s = load("res://assets/models/%s.glb" % f).instantiate(); var o = []
		for m in s.find_children("*", "MeshInstance3D", true, false):
			if "_p" in m.name: continue
			var b = m.get_aabb(); o.append("%s [%.1f %.1f %.1f | %.1f %.1f %.1f]" % [m.name, b.position.x, b.position.y, b.position.z, b.end.x, b.end.y, b.end.z])
		print(f, ": ", "; ".join(o))
	for d in DirAccess.get_directories_at("res://assets/models"):
		var p = "res://assets/models/%s/%s.gltf" % [d, d]; if not ResourceLoader.exists(p): continue
		var s = load(p).instantiate(); var bb; var n = 0; var tr = 0
		for m in s.find_children("*", "MeshInstance3D", true, false):
			var t = m.transform; var q = m.get_parent(); while q and q is Node3D: t = q.transform * t; q = q.get_parent()
			var b = t * m.get_aabb(); bb = b if bb == null else bb.merge(b); n += 1; tr += m.mesh.get_faces().size() / 3
		if bb: print("%s n%d tris%d [%.2f %.2f %.2f | %.2f %.2f %.2f]" % [d, n, tr, bb.position.x, bb.position.y, bb.position.z, bb.end.x, bb.end.y, bb.end.z])
	quit()
