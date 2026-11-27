class_name Fx
extends Node2D
## Lightweight particle painter: stars, puffs, splats, confetti, hearts and comic words.

var parts := []


func _ready() -> void:
	z_index = 20


func _add(p: Dictionary) -> void:
	if parts.size() > 700:
		return
	p["age"] = 0.0
	parts.append(p)


func burst(at: Vector2, col: Color, n: int, speed: float) -> void:
	for i in n:
		var v := Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.0) * speed
		_add({"k": "dot", "p": at, "v": v + Vector2(0, -speed * 0.4), "life": randf_range(0.4, 0.8), "r": randf_range(4, 9), "c": col, "g": 1400.0})


func splat(at: Vector2, col: Color, n: int) -> void:
	burst(at, col, n, 320.0)


func stars(at: Vector2, n: int) -> void:
	for i in n:
		var v := Vector2.from_angle(randf() * TAU) * randf_range(180, 420)
		_add({"k": "star", "p": at, "v": v, "life": randf_range(0.35, 0.6), "r": randf_range(9, 16), "c": [Color(1, 0.9, 0.4), Color(1, 1, 1), Color(1, 0.7, 0.5)].pick_random(), "g": 300.0, "rot": randf() * TAU})


func puffs(at: Vector2, col: Color, n: int, speed: float) -> void:
	for i in n:
		var v := Vector2(randf_range(-1, 1) * speed, randf_range(-0.6, 0.1) * speed)
		_add({"k": "puff", "p": at + Vector2(randf_range(-15, 15), 0), "v": v, "life": randf_range(0.35, 0.6), "r": randf_range(10, 20), "c": col, "g": -50.0})


func poof(at: Vector2) -> void:
	puffs(at, Color(1, 1, 1, 0.9), 16, 320.0)
	stars(at, 10)


func hearts(at: Vector2) -> void:
	for i in 6:
		_add({"k": "heart", "p": at + Vector2(randf_range(-40, 40), 0), "v": Vector2(randf_range(-40, 40), randf_range(-220, -120)), "life": 1.0, "r": 14.0, "c": Color(0.95, 0.4, 0.5), "g": 0.0})


func confetti(rect: Rect2, n: int) -> void:
	var cols := [Color(0.95, 0.45, 0.45), Color(0.98, 0.82, 0.35), Color(0.45, 0.78, 0.45), Color(0.4, 0.6, 0.95), Color(0.85, 0.5, 0.9), Color(1, 1, 1)]
	for i in n:
		var p := Vector2(randf_range(rect.position.x, rect.end.x), randf_range(rect.position.y, rect.end.y))
		_add({"k": "confetti", "p": p, "v": Vector2(randf_range(-120, 120), randf_range(-200, 100)), "life": randf_range(2.0, 3.5), "r": randf_range(7, 12), "c": cols.pick_random(), "g": 260.0, "rot": randf() * TAU, "spin": randf_range(-8, 8)})


func word(at: Vector2, s: String, col: Color, size := 40) -> void:
	_add({"k": "word", "p": at, "v": Vector2(randf_range(-30, 30), -120), "life": 0.85, "r": float(size), "c": col, "g": 0.0, "s": s, "rot": randf_range(-0.2, 0.2)})


func ring(at: Vector2, col: Color, r: float) -> void:
	_add({"k": "ring", "p": at, "v": Vector2.ZERO, "life": 0.4, "r": r, "c": col, "g": 0.0})


func _process(delta: float) -> void:
	var keep := []
	for p in parts:
		p["age"] += delta
		if p["age"] >= p["life"]:
			continue
		p["v"] = p["v"] + Vector2(0, p["g"] * delta)
		if p["k"] == "confetti":
			p["v"] = p["v"] * (1.0 - 2.0 * delta)
			p["rot"] += p["spin"] * delta
		p["p"] = p["p"] + p["v"] * delta
		keep.append(p)
	parts = keep
	queue_redraw()


func _draw() -> void:
	for p in parts:
		var k: float = p["age"] / p["life"]
		var pos: Vector2 = p["p"]
		var c: Color = p["c"]
		var r: float = p["r"]
		match String(p["k"]):
			"dot":
				draw_circle(pos, r * (1.0 - k * 0.5), Color(c, c.a * (1.0 - k * 0.5)))
			"puff":
				draw_circle(pos, r * (1.0 + k * 1.5), Color(c, c.a * (1.0 - k)))
			"star":
				_star(pos, r * (1.0 - k * 0.4), p["rot"] + k * 4.0, Color(c, 1.0 - k * k))
			"heart":
				Icons.heart(self, pos, r, Color(c, 1.0 - k))
			"confetti":
				draw_set_transform(pos, p["rot"], Vector2(1.0, absf(sin(p["rot"] * 2.0)) + 0.2))
				draw_rect(Rect2(-r * 0.5, -r * 0.35, r, r * 0.7), Color(c, minf(1.0, (1.0 - k) * 3.0)))
				draw_set_transform(Vector2.ZERO)
			"ring":
				draw_arc(pos, r * (0.4 + k), 0, TAU, 32, Color(c, 1.0 - k), 8.0 * (1.0 - k) + 1.0)
			"word":
				var pop := 1.0 + 0.6 * maxf(0.0, 1.0 - k * 6.0)
				var a := clampf((1.0 - k) * 3.0, 0.0, 1.0)
				draw_set_transform(pos, p["rot"], Vector2(pop, pop))
				Icons.text(self, Vector2.ZERO, p["s"], int(r), Color(c, a), int(r / 5.0) + 3, Color(Icons.INK, a))
				draw_set_transform(Vector2.ZERO)


func _star(c: Vector2, r: float, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2.from_angle(rot + TAU * i / 10.0) * rr)
	draw_colored_polygon(pts, col)
