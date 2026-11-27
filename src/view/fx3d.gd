class_name Fx3D
extends Node3D
## 3D particle painter with the same API the gameplay uses (positions in gameplay pixels):
## bursts, splats, stars, puffs, poofs, hearts, confetti, rings and comic words (Label3D).

const MAX := 900

var parts := []
var words := []
var _balls: MultiMeshInstance3D
var _bits: MultiMeshInstance3D
var _rings := []
var _label_pool: Array[Label3D] = []


func _ready() -> void:
	_balls = _make_mm(Mats.sphere(0.5), true)
	_bits = _make_mm(Mats.box(Vector3(1, 0.6, 0.08)), false)


func _make_mm(mesh: Mesh, transparent: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = MAX
	mm.visible_instance_count = 0
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.6
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-100, -100, -100), Vector3(200, 200, 200))
	add_child(n)
	return n


func _add(p: Dictionary) -> void:
	if parts.size() >= MAX:
		return
	p["age"] = 0.0
	if not p.has("z"):
		p["z"] = randf_range(-0.4, 0.6)
	parts.append(p)


func burst(at: Vector2, col: Color, n: int, speed: float) -> void:
	for i in n:
		var v := Vector2.from_angle(randf() * TAU) * randf_range(0.3, 1.0) * speed
		_add({"k": "dot", "p": at, "v": v + Vector2(0, -speed * 0.4), "life": randf_range(0.4, 0.8), "r": randf_range(5, 10), "c": col, "g": 1400.0})


func splat(at: Vector2, col: Color, n: int) -> void:
	burst(at, col, n, 340.0)


const RAINBOW := [Color(1.0, 0.3, 0.4), Color(1.0, 0.6, 0.15), Color(1.0, 0.92, 0.25), Color(0.4, 0.95, 0.35),
	Color(0.25, 0.75, 1.0), Color(0.7, 0.4, 1.0), Color(1, 1, 1)]


func stars(at: Vector2, n: int) -> void:
	for i in n:
		var v := Vector2.from_angle(randf() * TAU) * randf_range(200, 460)
		_add({"k": "star", "p": at, "v": v, "life": randf_range(0.35, 0.6), "r": randf_range(8, 13), "c": RAINBOW.pick_random(), "g": 300.0, "z": 0.8})


## Little rainbow glitter (double jumps, power-ups).
func sparkle(at: Vector2, n: int) -> void:
	for i in n:
		var v := Vector2(randf_range(-160, 160), randf_range(-60, 120))
		_add({"k": "star", "p": at + Vector2(randf_range(-20, 20), 0), "v": v, "life": randf_range(0.4, 0.7), "r": randf_range(5, 9), "c": RAINBOW.pick_random(), "g": 200.0, "z": 0.5})


## Big hit: white flash ball, rainbow stars and a ring.
func impact(at: Vector2) -> void:
	_add({"k": "puff", "p": at, "v": Vector2.ZERO, "life": 0.18, "r": 45.0, "c": Color(1, 1, 1, 0.9), "g": 0.0, "z": 0.9})
	stars(at, 10)
	ring(at, RAINBOW.pick_random(), 70.0)


## Rainbow rings rippling out (screams, super slaps).
func shockwave(at: Vector2, layers := 3) -> void:
	for i in layers:
		var col: Color = RAINBOW[(i * 2 + randi() % 2) % 6]
		_rings.append({"n": null, "age": -i * 0.07, "r": (160.0 + i * 50.0) * Stage3D.PX, "c": col, "at": at, "life": 0.5})


func puffs(at: Vector2, col: Color, n: int, speed: float) -> void:
	for i in n:
		var v := Vector2(randf_range(-1, 1) * speed, randf_range(-0.6, 0.1) * speed)
		_add({"k": "puff", "p": at + Vector2(randf_range(-15, 15), 0), "v": v, "life": randf_range(0.4, 0.7), "r": randf_range(12, 22), "c": col, "g": -60.0})


func poof(at: Vector2) -> void:
	puffs(at, Color(1, 1, 1, 0.9), 16, 320.0)
	stars(at, 10)


func hearts(at: Vector2) -> void:
	for i in 8:
		_add({"k": "heart", "p": at + Vector2(randf_range(-40, 40), 0), "v": Vector2(randf_range(-40, 40), randf_range(-240, -130)), "life": 1.0, "r": 11.0, "c": Color(0.95, 0.4, 0.5), "g": 0.0, "z": 0.7})


func confetti(rect: Rect2, n: int) -> void:
	var cols := [Color(0.95, 0.45, 0.45), Color(0.98, 0.82, 0.35), Color(0.45, 0.78, 0.45), Color(0.4, 0.6, 0.95), Color(0.85, 0.5, 0.9), Color(1, 1, 1)]
	for i in n:
		var p := Vector2(randf_range(rect.position.x, rect.end.x), randf_range(rect.position.y, rect.end.y))
		_add({"k": "confetti", "p": p, "v": Vector2(randf_range(-120, 120), randf_range(-200, 100)), "life": randf_range(2.5, 4.0), "r": randf_range(9, 14),
			"c": cols.pick_random(), "g": 240.0, "rot": Vector3(randf() * TAU, randf() * TAU, 0), "spin": Vector3(randf_range(-8, 8), randf_range(-8, 8), 0), "z": randf_range(-2.0, 2.5)})


func ring(at: Vector2, col: Color, r: float) -> void:
	var n := Mats.mi(Mats.torus(0.85, 1.0), Mats.own(col, true, true), self, Stage3D.to3(at, 0.3))
	n.rotation.x = PI * 0.5
	_rings.append({"n": n, "age": 0.0, "r": r * Stage3D.PX, "c": col})


func word(at: Vector2, s: String, col: Color, size := 40) -> void:
	var l: Label3D
	if _label_pool.is_empty():
		l = Label3D.new()
		l.font = Icons.font()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.render_priority = 10
		l.outline_render_priority = 9
		l.pixel_size = 0.0045
		l.outline_modulate = Icons.INK
		add_child(l)
	else:
		l = _label_pool.pop_back()
		l.visible = true
	# stack on top of fresh words nearby instead of piling up
	for w in words:
		var wp: Vector2 = w["p"]
		if w["age"] < 0.5 and absf(wp.x - at.x) < 170.0 and absf(wp.y - at.y) < 55.0:
			at.y = wp.y - 55.0
	l.text = s
	l.font_size = int(size * 2.4)
	l.outline_size = int(size * 0.5)
	l.modulate = col
	words.append({"l": l, "p": at, "v": Vector2(randf_range(-30, 30), -130), "age": 0.0, "life": 0.9, "rot": randf_range(-0.2, 0.2), "c": col})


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
	var bi := 0
	var ci := 0
	var mmb := _balls.multimesh
	var mmc := _bits.multimesh
	for p in parts:
		var k: float = p["age"] / p["life"]
		var c: Color = p["c"]
		var r: float = p["r"] * Stage3D.PX * 2.0
		var pos := Stage3D.to3(p["p"], p["z"])
		match String(p["k"]):
			"confetti":
				var b := Basis.from_euler(p["rot"]).scaled(Vector3.ONE * r)
				mmc.set_instance_transform(ci, Transform3D(b, pos))
				mmc.set_instance_color(ci, c)
				ci += 1
			_:
				var s := r
				var a := c.a
				match String(p["k"]):
					"dot":
						s *= 1.0 - k * 0.5
					"puff":
						s *= 1.0 + k * 1.6
						a *= 1.0 - k
					"star":
						s *= 1.0 - k * 0.5
						a = 1.0 - k * k
					"heart":
						a = 1.0 - k
				mmb.set_instance_transform(bi, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), pos))
				mmb.set_instance_color(bi, Color(c, a))
				bi += 1
	mmb.visible_instance_count = bi
	mmc.visible_instance_count = ci
	# words pop and float
	var wk := []
	for w in words:
		w["age"] += delta
		var l: Label3D = w["l"]
		if w["age"] >= w["life"]:
			l.visible = false
			_label_pool.append(l)
			continue
		var k: float = w["age"] / w["life"]
		w["p"] = w["p"] + w["v"] * delta
		var pop := 1.0 + 0.7 * maxf(0.0, 1.0 - k * 6.0)
		l.position = Stage3D.to3(w["p"], 1.0)
		l.scale = Vector3.ONE * pop
		l.rotation.z = w["rot"]
		var a := clampf((1.0 - k) * 3.0, 0.0, 1.0)
		l.modulate = Color(w["c"], a)
		l.outline_modulate = Color(Icons.INK, a)
		wk.append(w)
	words = wk
	var rk := []
	for r in _rings:
		r["age"] += delta
		if r["n"] == null:
			if r["age"] < 0.0:
				rk.append(r)
				continue
			var nn := Mats.mi(Mats.torus(0.85, 1.0), Mats.own(r["c"], true, true), self, Stage3D.to3(r["at"], 0.3))
			nn.rotation.x = PI * 0.5
			r["n"] = nn
		var n: MeshInstance3D = r["n"]
		var life: float = r.get("life", 0.45)
		if r["age"] > life:
			n.queue_free()
			continue
		var k: float = r["age"] / life
		n.scale = Vector3.ONE * r["r"] * (0.4 + k)
		(n.material_override as StandardMaterial3D).albedo_color = Color(r["c"], 1.0 - k)
		rk.append(r)
	_rings = rk
