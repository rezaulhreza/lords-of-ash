class_name Fire
extends Node3D
## A flame: crossed shader cards, a flickering light and a crackle. Lights far away switch themselves off.
static var mat: ShaderMaterial
static var quad: ArrayMesh
var s := 1.0
var energy := 2.0
var reach := 10.0
var shadow := false
var sound := true
var far := 90.0
var l: OmniLight3D
var t := 0.0
var color := Color(1.0, 0.60, 0.30)
var card: MeshInstance3D
func _ready() -> void:
	if not mat: mat = ShaderMaterial.new(); mat.shader = load("res://shaders/flame.gdshader"); mat.set_shader_parameter("noise_tex", Mats.noise)
	card = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.95, 1.7) * s; q.center_offset = Vector3(0, 0.68 * s, 0); card.mesh = q; card.material_override = mat; card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; card.visibility_range_end = far; add_child(card); t = randf() * 9
	if color.b > color.r: card.set_instance_shader_parameter("cold", 1.0)
	if energy > 0: l = OmniLight3D.new(); l.light_color = color; l.omni_range = reach; l.omni_attenuation = 1.25; l.position.y = 0.55 * s; l.light_energy = energy; l.distance_fade_enabled = true; l.distance_fade_begin = 38 if not shadow else 46; l.distance_fade_length = 10; l.shadow_enabled = shadow; l.distance_fade_shadow = 20; l.shadow_bias = 0.06; l.light_volumetric_fog_energy = 0.7; l.light_size = 0.0; add_child(l)
	if sound: Snd.loop3d("fire", self, -10 + 5 * s, 2.4 + 2.0 * s)
	set_process(energy > 0)
func _process(dt: float) -> void: t += dt; l.light_energy = 1.35 * energy * (0.86 + 0.10 * sin(t * 11.3) + 0.07 * sin(t * 17.9 + 1.3) + 0.05 * sin(t * 29.1))
