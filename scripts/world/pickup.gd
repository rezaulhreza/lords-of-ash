class_name Pickup
extends Node3D
## Something worth taking. Loose loot glows faintly; walk up and take it.

var kind := "item"
var id := ""
var n := 1
var flag := ""
var label := "Take"
var t := 0.0
var glow: OmniLight3D
var spark: MeshInstance3D

static func drop(parent: Node, at: Vector3, k: String, i: String, count := 1, p_flag := "") -> Pickup:
	if p_flag != "" and Game.flag(p_flag): return null
	var p := Pickup.new(); p.kind = k; p.id = i; p.n = count; p.flag = p_flag; parent.add_child(p); var g := Fx.ground(at + Vector3.UP * 0.6, 6.0); p.global_position = g.position if g else at; return p
static func title_of(k: String, i: String) -> String:
	match k:
		"weapon": return Items.WEAPONS[i].name
		"armour": return Items.ARMOUR[i].name
		"item": return Items.CONSUMABLES[i].name
		"iron": return "Star-iron Shard"
		"flask": return "Empty Ember Flask"
		"flask_power": return "Saint's Cinder"
		"spell": return "Cinder Lance"
		"ash": return "Lost Ash"
	return i
static func text_of(k: String, i: String) -> String:
	match k:
		"weapon": return Items.WEAPONS[i].desc
		"armour": return Items.ARMOUR[i].desc
		"item": return Items.CONSUMABLES[i].desc
		"iron": return "Fell on the night the kings were crowned. Smiths fold it into good steel at the sanctuary."
		"flask": return "One more mouthful of fire between you and the grave."
		"flask_power": return "Knucklebone ash from a saint. Your flask burns hotter."
		"spell": return "A spear of ember, thrown by hand. Cast it with %s." % Game.glyph("magic")
	return ""
func _ready() -> void:
	add_to_group("interact"); var q := QuadMesh.new(); q.size = Vector2(0.20, 0.20); var m := StandardMaterial3D.new(); m.albedo_texture = load("res://assets/fx/soft.png"); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.albedo_color = Color(1.0, 0.72, 0.36) if kind != "ash" else Color(2.2, 0.55, 0.2); q.material = m
	spark = MeshInstance3D.new(); spark.mesh = q; spark.position.y = 0.3; add_child(spark); glow = OmniLight3D.new(); glow.light_color = Color(1, 0.75, 0.4) if kind != "ash" else Color(1, 0.35, 0.12); glow.omni_range = 2.6; glow.light_energy = 0.7; glow.position.y = 0.4; glow.distance_fade_enabled = true; glow.distance_fade_begin = 18; add_child(glow)
	if kind == "weapon":
		var w := Items.model(Items.WEAPONS[id].model); add_child(w); w.rotation = Vector3(PI / 2, randf() * TAU, 0); w.position.y = 0.06
	label = "Recover lost ash" if kind == "ash" else "Take"
func _process(dt: float) -> void: t += dt; spark.scale = Vector3.ONE * (0.8 + 0.25 * sin(t * 2.2)); spark.position.y = 0.32 + 0.04 * sin(t * 1.3)
func can_use() -> bool: return true
func use(p: Player) -> void:
	p.busy("u/PickUp_Table", 0.55, 1.5); Snd.play("pickup", -4); if flag != "": Game.set_flag(flag)
	if kind == "ash": Game.add_ash(n); Game.data.drop = {}; Game.say("Ash recovered", str(n)); Fx.burst("embers", global_position); queue_free(); return
	Game.give(kind, id, n); Game.hud.loot(title_of(kind, id), text_of(kind, id), kind, n); queue_free()
