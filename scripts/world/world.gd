class_name World
extends Node3D
## The whole slice as one connected place: crypt, cathedral, forest, village, bridge, castle and the Tyrant's court.

signal built
var b: Builder
var land: Terrain
var env: Environment
var sun: DirectionalLight3D
var sky: ShaderMaterial
var fill: DirectionalLight3D
var hero: DirectionalLight3D
var rain: GPUParticles3D
var ash: GPUParticles3D
var zone := ""
var foes: Array = []
var posts: Array = []
var shrines := {}
var boss_doors: Array = []
var gate_main: Things.Gate
var plaza_gate: Things.Gate
var vorgan: Vorgan
var castellan: Enemy
var court: Node3D
var t := 0.0
var bolt_t := 9.0
var storm := 0.0
var wet := 0.45
var fight := ""
var fight_t := 0.0
var progress := 0.0
var near_t := 0.0
var flicker := 0.0
var maren: Things.Maren
var pillars: Array = []
var dying := false
const ZONES := {   # fog density, fog colour, ambient colour, ambient energy, volumetric, rain, reverb, room, mood, ambience, exposure
	"crypt": {name="The Forgotten Crypt", fog=0.010, fc=Color(0.020, 0.024, 0.030), amb=Color(0.30, 0.36, 0.46), ae=0.75, vol=0.022, rain=0.0, rv=0.34, room=0.85, mood="crypt", am={"drips": 0.5, "wind_hall": 0.5}, ex=1.85},
	"cathedral": {name="Saint Aldren's Rest", fog=0.0042, fc=Color(0.075, 0.088, 0.105), amb=Color(0.40, 0.47, 0.60), ae=0.78, vol=0.008, rain=0.25, rv=0.16, room=0.7, mood="explore", am={"wind": 0.5, "rain": 0.12}, ex=1.45},
	"forest": {name="The Weeping Wood", fog=0.0080, fc=Color(0.080, 0.095, 0.100), amb=Color(0.38, 0.46, 0.52), ae=0.78, vol=0.013, rain=0.5, rv=0.08, room=0.5, mood="explore", am={"wind": 0.55, "rain": 0.32}, ex=1.5},
	"village": {name="Aldren's Hollow", fog=0.0050, fc=Color(0.100, 0.086, 0.076), amb=Color(0.44, 0.44, 0.46), ae=0.75, vol=0.010, rain=0.15, rv=0.09, room=0.5, mood="village", am={"wind": 0.6, "rain": 0.1}, ex=1.45},
	"bridge": {name="The Oathkeeper's Bridge", fog=0.0036, fc=Color(0.085, 0.092, 0.110), amb=Color(0.42, 0.48, 0.60), ae=0.85, vol=0.006, rain=0.55, rv=0.12, room=0.6, mood="", am={"wind": 0.95, "rain": 0.35}, ex=1.5},
	"castle": {name="Castle Valdreth", fog=0.0070, fc=Color(0.040, 0.044, 0.054), amb=Color(0.34, 0.38, 0.47), ae=1.0, vol=0.013, rain=0.0, rv=0.36, room=0.92, mood="castle", am={"wind_hall": 0.75, "rain": 0.10}, ex=1.85},
	"court": {name="The Broken Throne", fog=0.0060, fc=Color(0.070, 0.062, 0.060), amb=Color(0.38, 0.40, 0.48), ae=0.72, vol=0.014, rain=1.0, rv=0.26, room=0.95, mood="", am={"rain": 0.6, "wind_hall": 0.5}, ex=1.4}}

func zone_at(p: Vector3) -> String:
	if p.y < -2.2 and p.z > 18.0: return "crypt"
	if p.z > -14.0: return "cathedral"
	if p.z > -97.0: return "forest"
	if p.z > -150.0: return "village"
	if p.z > -218.5: return "bridge"
	if p.z > -284.6: return "castle"
	return "court"

func step_(s: String, k: float) -> void: progress = k; if Game.hud: Game.hud.loading(s, k)
func build() -> void:
	Game.world = self; b = Builder.new(self); _sky(); step_("Raising the valley", 0.08); await get_tree().process_frame
	b.group("terrain"); land = Terrain.new(); b.zone.add_child(land); land.build(); step_("Digging the crypt", 0.22); await get_tree().process_frame
	_crypt(); step_("Breaking the cathedral", 0.32); await get_tree().process_frame
	_cathedral(); step_("Growing the forest", 0.42); await get_tree().process_frame
	_forest(); step_("Burning the village", 0.55); await get_tree().process_frame
	_village(); step_("Laying the bridge", 0.66); await get_tree().process_frame
	_bridge(); step_("Filling the castle", 0.76); await get_tree().process_frame
	_castle(); step_("Waking the king", 0.88); await get_tree().process_frame
	_court(); _vista(); apply_quality(); step_("", 1.0); built.emit()

# ------------------------------------------------------------------ sky, light, weather
func _sky() -> void:
	var we := WorldEnvironment.new(); env = Environment.new(); sky = ShaderMaterial.new(); sky.shader = load("res://shaders/sky.gdshader"); sky.set_shader_parameter("pano", load("res://assets/sky/kloppenheim_02_puresky.hdr")); sky.set_shader_parameter("moon_dir", Vector3(-0.45, 0.42, -0.62)); var sk := Sky.new(); sk.sky_material = sky; sk.radiance_size = Sky.RADIANCE_SIZE_128; sk.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = sk; env.background_mode = Environment.BG_SKY; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.15; env.fog_enabled = true; env.fog_sky_affect = 0.10; env.fog_aerial_perspective = 0.35; env.fog_height = -12.0; env.fog_height_density = 0.02
	env.ssao_enabled = true; env.ssao_radius = 1.6; env.ssao_intensity = 2.2; env.glow_enabled = true; env.glow_intensity = 0.35; env.glow_strength = 0.9; env.glow_bloom = 0.02; env.glow_hdr_threshold = 1.3; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE; env.adjustment_enabled = true; env.adjustment_contrast = 1.10; env.adjustment_saturation = 0.90
	env.volumetric_fog_enabled = true; env.volumetric_fog_length = 48; env.volumetric_fog_albedo = Color(0.75, 0.78, 0.85); env.volumetric_fog_ambient_inject = 0.12; env.volumetric_fog_sky_affect = 0.85; env.volumetric_fog_gi_inject = 0; env.volumetric_fog_density = 0.015; env.volumetric_fog_temporal_reprojection_enabled = true; we.environment = env; add_child(we)
	sun = DirectionalLight3D.new(); sun.light_color = Color(0.64, 0.75, 1.0); sun.light_energy = 1.25; sun.look_at_from_position(Vector3(-0.45, 0.62, -0.62) * 10, Vector3.ZERO); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 70; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_blend_splits = true; sun.shadow_bias = 0.05; sun.shadow_normal_bias = 1.6; sun.light_angular_distance = 0.0; sun.light_volumetric_fog_energy = 0.55; add_child(sun)
	fill = DirectionalLight3D.new(); fill.light_color = Color(1.0, 0.56, 0.30); fill.light_energy = 0.30; fill.light_specular = 0.4; fill.look_at_from_position(Vector3(0.6, 0.30, 0.9) * 10, Vector3.ZERO); fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; fill.light_volumetric_fog_energy = 0; add_child(fill); fill.name = "Fill"
	# a soft light that only reaches characters, so a dark figure still has a shape against a dark wall
	hero = DirectionalLight3D.new(); hero.light_color = Color(0.72, 0.80, 1.0); hero.light_energy = 0.6; hero.light_specular = 0.7; hero.light_cull_mask = 2; hero.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; hero.light_volumetric_fog_energy = 0; add_child(hero)
	rain = GPUParticles3D.new(); rain.amount = 1500; rain.lifetime = 0.75; rain.preprocess = 0.7; var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(13, 0.5, 13); pm.direction = Vector3(0.10, -1, 0.05); pm.spread = 2; pm.initial_velocity_min = 15; pm.initial_velocity_max = 19; pm.gravity = Vector3(0, -6, 0); pm.color = Color(0.62, 0.70, 0.82, 0.17); rain.process_material = pm; var q := QuadMesh.new(); q.size = Vector2(0.010, 0.62); var rm := StandardMaterial3D.new(); rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; rm.vertex_color_use_as_albedo = true; rm.cull_mode = BaseMaterial3D.CULL_DISABLED; rm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; rm.distance_fade_min_distance = 1.6; rm.distance_fade_max_distance = 5.0; q.material = rm; rain.draw_pass_1 = q; rain.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY; rain.visibility_aabb = AABB(Vector3(-15, -16, -15), Vector3(30, 20, 30)); rain.local_coords = false; rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rain.collision_base_size = 0.02; pm.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT; add_child(rain)
	var hf := GPUParticlesCollisionHeightField3D.new(); hf.size = Vector3(30, 40, 30); hf.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_256; hf.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED; hf.follow_camera_enabled = true; add_child(hf)
	ash = GPUParticles3D.new(); ash.amount = 220; ash.lifetime = 9; ash.preprocess = 8; var am := ParticleProcessMaterial.new(); am.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; am.emission_box_extents = Vector3(15, 6, 15); am.direction = Vector3(1, -0.4, 0.3); am.initial_velocity_min = 0.2; am.initial_velocity_max = 0.8; am.gravity = Vector3(0, -0.06, 0); am.turbulence_enabled = true; am.turbulence_noise_strength = 0.5; am.turbulence_noise_scale = 4; am.scale_min = 0.4; am.scale_max = 1.3; am.color = Color(0.45, 0.44, 0.43, 0.6); ash.process_material = am; var aq := QuadMesh.new(); aq.size = Vector2(0.022, 0.022); aq.material = Fx._mat("soft", false, true); (aq.material as StandardMaterial3D).proximity_fade_enabled = false; ash.draw_pass_1 = aq; ash.visibility_aabb = AABB(Vector3(-20, -10, -20), Vector3(40, 20, 40)); ash.local_coords = false; add_child(ash)

func apply_quality() -> void:
	if not env: return
	env.volumetric_fog_enabled = Game.settings.fog; env.ssao_enabled = Game.settings.ssao; var near := 0.7 if Game.settings.preset == 0 else 1.0; sun.directional_shadow_max_distance = [45.0, 65.0, 95.0][Game.settings.shadows] * near; rain.amount_ratio = [0.5, 0.8, 1.0][Game.settings.shadows]
	for g in get_tree().get_nodes_in_group("grass"): g.visibility_range_end = [28.0, 42.0, 58.0][Game.settings.shadows] * near

# ------------------------------------------------------------------ crypt
func _crypt() -> void:
	b.group("crypt"); var y := -12.0; var fl := Mats.stone("monastery_stone_floor", Color(0.55, 0.55, 0.54), 0.36, 0.35, 0.4); var vm := Mats.stone("mossy_stone_wall", Color(0.45, 0.45, 0.44), 0.4, 0.3, 0.35)
	b.slab(-6, 40, 6, 97, y, fl); b.vault(0, 40, 97, y + 4.2, 10.6, 5.2, vm)
	for i in 7:
		var z := 93.0 - i * 8.0
		for s in [-1, 1]:
			if i == 3 and s == 1 or i == 1 and s == -1: b.piece("wall_arch", Vector3(s * 5.4, y, z), 90.0 * s, Vector3(1, 1, 0.6), "crypt")
			else: b.piece("wall_solid", Vector3(s * 5.4, y, z), 90.0 * s, Vector3(1, 1, 0.6), "crypt")
	for z in [97.0, 89.0, 81.0, 73.0, 65.0, 57.0, 49.0, 41.5]: b.piece("arch_rib" if z != 65.0 else "arch_rib_broken", Vector3(0, y + 2.6, z), 0, Vector3(0.98, 1.05, 1.0), "crypt", false)
	b.piece("wall_solid", Vector3(-3.4, y, 97.4), 0, Vector3.ONE, "crypt"); b.piece("wall_solid", Vector3(4.6, y, 97.4), 0, Vector3.ONE, "crypt")
	for z in [80.6, 56.6]: b.piece("wall_arch", Vector3(0, y, z), 0, Vector3(1.36, 1, 0.8), "crypt")
	# stairwell up into the nave
	for s in [-1, 1]: b.piece("wall_solid", Vector3(s * 6.6, y, 40.2), 0, Vector3(0.82, 1, 0.7), "crypt")
	for i in 4: b.piece("stairs", Vector3(0, y + i * 3.0, 40.2 - i * 5.04), 0, 1.0, "crypt")
	for i in 3:
		for s in [-1, 1]: b.piece("wall_solid", Vector3(s * 3.75, y - 1 + i * 2.8 - (0.6 if i == 2 else 0.0), 36.0 - i * 8.0), 90.0 * s, Vector3(1, 1 if i < 2 else 0.72, 0.4), "crypt")
	b.vault(0, 32, 40.4, y + 7.0, 7.6, 3.4, vm); b.vault(0, 28.2, 33.0, y + 9.0, 7.6, 2.6, vm)
	# side rooms: an ossuary to the east, a sealed chapel to the west
	b.slab(5, 64, 15, 75, y, fl); b.slab(5, 64, 15, 75, y + 5.4, vm, 0.6, true)
	for q in [[10, 75, 0], [10, 63.4, 180], [15.4, 69.2, 90]]: b.piece("wall_solid", Vector3(q[0], y, q[1]), q[2], Vector3(1.5, 0.58, 0.6), "crypt")
	b.slab(-15, 80, -5, 91, y, fl); b.slab(-15, 80, -5, 91, y + 5.4, vm, 0.6, true)
	for q in [[-10, 91, 0], [-10, 79.4, 180], [-15.4, 85.2, 270]]: b.piece("wall_solid", Vector3(q[0], y, q[1]), q[2], Vector3(1.6, 0.58, 0.6), "crypt")
	# contents
	b.piece("sarcophagus", Vector3(0, y, 92), 0, 1.0, "crypt", false); b.piece("sarc_lid", Vector3(1.35, y + 0.35, 92.4), 6, 1.0, "crypt").rotation_degrees.z = -62
	for q in [[-3.6, 91], [3.6, 91], [-3.6, 88.2], [3.6, 86], [-3.4, 73.5], [3.4, 76], [-3.4, 61], [3.5, 50]]: b.piece("sarcophagus", Vector3(q[0], y, q[1]), randf_range(-3, 3), 1.0, "crypt"); b.piece("sarc_lid", Vector3(q[0] + (0.0 if q[1] != 50 else 0.35), y + 0.88, q[1]), randf_range(-4, 4) + (0 if q[1] != 50 else 14), 1.0, "crypt", false)
	b.piece("rubble_0", Vector3(-3.4, y, 66), 20, 0.8, "crypt"); b.piece("rubble_2", Vector3(3.7, y, 58.9), 80, 0.6, "crypt"); b.piece("rubble_1", Vector3(-4.2, y, 44), 80, 0.6, "crypt")
	for q in [[-1.5, 93.8], [1.7, 90.0], [-4.6, 82.6], [4.6, 82.2], [2.3, 60.4]]: b.candles(Vector3(q[0], y, q[1]), 6)
	for q in [[-4.75, 88.8, 90, true], [4.75, 76.8, -90, false], [-4.75, 69, 90, true], [4.75, 53, -90, true], [-4.75, 47, 90, false], [3.35, 33, -90, true], [10, 63.95, 0, false], [-10, 90.3, 180, false]]: b.torch(Vector3(q[0], y + 2.5, q[1]), q[2], q[3])
	b.fires[-3].position.y += 4.4; b.fires[-3].get_parent()
	for q in [[4.2, 71.6], [4.6, 72.3], [-4.4, 59], [-4.0, 58.4], [-3.7, 59.3], [8, 73.6], [8.7, 74], [13.6, 65.4]]: Breakable.make(b.zone, "pot", b.xf(Vector3(q[0], y, q[1]), randf() * 360, randf_range(0.9, 1.4)))
	for q in [[-5.1, 84.3], [-5.1, 85.35], [-5.15, 86.4]]: Breakable.make(b.zone, "crate", b.xf(Vector3(q[0], y + 0.51, q[1]), randf_range(-8, 8), 1.02))
	Breakable.make(b.zone, "crate", b.xf(Vector3(-5.1, y + 1.54, 84.9), 12, 1.0)); Breakable.make(b.zone, "crate", b.xf(Vector3(-5.1, y + 1.54, 85.95), -7, 1.0))
	Breakable.make(b.zone, "door", b.xf(Vector3(5.4, y, 69.75), 90, Vector3(1.0, 1.0, 1.0)))
	Breakable.make(b.zone, "door", b.xf(Vector3(5.4, y, 68.24), -90, Vector3(1.0, 1.0, 1.0)))
	for q in [[-2.2, 68, 7], [2.4, 64, 6], [0.4, 46, 8]]: b.chain(Vector3(q[0], y + 7.2, q[1]), q[2])
	b.scan("marble_bust_01", Vector3(-10, y + 1.0, 89.8), 180, 1.7, ""); b.piece("pedestal", Vector3(-10, y - 0.05, 89.8), 0, 0.29, "crypt"); b.candles(Vector3(-10.9, y, 89.4), 9)
	Pickup.drop(b.zone, Vector3(-10, y + 0.2, 87.4), "spell", "", 1, "spell_crypt"); Pickup.drop(b.zone, Vector3(12.6, y + 0.2, 71), "item", "firepot", 3, "pots_crypt")
	b.loose("wooden_stool_01", Vector3(8, y, 67), 30, 1.1, 5); b.loose("WoodenTable_01", Vector3(11.8, y, 66.2), 4, 1.25, 18); b.scan("wooden_barrels_01", Vector3(13.2, y, 73.4), 90, 0.9, "")
	post("c1", "thrall", Vector3(2.6, y, 70.5), 0, [], true); post("c2", "soldier", Vector3(-1.5, y, 51), 0, [Vector3(-1.5, y, 51), Vector3(2, y, 59.5)]); post("c3", "thrall", Vector3(3.2, y, 45), 30); post("c4", "thrall", Vector3(10, y, 72), 200)

# ------------------------------------------------------------------ cathedral and graveyard
func _cathedral() -> void:
	b.group("cathedral"); var fl := Mats.stone("large_floor_tiles_02", Color(0.78, 0.78, 0.78), 0.5, 0.22, 0.35)
	b.slab(-9.4, 31.6, 9.4, 46, 0.03, fl, 0.5); b.slab(-9.4, -11, 9.4, 19.9, 0.03, fl, 0.5); b.slab(-9.4, 19.9, -3.9, 31.6, 0.03, fl, 0.5); b.slab(3.9, 19.9, 9.4, 31.6, 0.03, fl, 0.5)
	b.slab(-4.2, 28.0, 4.2, 31.9, 0.0, fl, 0.45, false)
	for s in [-1, 1]: b.wall_quad(Vector3(s * 3.86, -4.5, 20), Vector3(s * 3.86, -4.5, 31.6), 4.5, Mats.get_mat("stone", "crypt"), Vector3(-s, 0, 0))
	for q in [[-3.75, 24, 90], [3.75, 24, 90]]: b.piece("fence", Vector3(q[0], 0.0, q[1]), q[2], Vector3(1.9, 0.0001, 1), "", false)
	var L := ["wall_ruin_window", "wall_window", "wall_ruin_a", "wall_window", "wall_ruin_window", "", "wall_ruin_b"]; var Rr := ["wall_window", "wall_ruin_b", "wall_ruin_window", "wall_window", "wall_ruin_a", "wall_ruin_window", "wall_window"]
	for i in 7:
		var z := 42.0 - i * 8.0; if L[i] != "": b.piece(L[i], Vector3(-9.6, 0, z), -90)
		if Rr[i] != "": b.piece(Rr[i], Vector3(9.6, 0, z), 90)
		if i in [1, 3]: b.piece("fly_buttress", Vector3(-9.6, 10.4, z + 4), 180); b.piece("fly_buttress", Vector3(9.6, 10.4, z + 4), 0)
	for i in 6:
		var z := 38.0 - i * 8.0
		for s in [-1, 1]:
			if (i * 2 + s) in [3, 6]: b.piece("column_broken", Vector3(s * 5.6, 0, z), 40.0 * i + s * 60)
			else: b.piece("column", Vector3(s * 5.6, 0, z))
		if i in [0, 1, 4]: b.piece("arch_rib", Vector3(0, 11.6, z), 0, Vector3(1.04, 1, 1))
		elif i in [2, 5]: b.piece("arch_rib_broken", Vector3(0, 11.6, z), 180.0 * (i % 2), Vector3(1.04, 1, 1))
	b.piece("wall_window", Vector3(-4.3, 0, 46.4), 0); b.piece("wall_window", Vector3(4.0, 0, 46.4), 0); b.piece("wall_ruin_window", Vector3(-4, 10, 46.4), 0); b.piece("wall_ruin_a", Vector3(4, 10, 46.4), 0)
	b.piece("great_portal", Vector3(0, 0, -11.2), 180); b.piece("tower_ruin", Vector3(14.6, -0.4, -12), 30, 1.05); b.piece("tower_ruin", Vector3(-14.8, -0.6, -12), 200, Vector3(1.0, 0.62, 1.0))
	_shrine("aldren", "Saint Aldren's Rest", Vector3(0, 0.03, 9.5), 180)
	b.statue(Vector3(-6.9, 0, 43), 150, 1.9, 1.2); b.statue(Vector3(6.9, 0, 43), 210, 1.9, 1.2)
	b.statue(Vector3(0, 0, 43.3), 180, 2.8, 1.5); b.candles(Vector3(-1.4, 0.05, 41.9), 12); b.candles(Vector3(1.5, 0.05, 41.7), 10)
	for q in [[-7.4, 28, 1.0, 0], [7.0, 6, 0.9, 2], [-6.9, 0, 1.1, 1], [6.4, 34, 0.7, 0], [8.4, 18.4, 0.8, 1]]: b.piece("rubble_%d" % q[3], Vector3(q[0], 0, q[1]), randf() * 360, q[2])
	b.torch(Vector3(-4.75, 2.6, -9.9), 0, true); b.torch(Vector3(4.75, 2.6, -9.9), 0)
	b.piece("brazier", Vector3(-4.6, 0, 33.4)); b.fire(Vector3(-4.6, 1.42, 33.4), 0.75, 2.4, 11, true); b.piece("brazier", Vector3(4.6, 0, 18.6)); b.fire(Vector3(4.6, 1.42, 18.6), 0.75, 2.4, 11)
	var r := RandomNumberGenerator.new(); r.seed = 9
	for i in 92:
		var side := -1.0 if r.randf() < 0.55 else 1.0; var x := side * r.randf_range(13.0, 30.0); var z := r.randf_range(-4, 44); if absf(z + 12) < 7 and absf(x) < 22 or i % 7 == 0: continue
		x = side * (13.0 + roundf((absf(x) - 13.0) / 2.6) * 2.6 + r.randf_range(-0.25, 0.25)); z = roundf(z / 2.4) * 2.4; var g := b.piece("grave_%d" % (r.randi() % 4), Vector3(x, land.h(x, z) - 0.08, z), 90 * side + r.randf_range(-10, 10), r.randf_range(0.85, 1.2), "", true, 75); g.rotation_degrees.x = r.randf_range(-9, 9); g.rotation_degrees.z = r.randf_range(-7, 7)
	b.piece("fly_buttress", Vector3(-20, 1.0, 20), 40, 1.0); b.scan("root_cluster_01", Vector3(-13.2, land.h(-13.2, 6) - 0.1, 6), 70, 1.2, "", 50)
	Pickup.drop(b.zone, Vector3(-24.6, 1.5, 33), "iron", "", 1, "iron_grave"); Pickup.drop(b.zone, Vector3(22, 1.5, 38), "item", "resin", 2, "resin_grave"); Pickup.drop(b.zone, Vector3(7.6, 0.3, 42), "item", "firepot", 2, "pots_nave")
	post("g1", "thrall", Vector3(-18, 0, 12), 70, [Vector3(-18, 0, 12), Vector3(-20, 0, 30)]); post("g2", "thrall", Vector3(-22, 0, 31), 0, [], true); post("g3", "soldier", Vector3(18, 0, 26), 180, [Vector3(18, 0, 26), Vector3(20, 0, 4)])

# ------------------------------------------------------------------ forest
func _forest() -> void:
	b.group("forest"); land.scatter(b, [Vector2(38, -40), Vector2(30, -40)]); var r := RandomNumberGenerator.new(); r.seed = 21
	for i in 26:
		var z := -16.0 - i * 3.2; var s := 1.0 if i % 2 == 0 else -1.0; var x := Terrain.cx(z) + s * (Terrain.half(z) + r.randf_range(0.0, 2.4)); if absf(z + 38) < 4 and s > 0: continue
		var id: String = ["rock_face_01", "rock_face_02", "boulder_01", "namaqualand_cliff_01", "rock_face_02"][i % 5]; b.scan(id, Vector3(x, land.h(x, z) - 0.5, z), r.randf() * 360 if id == "boulder_01" else (-90.0 * s + r.randf_range(-25, 25)), r.randf_range(0.9, 1.35) * (1.7 if id == "boulder_01" else 1.0), "mesh", 85)
	for i in 34:
		var z := r.randf_range(-93, -15); var x := Terrain.cx(z) + (1.0 if r.randf() < 0.5 else -1.0) * r.randf_range(3.4, Terrain.half(z)); b.scan(["fern_02", "fern_02", "dry_branches_medium_01", "shrub_03", "tree_stump_01"][i % 5], Vector3(x, land.h(x, z) - 0.03, z), r.randf() * 360, r.randf_range(0.9, 1.5), "" if i % 5 < 4 else "box", 34)
	b.scan("dead_tree_trunk", Vector3(Terrain.cx(-29) + 3.2, land.h(Terrain.cx(-29) + 3.2, -29) + 0.05, -29), 35, 2.6, "mesh", 80); b.scan("root_cluster_01", Vector3(Terrain.cx(-66) - 5, land.h(Terrain.cx(-66) - 5, -66) - 0.1, -66), 30, 1.3, "", 50)
	for i in 5: var z := -20.0 - i * 15.0; var x := Terrain.cx(z) + (2.9 if i % 2 == 0 else -2.9); _lantern(Vector3(x, land.h(x, z), z), i % 2 == 0)
	# ruined waystation where the patrol camps
	var cz := -54.0; var cx := Terrain.cx(cz); for q in [[9.5, -5, 60, "wall_ruin_b"], [11.5, 3, 100, "wall_ruin_a"], [-11, -2, 250, "wall_ruin_b"]]: b.piece(q[3], Vector3(cx + q[0], land.h(cx + q[0], cz + q[1]) - 0.4, cz + q[1]), q[2], 0.85)
	b.scan("stone_fire_pit", Vector3(cx + 4.5, land.h(cx + 4.5, cz) + 0.12, cz), 0, 1.3, "", 60); b.fire(Vector3(cx + 4.5, land.h(cx + 4.5, cz) + 0.22, cz), 0.85, 2.8, 14, true)
	for q in [[6.8, 1.6], [7.3, 0.5], [7.0, -1.4]]: Breakable.make(b.zone, "barrel" if q[1] > 1 else "crate", b.xf(Vector3(cx + q[0], land.h(cx + q[0], cz + q[1]) + 0.52, cz + q[1]), 20))
	b.piece("cart", Vector3(cx - 5.5, land.h(cx - 5.5, cz + 5), cz + 5), 120); Pickup.drop(b.zone, Vector3(cx + 8.6, land.h(cx + 8.6, cz - 2) + 0.4, cz - 2), "item", "firepot", 2, "pots_camp")
	# hidden clearing with a drowned statue
	var hy := land.h(33, -40); b.statue(Vector3(37.5, hy - 0.2, -42), 290, 2.2, 1.0); b.candles(Vector3(36.3, land.h(36.3, -41), -41), 12); _chest("chest_wood", Vector3(35.2, land.h(35.2, -43.5), -43.5), 330, [["flask_power", ""], ["iron", ""]])
	for z in [-34.6, -41.6]: b.piece("grave_3", Vector3(9.6 + Terrain.cx(z) * 0.0 + 3.0, land.h(12.6, z), z), 20, 1.3)
	post("f1", "soldier", _g(-1.5, -26), 0, [_g(-1.5, -26), _g(1.5, -40)]); post("f2", "thrall", _g(4.5, -36), 200); post("f3", "soldier", _g(3.0, -52.5), 90); post("f4", "soldier", _g(4.4, -56.4), 0); post("f5", "crossbow", _g(9.8, -58.5), 330); post("f6", "thrall", Vector3(30, 0, -39), 270, [], true); post("f7", "thrall", Vector3(33.5, 0, -36.5), 200, [], true); post("f8", "thrall", _g(-3.5, -75), 30); post("f9", "thrall", _g(3.5, -79), 0, [], true); post("f10", "crossbow", _g(-5.5, -88), 20)
	_rockfall(-70.0)

func _g(dx: float, z: float) -> Vector3: var x := Terrain.cx(z) + dx; return Vector3(x, land.h(x, z), z)
func _lantern(p: Vector3, shadow := false) -> void:
	var wood := Mats.get_mat("wood"); var a := randf() * TAU; _post(p - Vector3.UP * 0.4, 3.1, 0.13, wood); var o := Vector3(cos(a), 0, sin(a)); var arm := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.95, 0.09, 0.09); arm.mesh = bm; arm.material_override = wood; arm.position = p + Vector3.UP * 2.5 + o * 0.34; arm.rotation.y = -a; b.zone.add_child(arm)
	var at := p + o * 0.66 + Vector3.UP * 1.76; b.scan("wooden_lantern_01", at, rad_to_deg(-a), 1.25, "", 60); b.fire(at + Vector3.UP * 0.14, 0.16, 2.2, 10.0, shadow)
func _shrine(id: String, title: String, p: Vector3, yaw: float) -> void:
	b.piece("shrine", p, yaw, 0.85); var s := Things.Shrine.new(); s.id = id; s.title = title; s.transform = b.xf(p, yaw); b.zone.add_child(s); shrines[id] = s
func _chest(flag: String, p: Vector3, yaw: float, loot: Array) -> void:
	var n := b.scan("treasure_chest", p, yaw, 1.45, "box", 45); var c := Things.Chest.new(); c.flag = flag; c.loot = loot; c.transform = b.xf(p, yaw)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): if m.name.to_lower().contains("lid"): c.lid = m
	b.zone.add_child(c); var l := OmniLight3D.new(); l.light_color = Color(1, 0.75, 0.4); l.light_energy = 0.4; l.omni_range = 3; l.position.y = 1.0; c.add_child(l)

func _rockfall(z: float) -> void:   # the slope lets go once as the player passes
	var a := Area3D.new(); a.collision_mask = 2; a.position = _g(0, z) + Vector3.UP; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(12, 4, 2); cs.shape = bx; a.add_child(cs); b.zone.add_child(a)
	a.body_entered.connect(func(_o):
		a.queue_free(); Snd.play3d("collapse", _g(-6, z - 5) + Vector3.UP * 5, 2)
		for i in 9:
			var r := RigidBody3D.new(); r.mass = 90; r.collision_layer = 8; r.collision_mask = 1 | 2 | 4 | 8; r.angular_damp = 0.6; var n: Node3D = load("res://assets/models/boulder_01/boulder_01.gltf").instantiate(); var s := randf_range(0.35, 0.8); n.scale = Vector3.ONE * s; r.add_child(n); var c := CollisionShape3D.new(); var sh := SphereShape3D.new(); sh.radius = 0.62 * s; c.shape = sh; c.position.y = 0.4 * s; r.add_child(c); add_child(r); r.global_position = _g(-Terrain.half(z) - 3.5, z - 6 + i * 0.9) + Vector3.UP * (3.0 + i * 0.8); r.linear_velocity = Vector3(5.5, 0, 0.5); Fx.clatter(r, "stone_drop", 0); r.contact_monitor = true; r.max_contacts_reported = 2
			r.body_entered.connect(func(o): if o is Fighter and not o.dead and r.linear_velocity.length() > 3.0 and Time.get_ticks_msec() - int(o.get_meta("rock", 0)) > 800: o.set_meta("rock", Time.get_ticks_msec()); o.receive({by=null, dmg=20.0, poise=40.0, dir=r.linear_velocity.normalized(), pos=o.center(), part="torso", heavy=true, kind="blast", power=2.0, knock=0.4})))

# ------------------------------------------------------------------ village
func _village() -> void:
	b.group("village"); var hs := [["house_a", -17, -112, 80], ["house_ruin", 16, -110, 280], ["house_a", 19, -124, 265], ["house_ruin", -18, -127, 95], ["house_a", -13, -140, 30], ["house_ruin", 12, -139, 330], ["house_a", 24, -138, 300]]
	for q in hs: b.piece(q[0], Vector3(q[1], land.h(q[1], q[2]) - 0.15, q[2]), q[3], 1.15, "village")
	_shrine("hollow", "Aldren's Hollow", Vector3(-6.5, land.h(-6.5, -105), -105), 60)
	b.piece("well", Vector3(2.5, land.h(2.5, -119), -119), 20, 1.0, "village"); for r in [0.0, 45.0]: b.box(Vector3(2.5, land.h(2.5, -119) + 1.2, -119), Vector3(1.75, 2.4, 1.75), r).collision_layer = 8   # solid core: the shaft must not swallow anyone
	b.piece("cart", Vector3(-8, land.h(-8, -122), -122), 210); b.piece("cart", Vector3(9, land.h(9, -130), -130), 60)
	for q in [[-24, -119, 90], [-24, -115, 90], [-8.5, -132, 10], [-4.2, -133, 5], [8, -115, 60], [23, -117, 80], [5, -146, 0], [-5, -146, 0], [9.3, -146.4, 8], [-9.3, -146.4, -8]]: b.piece("fence", Vector3(q[0], land.h(q[0], q[1]), q[1]), q[2], 1.0, "", true, 70)
	for q in [[-15.6, -118.5, 0.8], [15.0, -114.6, 0.9], [-16.0, -130.5, 1.1], [13.6, -135.6, 0.7]]: b.fire(Vector3(q[0], land.h(q[0], q[1]) + 0.05, q[1]), q[2], 2.6, 14, q[2] > 1.0); b.piece("rubble_1", Vector3(q[0], land.h(q[0], q[1]) - 0.05, q[1]), q[1] * 7, 0.42, "village", false)
	for q in [[7.0, -108.2, "barrel"], [7.8, -108.9, "barrel"], [7.2, -109.4, "crate"], [-12.6, -119, "barrel"], [-12.2, -120, "crate"], [13.6, -127.5, "crate"], [13.4, -128.7, "barrel"], [-9.6, -135.8, "barrel"], [4.6, -121.2, "crate"], [-2.8, -141.2, "barrel"], [-3.6, -141.6, "barrel"]]: Breakable.make(b.zone, q[2], b.xf(Vector3(q[0], land.h(q[0], q[1]) + 0.52, q[1]), randf() * 90), [["item", "firepot"]] if q[2] == "crate" and q[0] > 13 else [])
	Breakable.make(b.zone, "scaffold", b.xf(Vector3(5.6, land.h(5.6, -134.5), -134.5), 15)); Breakable.make(b.zone, "scaffold", b.xf(Vector3(-5.8, land.h(-5.8, -127.4), -127.4), 100))
	# watch platform with a ladder: an arbalist above, star-iron for whoever climbs
	var tx := 21.0; var tz := -146.0; var ty := land.h(tx, tz); b.piece("tower_ruin", Vector3(tx + 6.6, ty - 1.5, tz - 1), 100, Vector3(0.7, 0.5, 0.7), "village"); var wood := Mats.get_mat("wood")
	b.slab(tx - 2.4, tz - 2.4, tx + 2.4, tz + 2.4, ty + 5.0, wood, 0.2)
	for sx in [-2.2, 2.2]: for sz in [-2.2, 2.2]: _post(Vector3(tx + sx, ty - 0.2, tz + sz), 6.2, 0.24, wood)
	for q in [[0, -2.3, 0], [2.3, 0, 90]]: b.piece("fence", Vector3(tx + q[0], ty + 5.0, tz + q[1]), q[2], Vector3(1.1, 0.8, 1), "", true)
	_ladder(Vector3(tx - 2.55, ty, tz), -90, 5.0); Pickup.drop(b.zone, Vector3(tx + 1.4, ty + 5.4, tz + 1.2), "iron", "", 1, "iron_tower")
	# Maren keeps a small fire by the flame
	var mp := Vector3(-10.6, land.h(-10.6, -102.4), -102.4); maren = Things.Maren.new(); maren.transform = b.xf(mp + Vector3(0, 0.03, 0), 60); b.zone.add_child(maren); b.scan("wooden_stool_01", mp + Vector3(-0.9, 0.0, 0.1), 60, 1.05, ""); b.scan("wooden_lantern_01", mp + Vector3(0.75, 0, 0.35), 20, 0.9, ""); var ml := OmniLight3D.new(); ml.light_color = Color(1, 0.62, 0.3); ml.light_energy = 1.3; ml.omni_range = 5.5; ml.position = mp + Vector3(0.9, 0.7, 0.6); b.zone.add_child(ml)
	b.scan("wooden_bucket_01", mp + Vector3(-0.8, 0, 0.5), 0, 1, ""); b.scan("wooden_crate_02", mp + Vector3(-0.9, 0, -0.7), 30, 1.0)
	b.loose("WoodenChair_01", Vector3(11.0, land.h(11.0, -112.8), -112.8), 80, 0.55, 6); b.loose("WoodenTable_01", Vector3(11.4, land.h(11.4, -114.4), -114.4), 70, 1.3, 20); b.scan("old_bed_frame", Vector3(17.5, land.h(17.5, -111), -111), 100, 1.0)
	_chest("chest_village", Vector3(-18.6, land.h(-18.6, -128.2) + 0.05, -128.2), 95, [["item", "resin", 2], ["iron", ""]])
	post("v1", "thrall", Vector3(3, 0, -122.5), 0); post("v2", "thrall", Vector3(-3, 0, -124), 40, [Vector3(-3, 0, -124), Vector3(-10, 0, -118)]); post("v3", "thrall", Vector3(-15.5, 0, -124.5), 60, [], true); post("v4", "soldier", Vector3(6, 0, -141), 0, [Vector3(6, 0, -141), Vector3(-6, 0, -139)]); post("v5", "crossbow", Vector3(tx, ty + 5.1, tz), 0); post("v6", "thrall", Vector3(11, 0, -121), 280); post("v7", "soldier", Vector3(-1, 0, -148.5), 0)

func _post(p: Vector3, h: float, w: float, mat: Material) -> void:
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(w, h, w); m.mesh = bm; m.material_override = mat; m.position = p + Vector3.UP * h * 0.5; b.zone.add_child(m); b.box(m.position, bm.size)
func _ladder(p: Vector3, yaw: float, h: float) -> void:
	var wood := Mats.get_mat("wood"); var base := Node3D.new(); base.transform = b.xf(p, yaw); base.set_meta("height", h); b.zone.add_child(base)
	for s in [-0.26, 0.26]: var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.07, h + 0.9, 0.07); m.mesh = bm; m.material_override = wood; m.position = Vector3(s, h * 0.5 + 0.35, 0.02); base.add_child(m)
	for i in int(h / 0.32) + 2: var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.022; cm.bottom_radius = 0.022; cm.height = 0.52; cm.radial_segments = 6; m.mesh = cm; m.rotation.z = PI / 2; m.material_override = wood; m.position = Vector3(0, 0.3 + i * 0.32, 0.02); base.add_child(m)
	for top in [false, true]: var l := Things.Ladder.new(); l.base = base; l.top = top; l.position = Vector3(0, h + 0.1, -0.8) if top else Vector3(0, 0, 0.6); base.add_child(l)

# ------------------------------------------------------------------ bridge and gate
func _bridge() -> void:
	b.group("bridge"); var y := 4.0; for i in 4: b.piece("bridge", Vector3(0, y, -160.5 - i * 10.0), 90)
	for z in [-154.8, -196.0]: for s in [-1, 1]: b.piece("tower_ruin" if z > -160 else "tower", Vector3(s * (7.4 if z > -160 else 13.8), y - 8 if z > -160 else y - 9.0, z - (0.0 if z > -160 else 4.0)), 45 + 90 * s, Vector3(0.62, 0.72, 0.62) if z > -160 else Vector3(0.86, 0.80, 0.86))
	for i in 5: for s in [-1, 1]: if (i + s) % 3 != 0: b.piece("brazier", Vector3(s * 2.45, y, -157.0 - i * 9.6), 0, 0.72, "", true); if (i + s) % 3 != 0: b.fire(Vector3(s * 2.45, y + 1.02, -157.0 - i * 9.6), 0.55, 2.0, 10, i == 0 and s == 1)
	var fl := Mats.stone("cobblestone_floor_04", Color(0.60, 0.61, 0.64), 0.36, 0.55, 0.35); b.slab(-14, -219, 14, -200, y, fl, 5.0); b.slab(-3.4, -200, 3.4, -195.2, y, fl, 1.0)
	for q in [[-8.4, -200.4, 0], [8.4, -200.4, 0], [-14, -206, -90], [-14, -214, -90], [14, -206, 90], [14, -214, 90]]: b.piece("battlement", Vector3(q[0], y, q[1]), q[2] + (180 if q[2] == 0 and false else 0), Vector3(1.25 if q[2] == 0 else 1.0, 0.62, 0.8))
	# castle face
	b.piece("great_portal", Vector3(0, y, -219.4), 0); for s in [-1, 1]:
		for i in 4: b.piece("wall_solid" if i % 2 == 0 else "wall_window", Vector3(s * (12.0 + i * 8.0), y, -219.6), 0) if not (s == -1 and i == 1) else b.piece("wall_arch", Vector3(-20, y, -219.6), 0); b.piece("wall_window" if i % 2 == 0 else "wall_solid", Vector3(s * (12.0 + i * 8.0), y + 10, -219.6), 0); b.piece("battlement", Vector3(s * (12.0 + i * 8.0), y + 20.8, -219.6), 0)
		b.piece("tower", Vector3(s * 45, y - 6, -220), 20 * s, 1.0); b.torch(Vector3(s * 4.9, y + 3.0, -218.2), 0, s == 1); b.banner(Vector3(s * 8.4, y + 12.5, -217.7), 0, 2.4, 8.0)
	b.piece("wall_window", Vector3(-4, y + 17, -219.8), 0, Vector3(1, 0.7, 1)); b.piece("wall_window", Vector3(4, y + 17, -219.8), 0, Vector3(1, 0.7, 1))
	gate_main = _gate("gate_castle", Vector3(0, y, -219.9), 1.52); plaza_gate = _gate("", Vector3(0, y, -198.9), 1.55, true); gate_main.setup(Game.flag("gate_castle"))
	for q in [[-11, -204, 0], [10.5, -212, 1], [-10, -215, 2]]: b.piece("rubble_%d" % q[2], Vector3(q[0], y, q[1]), q[0] * 20, 0.8)
	for s in [-1, 1]: b.statue(Vector3(s * 11.0, y, -216.0), 0, 2.9, 1.7)
	# second bridge: the postern route, barred from the castle side
	for i in 4: b.piece("bridge", Vector3(-20, y, -160.5 - i * 10.0), 90, Vector3(1, 1, 0.62)); 
	b.slab(-23, -220, -17, -200, y, fl, 5.0); b.slab(-22.1, -200, -17.9, -195.2, y, fl, 1.0); b.piece("battlement", Vector3(-23, y, -210), -90, Vector3(2.2, 0.62, 0.7))
	var g := Things.SwingGate.new(); g.flag = "postern"; g.transform = b.xf(Vector3(-20, y, -219.6), 180); var leaf := Node3D.new(); leaf.position = Vector3(-1.85, 0, 0); g.add_child(leaf); g.leaf = leaf; var ig: Node3D = load("res://assets/models/large_iron_gate/large_iron_gate.gltf").instantiate(); ig.scale = Vector3(1.25, 1.55, 1.25); ig.position.x = 1.85; leaf.add_child(ig); var bd := StaticBody3D.new(); bd.collision_layer = 1; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(4, 5, 0.3); cs.shape = bx; cs.position.y = 2.5; bd.add_child(cs); g.add_child(bd); g.body = bd; b.zone.add_child(g)
	post("b1", "crossbow", Vector3(-1.8, y, -183), 0); post("castellan", "castellan", Vector3(0, y, -210), 0)

func _gate(flag: String, p: Vector3, s: float, up := false) -> Things.Gate:
	var g := Things.Gate.new(); g.flag = flag; g.position = p; var m := MeshInstance3D.new(); m.mesh = b.kit["portcullis"]; m.scale = Vector3(s, s, 1.4); Mats.dress_mesh(m); g.add_child(m); g.m = m; g.rise = -5.2 if up else 9.0; m.scale.y = 0.74 if up else s; g.body = StaticBody3D.new(); var c := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(7.0, 12, 0.5); c.shape = bx; c.position.y = 6; g.body.add_child(c); g.add_child(g.body); b.zone.add_child(g); if up: g.setup(true); m.visible = true
	return g

# ------------------------------------------------------------------ castle
func _castle() -> void:
	b.group("castle"); var y := 4.0; var fl := Mats.stone("large_floor_tiles_02", Color(0.58, 0.58, 0.60), 0.45, 0.08, 0.3); var vm := Mats.stone("medieval_blocks_03", Color(0.42, 0.43, 0.45), 0.34, 0.2, 0.3); b.slab(-12, -272, 12, -219, y, fl)
	for i in 6:
		var z := -224.4 - i * 8.0
		for s in [-1, 1]:
			var door: bool = s == -1 and i == 2; b.piece("wall_arch" if door else "wall_solid", Vector3(s * 12.4, y, z), 90 * s); b.piece("wall_window", Vector3(s * 12.4, y + 10, z), 90 * s)
			if i < 6: b.piece("column", Vector3(s * 6.2, y, z + 4.0 if i > 0 else z + 3.4))
			if i % 2 == 0: b.banner(Vector3(s * 11.3, y + 8.6, z), -90 * s, 1.9, 5.6)
			elif not (s == -1 and i == 3): b.torch(Vector3(s * 11.45, y + 2.9, z), -90 * s, i == 3)
		b.piece("arch_rib", Vector3(0, y + 11.6, z + 4.0), 0, Vector3(1.15, 1.05, 1)); b.scan("lantern_chandelier_01", Vector3(0, y + 9.4, z), 45, 3.6, "", 90)
		var ch := OmniLight3D.new(); ch.light_color = Color(1.0, 0.70, 0.42); ch.light_energy = 3.4; ch.omni_range = 17; ch.position = Vector3(0, y + 6.6, z); ch.light_volumetric_fog_energy = 0.45; ch.distance_fade_enabled = true; ch.distance_fade_begin = 55; b.zone.add_child(ch)
		_rod(Vector3(0, y + 9.5, z), 8.6)
	b.vault(0, -273, -219.5, y + 11.8, 13.4, 7.6, vm); for s in [-1, 1]: b.slab(6.2 if s > 0 else -12.8, -273, 12.8 if s > 0 else -6.2, -219.5, y + 20.0, vm, 0.5, true); b.wall_quad(Vector3(s * 6.5, y + 12.0, -273), Vector3(s * 6.5, y + 12.0, -219.5), 8.2, vm, Vector3(s, 0, 0))
	for q in [[-7.8, -229.5, 90], [8.0, -238, -90], [7.6, -254, -90]]: b.loose("WoodenTable_01", Vector3(q[0], y, q[1]), q[2], 1.45, 24); b.loose("WoodenChair_01", Vector3(q[0] + 1.2 * signf(-q[0]), y, q[1] + 0.5), q[2] + 20, 0.55, 6); b.loose("wooden_stool_01", Vector3(q[0] + 0.3, y, q[1] + 1.5), 0, 1.05, 4); b.loose("brass_goblets", Vector3(q[0], y + 0.84, q[1]), 40, 1.0, 0.6)
	for q in [[9.8, -245.5], [10.4, -246.4], [9.6, -247.2], [-10.2, -263.4], [-9.5, -264.2]]: Breakable.make(b.zone, ["barrel", "pot", "crate"][int(absf(q[1])) % 3], b.xf(Vector3(q[0], y + (0.52 if int(absf(q[1])) % 3 != 1 else 0.02), q[1]), 30))
	b.piece("rubble_0", Vector3(8.6, y, -262), 30, 0.9); b.piece("rubble_2", Vector3(-8.5, y, -249.5), 70, 0.7); for q in [[-3.4, -248, 9], [3.6, -232, 8]]: b.chain(Vector3(q[0], y + 9.6, q[1]), q[2])
	# stair to the antechamber
	b.piece("stairs", Vector3(0, y, -267.2), 0, Vector3(1.0, 1, 1)); for s in [-1, 1]: b.piece("wall_solid", Vector3(s * 8.0, y - 7, -272.6), 0, Vector3(1.08, 1, 0.6)); b.piece("battlement", Vector3(s * 8.0, y + 3.0, -272.4), 0, Vector3(1.1, 0.42, 0.5)); b.piece("brazier", Vector3(s * 4.6, y, -266.6)); b.fire(Vector3(s * 4.6, y + 1.42, -266.6), 0.8, 2.6, 12, s == 1)
	b.slab(-12, -286, 12, -272.2, y + 3, fl)
	for i in 2: for s in [-1, 1]: b.piece("wall_solid", Vector3(s * 12.4, y + 3, -276.4 - i * 8), 90 * s); b.piece("wall_window", Vector3(s * 12.4, y + 13, -276.4 - i * 8), 90 * s)
	b.vault(0, -286, -272.8, y + 11.8, 13.4, 7.6, vm); b.slab(-12.8, -286, 12.8, -272.5, y + 20.0, vm, 0.5, true); _shrine("king", "The King's Threshold", Vector3(-7.2, y + 3.0, -278.5), 90)
	for s in [-1, 1]: b.piece("brazier", Vector3(s * 9.6, y + 3, -274.6)); b.fire(Vector3(s * 9.6, y + 4.42, -274.6), 0.8, 2.8, 13); b.statue(Vector3(s * 7.4, y + 3, -284.0), 0, 2.7, 1.4); b.torch(Vector3(s * 4.4, y + 5.8, -285.35), 0, s == 1)
	# the executioner's chapel
	b.slab(-36, -256, -12, -230, y, fl); b.slab(-36, -256, -12, -230, y + 10, vm, 0.6, true)
	for i in 3: b.piece("wall_window", Vector3(-36.4, y, -234.8 - i * 8.4), -90, Vector3(1.09, 1, 1)); b.piece("wall_solid", Vector3(-16 - i * 8, y, -256.4), 180); b.piece("wall_arch" if i == 0 else "wall_solid", Vector3(-20 - i * 8 + (0 if i == 0 else 0), y, -230.0), 0)
	b.piece("wall_solid", Vector3(-13.6, y, -230.0), 0, Vector3(0.6, 1, 1)); b.piece("wall_solid", Vector3(-12.4, y, -252.5), -90, Vector3.ONE); for q in [[-18, -249], [-18, -237], [-30, -249], [-30, -237]]: b.piece("column", Vector3(q[0], y, q[1]), 0, Vector3(0.9, 0.84, 0.9)); b.piece("brazier", Vector3(q[0] + 1.7, y, q[1]), 0, 0.8); b.fire(Vector3(q[0] + 1.7, y + 1.14, q[1]), 0.6, 2.2, 11, q[0] == -18 and q[1] == -249)
	b.statue(Vector3(-24, y, -253.6), 0, 3.2, 1.4); for q in [[-28, -250], [-20, -250.6], [-26, -252]]: b.chain(Vector3(q[0], y + 9.8, q[1]), 14)
	_chest("chest_chapel", Vector3(-33.8, y, -252), 60, [["flask", ""], ["item", "resin", 2]])
	b.slab(-24, -230, -16, -219, y, fl); b.slab(-24, -230, -16, -219, y + 9.6, vm, 0.6, true); for s in [-1, 1]: b.piece("wall_solid", Vector3(-20 + s * 4.2, y, -225), 90 * s, Vector3(1.4, 1, 0.6)); b.torch(Vector3(-16.7, y + 2.6, -225), -90)
	post("h1", "soldier", Vector3(-3, y, -231), 0, [Vector3(-3, y, -231), Vector3(-3, y, -246)]); post("h2", "soldier", Vector3(5.5, y, -240), 0); post("h3", "crossbow", Vector3(3.0, y, -258), 0); post("h4", "soldier", Vector3(-4, y, -259), 0); post("h5", "crossbow", Vector3(-5, y, -262.4), 0); post("executioner", "executioner", Vector3(-24, y, -246), 90)
	# lever that lifts the main gate from the plaza: reached only when the Castellan has fallen
	var lv := Things.Lever.new(); lv.flag = "gate_castle"; lv.transform = b.xf(Vector3(7.4, y, -216.6), 0); b.piece("lever", lv.position, 0, 1.3); var am := Node3D.new(); var mm := MeshInstance3D.new(); mm.mesh = b.kit["lever_arm"]; mm.scale = Vector3.ONE * 1.3; Mats.dress_mesh(mm); am.add_child(mm); am.position.y = 0.35; lv.add_child(am); lv.arm = am; b.zone.add_child(lv); lv.pulled.connect(func(): gate_main.open(); Game.save_game())

func _rod(p: Vector3, h: float) -> void: var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.03; c.bottom_radius = 0.03; c.height = h; c.radial_segments = 6; m.mesh = c; m.material_override = Mats.get_mat("iron"); m.position = p + Vector3.UP * h * 0.5; b.zone.add_child(m)

# ------------------------------------------------------------------ the Tyrant's court
func _court() -> void:
	court = b.group("court"); var y := 7.0; var fl := Mats.stone("rock_tile_floor", Color(0.52, 0.53, 0.56), 0.22, 0.3, 0.3); b.slab(-26, -338, 26, -286, y, fl, 8.0)
	b.piece("great_portal", Vector3(0, y, -286.6), 180, Vector3(1, 1, 1)); b.piece("great_portal", Vector3(0, y, -285.8), 0, Vector3(1, 1, 0.7), "", false)
	for s in [-1, 1]:
		var d := Node3D.new(); d.position = Vector3(s * -2.80, y, -286.0); b.zone.add_child(d); var m := MeshInstance3D.new(); m.mesh = b.kit["great_door"]; m.scale = Vector3(1.0 * s, 1, 1); Mats.dress_mesh(m); d.add_child(m); var bd := AnimatableBody3D.new(); bd.collision_layer = 1; bd.sync_to_physics = false; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(2.8, 10, 0.35); cs.shape = bx; cs.position = Vector3(1.4 * s, 5, 0); bd.add_child(cs); d.add_child(bd); boss_doors.append(d)
	var dr := BossDoor.new(); dr.position = Vector3(0, y, -285.0); b.zone.add_child(dr)
	for i in 3: for s in [-1, 1]: b.piece("wall_solid" if i > 0 else "wall_window", Vector3(s * (12.0 + i * 7.0), y, -286.6), 180, Vector3(1, 1, 1)); b.piece(["wall_ruin_window", "wall_ruin_a", "wall_ruin_b"][i], Vector3(s * (12.0 + i * 7.0), y + 10, -286.6), 180)
	for i in 6:
		var z := -290.6 - i * 8.0
		for s in [-1, 1]:
			b.piece(["wall_window", "wall_solid", "wall_window", "wall_ruin_window", "wall_solid", "wall_window"][(i + int(s > 0)) % 6], Vector3(s * 26.4, y, z), 90 * s); if i % 3 != 1: b.piece(["wall_ruin_window", "", "wall_window", "wall_ruin_a", "", "wall_ruin_window"][i], Vector3(s * 26.4, y + 10, z), 90 * s)
			if i % 2 == 0 and i < 5: b.piece("fly_buttress", Vector3(s * 26.4, y + 13, z - 4), 0 if s > 0 else 180, 1.3)
			if i in [0, 2, 4]: b.statue(Vector3(s * 22.0, y, z), -90.0 * s, 5.0, 2.6)
			if i in [1, 3]: b.piece("brazier", Vector3(s * 21.8, y, z), 0, 1.35); b.fire(Vector3(s * 21.8, y + 1.9, z), 1.15, 4.2, 20, i == 1)
	for i in 6: b.piece(["wall_ruin_a", "wall_ruin_window", "wall_window", "wall_window", "wall_ruin_window", "wall_ruin_b"][i], Vector3(-20 + i * 8.0, y, -338.4), 180); if i in [1, 4]: b.piece("wall_ruin_a", Vector3(-20 + i * 8.0, y + 10, -338.4), 180)
	b.piece("throne", Vector3(0, y, -331.5), 0, Vector3(1.0, 0.72, 1.0)); for s in [-1, 1]: b.piece("brazier", Vector3(s * 8.6, y, -331), 0, 1.35); b.fire(Vector3(s * 8.6, y + 1.9, -331), 1.2, 4.6, 20, s == 1); b.banner(Vector3(s * 12.0, y + 11.5, -337.0), 0, 2.8, 9.0)
	for q in [[-12, -298], [12, -298], [-14.5, -311], [14.5, -311], [-12, -323], [12, -323]]: pillars.append(q)
	for q in [[-19, -294, 0], [18.6, -302.6, 1], [-18.8, -318, 2], [17.5, -334, 0], [-16, -334.6, 1]]: b.piece("rubble_%d" % q[2], Vector3(q[0], y, q[1]), q[0] * 9, 1.0)
	b.piece("column_broken", Vector3(-17.4, y, -302), 200, 1.2); b.piece("column_broken", Vector3(18.4, y, -316), 60, 1.2)
	for s in [-1, 1]: b.piece("arch_rib_broken", Vector3(s * 19.5, y + 10.5, -329), 90 + 90 * s, 1.3)
	var glow := OmniLight3D.new(); glow.position = Vector3(0, y + 9, -341); glow.light_color = Color(1, 0.42, 0.16); glow.light_energy = 6; glow.omni_range = 34; glow.light_volumetric_fog_energy = 1.6; b.zone.add_child(glow); reset_court()

func reset_court() -> void:
	for q in pillars: var o := court.get_node_or_null("P%d_%d" % [int(q[0]), int(q[1])]); if not o or o.is_queued_for_deletion(): var n := Breakable.make(court, "pillar", Transform3D(Basis(Vector3.UP, q[1]), Vector3(q[0], 7, q[1]))); n.name = "P%d_%d" % [int(q[0]), int(q[1])]
	if is_instance_valid(vorgan): vorgan.queue_free(); vorgan = null
	if not Game.flag("vorgan"): vorgan = Vorgan.new(); court.add_child(vorgan); vorgan.global_position = Vector3(0, 7.0, -331.5); vorgan.seat()

func _vista() -> void:
	b.group("vista"); for q in [[-34, -300, 1.1, 20], [36, -290, 1.0, 50], [-30, -350, 1.25, 0], [31, -352, 1.2, 70], [0, -362, 1.5, 30], [50, -250, 0.9, 10], [-52, -262, 0.95, 45]]: b.piece("spire", Vector3(q[0], -6 if absf(q[0]) > 40 else 0, q[1]), q[3], q[2], "", false)
	for q in [[-40, -238, 1.0], [40, -258, 1.1], [40, -320, 1.0], [-42, -325, 1.1]]: b.piece("tower", Vector3(q[0], -4, q[1]), q[1], q[2], "", false)
	var oc := OccluderInstance3D.new(); var bx := BoxOccluder3D.new(); bx.size = Vector3(66, 16, 1.0); oc.occluder = bx; oc.position = Vector3(0, 12, -219.8); # portal gap handled by leaving it out below
	oc.free()
	for q in [[Vector3(25, 13, -219.7), Vector3(34, 18, 0.6)], [Vector3(-32, 13, -219.7), Vector3(18, 18, 0.6)], [Vector3(-12.4, 14, -258), Vector3(0.6, 19, 26)], [Vector3(12.4, 14, -245), Vector3(0.6, 19, 50)], [Vector3(16.5, 12, -286.4), Vector3(18, 9, 0.6)], [Vector3(-16.5, 12, -286.4), Vector3(18, 9, 0.6)], [Vector3(0, -3.4, 66), Vector3(22, 0.4, 62)]]: var o := OccluderInstance3D.new(); var bo := BoxOccluder3D.new(); bo.size = q[1]; o.occluder = bo; o.position = q[0]; b.zone.add_child(o)

class BossDoor extends Node3D:
	var label := "Push open the great doors"
	func _ready() -> void: add_to_group("interact")
	func can_use() -> bool: return Game.world.fight == "" and not Game.world.doors_open
	func use(p: Player) -> void: Game.world.enter_court(p)

# ------------------------------------------------------------------ population
func post(uid: String, who: String, p: Vector3, yaw := 0.0, route := [], asleep := false) -> void: posts.append([uid, who, p, yaw, route, asleep])
func populate() -> void:
	for f in foes: if is_instance_valid(f): f.queue_free()
	foes.clear(); Enemy.tokens.clear(); await get_tree().physics_frame
	for q in posts:
		if Game.flag(q[0]): continue
		var p: Vector3 = q[2]; var rt: Array = q[4].duplicate(); if p.y == 0.0: p.y = land.h(p.x, p.z); for i in rt.size(): rt[i].y = land.h(rt[i].x, rt[i].z)
		var e := Enemy.spawn(self, q[1], p + Vector3.UP * 0.06, deg_to_rad(q[3]), q[0], rt); foes.append(e)
		if q[5]: e.asleep = true; e.rig.play("m/Spawn", 0.001, 0.02); e.set_state("free"); e.rig.act_goal = 1.0; e.set_meta("lie", true)
		if q[0] == "castellan": castellan = e; e.leash = 1e9; e.set_meta("hidden", true); e.set_state("cine"); e.died.connect(_castellan_dead)

# ------------------------------------------------------------------ per-frame direction
func _process(dt: float) -> void:
	t += dt; var c := get_viewport().get_camera_3d(); if not c or not is_instance_valid(Game.player): return
	var p: Player = Game.player; var z := zone_at(p.global_position); if z != zone: _enter(z)
	var d: Dictionary = ZONES.get(zone, ZONES.crypt); var k := 1.0 - exp(-dt * 1.3); env.fog_density = lerpf(env.fog_density, d.fog, k); env.fog_light_color = env.fog_light_color.lerp(d.fc, k); env.ambient_light_color = env.ambient_light_color.lerp(d.amb, k); env.ambient_light_energy = lerpf(env.ambient_light_energy, d.ae, k); env.volumetric_fog_density = lerpf(env.volumetric_fog_density, d.vol, k); env.tonemap_exposure = lerpf(env.tonemap_exposure, d.ex, k)
	hero.global_basis = Basis.from_euler(Vector3(-0.5, c.global_rotation.y + 0.75, 0))
	fill.light_energy = lerpf(fill.light_energy, 0.0 if zone in ["crypt", "castle"] else 0.17, k * 1.6); storm = lerpf(storm, d.rain, k * 0.6); wet = lerpf(wet, 0.25 if zone == "crypt" else 0.45 + 0.4 * storm, k * 0.5); RenderingServer.global_shader_parameter_set("wetness", wet); RenderingServer.global_shader_parameter_set("wind", Vector2(0.6 + 0.25 * sin(t * 0.21), 0.3 + 0.2 * cos(t * 0.17)) * (1.0 + storm))
	rain.emitting = storm > 0.08; rain.amount_ratio = clampf(storm, 0.05, 1.0) * [0.5, 0.8, 1.0][Game.settings.shadows]; rain.global_position = c.global_position + Vector3(0, 8.5, 0) - c.global_transform.basis.z * 5.0; ash.global_position = c.global_position - c.global_transform.basis.z * 5.0; ash.emitting = zone != "crypt"
	bolt_t -= dt; if bolt_t < 0 and storm > 0.3: _lightning()
	flicker = maxf(0.0, flicker - dt * 2.6); var fl := flicker * (0.6 + 0.4 * sin(t * 71.0)); RenderingServer.global_shader_parameter_set("lightning", fl); sun.light_energy = 1.25 + fl * 5.0
	near_t -= dt; if near_t < 0: near_t = 0.1; _nearest(p)
	_mood(dt, p)
	if p.global_position.y < -34 and not p.dead: p.die({dir=Vector3.DOWN, power=0.2, part="torso", dealt=999.0})
	if p.dead and not dying: dying = true; _death(p)
	if fight == "" and not Game.flag("castellan") and is_instance_valid(castellan) and p.global_position.z < -201.5 and p.global_position.z > -218 and absf(p.global_position.x) < 14: _start_castellan()
	for q in foes: if is_instance_valid(q) and q.asleep and q.has_meta("lie"): q.rig.act_t = 0.03

func _lightning() -> void:
	bolt_t = randf_range(9, 24); flicker = 1.0; Snd.play("thunder" if zone != "castle" else "thunder", -7.0 if zone != "castle" else -15.0, randf_range(0.85, 1.1)); if randf() < 0.5: get_tree().create_timer(0.16).timeout.connect(func(): flicker = 0.8)

func _enter(z: String) -> void:
	var first := zone == ""; zone = z; var d: Dictionary = ZONES[z]; Snd.set_ambience(d.am, d.rv, d.room)
	if first: env.fog_density = d.fog; env.fog_light_color = d.fc; env.ambient_light_color = d.amb; env.ambient_light_energy = d.ae; env.volumetric_fog_density = d.vol; env.tonemap_exposure = d.ex; storm = d.rain
	if z not in Game.data.zones and Game.playing: Game.data.zones.append(z); Game.hud.area(d.name)
	if z == "castle" and Game.playing and not Game.flag("w1"): Game.set_flag("w1"); Snd.voice("whisper_01", null, 6.0)

var calm := 0.0
func _mood(dt: float, p: Player) -> void:
	if not Game.playing or fight != "": return
	var hot := 0; for e in foes: if is_instance_valid(e) and not e.dead and e.fighting() and e.global_position.distance_to(p.global_position) < 24: hot += 2 if e.kd.has("elite") else 1
	calm = 6.0 if hot > 0 else calm - dt
	if p.state == "sit": Snd.set_mood("sanctuary", 2.0)
	elif calm > 0 and (hot >= 2 or Snd.mood == "combat"): Snd.set_mood("combat", 1.2)
	else: Snd.set_mood(ZONES[zone].mood, 4.0)

func _nearest(p: Player) -> void:
	var best: Node3D; var bd := 1e9
	if p.state == "free" and not p.in_cine and fight in ["", "won"]:
		for n in get_tree().get_nodes_in_group("interact"):
			if not n.is_inside_tree() or not n.can_use(): continue
			var d: Vector3 = n.global_position - p.global_position; var r := 2.6 if n is Things.Shrine or n is Things.Maren else 3.4 if n is BossDoor else 1.75
			if absf(d.y) > 1.7: continue
			d.y = 0; var l := d.length(); if l < r and l < bd and (l < 0.8 or absf(angle_difference(p.yaw, atan2(d.x, d.z))) < 1.5): bd = l; best = n
	p.near = best; Game.hud.prompt(best.label if best else "")

# ------------------------------------------------------------------ rest, death, return
func rest(s: Things.Shrine) -> void:
	var p: Player = Game.player; p.set_state("sit"); p.rig.play("u/Fixing_Kneeling", 0.5); p.rig.mod.feet_on = false; p.guarding = false; p.lock = null; var d := s.global_position - p.global_position; p.yaw = atan2(d.x, d.z); await get_tree().create_timer(0.7).timeout
	p.hp = p.max_hp; p.stam = Game.max_stam(); p.mana = Game.max_mana(); p.blood = 0; p.rig.inst("blood", 0.0); p.burn_t = 0; Game.data["items"]["flask"] = Game.data.flask_max; Game.save_game(); Snd.play3d("ignite", s.global_position, -4, 0.7); await populate(); if fight == "": reset_court(); close_doors()
	Game.hud.open_shrine(s)
func travel(s: Things.Shrine) -> void:
	var p: Player = Game.player; await Game.hud.fade(1.0, 0.7); Game.data.shrine = s.id; p._end(); p.refit(); place(p); Game.save_game(); await get_tree().create_timer(0.4).timeout; Game.hud.fade(0.0, 1.0)
func rise() -> void: var p: Player = Game.player; p._end(); p.refit()

func place(p: Player) -> void:   # where a session begins
	var s: Things.Shrine = shrines.get(Game.data.shrine)
	if s: p.global_position = s.spot() + Vector3.UP * 0.05; p.yaw = atan2(s.global_position.x - p.global_position.x, s.global_position.z - p.global_position.z)
	else: p.global_position = Vector3(0, -11.9, 89.6); p.yaw = PI
	p.velocity = Vector3.ZERO; p.vel_h = Vector3.ZERO; p.rig.rotation.y = p.yaw; p.fall_y = p.global_position.y; p.cape.reset(); Game.cam.snap(); zone = ""

func _death(p: Player) -> void:
	Game.data.deaths += 1; Snd.set_mood("", 1.5); Snd.play("bell", -6, 0.7); var at := p.safe_pos; if zone == "court" or fight == "vorgan": at = Vector3(0, 7.1, -281)
	Game.data.drop = {"n": Game.data.ash, "x": at.x, "y": at.y, "z": at.z} if Game.data.ash > 0 else {}; Game.data.ash = 0; Game.save_game(); Game.hud.death(); if fight == "vorgan" and is_instance_valid(vorgan): Snd.voice("vorgan_04", vorgan, 1.6)
	await get_tree().create_timer(4.6).timeout; await Game.hud.fade(1.0, 0.8); respawn()

func respawn() -> void:
	fight = ""; Game.hud.boss(null); for f in get_tree().get_nodes_in_group("ash_drop"): f.queue_free()
	for f in FirePatch.live: if is_instance_valid(f): f.queue_free()
	var old: Player = Game.player; var p := Player.new(); old.queue_free(); await get_tree().physics_frame; add_child(p); Game.cam.target = p; Game.data["items"]["flask"] = Game.data.flask_max; place(p); plaza_gate.setup(true); close_doors(); reset_court(); await populate(); drop_ash(); dying = false; Snd.mood = "?"; Game.hud.bind(p); await get_tree().create_timer(0.3).timeout; Game.hud.fade(0.0, 1.2)

func drop_ash() -> void:
	var d: Dictionary = Game.data.drop; if d.is_empty(): return
	var k := Pickup.drop(self, Vector3(d.x, d.y + 0.4, d.z), "ash", "", int(d.n)); if k: k.add_to_group("ash_drop")

# ------------------------------------------------------------------ boss gates and scenes
func _start_castellan() -> void:
	fight = "castellan"; plaza_gate.shut(); var p: Player = Game.player; var e := castellan; e.remove_meta("hidden"); Snd.set_mood("castellan", 1.0); Game.hud.boss(e); e.set_state("free"); e.target = p; Snd.play3d("ignite", e.center(), 4, 0.6); Fx.flash(e.center() + Vector3.UP, Color(0.35, 0.6, 1), 7, 14, 0.8); e.alert(p.global_position, false); e.cool = 1.2; Snd.play3d("roar", e.center(), -2, 1.4)
func _castellan_dead(_e: Fighter) -> void:
	fight = ""; Game.hud.boss(null); Snd.set_mood("victory", 0.5); Game.hud.banner("OATH ENDED", "The Headless Castellan"); plaza_gate.open(); Game.slowmo(0.3, 1.0); Game.save_game(); await get_tree().create_timer(9).timeout; Snd.mood = "?"

var doors_open := false
func close_doors() -> void: doors_open = false; for i in 2: boss_doors[i].rotation.y = 0.0

func enter_court(p: Player) -> void:
	if Game.flag("vorgan"): await _swing_doors(p, 3.0); return
	await _swing_doors(p, 4.6); if p.dead: return
	if not is_instance_valid(vorgan): return
	fight = "vorgan"; vorgan.intro(p)

func _swing_doors(p: Player, time: float) -> void:
	doors_open = true; p.in_cine = true; p.lock = null; p.yaw = PI; p.set_state("cine"); p.vel_h = Vector3.ZERO; p.rig.play("u/Push", 0.4); p.rig.mod.off_grip_w = 0; Snd.play3d("door_great", Vector3(0, 9, -286), 7); Snd.set_mood("", 2.0); var cs := Vector3(0, 7.05, -284.2); var from := p.global_position; var tt := 0.0
	while tt < time:
		var dt := get_physics_process_delta_time(); await get_tree().physics_frame; tt += dt; var k := smoothstep(0.08, 1.0, tt / time); for i in 2: boss_doors[i].rotation.y = k * 1.72 * (-1.0 if i == 0 else 1.0)
		p.global_position = from.lerp(cs, minf(1.0, tt / 0.5)) + Vector3(0, 0, -3.4 * smoothstep(0.1, 1.0, tt / time)); p.velocity = Vector3.ZERO; p.rig.act_t = fmod(tt * 0.8, p.rig.act_len); p.rig.rotation.y = PI; Game.shake(0.025, Vector3(0, 8, -286)); if randf() < 0.05: Fx.dust(Vector3(randf_range(-2.5, 2.5), 7.1, -286), 1.4, 8)
	p.in_cine = false; p._end(); if p.two_hand and not p.rig.mod.off_grip.is_empty(): p.rig.mod.off_grip_w = 1.0

func vorgan_dead() -> void:
	fight = "won"; Game.set_flag("vorgan"); Game.save_game(); Game.hud.boss(null)
