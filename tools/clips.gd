extends SceneTree
func _init():
	var l = load("res://assets/char/MeleeLib.res"); var o = []
	for a in l.get_animation_list(): if not a.begins_with("root-"): o.append("%s:%.2f" % [a, l.get_animation(a).length])
	print(" ".join(o)); var u = load("res://assets/char/ual.gltf").instantiate(); var ap = u.find_children("*", "AnimationPlayer", true, false)[0]; print(" ".join(ap.get_animation_list())); quit()
