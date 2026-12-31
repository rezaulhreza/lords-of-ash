class_name Hud
extends CanvasLayer
## Everything drawn over play: vitals, equipment, boss bar, prompts, notices, scene cards. Quiet until it has something to say.

var p: Player
var view: Overlay
var lens: ShaderMaterial
var black: ColorRect
var menus: Menus
var card: VBoxContainer
var card_a: Label
var card_b: Label
var sub: Label
var sub_t := 0.0
var toast: VBoxContainer
var load_s: Label
var load_k := -1.0
var bars := 0.0
var bars_goal := 0.0
var hurt_k := 0.0
var skip := 0.0
var skip_hint := 0.0
var foe: Fighter
var foe_ghost := 1.0
var foe_in := 0.0
var prompt_text := ""
var hidden := false
var card_tw: Tween
var fps: Label

func _init() -> void: layer = 10; process_mode = PROCESS_MODE_ALWAYS; Game.hud = self
func _ready() -> void:
	var l := ColorRect.new(); l.set_anchors_preset(Control.PRESET_FULL_RECT); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; lens = ShaderMaterial.new(); lens.shader = load("res://shaders/screen.gdshader"); l.material = lens; add_child(l)
	view = Overlay.new(); view.hud = self; view.set_anchors_preset(Control.PRESET_FULL_RECT); view.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(view)
	card = VBoxContainer.new(); card.set_anchors_preset(Control.PRESET_FULL_RECT); card.alignment = BoxContainer.ALIGNMENT_CENTER; card.mouse_filter = Control.MOUSE_FILTER_IGNORE; card.modulate.a = 0; card.add_theme_constant_override("separation", 6); add_child(card); card_a = Look.label("", 52, Look.BONE, Look.caps(10), HORIZONTAL_ALIGNMENT_CENTER); card_b = Look.label("", 24, Look.GOLD, Look.body(true), HORIZONTAL_ALIGNMENT_CENTER); card.add_child(card_a); card.add_child(card_b)
	sub = Look.label("", 25, Look.BONE, Look.body(), HORIZONTAL_ALIGNMENT_CENTER); sub.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); sub.offset_top = -196; sub.offset_bottom = -120; sub.offset_left = 240; sub.offset_right = -240; sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; sub.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; add_child(sub)
	toast = VBoxContainer.new(); toast.set_anchors_preset(Control.PRESET_CENTER_RIGHT); toast.offset_left = -400; toast.offset_right = -36; toast.offset_top = 110; toast.add_theme_constant_override("separation", 10); toast.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(toast)
	menus = Menus.new(); menus.hud = self; add_child(menus)
	black = ColorRect.new(); black.color = Color(0, 0, 0, 1); black.set_anchors_preset(Control.PRESET_FULL_RECT); black.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(black)
	load_s = Look.label("", 20, Look.DIM, Look.body(true), HORIZONTAL_ALIGNMENT_CENTER); load_s.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); load_s.offset_left = -400; load_s.offset_right = 400; load_s.offset_top = -120; black.add_child(load_s)
	var bar := LoadBar.new(); bar.hud = self; bar.set_anchors_preset(Control.PRESET_FULL_RECT); bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; black.add_child(bar)
	fps = Look.label("", 16, Look.DIM); fps.position = Vector2(12, 4); add_child(fps)
	Snd.line.connect(func(t: String, who: String, s: float): sub.text = ("%s:  %s" % [who, t] if who not in ["", "whisper"] else t) if Game.settings.subtitles else ""; sub_t = s; sub.add_theme_font_override("font", Look.body(who in ["", "whisper"])))
	Game.notice.connect(func(t: String, s: String): note(t, s))

func bind(pl: Player) -> void: p = pl; view.ghost = 1.0
func blocking() -> bool: return menus.page != "" or black.color.a > 0.9 or not Game.playing
func _process(dt: float) -> void:
	var rd := dt / maxf(Engine.time_scale, 0.001); hurt_k = maxf(0, hurt_k - rd * 1.8); bars = move_toward(bars, bars_goal, rd * 1.6); lens.set_shader_parameter("hurt", hurt_k); sub_t -= rd; sub.position.y = move_toward(sub.position.y, get_viewport().get_visible_rect().size.y - (238.0 if foe and bars < 0.5 else 196.0), rd * 200); sub.modulate.a = move_toward(sub.modulate.a, 1.0 if sub_t > 0 else 0.0, rd * 4)
	var low := 0.0; if is_instance_valid(p) and Game.playing and not p.dead: low = clampf(1.0 - p.hp / (p.max_hp * 0.3), 0.0, 1.0)
	lens.set_shader_parameter("low", low); foe_in = move_toward(foe_in, 1.0 if foe else 0.0, rd * 1.2); if is_instance_valid(foe): foe_ghost = maxf(foe.hp / foe.max_hp, foe_ghost - rd * 0.10)
	elif foe != null: foe = null
	fps.visible = Game.settings.show_fps; if fps.visible: fps.text = "%d fps" % Engine.get_frames_per_second()
	if bars_goal > 0.0:
		if Input.is_anything_pressed(): skip_hint = 2.5
		skip = skip + rd if Input.is_action_pressed("interact") else 0.0; skip_hint -= rd
	else: skip = 0.0; skip_hint = 0.0
	view.visible = not hidden; card.visible = menus.page == ""; view.queue_redraw()
	if Game.playing and Input.is_action_just_pressed("menu") and not menus.busy(): menus.toggle("pause")
	elif Game.playing and Input.is_action_just_pressed("map") and not menus.busy(): menus.toggle("map")
func skip_pressed() -> bool:
	if skip <= 0.7: return false
	skip = 0.0; return true

# ------------------------------------------------------------------ messages
func loading(s: String, k: float) -> void: load_s.text = s; load_k = k if k < 1.0 else -1.0
func fade(to: float, time: float) -> void: var t := create_tween(); t.tween_property(black, "color:a", to, time); await t.finished
func letterbox(on: bool) -> void: bars_goal = 1.0 if on else 0.0
func hurt(k: float) -> void: hurt_k = minf(1.0, hurt_k + 0.35 + k * 2.0)
func prompt(s: String) -> void: prompt_text = s
func boss(f: Fighter) -> void: foe = f; if f: foe_ghost = f.hp / f.max_hp
func _card(a: String, b: String, size: int, col: Color, secs: float, y := 0.0) -> void:
	if card_tw: card_tw.kill()
	card_a.text = a; card_b.text = b; card_b.visible = b != ""; card_a.add_theme_font_size_override("font_size", size); card_a.add_theme_color_override("font_color", col); card.offset_top = y; card.offset_bottom = y; card.modulate.a = 0; view.strip = secs > 0; card_tw = create_tween(); card_tw.tween_property(card, "modulate:a", 1.0, 0.9); card_tw.tween_interval(secs); card_tw.tween_property(card, "modulate:a", 0.0, 1.3)
func area(n: String) -> void: _card(n, "", 44, Look.BONE, 2.6, -190)
func banner(a: String, b: String, secs := 3.4) -> void: _card(a, b, 50, Look.GOLD, secs, 0)
func boss_title(a: String, b: String) -> void: _card(a, b, 84, Look.BONE, 2.0, 120)
func death() -> void: _card("RETURNED TO ASH", "", 74, Color(0.66, 0.11, 0.09), 3.4, 0)
func note(t: String, s := "") -> void: _toast("", t, s, 2.6)
func loot(title: String, text: String, kind: String, n: int) -> void:
	Game.data.get_or_add("seen", {}); var known: bool = Game.data.seen.has(title); Game.data.seen[title] = true; var id := ""
	for t in [Items.WEAPONS, Items.ARMOUR, Items.CONSUMABLES]: for k in t: if t[k].name == title: id = k
	if kind in ["iron", "spell", "flask", "flask_power", "ash"]: id = "flask" if kind.begins_with("flask") else kind
	_toast(id, title + ("  ×%d" % n if n > 1 else ""), "" if known else text, 3.0 if known else 6.5)
func _toast(id: String, title: String, text: String, secs: float) -> void:
	var c := PanelContainer.new(); var s := StyleBoxFlat.new(); s.bg_color = Color(Look.NIGHT, 0.80); s.border_color = Color(Look.GOLD, 0.35); s.border_width_left = 2; s.set_content_margin_all(12); c.add_theme_stylebox_override("panel", s); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); c.add_child(h)
	if Look.icon(id): var i := TextureRect.new(); i.texture = Look.icon(id); i.custom_minimum_size = Vector2(60, 60); i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; h.add_child(i)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v); v.add_child(Look.label(title, 22, Look.GOLD)); if text != "": var d := Look.label(text, 17, Look.BONE, Look.body(true)); d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; d.custom_minimum_size.x = 260; v.add_child(d)
	toast.add_child(c); if toast.get_child_count() > 4: toast.get_child(0).queue_free()
	c.modulate.a = 0; var t := create_tween(); t.tween_property(c, "modulate:a", 1.0, 0.3); t.tween_interval(secs); t.tween_property(c, "modulate:a", 0.0, 0.7); t.tween_callback(c.queue_free)
func open_shrine(s: Node3D) -> void: menus.shrine = s; menus.open("shrine")
func ending() -> void: menus.open("ending")

class LoadBar extends Control:
	var hud: Hud; var k := 0.0
	func _process(dt: float) -> void: k = lerpf(k, maxf(hud.load_k, 0.0), minf(1.0, dt * 6)); visible = hud.load_k >= 0.0; queue_redraw()
	func _draw() -> void:
		var c := Vector2(size.x * 0.5, size.y - 82); draw_line(c - Vector2(170, 0), c + Vector2(170, 0), Color(Look.GOLD, 0.18), 1.5); draw_line(c - Vector2(170, 0), c + Vector2(-170 + 340 * k, 0), Look.GOLD, 1.5); Look.lozenge(self, c + Vector2(-170 + 340 * k, 0), 5)
		var f := Look.caps(14); draw_string(f, Vector2(0, size.y * 0.47), "LORDS OF ASH", HORIZONTAL_ALIGNMENT_CENTER, size.x, 60, Color(Look.BONE, 0.9))

class Overlay extends Control:
	var hud: Hud; var ghost := 1.0; var stam_ghost := 1.0; var ash_shown := 0.0; var strip := false; var wake := 0.0
	func _process(dt: float) -> void:
		if not is_instance_valid(hud.p): return
		var h := hud.p.hp / hud.p.max_hp; ghost = maxf(h, ghost - dt * 0.35) if ghost > h else h; ash_shown = lerpf(ash_shown, Game.data.ash, minf(1.0, dt * 6)); if absf(ash_shown - Game.data.ash) < 1.0: ash_shown = Game.data.ash
	func bar(o: Vector2, w: float, h: float, k: float, col: Color, g := -1.0) -> void:
		draw_rect(Rect2(o - Vector2(2, 2), Vector2(w + 4, h + 4)), Color(0, 0, 0, 0.62)); if g > k: draw_rect(Rect2(o, Vector2(w * clampf(g, 0, 1), h)), Color(0.80, 0.66, 0.44, 0.75))
		var kk := clampf(k, 0, 1); draw_rect(Rect2(o, Vector2(w * kk, h)), col); draw_rect(Rect2(o, Vector2(w * kk, h * 0.38)), Color(1, 1, 1, 0.10)); draw_rect(Rect2(o - Vector2(2, 2), Vector2(w + 4, h + 4)), Color(Look.GOLD, 0.42), false, 1.0)
	func slot(c: Vector2, r: float, id: String, n := -1, dim := false) -> void:
		var q := [c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]; draw_colored_polygon(q, Color(Look.NIGHT, 0.66)); q.append(q[0]); draw_polyline(q, Color(Look.GOLD, 0.45), 1.2, true)
		var t := Look.icon(id); if t: draw_texture_rect(t, Rect2(c - Vector2(r, r) * 0.80, Vector2(r, r) * 1.6), false, Color(1, 1, 1, 0.28 if dim else 1.0))
		if n >= 0: draw_string_outline(Look.body(), c + Vector2(r * 0.28, r * 0.62), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 5, Color(0, 0, 0, 0.9)); draw_string(Look.body(), c + Vector2(r * 0.28, r * 0.62), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Look.BONE if n > 0 else Look.BLOOD.lightened(0.3))
	func _draw() -> void:
		var W := size.x; var H := size.y; var p := hud.p
		if hud.card.modulate.a > 0.01:   # darken behind the words
			var a := hud.card.modulate.a; var cy := H * 0.5 + hud.card.offset_top; var sh := 78.0; for i in 24: var k := absf(i - 11.5) / 12.0; draw_rect(Rect2(0, cy - sh + i * sh / 12.0, W, sh / 12.0 + 0.5), Color(0, 0, 0, 0.46 * (1.0 - k * k) * a))
			Look.rule(self, Vector2(W * 0.28, cy - sh * 0.72), Vector2(W * 0.72, cy - sh * 0.72), Color(Look.GOLD, 0.8 * a)); Look.rule(self, Vector2(W * 0.28, cy + sh * 0.72), Vector2(W * 0.72, cy + sh * 0.72), Color(Look.GOLD, 0.8 * a), false)
		if hud.bars > 0.0: var b := H * 0.105 * smoothstep(0, 1, hud.bars); draw_rect(Rect2(0, 0, W, b), Color.BLACK); draw_rect(Rect2(0, H - b, W, b), Color.BLACK)
		if hud.bars_goal > 0 and hud.skip_hint > 0: var s := "Hold %s to skip" % Game.glyph("interact"); draw_string(Look.body(), Vector2(W - 260, H - 30), s, HORIZONTAL_ALIGNMENT_RIGHT, 220, 20, Color(Look.BONE, clampf(hud.skip_hint, 0, 0.8))); draw_line(Vector2(W - 200, H - 20), Vector2(W - 200 + 160 * clampf(hud.skip / 0.7, 0, 1), H - 20), Look.GOLD, 2)
		if not is_instance_valid(p) or not Game.playing or hud.menus.page != "": return
		if p.in_cine: return
		var fade := 1.0 - hud.bars; if fade <= 0.02: _boss(W, H); return
		modulate = Color.WHITE; var o := Vector2(44, 40); draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		if hud.bars < 0.5:
			var hw := 250.0 + (p.max_hp - 100.0) * 1.5; bar(o, hw, 11, p.hp / p.max_hp, Color(0.55, 0.075, 0.06), ghost); var sm := Game.max_stam(); bar(o + Vector2(0, 21), 200.0 + (sm - 100) * 1.3, 7, p.stam / sm, Color(0.44, 0.52, 0.32) if p.stam > 0 else Color(0.5, 0.2, 0.1)); var mm := Game.max_mana(); if Game.data.spell or Game.data.level > 1: bar(o + Vector2(0, 36), 130.0 + (mm - 60) * 1.3, 5, p.mana / mm, Color(0.30, 0.42, 0.62))
			Look.lozenge(self, o + Vector2(-15, 5.5), 7, Color(Look.GOLD, 0.9)); Look.lozenge(self, o + Vector2(-15, 5.5), 4, Look.NIGHT)
			var c := Vector2(126, H - 122); slot(c + Vector2(0, -50), 38, "spell" if Game.data.spell else "", -1, p.mana < 22); slot(c + Vector2(-50, 0), 38, "kite" if not p.two_hand else "none"); slot(c + Vector2(50, 0), 38, Game.data.weapon); slot(c + Vector2(0, 50), 38, Game.data.item, Game.data["items"].get(Game.data.item, 0), Game.data["items"].get(Game.data.item, 0) == 0)
			var it: String = Items.CONSUMABLES[Game.data.item].name; text(Vector2(c.x + 62, c.y + 82), it, 18, Color(Look.BONE, 0.75))
			var s := str(int(ash_shown)); var f := Look.caps(1); var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x; text(Vector2(W - 46 - tw, H - 46), s, 24, Look.BONE, f); Look.lozenge(self, Vector2(W - 64 - tw, H - 55), 6, Color(1.0, 0.45, 0.16)); if Game.data.ash >= Game.level_cost(): draw_line(Vector2(W - 72 - tw, H - 36), Vector2(W - 46, H - 36), Color(1, 0.5, 0.2, 0.7), 1.5)
			_world_marks(p)
			if hud.prompt_text != "" and p.state == "free": var g := Game.glyph("interact"); var ft := Look.body(); var tot := ft.get_string_size(hud.prompt_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x; var gw := maxf(34.0, ft.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 18); var x := W * 0.5 - (tot + gw + 12) * 0.5; var y := H - 210.0; draw_rect(Rect2(x - 18, y - 26, tot + gw + 48, 44), Color(Look.NIGHT, 0.62)); draw_rect(Rect2(x, y - 20, gw, 32), Color(Look.GOLD, 0.85), false, 1.3); draw_string(ft, Vector2(x, y + 3), g, HORIZONTAL_ALIGNMENT_CENTER, gw, 20, Look.GOLD); draw_string(ft, Vector2(x + gw + 12, y + 4), hud.prompt_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Look.BONE)
		_boss(W, H)
	func text(at: Vector2, s: String, sz: int, col: Color, f: Font = null) -> void: var ff := f if f else Look.body(); draw_string_outline(ff, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 5, Color(0, 0, 0, 0.55 * col.a)); draw_string(ff, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
	func _boss(W: float, H: float) -> void:
		if hud.foe_in <= 0.0 or not is_instance_valid(hud.foe): return
		var w := minf(W * 0.52, 820.0) * smoothstep(0, 1, hud.foe_in); var y := H - 92.0 if hud.bars < 0.5 else H - 104.0; bar(Vector2(W * 0.5 - w * 0.5, y), w, 10, hud.foe.hp / hud.foe.max_hp, Color(0.50, 0.065, 0.05), hud.foe_ghost); var pk := clampf(hud.foe.poise / hud.foe.max_poise, 0, 1); draw_rect(Rect2(W * 0.5 - w * 0.5 * pk, y + 15, w * pk, 2), Color(Look.GOLD, 0.55))
		for s in [-1, 1]: Look.lozenge(self, Vector2(W * 0.5 + s * (w * 0.5 + 12), y + 5), 6, Look.GOLD)
		var f := Look.caps(5); var t := hud.foe.title; var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x; text(Vector2(W * 0.5 - tw * 0.5, y - 14), t, 21, Color(Look.BONE, hud.foe_in), f)
	func _world_marks(p: Player) -> void:
		var c := get_viewport().get_camera_3d(); if not c: return
		if is_instance_valid(p.lock) and not p.lock.dead: var a := p.lock.center(); if not c.is_position_behind(a): var s := c.unproject_position(a); Look.lozenge(self, s, 7, Color(0, 0, 0, 0.6)); Look.lozenge(self, s, 5, Color(1, 0.90, 0.68, 0.95))
		for e in Game.world.foes:
			if not is_instance_valid(e) or e.dead or e == hud.foe or e.hp >= e.max_hp and e != p.lock: continue
			var q: Vector3 = e.global_position + Vector3.UP * (e.size * 2.12); if c.is_position_behind(q) or q.distance_to(p.global_position) > 15: continue
			var s := c.unproject_position(q); bar(s - Vector2(36, 0), 72, 4, e.hp / e.max_hp, Color(0.58, 0.08, 0.065))
