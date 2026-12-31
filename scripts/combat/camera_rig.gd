class_name CameraRig
extends Node3D
## Third-person camera: smoothed follow, sphere-cast collision, lock-on framing that scales with the enemy, trauma shake, photo mode.

var target: Player
var cam: Camera3D
var yaw := PI
var pitch := -0.16
var dist := 3.6
var cur := 3.6
var focus := Vector3.ZERO
var trauma := 0.0
var t := 0.0
var shape := SphereShape3D.new()
var q := PhysicsShapeQueryParameters3D.new()
var recent := -1.0
var cine := false
var photo := false
var boss_pull := 0.0
var fov_kick := 0.0
var idle := 0.0
var manual := 0.0
var flick := false
var mouse := Vector2.ZERO

func _ready() -> void:
	process_priority = 10; process_physics_priority = 10; cam = Camera3D.new(); cam.near = 0.12; cam.far = 900.0; cam.fov = Game.settings.fov; add_child(cam); cam.make_current(); shape.radius = 0.22; q.shape = shape; q.collision_mask = 1 | 32; Game.cam = self; process_mode = PROCESS_MODE_ALWAYS
	var l := AudioListener3D.new(); cam.add_child(l); l.make_current()

func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: mouse += e.relative
func add_shake(p: float) -> void: trauma = minf(1.0, trauma + p)
func recentre(y: float) -> void: recent = y

func snap() -> void:
	focus = _want(); yaw = target.yaw; pitch = -0.14; cur = dist

func _want() -> Vector3:
	var p := target.global_position; if target.rag.active and target.rag.bodies.has("Hips"): p = target.rag.bodies.Hips.global_position - Vector3.UP * 0.6
	return p + Vector3.UP * lerpf(1.52, 1.12, target.crouch_w)

func _physics_process(dt: float) -> void:
	if photo: _photo(dt); return
	if cine or not is_instance_valid(target) or get_tree().paused: return
	t += dt; var want := _want(); focus.x = lerpf(focus.x, want.x, 1.0 - exp(-dt * 14)); focus.z = lerpf(focus.z, want.z, 1.0 - exp(-dt * 14)); focus.y = lerpf(focus.y, want.y, 1.0 - exp(-dt * 8)); if focus.distance_to(want) > 6: focus = want
	var s := Game.stick("cam_l", "cam_r", "cam_u", "cam_d"); var inv := -1.0 if Game.settings.invert_y else 1.0; s = s * s.length(); var m: Vector2 = mouse * 0.0022 * Game.settings.mouse; mouse = Vector2.ZERO
	if target.in_cine or Game.hud and Game.hud.blocking(): s = Vector2.ZERO; m = Vector2.ZERO
	var lk := target.lock; var side := Vector3.ZERO; var base: float = 3.55 * Game.settings.cam_dist; var fov: float = Game.settings.fov
	if lk and is_instance_valid(lk):
		var big := clampf((lk.size - 1.2) / 1.6, 0.0, 1.0); var a := lk.global_position + Vector3.UP * lk.size * lerpf(1.15, 1.25, big); var d := a - focus; var flat := Vector2(d.x, d.z).length(); var wy := atan2(d.x, d.z); var el := atan2(d.y, maxf(flat, 1.5))
		var wp := clampf(el * lerpf(0.45, 0.62, big) - lerpf(0.27, 0.12, big), -0.7, 0.42); yaw += angle_difference(yaw, wy) * (1.0 - exp(-dt * 6.5)); pitch = lerpf(pitch, wp, 1.0 - exp(-dt * 5.0)); base += lerpf(0.0, 2.5, big) + clampf(3.0 - flat, 0.0, 1.5) * 0.25 + boss_pull; fov += 5.0 * big; side = Vector3(lerpf(0.62, 0.35, big), 0.10, 0)
		if absf(s.x) > 0.75 and not flick and target.lock_wait <= 0: flick = true; target.lock_wait = 0.25; target.switch_lock(s.x)
		elif absf(s.x) < 0.3: flick = false
		if absf(m.x) > 0.11 and target.lock_wait <= 0: target.lock_wait = 0.45; target.switch_lock(m.x)
	else:
		yaw -= s.x * 3.1 * dt * Game.settings.sens + m.x; pitch -= (s.y * 2.1 * dt * Game.settings.sens + m.y) * inv; idle = 0.0 if s.length() + m.length() > 0.001 else idle + dt; pitch = clampf(pitch, -1.25, 0.85)
		if idle > 0.8 and target.vel_h.length() > 2.0:   # ease in behind the knight only when the player leaves the stick alone
			var dy := angle_difference(yaw, target.yaw); if absf(dy) < 2.4: yaw += dy * dt * (0.55 if Game.pad else 0.0)
		if recent >= -0.99 or recent < -1.01:
			yaw += angle_difference(yaw, recent) * (1.0 - exp(-dt * 12)); pitch = lerpf(pitch, -0.14, dt * 8); if absf(angle_difference(yaw, recent)) < 0.03 or s.length() + m.length() > 0.05: recent = -1.0
	yaw = wrapf(yaw, -PI, PI); dist = lerpf(dist, base + (0.35 if target.sprint_t > 0.4 else 0.0), 1.0 - exp(-dt * 3)); fov += 4.0 * clampf(target.sprint_t, 0, 1); cam.fov = lerpf(cam.fov, fov, 1.0 - exp(-dt * 5))
	var b := Basis.from_euler(Vector3(pitch, yaw + PI, 0)); var back := b.z; var pivot := focus + b * side; q.transform = Transform3D(Basis.IDENTITY, focus); q.motion = pivot - focus; var sp := get_world_3d().direct_space_state; var r := sp.cast_motion(q); pivot = focus + (pivot - focus) * r[0]
	q.transform.origin = pivot; q.motion = back * dist; r = sp.cast_motion(q); var free: float = maxf(0.35, dist * r[0]); cur = free if free < cur else lerpf(cur, free, 1.0 - exp(-dt * 4))
	trauma = maxf(0.0, trauma - dt * 1.7); var k := trauma * trauma; var sh := Vector3(sin(t * 47.0) + sin(t * 31.3), sin(t * 53.1) + sin(t * 27.7), sin(t * 39.0)) * k
	global_transform = Transform3D(b * Basis.from_euler(Vector3(sh.x * 0.016, sh.y * 0.013, sh.z * 0.018)), pivot + back * cur + b * Vector3(sh.y * 0.05, sh.x * 0.05, 0))
	target.rig.visible = cur > 0.62

func _photo(_dt: float) -> void: pass
func _process(dt: float) -> void:
	if not photo: return
	var rd := dt / maxf(Engine.time_scale, 0.001); var s := Game.stick("cam_l", "cam_r", "cam_u", "cam_d"); var v := Game.stick("left", "right", "fwd", "back"); var m := mouse * 0.0022; mouse = Vector2.ZERO; yaw -= s.x * 2.0 * rd + m.x; pitch = clampf(pitch - s.y * 1.6 * rd - m.y, -1.5, 1.5)
	var b := Basis.from_euler(Vector3(pitch, yaw + PI, 0)); var up := Input.get_action_strength("heavy") - Input.get_action_strength("skill"); global_basis = b; var p := global_position + (b.x * v.x + b.z * v.y + Vector3.UP * up) * rd * (7.0 if Input.is_action_pressed("sprint") else 2.6); if p.distance_to(target.global_position) < 22.0: global_position = p
	cam.fov = clampf(cam.fov + (Input.get_action_strength("block") - Input.get_action_strength("light")) * rd * 25.0, 18, 95)
