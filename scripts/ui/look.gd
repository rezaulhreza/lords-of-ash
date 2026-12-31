class_name Look
## Shared palette, type and small drawing helpers for every screen.

const GOLD := Color(0.83, 0.70, 0.43)
const BONE := Color(0.88, 0.85, 0.78)
const DIM := Color(0.60, 0.57, 0.51)
const BLOOD := Color(0.56, 0.09, 0.075)
const NIGHT := Color(0.016, 0.017, 0.022)
static var cache := {}

static func caps(space := 3) -> Font:
	var k := "c%d" % space
	if not cache.has(k): var f := FontVariation.new(); f.base_font = load("res://assets/fonts/Cinzel.ttf"); f.spacing_glyph = space; f.variation_opentype = {"wght": 500}; cache[k] = f
	return cache[k]
static func body(italic := false) -> Font:
	return load("res://assets/fonts/EBGaramond-Italic.ttf" if italic else "res://assets/fonts/EBGaramond.ttf")
static func label(t: String, size := 20, col := BONE, font: Font = null, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", font if font else body()); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7)); l.add_theme_constant_override("shadow_offset_x", 0); l.add_theme_constant_override("shadow_offset_y", 1); l.add_theme_constant_override("shadow_outline_size", 4); l.horizontal_alignment = align; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
static func icon(id: String) -> Texture2D:
	var k := "i_" + id   # kept alive here: a drawn texture that nobody holds turns white
	if not cache.has(k): var p := "res://assets/ui/%s.png" % id; cache[k] = load(p) if ResourceLoader.exists(p) else null
	return cache[k]
## A hairline rule that fades at both ends, with a small lozenge in the middle.
static func rule(c: CanvasItem, a: Vector2, b: Vector2, col := GOLD, gem := true) -> void:
	var m := (a + b) * 0.5; var z := Color(col, 0); c.draw_polyline_colors([a, a.lerp(b, 0.25), m, a.lerp(b, 0.75), b], [z, Color(col, col.a * 0.7), col, Color(col, col.a * 0.7), z], 1.2, true)
	if gem: lozenge(c, m, 4.0, col)
static func lozenge(c: CanvasItem, p: Vector2, r: float, col := GOLD) -> void: c.draw_colored_polygon([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)], col)

## A colour that fades out from left to right, as one seamless strip.
static func wash(c: CanvasItem, r: Rect2, col: Color, curve := 1.4) -> void:
	for i in 12:
		var a := i / 12.0; var b := (i + 1) / 12.0; var x0 := r.position.x + r.size.x * a; var x1 := r.position.x + r.size.x * b; var y1 := r.end.y; var ca := Color(col, col.a * pow(1.0 - a, curve)); var cb := Color(col, col.a * pow(1.0 - b, curve))
		c.draw_polygon([Vector2(x0, r.position.y), Vector2(x1, r.position.y), Vector2(x1, y1), Vector2(x0, y1)], [ca, cb, cb, ca])
