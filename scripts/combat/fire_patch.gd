class_name FirePatch
extends Node3D
## Burning ground. Hurts anyone standing in it, fades out, and is shared by firepots and the second phase of the Tyrant.

static var live: Array = []
var radius := 1.5
var life := 6.0
var tick := 0.0
var by: Fighter
var p: GPUParticles3D
var l: OmniLight3D
static func make(parent: Node, at: Vector3, r: float, time: float, who: Fighter = null) -> FirePatch:
	live = live.filter(func(x): return is_instance_valid(x))
	if live.size() > 11: live[0].life = minf(live[0].life, 0.6)
	var f := FirePatch.new(); f.radius = r; f.life = time; f.by = who; parent.add_child(f); f.global_position = at; live.append(f); return f
func _ready() -> void:
	p = GPUParticles3D.new(); p.amount = int(14 + 10 * radius); p.lifetime = 0.8; var pm := Fx._pm(12, 0.5, 1.9, 1.5, 0.5, 1.25, [Color(3.0, 1.2, 0.35, 0.0), Color(2.8, 1.0, 0.25, 0.8), Color(1.4, 0.24, 0.03, 0.4), Color(0.1, 0.03, 0.02, 0)], 0.6, [0.5, 1, 0.5]); pm.direction = Vector3.UP; pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING; pm.emission_ring_axis = Vector3.UP; pm.emission_ring_radius = radius; pm.emission_ring_inner_radius = 0.0; pm.emission_ring_height = 0.1; pm.angle_min = -18; pm.angle_max = 18
	var q := QuadMesh.new(); q.size = Vector2(0.75, 1.0); q.center_offset = Vector3(0, 0.35, 0); q.material = Fx._mat("flame", true); p.draw_pass_1 = q; p.process_material = pm; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 5, 8)); add_child(p)
	l = OmniLight3D.new(); l.light_color = Color(1.0, 0.42, 0.13); l.omni_range = radius * 3.2; l.position.y = 0.8; l.light_energy = 2.2; add_child(l); Snd.loop3d("fire", self, -8, 3.5)
func _physics_process(dt: float) -> void:
	life -= dt; tick -= dt; var k := clampf(life / 0.8, 0, 1); l.light_energy = (2.0 + sin(Time.get_ticks_msec() * 0.021) * 0.4 + sin(Time.get_ticks_msec() * 0.013) * 0.3) * k
	if life < 0.8: p.emitting = false
	if life <= 0: queue_free(); return
	if tick <= 0 and life > 0.6:
		tick = 0.45
		for f: Fighter in get_tree().get_nodes_in_group("fighters"):
			if f.dead or f.invuln or is_instance_valid(by) and f.team == by.team or f.size > 2: continue
			var d := f.global_position - global_position; if Vector2(d.x, d.z).length() < radius and absf(d.y) < 1.0: f.burn_t = maxf(f.burn_t, 1.0); f.hp -= 5.0 * (1.0 - f.fire_def); f.rig.mod.flinch(Vector3.UP, 0.08); if f is Player: Game.rumble(0.3, 0.1, 0.1)
