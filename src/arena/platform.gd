class_name Platform
extends AnimatableBody2D
## Ground, blocks and floating platforms. Kinds: solid, oneway, ice, conveyor, moving, bouncy.

var kind := "solid"
var size := Vector2(100, 26)
var speed := 0.0
var to := Vector2.ZERO
var period := 4.0
var theme: Dictionary
var theme_name := ""
var base := Vector2.ZERO
var t := 0.0
var _seed := 0


func setup(spec: Dictionary, th: Dictionary, th_name: String) -> void:
	kind = spec["k"]
	var r: Rect2 = spec["r"]
	size = r.size
	base = r.position
	position = base
	speed = spec.get("speed", 0.0)
	if kind == "conveyor" and speed == 0.0:
		speed = 140.0 if int(r.position.x) % 2 == 0 else -140.0
	to = spec.get("to", Vector2.ZERO)
	period = spec.get("period", 4.0)
	theme = th
	theme_name = th_name
	_seed = int(r.position.x * 7 + r.position.y * 13)


func is_thin() -> bool:
	return size.y <= 32.0


func is_oneway() -> bool:
	return is_thin()


func _ready() -> void:
	sync_to_physics = kind == "moving"
	collision_layer = 2 if is_oneway() else 1
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	cs.shape = shape
	cs.position = size * 0.5
	cs.one_way_collision = is_oneway()
	cs.one_way_collision_margin = 12.0
	add_child(cs)
	z_index = 2


func top_rect() -> Rect2:
	return Rect2(global_position, size)


func _physics_process(delta: float) -> void:
	t += delta
	if kind == "moving":
		position = base + to * (0.5 - 0.5 * cos(t * TAU / period))
	queue_redraw()


func _draw() -> void:
	var ink := Icons.INK
	var top: Color = theme["top"]
	var body: Color = theme["body"]
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	if is_thin():
		var r := Rect2(Vector2.ZERO, size)
		var col := top if kind != "moving" else top.lerp(Color(0.9, 0.8, 0.5), 0.3)
		if kind == "bouncy":
			col = Color(0.98, 0.98, 1.0) if theme_name == "clouds" else Color(0.95, 0.55, 0.75)
		if theme_name == "clouds" or kind == "bouncy" and theme_name == "clouds":
			# fluffy cloud
			for i in int(size.x / 40.0) + 1:
				var cx := 20.0 + i * 40.0
				cx = minf(cx, size.x - 20.0)
				draw_circle(Vector2(cx, 12 + sin(t * 2.0 + i) * 2.0), 26, ink)
			for i in int(size.x / 40.0) + 1:
				var cx := 20.0 + i * 40.0
				cx = minf(cx, size.x - 20.0)
				draw_circle(Vector2(cx, 12 + sin(t * 2.0 + i) * 2.0), 22, col)
			return
		Icons.panel(self, r, body, 12.0, 4.0)
		var band := Rect2(Vector2.ZERO, Vector2(size.x, size.y * 0.5))
		_round(band, col, 10.0)
		if kind == "ice":
			for i in int(size.x / 70.0):
				var x := 20.0 + i * 70.0
				draw_line(Vector2(x, 5), Vector2(x + 18, 5), Color(1, 1, 1, 0.8), 3)
		elif kind == "conveyor":
			_chevrons(Rect2(0, 2, size.x, size.y - 4))
		elif kind == "moving":
			for x in [12.0, size.x - 12.0]:
				draw_circle(Vector2(x, size.y * 0.5), 5, ink)
			# little propellers underneath
			var spin := cos(t * 25.0)
			for x in [size.x * 0.25, size.x * 0.75]:
				draw_line(Vector2(x, size.y), Vector2(x, size.y + 12), ink, 4)
				draw_line(Vector2(x - 26 * spin, size.y + 12), Vector2(x + 26 * spin, size.y + 12), ink, 6)
		elif kind == "bouncy":
			draw_circle(Vector2(size.x * 0.2, 7), 4, Color(1, 1, 1, 0.7))
		return
	# big blocks / ground
	var rr := Rect2(Vector2.ZERO, size)
	draw_rect(rr.grow(4), ink)
	draw_rect(rr, body)
	# pebbles / texture
	for i in int(size.x * size.y / 9000.0):
		var p := Vector2(rng.randf_range(10, size.x - 10), rng.randf_range(40, size.y - 10))
		draw_circle(p, rng.randf_range(4, 10), body.darkened(0.12))
	if kind == "ice":
		draw_rect(rr, Color(0.8, 0.92, 1.0, 0.45))
	var band_h := 26.0
	var band := Rect2(0, 0, size.x, band_h)
	var bcol := top
	if kind == "ice":
		bcol = Color(0.85, 0.95, 1.0)
	elif kind == "bouncy":
		bcol = Color(0.95, 0.55, 0.75).lerp(top, 0.3)
	draw_rect(band, bcol)
	# drippy / grassy bottom edge on the band
	var steps := int(size.x / 30.0)
	for i in steps:
		var x := 15.0 + i * 30.0
		if theme_name in ["candy", "snow", "clouds"]:
			var dr := rng.randf_range(6, 14)
			draw_circle(Vector2(x, band_h + dr * 0.3), dr, bcol)
		elif theme_name in ["meadow", "jungle", "playground"]:
			draw_colored_polygon(PackedVector2Array([Vector2(x - 12, band_h - 1), Vector2(x, band_h + 10), Vector2(x + 12, band_h - 1)]), bcol)
	draw_line(Vector2(0, band_h), Vector2(size.x, band_h), bcol.darkened(0.2), 2.0)
	draw_line(Vector2(0, 0), Vector2(size.x, 0), Color(1, 1, 1, 0.35), 4.0)
	if kind == "conveyor":
		_chevrons(Rect2(0, 3, size.x, band_h - 6))
	if kind == "ice":
		for i in int(size.x / 120.0):
			var x := 40.0 + i * 120.0
			draw_line(Vector2(x, 8), Vector2(x + 30, 8), Color(1, 1, 1, 0.9), 4)
	if kind == "bouncy":
		var jig := sin(t * 6.0) * 3.0
		draw_line(Vector2(0, 2 + jig), Vector2(size.x, 2 - jig), Color(1, 1, 1, 0.5), 4.0)
	# grass tufts / flowers
	if theme_name in ["meadow", "playground", "jungle"]:
		for i in int(size.x / 90.0):
			var x := rng.randf_range(10, size.x - 10)
			for j in 3:
				draw_line(Vector2(x + j * 5 - 5, 2), Vector2(x + j * 7 - 7, -10 - j % 2 * 4), top.darkened(0.15), 3)
			if rng.randf() < 0.3:
				draw_circle(Vector2(x + 14, -4), 5, [Color(1, 0.85, 0.3), Color(1, 0.6, 0.7), Color(1, 1, 1)][rng.randi() % 3])


func _chevrons(r: Rect2) -> void:
	var dir := signf(speed) if speed != 0.0 else 1.0
	var off := fmod(t * absf(speed) * 0.5, 40.0) * dir
	var x := -40.0 + off
	while x < r.size.x + 40.0:
		if x > 4.0 and x < r.size.x - 14.0:
			var c := r.position.y + r.size.y * 0.5
			var pts := PackedVector2Array([Vector2(x, c - 7), Vector2(x + 8 * dir, c), Vector2(x, c + 7)])
			draw_polyline(pts, Color(0.2, 0.2, 0.25, 0.8), 4.0)
		x += 40.0


func _round(r: Rect2, col: Color, rad: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(rad))
	draw_style_box(sb, r)
