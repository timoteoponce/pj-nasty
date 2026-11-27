class_name Icons
## Hand-drawn vector icons (no emoji fonts needed): slap, barf, fart, scream, heart, jump.

const INK := Color(0.15, 0.12, 0.20)
const FART := Color(0.66, 0.62, 0.34)
const BARF := Color(0.62, 0.80, 0.30)
const SKIN := Color(1.0, 0.86, 0.72)

const COLORS := {
	"slap": Color(1.0, 0.80, 0.62), "barf": Color(0.62, 0.80, 0.30), "fart": Color(0.70, 0.62, 0.36),
	"scream": Color(0.98, 0.92, 0.55), "heart": Color(0.95, 0.40, 0.48), "jump": Color(0.60, 0.80, 0.98),
}

static var _font: Font


static func font() -> Font:
	if _font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Fredoka", "Baloo 2", "Nunito", "Comic Neue", "Adwaita Sans", "Noto Sans", "Liberation Sans", "DejaVu Sans", "Sans"])
		f.font_weight = 800
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		_font = f
	return _font


## Text with a thick dark outline, centred on pos (pos.y = baseline-ish centre).
static func text(ci: CanvasItem, pos: Vector2, s: String, size: int, col: Color, outline := 0, ink := INK) -> void:
	var f := font()
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := pos + Vector2(-w * 0.5, size * 0.35)
	if outline <= 0:
		outline = maxi(4, size / 6)
	ci.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, ink)
	ci.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


static func blob(ci: CanvasItem, c: Vector2, r: float, col: Color, outline := 3.0) -> void:
	if outline > 0.0:
		ci.draw_circle(c, r + outline, INK)
	ci.draw_circle(c, r, col)


static func draw(ci: CanvasItem, kind: String, c: Vector2, s: float) -> void:
	match kind:
		"slap":
			# open hand
			for i in 4:
				var a := -2.2 + i * 0.42
				var tip := c + Vector2(cos(a), sin(a)) * s * 0.95
				ci.draw_line(c, tip, INK, s * 0.36, true)
			ci.draw_line(c, c + Vector2(s * 0.75, s * 0.1), INK, s * 0.36, true)
			ci.draw_circle(c + Vector2(0, s * 0.1), s * 0.55, INK)
			for i in 4:
				var a := -2.2 + i * 0.42
				var tip := c + Vector2(cos(a), sin(a)) * s * 0.95
				ci.draw_line(c, tip, SKIN, s * 0.24, true)
				ci.draw_circle(tip, s * 0.12, SKIN)
			ci.draw_line(c, c + Vector2(s * 0.75, s * 0.1), SKIN, s * 0.24, true)
			ci.draw_circle(c + Vector2(s * 0.75, s * 0.1), s * 0.12, SKIN)
			ci.draw_circle(c + Vector2(0, s * 0.1), s * 0.45, SKIN)
		"barf":
			var pts := PackedVector2Array()
			for i in 20:
				var a := TAU * i / 20.0
				var r := s * (0.62 if a > PI else 0.62 + 0.35 * pow(absf(sin(a * 0.5 - PI * 0.25 + 0.785)), 6))
				pts.append(c + Vector2(cos(a) * s * 0.62, sin(a) * r) + Vector2(0, s * 0.15))
			# drop: circle + pointy top
			ci.draw_circle(c + Vector2(0, s * 0.2), s * 0.62, INK)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.55, s * 0.0), c + Vector2(0, -s * 0.95), c + Vector2(s * 0.55, s * 0.0)]), INK)
			ci.draw_circle(c + Vector2(0, s * 0.2), s * 0.5, BARF)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.44, s * 0.05), c + Vector2(0, -s * 0.78), c + Vector2(s * 0.44, s * 0.05)]), BARF)
			ci.draw_circle(c + Vector2(-s * 0.15, s * 0.25), s * 0.12, Color(0.85, 0.72, 0.35))
			ci.draw_circle(c + Vector2(s * 0.2, s * 0.4), s * 0.09, Color(0.85, 0.55, 0.35))
			ci.draw_circle(c + Vector2(-s * 0.2, -s * 0.1), s * 0.1, Color(1, 1, 1, 0.5))
		"fart":
			for p in [Vector2(-0.45, 0.15), Vector2(0.4, 0.2), Vector2(0, -0.2), Vector2(0.05, 0.35)]:
				ci.draw_circle(c + p * s, s * 0.45, INK)
			for p in [Vector2(-0.45, 0.15), Vector2(0.4, 0.2), Vector2(0, -0.2), Vector2(0.05, 0.35)]:
				ci.draw_circle(c + p * s, s * 0.36, FART)
			for i in 3:
				var x := (i - 1) * s * 0.45
				var base := c + Vector2(x, -s * 0.75)
				ci.draw_polyline(PackedVector2Array([base + Vector2(0, s * 0.25), base + Vector2(s * 0.12, s * 0.08), base + Vector2(-s * 0.1, -s * 0.1), base + Vector2(0.05, -s * 0.28)]), Color(0.45, 0.55, 0.25), s * 0.1, true)
		"scream":
			var r := Rect2(c - Vector2(s, s * 0.7), Vector2(s * 2.0, s * 1.3))
			ci.draw_rect(r.grow(s * 0.1), INK)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.5, s * 0.55), c + Vector2(-s * 0.9, s * 1.15), c + Vector2(-s * 0.05, s * 0.55)]), INK)
			ci.draw_rect(r, Color(1, 0.97, 0.85))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.45, s * 0.5), c + Vector2(-s * 0.72, s * 0.95), c + Vector2(-s * 0.15, s * 0.5)]), Color(1, 0.97, 0.85))
			text(ci, c + Vector2(0, -s * 0.12), "BRO!", int(s * 0.75), Color(0.85, 0.3, 0.3), 2)
		"heart":
			heart(ci, c, s, Color(0.95, 0.40, 0.48))
		"jump":
			var pts := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.8, 0), c + Vector2(s * 0.32, 0), c + Vector2(s * 0.32, s * 0.85),
				c + Vector2(-s * 0.32, s * 0.85), c + Vector2(-s * 0.32, 0), c + Vector2(-s * 0.8, 0)])
			var big := PackedVector2Array()
			for p in pts:
				big.append(c + (p - c) * 1.18)
			ci.draw_colored_polygon(big, INK)
			ci.draw_colored_polygon(pts, Color(0.60, 0.80, 0.98))
		"move":
			for d in [-1.0, 1.0]:
				var tip := c + Vector2(d * s, 0)
				ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(d * 0.12 * s, 0), c + Vector2(d * 0.25 * s, -s * 0.62), c + Vector2(d * 0.25 * s, s * 0.62)]), INK)
				ci.draw_colored_polygon(PackedVector2Array([tip, c + Vector2(d * 0.35 * s, -s * 0.45), c + Vector2(d * 0.35 * s, s * 0.45)]), Color(0.95, 0.95, 0.95))


static func heart(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 40:
		var t := TAU * i / 40.0
		var x := 16.0 * pow(sin(t), 3)
		var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(c + Vector2(x, y) * s / 16.0)
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + (p - c) * 1.2)
	ci.draw_colored_polygon(out, INK)
	ci.draw_colored_polygon(pts, col)
	ci.draw_circle(c + Vector2(-s * 0.4, -s * 0.35), s * 0.18, Color(1, 1, 1, 0.5))


static func key_cap(ci: CanvasItem, c: Vector2, label: String, size := 26) -> void:
	var f := font()
	var w := maxf(size * 1.3, f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + size * 0.6)
	var r := Rect2(c - Vector2(w * 0.5, size * 0.75), Vector2(w, size * 1.5))
	_round_rect(ci, r.grow(3), INK, size * 0.3)
	_round_rect(ci, Rect2(r.position, r.size - Vector2(0, 5)), Color(0.96, 0.95, 0.92), size * 0.25)
	text(ci, c + Vector2(0, -3), label, size, INK, 1, Color(0, 0, 0, 0))


static func _round_rect(ci: CanvasItem, r: Rect2, col: Color, rad: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(rad))
	sb.anti_aliasing = true
	ci.draw_style_box(sb, r)


static func panel(ci: CanvasItem, r: Rect2, col: Color, rad := 18.0, border := 4.0) -> void:
	_round_rect(ci, r.grow(border), INK, rad + border)
	_round_rect(ci, r, col, rad)


## Simple ellipse polygon.
static func ellipse(c: Vector2, rx: float, ry: float, n := 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts
