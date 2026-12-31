extends Node
## Material library. Blender exports name their slots; this maps each name to a finished game material.

var cache := {}
var noise: Texture2D

func _ready() -> void:
	noise = _noise_tex()

func _noise_tex() -> Texture2D:
	var n := FastNoiseLite.new(); n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; n.frequency = 0.012; n.fractal_octaves = 5; n.seed = 4
	var img := n.get_seamless_image(256, 256); img.convert(Image.FORMAT_L8)
	img.generate_mipmaps(); return ImageTexture.create_from_image(img)

func tex(n: String) -> Texture2D:
	return load("res://assets/tex/%s.jpg" % n)

func stone(set_name: String, tint := Color.WHITE, scale := 0.5, moss := 0.5, sat := 0.6, world_uv := 0.0, depth := 1.2, edge := 0.35) -> ShaderMaterial:
	var key := "st_%s_%s_%s_%s_%s_%s" % [set_name, tint.to_html(), scale, moss, sat, world_uv]
	if cache.has(key): return cache[key]
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/stone.gdshader")
	m.set_shader_parameter("albedo_tex", tex(set_name + "_d")); m.set_shader_parameter("normal_tex", tex(set_name + "_n")); m.set_shader_parameter("arm_tex", tex(set_name + "_arm"))
	m.set_shader_parameter("moss_tex", tex("forrest_ground_01_d")); m.set_shader_parameter("noise_tex", noise); m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("uv_scale", scale); m.set_shader_parameter("moss", moss); m.set_shader_parameter("saturation", sat); m.set_shader_parameter("world_uv", world_uv); m.set_shader_parameter("normal_depth", depth); m.set_shader_parameter("edge_light", edge)
	cache[key] = m; return m

func worn(key: String, d: Dictionary) -> ShaderMaterial:
	if cache.has(key): return cache[key]
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/armour.gdshader")
	var t: String = d.get("tex", "metal_plate_02")
	m.set_shader_parameter("detail_albedo", tex(t + "_d")); m.set_shader_parameter("detail_normal", tex(t + "_n")); m.set_shader_parameter("noise_tex", noise)
	for k in d: if k != "tex": m.set_shader_parameter(k, d[k])
	cache[key] = m; return m

## Theme picks the look of shared slots: "ruin" for castle masonry, "village", "crypt", or a character name.
func get_mat(slot: String, theme := "") -> Material:
	match slot:
		"stone":
			if theme == "village": return stone("castle_wall_varriation", Color(0.62, 0.60, 0.57), 0.5, 0.9, 0.45)
			if theme == "crypt": return stone("mossy_stone_wall", Color(0.62, 0.62, 0.60), 0.4, 0.55, 0.4)
			return stone("medieval_blocks_03", Color(0.70, 0.71, 0.72), 0.34, 0.75, 0.35)
		"stone_trim": return stone("plastered_stone_wall", Color(1.55, 1.52, 1.46), 0.55, 0.6, 0.35, 0.0, 1.5, 0.6)
		"plaster": return stone("worn_mossy_plasterwall", Color(0.60, 0.55, 0.47), 0.42, 0.6, 0.7)
		"roof": return stone("roof_slates_02", Color(0.40, 0.42, 0.46), 0.5, 0.9, 0.3)
		"bark": return stone("bark_brown_02", Color(0.46, 0.44, 0.42), 0.8, 0.25, 0.4)
		"wood": return worn("wood", {tex="weathered_planks", tint=Color(0.21, 0.165, 0.125), detail=0.95, metallic=0.0, rough=0.85, uv_scale=0.8, normal_depth=1.2, wear_tint=Color(0.3, 0.24, 0.18), grime_amount=0.8})
		"clay": return worn("clay", {tex="worn_mossy_plasterwall", tint=Color(0.33, 0.17, 0.10), detail=0.8, metallic=0.0, rough=0.8, uv_scale=2.0, wear_tint=Color(0.45, 0.28, 0.18)})
		"iron":
			if theme == "vorgan": return worn("iron_v", {grime=Color(0.02, 0.018, 0.017), tint=Color(0.125, 0.128, 0.140), detail=0.55, rough=0.40, uv_scale=1.4, normal_depth=0.9, wear_tint=Color(0.46, 0.47, 0.50), rust=0.07, grime_amount=0.45})
			if theme == "executioner": return worn("iron_e", {tint=Color(0.075, 0.075, 0.082), detail=0.5, rough=0.36, uv_scale=1.8, wear_tint=Color(0.42, 0.43, 0.46), rust=0.05})
			return worn("iron", {tex="rusty_metal_04", tint=Color(0.17, 0.16, 0.16), detail=0.6, rough=0.55, uv_scale=1.2, wear_tint=Color(0.42, 0.41, 0.40), rust=0.35})
		"plate":
			if theme in ["soldier", "crossbow", "thrall"]: return worn("plate_r", {tex="rusty_metal_04", tint=Color(0.30, 0.28, 0.26), detail=0.6, rough=0.55, uv_scale=1.6, rust=0.26, grime_amount=0.8, wear_tint=Color(0.5, 0.47, 0.44)})
			if theme == "castellan": return worn("plate_c", {tint=Color(0.27, 0.28, 0.32), detail=0.45, rough=0.36, uv_scale=2.0, rust=0.15, wear_tint=Color(0.75, 0.75, 0.78)})
			return worn("plate", {tint=Color(0.44, 0.45, 0.48), detail=0.42, rough=0.33, uv_scale=2.2, normal_depth=0.55, rust=0.06, grime_amount=0.62, wear_tint=Color(0.86, 0.86, 0.88)})
		"trim": return worn("trim", {tint=Color(0.50, 0.36, 0.15), detail=0.3, rough=0.36, wear_tint=Color(0.86, 0.68, 0.36), grime_amount=0.8})
		"gold": return worn("gold", {tint=Color(0.58, 0.40, 0.14), detail=0.35, rough=0.34, wear_tint=Color(0.95, 0.75, 0.38), grime_amount=0.9})
		"mail": return worn("mail", {tex="mail/chainmail", tint=Color(0.30, 0.30, 0.32), detail=0.9, rough=0.45, uv_scale=3.2, normal_depth=1.4, grime_amount=0.55, rust=0.12 if theme == "" or theme == "knight" else 0.45})
		"leather": return worn("leather", {tex="brown_leather", tint=Color(0.105, 0.062, 0.038), detail=0.85, metallic=0.0, rough=0.62, uv_scale=2.0, normal_depth=0.9, wear_tint=Color(0.26, 0.17, 0.11)})
		"cloth":
			var c := Color(0.145, 0.016, 0.016)
			match theme:
				"soldier": c = Color(0.095, 0.075, 0.058)
				"crossbow": c = Color(0.062, 0.070, 0.060)
				"thrall": c = Color(0.070, 0.060, 0.054)
				"maren": c = Color(0.060, 0.078, 0.115)
				"executioner": c = Color(0.085, 0.010, 0.012)
				"castellan": c = Color(0.022, 0.034, 0.075)
			return worn("cloth_" + theme, {tex="denim_fabric_05", tint=c, detail=0.8, metallic=0.0, rough=0.95, uv_scale=2.4, normal_depth=1.0, wear_tint=c * 1.6, backlight=0.35, grime_amount=0.75})
		"skin": return worn("skin_" + theme, {tex="worn_mossy_plasterwall", tint=Color(0.205, 0.185, 0.165), detail=0.55, metallic=0.0, rough=0.58, uv_scale=1.3, normal_depth=0.5, grime=Color(0.05, 0.022, 0.018), grime_amount=0.75})
		"dark":
			var d := StandardMaterial3D.new(); d.albedo_color = Color(0.004, 0.004, 0.005); d.roughness = 1.0; d.metallic_specular = 0.0
			if cache.has("dark"): return cache["dark"]
			cache["dark"] = d; return d
		"glow":
			var e := {tint=Color(0.2, 0.05, 0.02), metallic=0.0, detail=0.2, emission=Color(1.0, 0.36, 0.08), emission_energy=5.0, grime_amount=0.0}
			if theme == "castellan" or theme == "greatsword": e.emission = Color(0.35, 0.62, 1.0)
			return worn("glow_" + theme, e)
		"ember": return worn("ember", {tint=Color(0.05, 0.02, 0.01), metallic=0.0, emission=Color(1.0, 0.27, 0.04), emission_energy=5.5, grime_amount=0.0})
		"glass":
			if theme == "flask":
				return worn("flask", {tint=Color(0.30, 0.05, 0.02), metallic=0.0, rough=0.08, detail=0.0, emission=Color(1.0, 0.35, 0.05), emission_energy=0.9, grime_amount=0.1})
			if cache.has("glass"): return cache["glass"]
			var g := StandardMaterial3D.new(); g.albedo_color = Color(0.16, 0.05, 0.06, 0.8); g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; g.roughness = 0.15; g.cull_mode = BaseMaterial3D.CULL_DISABLED; g.emission_enabled = true; g.emission = Color(0.10, 0.03, 0.05); g.backlight_enabled = true; g.backlight = Color(0.5, 0.15, 0.2)
			cache["glass"] = g; return g
		"needles":
			if cache.has("needles"): return cache["needles"]
			var f := ShaderMaterial.new(); f.shader = load("res://shaders/foliage.gdshader"); f.set_shader_parameter("albedo_tex", load("res://assets/tex/bough.png")); f.set_shader_parameter("tint", Color(0.42, 0.47, 0.38)); cache["needles"] = f; return f
	push_warning("no material for slot " + slot); return worn("plate", {})

func dress(root: Node, theme := "") -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		dress_mesh(mi, theme)

func dress_mesh(mi: MeshInstance3D, theme := "") -> void:
	for i in mi.mesh.get_surface_count():
		var s := mi.mesh.surface_get_material(i)
		if s and s.resource_name.begins_with("kite"): continue
		mi.set_surface_override_material(i, get_mat(s.resource_name if s else "stone", theme))
