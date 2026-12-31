class_name Items
## Data-driven equipment. Add an entry here and it works in combat, loot, inventory and saves.

const WEAPONS := {
	"longsword": {name="Gravebound Longsword", model="longsword", stance="light", dmg=24.0, poise=18.0, stam=15.0, weight=4.0, y0=0.12, y1=1.02, grip=0.0, str=0.35, agi=0.35, rate=1.14, skill="cinder", set="sword", desc="Buried with its bearer beneath the cathedral of Saint Aldren. Someone sharpened it before they closed the lid."},
	"greatsword": {name="The Castellan's Oath", model="greatsword", stance="heavy", dmg=43.0, poise=40.0, stam=24.0, weight=11.0, y0=0.25, y1=1.66, grip=0.0, off=[-0.24, -0.10], str=0.7, agi=0.1, rate=1.06, skill="cinder", set="great", desc="He swore on this blade that the gate would never open. It has not occurred to him that the oath is over."},
	"headsman": {name="Headsman's Crescent", model="headsman", stance="heavy", dmg=48.0, poise=46.0, stam=27.0, weight=13.0, y0=0.55, y1=1.15, grip=-0.18, off=[0.10, 0.42], str=0.8, agi=0.0, rate=1.0, skill="cinder", set="great", desc="The edge is clean. The Iron Executioners were always particular about that."},
	"tyrant_hammer": {name="Vorgan's Verdict", model="tyrant_hammer", stance="heavy", dmg=66.0, poise=80.0, stam=36.0, weight=21.0, y0=0.85, y1=1.42, grip=-0.25, off=[0.10, 0.42], str=1.0, agi=0.0, rate=0.92, skill="quake", set="great", desc="A king's judgement, cut down to a size that a person can lift. Barely. The bell of the forgotten village is still inside the head, and it hums."},
	"ruinsword": {name="Ruined Blade", model="ruinsword", stance="light", dmg=17.0, poise=14.0, stam=12.0, weight=3.0, y0=0.10, y1=0.82, grip=0.0, str=0.25, agi=0.3, rate=1.2, skill="cinder", set="sword", desc="Notched, rusted and still faithful."},
}
const SHIELDS := {
	"kite": {name="Shield of the Drowned Order", block=0.94, stab=0.55, weight=4.5, desc="White field, red rain. The order that carried it was erased from the rolls in a single evening."},
	"none": {name="Two-handed grip", block=0.62, stab=1.0, weight=0.0, desc="Both hands on the hilt. Heavier blows, thinner defence."},
}
const ARMOUR := {
	"gravebound": {name="Gravebound Harness", theme="knight", def=0.18, fire=0.10, weight=14.0, poise=22.0, desc="Fitted for someone your size. Fitted for you."},
	"executioner": {name="Black Executioner Plate", theme="executioner", def=0.27, fire=0.18, weight=22.0, poise=36.0, desc="Blackened so that nobody would see what had splashed on it."},
	"tyrant": {name="Tyrant's Iron", theme="vorgan", def=0.31, fire=0.42, weight=27.0, poise=48.0, desc="Still warm. It will always be warm."},
}
const CONSUMABLES := {
	"flask": {name="Ember Flask", heal=58.0, refill=true, desc="A mouthful of the sanctuary's fire. It hurts exactly as much as it helps, but it helps first."},
	"firepot": {name="Firepot", dmg=52.0, desc="Lamp oil, pitch and a rag. Thrown where you are looking."},
	"resin": {name="Cinder Resin", time=45.0, desc="Rubbed along a blade, it burns without eating the steel."},
}

## Move data. t0: start offset. win: damage windows, in clip seconds, measured from the animation itself.
## warp: [clip time, speed] keys, so wind-ups can hang and strikes can snap. cancel: when the next input may take over.
const MOVES := {
	"sword_l1": {anim="Slash1", t0=0.20, win=[[0.55, 0.71]], dmg=1.0, poise=1.0, cancel=0.80, end=1.06, root=1.0},
	"sword_l2": {anim="Slash2", t0=0.12, win=[[0.38, 0.54]], dmg=1.05, poise=1.0, cancel=0.66, end=1.02, root=1.0},
	"sword_l3": {anim="Slash3", t0=0.52, win=[[0.91, 1.12]], dmg=1.45, poise=1.7, cancel=1.30, end=1.62, root=0.9, warp=[[0, 1.15]], heavy=true},
	"sword_side": {anim="SlashL1", t0=0.14, win=[[0.41, 0.55]], dmg=0.95, poise=0.9, cancel=0.66, end=1.0, root=1.2},
	"sword_stab": {anim="Stab1", t0=0.14, win=[[0.40, 0.58]], dmg=1.12, poise=0.8, cancel=0.72, end=0.98, root=1.0, pierce=true},
	"sword_h1": {anim="SlashUppercut", t0=0.28, win=[[0.53, 0.84]], dmg=1.55, poise=1.9, cancel=0.98, end=1.28, root=1.0, heavy=true, stam=1.6},
	"sword_h2": {anim="SlashRelease", t0=0.28, win=[[0.48, 0.67]], dmg=1.75, poise=2.2, cancel=0.86, end=1.22, root=1.0, heavy=true, stam=1.7},
	"sword_charge": {anim="SlashRelease", t0=0.22, win=[[0.48, 0.67]], dmg=2.6, poise=3.8, cancel=0.90, end=1.25, root=1.25, heavy=true, stam=1.9, slam=true},
	"sword_run": {anim="SlashRelease", t0=0.36, win=[[0.48, 0.67]], dmg=1.4, poise=1.6, cancel=0.84, end=1.2, root=1.7, heavy=true, stam=1.3},
	"sword_jump": {anim="LightJumpAttack", t0=0.10, win=[[0.24, 0.40]], dmg=1.8, poise=2.4, cancel=0.40, end=0.41, root=0.0, heavy=true, stam=1.4, air=true},
	"great_l1": {anim="Heavy2", t0=0.22, win=[[0.50, 0.80]], dmg=1.0, poise=1.0, cancel=0.92, end=1.26, root=1.0},
	"great_l2": {anim="Heavy1", t0=0.52, win=[[0.83, 0.98]], dmg=1.25, poise=1.3, cancel=1.22, end=1.62, root=1.0, slam=true},
	"great_l3": {anim="HeavySpin", t0=0.56, win=[[0.84, 1.32]], dmg=1.35, poise=1.5, cancel=1.52, end=1.92, root=0.9},
	"great_h1": {anim="HeavyUppercut", t0=0.86, win=[[1.10, 1.36]], dmg=1.6, poise=2.0, cancel=1.56, end=1.95, root=1.0, heavy=true, stam=1.4},
	"great_h2": {anim="Heavy1", t0=0.44, win=[[0.83, 0.98]], dmg=1.75, poise=2.2, cancel=1.24, end=1.66, root=1.1, heavy=true, stam=1.5, slam=true},
	"great_charge": {anim="HeavyRelease", t0=0.10, win=[[0.39, 0.55]], dmg=2.5, poise=4.0, cancel=1.0, end=1.40, root=1.0, heavy=true, stam=1.8, slam=true},
	"great_run": {anim="Heavy2", t0=0.34, win=[[0.50, 0.80]], dmg=1.3, poise=1.5, cancel=0.96, end=1.26, root=1.7, heavy=true, stam=1.2},
	"great_jump": {anim="HeavyJumpAttack", t0=0.06, win=[[0.21, 0.41]], dmg=1.9, poise=3.0, cancel=0.40, end=0.41, root=0.0, heavy=true, stam=1.4, air=true, slam=true},
	"bash": {anim="ShieldBash", t0=0.10, win=[[0.32, 0.56]], dmg=0.35, poise=2.6, cancel=0.72, end=0.94, root=1.5, shield=true, stam=1.1},
	"skill": {anim="SlashRelease", t0=0.10, win=[[0.48, 0.67]], dmg=2.0, poise=2.5, cancel=0.92, end=1.25, root=1.1, heavy=true, stam=1.0, warp=[[0, 0.8], [0.44, 1.1]], fire=true},
	"skill_great": {anim="HeavyRelease", t0=0.0, win=[[0.39, 0.55]], dmg=1.8, poise=3.5, cancel=1.0, end=1.40, root=1.0, heavy=true, stam=1.0, warp=[[0, 0.55], [0.36, 1.0]], slam=true, fire=true},
}

static func model(n: String, theme := "") -> Node3D:
	var s: Node = load("res://assets/char/built/weapons.glb").instantiate(); var m: MeshInstance3D = s.find_child(n, true, false)
	m.get_parent().remove_child(m); m.owner = null; s.free(); m.position = Vector3.ZERO
	var h := Node3D.new(); h.name = n; h.add_child(m); Mats.dress_mesh(m, theme if theme != "" else n); return h

static func kite() -> Node3D:
	var s: Node3D = load("res://assets/models/kite_shield/kite_shield.gltf").instantiate(); var h := Node3D.new(); h.add_child(s); s.scale = Vector3.ONE * 0.74; var bb := AABB(); var first := true
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		var b := m.transform * m.get_aabb(); bb = b if first else bb.merge(b); first = false
	s.position = Vector3(-bb.get_center().x, -bb.get_center().y - 0.10 * bb.size.y, 0) * 0.74; return h
