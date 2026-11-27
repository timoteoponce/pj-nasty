class_name Arena
extends Node2D
## Builds one scenario: animated backdrop, platforms, hazards, prizes, puddles and effects.
## Also answers questions for bots ("is there safe ground there?").

const W := 1920.0
const H := 1080.0

var spec: Dictionary
var theme: Dictionary
var theme_name := ""
var gravity := 1.0
var drag := 0.0
var wind := 0.0
var wind_now := 0.0
var open_sides := false
var disco := false
var hurry := false
var fighting := false
var state_allows_move := true

var fighters: Array[Fighter] = []
var prizes: Array[Prize] = []
var platforms: Array[Platform] = []
var hazards: Array[Hazard] = []
var puddles := []
var fx: Fx
var main: Node
var t := 0.0

var _attack_seq := 0
var _prize_t := 5.0
var _bg: Node2D
var _front: Node2D
var _layer_world: Node2D
var _layer_proj: Node2D
var _puddle_layer: Node2D
var _bg_rng_seed := 0
var _streaks := []


func build(s: Dictionary, main_node: Node) -> void:
	spec = s
	main = main_node
	theme_name = s["theme"]
	theme = Scenarios.THEMES[theme_name]
	gravity = s.get("gravity", 1.0)
	drag = s.get("drag", 0.0)
	wind = s.get("wind", 0.0)
	open_sides = s.get("open", false)
	disco = s.get("disco", false)
	_bg_rng_seed = hash(s["name"])

	_bg = Node2D.new()
	_bg.z_index = -10
	_bg.draw.connect(_draw_bg)
	add_child(_bg)
	_puddle_layer = Node2D.new()
	_puddle_layer.z_index = 3
	_puddle_layer.draw.connect(_draw_puddles)
	add_child(_puddle_layer)
	_layer_world = Node2D.new()
	add_child(_layer_world)
	_layer_proj = Node2D.new()
	add_child(_layer_proj)
	fx = Fx.new()
	add_child(fx)
	_front = Node2D.new()
	_front.z_index = 15
	_front.draw.connect(_draw_front)
	add_child(_front)

	for p in s["plats"]:
		var pl := Platform.new()
		pl.setup(p, theme, theme_name)
		_layer_world.add_child(pl)
		platforms.append(pl)
	for hz in s.get("hazards", []):
		var h := Hazard.new()
		h.setup(hz, self)
		match String(hz["t"]):
			"spinner":
				h.position = hz["a"]
			"hammer", "bumper", "cannon":
				h.position = Vector2(hz["x"], hz["y"])
		_layer_world.add_child(h)
		hazards.append(h)
	if not open_sides:
		for x in [-40.0, W]:
			var wall := StaticBody2D.new()
			wall.collision_layer = 1
			var cs := CollisionShape2D.new()
			var r := RectangleShape2D.new()
			r.size = Vector2(40, 3000)
			cs.shape = r
			cs.position = Vector2(x + 20, 0)
			wall.add_child(cs)
			add_child(wall)


func new_attack_id() -> int:
	_attack_seq += 1
	return _attack_seq


func add_fighter(f: Fighter) -> void:
	fighters.append(f)
	_layer_world.add_child(f)


func add_projectile(p: Projectile, delay := 0.0) -> void:
	p.arena = self
	if delay > 0.0:
		var gp := p.global_position
		get_tree().create_timer(delay, false).timeout.connect(func():
			if is_instance_valid(self):
				p.global_position = gp
				_layer_proj.add_child(p))
	else:
		_layer_proj.add_child(p)


func add_effect(n: Node2D) -> void:
	if "arena" in n:
		n.set("arena", self)
	_layer_proj.add_child(n)


func add_puddle(p: Vector2, col: Color) -> void:
	for pd in puddles:
		if (pd["p"] as Vector2).distance_to(p) < 30.0:
			pd["age"] = 0.0
			pd["r"] = minf(70.0, pd["r"] + 6.0)
			return
	puddles.append({"p": p, "c": col, "age": 0.0, "r": randf_range(26, 40)})


func puddle_at(p: Vector2) -> bool:
	for pd in puddles:
		var pp: Vector2 = pd["p"]
		if absf(pp.x - p.x) < pd["r"] and absf(pp.y - p.y) < 24.0:
			return true
	return false


func shake(amount: float) -> void:
	if main and main.has_method("shake"):
		main.shake(amount)


func hitstop(secs: float) -> void:
	if main and main.has_method("hitstop"):
		main.hitstop(secs)


func ray(from: Vector2, to: Vector2, mask: int) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(from, to, mask)
	q.hit_from_inside = false
	return get_world_2d().direct_space_state.intersect_ray(q)


func _in_goo(x: float) -> bool:
	for h in hazards:
		if h.type == "goo" and x > float(h.spec["x"]) - 30.0 and x < float(h.spec["x"]) + float(h.spec["w"]) + 30.0:
			return true
	return false


## Ground below p within dist that isn't a kill zone.
func safe_ground(p: Vector2, dist: float) -> bool:
	var hit := ray(p, p + Vector2(0, dist), 1 | 2)
	if hit.is_empty():
		return false
	var hp: Vector2 = hit["position"]
	for h in hazards:
		if h.type == "spikes" and hp.x > float(h.spec["x"]) - 20.0 and hp.x < float(h.spec["x"]) + float(h.spec["w"]) + 20.0 and absf(hp.y - float(h.spec["y"])) < 30.0:
			return false
	return true


func nearest_safe_x(x: float, y: float) -> float:
	var best := W * 0.5
	var best_d := INF
	for p in platforms:
		var r := p.top_rect()
		if r.position.y < y - 260.0:
			continue
		var sx := clampf(x, r.position.x + 30.0, r.end.x - 30.0)
		if not open_sides:
			sx = clampf(sx, 40.0, W - 40.0)
		var d := absf(sx - x) + maxf(0.0, r.position.y - y) * 0.3
		if d < best_d:
			best_d = d
			best = sx
	return best


## A direction (-1/+1) to step away from nearby dangers, or 0.
func hazard_push(p: Vector2) -> float:
	for h in hazards:
		var d := h.danger_point()
		if d == Vector2.INF:
			continue
		if d.distance_to(p) < 170.0:
			return signf(p.x - d.x) if absf(p.x - d.x) > 1.0 else 1.0
	return 0.0


## n spawn points on top of static platforms, spread out.
func spawn_points(n: int) -> Array[Vector2]:
	var surfaces := []
	for p in platforms:
		if p.kind == "moving":
			continue
		var r := p.top_rect()
		var x0 := maxf(r.position.x + 40.0, 60.0)
		var x1 := minf(r.end.x - 40.0, W - 60.0)
		if x1 > x0:
			surfaces.append([x0, x1, r.position.y])
	var out: Array[Vector2] = []
	var tries := 0
	while out.size() < n and tries < 400:
		tries += 1
		var tot := 0.0
		for s in surfaces:
			tot += s[1] - s[0]
		var pick := randf() * tot
		var chosen: Array = surfaces[0]
		for s in surfaces:
			pick -= s[1] - s[0]
			if pick <= 0.0:
				chosen = s
				break
		var x := randf_range(chosen[0], chosen[1])
		var ok := true
		for o in out:
			if absf(o.x - x) < (150.0 if tries < 300 else 40.0) and absf(o.y - chosen[2]) < 200.0:
				ok = false
		if ok:
			out.append(Vector2(x, chosen[2]))
	while out.size() < n:
		out.append(Vector2(W * 0.5, 400))
	return out


func spawn_prize(kind := "") -> void:
	var p := Prize.new()
	p.kind = kind if kind != "" else Prize.KINDS[randi() % Prize.KINDS.size()]
	p.arena = self
	var x := randf_range(140, W - 140)
	for i in 10:
		if safe_ground(Vector2(x, 0), 1100.0):
			break
		x = randf_range(140, W - 140)
	p.position = Vector2(x, -120)
	_layer_proj.add_child(p)
	prizes.append(p)
	p.tree_exiting.connect(func(): prizes.erase(p))


func alive_fighters() -> Array[Fighter]:
	var out: Array[Fighter] = []
	for f in fighters:
		if f.alive:
			out.append(f)
	return out


func _physics_process(delta: float) -> void:
	t += delta
	if wind != 0.0:
		wind_now = wind * sin(t * 0.45) * (1.0 if fighting else 0.3)
	if fighting:
		_prize_t -= delta
		if _prize_t <= 0.0:
			_prize_t = randf_range(5.0, 8.5)
			if prizes.size() < 3:
				spawn_prize()
	var keep := []
	for pd in puddles:
		pd["age"] += delta
		if pd["age"] < 6.0:
			keep.append(pd)
	puddles = keep
	_bg.queue_redraw()
	_puddle_layer.queue_redraw()
	_front.queue_redraw()


func start_hurry() -> void:
	hurry = true
	var has_rain := false
	for h in hazards:
		if h.type == "rain":
			has_rain = true
	if not has_rain:
		var h := Hazard.new()
		h.setup({"t": "rain", "every": 2.0}, self)
		_layer_world.add_child(h)
		hazards.append(h)


# ------------------------------------------------------------------ drawing

func _draw_puddles() -> void:
	for pd in puddles:
		var a := clampf(1.0 - (pd["age"] - 4.5) / 1.5, 0.0, 1.0)
		var c: Color = pd["c"]
		var p: Vector2 = pd["p"]
		_puddle_layer.draw_colored_polygon(Icons.ellipse(p + Vector2(0, -2), pd["r"], 8.0, 18), Color(c.darkened(0.2), 0.85 * a))
		_puddle_layer.draw_circle(p + Vector2(-pd["r"] * 0.3, -4), 3, Color(1, 1, 1, 0.5 * a))


func _draw_front() -> void:
	var c := _front
	if wind != 0.0 and absf(wind_now) > 60.0:
		var dir := signf(wind_now)
		var strength := absf(wind_now) / absf(wind)
		for i in 14:
			var y := fmod(i * 173.0, 900.0) + 60.0
			var x := fposmod(i * 311.0 + t * 900.0 * dir, W + 400.0) - 200.0
			c.draw_line(Vector2(x, y), Vector2(x - dir * 120.0, y + sin(t * 3.0 + i) * 6.0), Color(1, 1, 1, 0.35 * strength), 3.0)
		# tumbleweed / leaf
		for i in 3:
			var x := fposmod(i * 640.0 + t * 500.0 * dir, W + 300.0) - 150.0
			var y := 900.0 - absf(sin(t * 3.0 + i)) * 60.0
			c.draw_arc(Vector2(x, y), 22, 0, TAU, 12, Color(0.65, 0.5, 0.3, 0.8 * strength), 4.0)
			c.draw_arc(Vector2(x, y), 12, t * 5.0, t * 5.0 + 4.0, 8, Color(0.65, 0.5, 0.3, 0.8 * strength), 3.0)
	if disco:
		var cols := [Color(1, 0.3, 0.5), Color(0.3, 0.8, 1), Color(1, 0.9, 0.3), Color(0.5, 1, 0.5)]
		for i in 4:
			var ang := sin(t * 1.3 + i * 1.7) * 0.6
			var top := Vector2(300 + i * 440, -20)
			var dir := Vector2(sin(ang), cos(ang))
			var side := Vector2(dir.y, -dir.x)
			var far := top + dir * 1200.0
			c.draw_colored_polygon(PackedVector2Array([top, far + side * 180.0, far - side * 180.0]), Color(cols[i], 0.12))
	if theme_name == "underwater":
		for i in 5:
			var x := fposmod(i * 400.0 + t * 30.0, W + 400.0) - 200.0
			c.draw_colored_polygon(PackedVector2Array([Vector2(x, -10), Vector2(x + 120, -10), Vector2(x + 260, H), Vector2(x + 200, H)]), Color(1, 1, 1, 0.04))


func _sky(c: CanvasItem, top: Color, bottom: Color) -> void:
	var r := Rect2(-800, -500, W + 1600, H + 1000)
	c.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))


func _hills(c: CanvasItem, col: Color, base_y: float, amp: float, freq: float, seed_off: float) -> void:
	var pts := PackedVector2Array()
	var x := -800.0
	while x <= W + 800.0:
		pts.append(Vector2(x, base_y - amp * (0.6 + 0.4 * sin(x * freq + seed_off)) - amp * 0.3 * sin(x * freq * 2.3 + seed_off * 2.0)))
		x += 40.0
	pts.append(Vector2(W + 800.0, H + 500.0))
	pts.append(Vector2(-800.0, H + 500.0))
	c.draw_colored_polygon(pts, col)


func _cloud(c: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	for o in [Vector2(-40, 10), Vector2(0, -10), Vector2(40, 8), Vector2(10, 18)]:
		c.draw_circle(p + o * s, 38.0 * s, col)


func _draw_bg() -> void:
	var c := _bg
	var rng := RandomNumberGenerator.new()
	rng.seed = _bg_rng_seed
	_sky(c, theme["sky0"], theme["sky1"])
	var far: Color = theme["far"]
	var mid: Color = theme["mid"]
	match String(theme["deco"]):
		"stars":
			for i in 120:
				var p := Vector2(rng.randf_range(-300, W + 300), rng.randf_range(-200, H))
				var tw := 0.5 + 0.5 * sin(t * rng.randf_range(1, 4) + i)
				c.draw_circle(p, rng.randf_range(1.5, 3.5), Color(1, 1, 0.9, 0.4 + 0.6 * tw))
			# ringed planet
			c.draw_circle(Vector2(1550, 230), 110, Color(0.85, 0.6, 0.5))
			c.draw_circle(Vector2(1520, 200), 40, Color(0.92, 0.7, 0.6))
			c.draw_arc(Vector2(1550, 230), 180, -0.35, PI - 0.35, 40, Color(0.95, 0.85, 0.65, 0.8), 10)
			c.draw_circle(Vector2(320, 180), 50, Color(0.45, 0.65, 0.95))
			c.draw_circle(Vector2(305, 165), 18, Color(0.5, 0.8, 0.5))
			_hills(c, far, 1000, 140, 0.004, 1.0)
		"embers":
			c.draw_colored_polygon(PackedVector2Array([Vector2(600, 900), Vector2(880, 260), Vector2(1040, 260), Vector2(1320, 900)]), far)
			c.draw_colored_polygon(Icons.ellipse(Vector2(960, 262), 82, 18), Color(1.0, 0.55, 0.2))
			for i in 30:
				var x := rng.randf_range(0, W)
				var y := fposmod(rng.randf_range(0, H) - t * rng.randf_range(40, 90), H)
				c.draw_circle(Vector2(x + sin(t + i) * 10.0, y), rng.randf_range(2, 5), Color(1, 0.6, 0.2, 0.7))
			_hills(c, mid, 1000, 160, 0.003, 2.0)
		"snow":
			_hills(c, far, 760, 260, 0.0025, 0.5)
			_hills(c, mid, 930, 120, 0.004, 3.0)
			for i in 70:
				var x := fposmod(rng.randf_range(0, W) + sin(t * 0.8 + i) * 30.0, W)
				var y := fposmod(rng.randf_range(0, H) + t * rng.randf_range(40, 90), H)
				c.draw_circle(Vector2(x, y), rng.randf_range(2, 5), Color(1, 1, 1, 0.85))
		"tiles", "kitchen":
			var tile := 96.0 if theme_name == "bathroom" else 72.0
			var line := (theme["sky0"] as Color).darkened(0.1)
			var x := 0.0
			while x < W:
				c.draw_line(Vector2(x, -100), Vector2(x, H), line, 3.0)
				x += tile
			var y := 0.0
			while y < H:
				c.draw_line(Vector2(-100, y), Vector2(W + 100, y), line, 3.0)
				y += tile
			if theme_name == "kitchen":
				# window and hanging pans
				Icons.panel(c, Rect2(780, 120, 360, 240), Color(0.6, 0.8, 0.95), 8.0, 8.0)
				c.draw_line(Vector2(960, 120), Vector2(960, 360), Icons.INK, 6)
				c.draw_line(Vector2(780, 240), Vector2(1140, 240), Icons.INK, 6)
				for i in 3:
					var px := 300.0 + i * 120.0
					var sw := sin(t * 1.2 + i) * 0.1
					var hp := Vector2(px, 60) + Vector2(sin(sw), cos(sw)) * 120.0
					c.draw_line(Vector2(px, 60), hp, Icons.INK, 4)
					c.draw_circle(hp + Vector2(0, 30), 40 - i * 6, Icons.INK)
					c.draw_circle(hp + Vector2(0, 30), 34 - i * 6, Color(0.45, 0.45, 0.5))
			else:
				Icons.panel(c, Rect2(820, 110, 280, 200), Color(0.85, 0.95, 1.0), 40.0, 8.0)
				c.draw_line(Vector2(860, 150), Vector2(920, 260), Color(1, 1, 1, 0.7), 8)
				# bubbles
				for i in 12:
					var bx := fposmod(rng.randf_range(0, W) + sin(t + i) * 20.0, W)
					var by := fposmod(rng.randf_range(0, H) - t * 50.0, H)
					c.draw_arc(Vector2(bx, by), rng.randf_range(8, 20), 0, TAU, 16, Color(1, 1, 1, 0.6), 3)
			if "toilet" in spec.get("props", []):
				for tx in [130.0, 1790.0]:
					_toilet(c, Vector2(tx, 940))
		"candy":
			_hills(c, far, 760, 160, 0.003, 0.2)
			for i in 6:
				var lx := 150.0 + i * 330.0
				var ly := 600.0 + (i % 2) * 80.0
				c.draw_line(Vector2(lx, ly), Vector2(lx, 1000), Color(0.98, 0.98, 0.95), 10)
				c.draw_circle(Vector2(lx, ly), 60, Icons.INK)
				c.draw_circle(Vector2(lx, ly), 55, [Color(0.95, 0.5, 0.6), Color(0.6, 0.8, 0.95), Color(0.98, 0.85, 0.45)][i % 3])
				c.draw_arc(Vector2(lx, ly), 32, t + i, t + i + 4.5, 16, Color(1, 1, 1, 0.8), 8)
			_hills(c, mid, 950, 90, 0.005, 1.5)
		"vines":
			_hills(c, far, 800, 200, 0.004, 0.7)
			_hills(c, mid, 950, 120, 0.006, 2.2)
			for i in 9:
				var vx := 100.0 + i * 220.0
				var pts := PackedVector2Array()
				var vlen := 250.0 + rng.randf_range(0, 250)
				for j in 12:
					var k := float(j) / 11.0
					pts.append(Vector2(vx + sin(t * 1.2 + i + k * 3.0) * 20.0 * k, -20 + k * vlen))
				c.draw_polyline(pts, Color(0.25, 0.45, 0.25), 8.0, true)
				for j in range(2, 12, 3):
					c.draw_colored_polygon(Icons.ellipse(pts[j] + Vector2(14, 0), 16, 8, 10), Color(0.35, 0.6, 0.3))
		"sea":
			c.draw_circle(Vector2(1500, 220), 90, Color(1.0, 0.92, 0.6))
			_cloud(c, Vector2(400 + fmod(t * 15.0, 400), 180), 1.0, Color(1, 1, 1, 0.9))
			var sea_y := 760.0
			c.draw_rect(Rect2(-800, sea_y, W + 1600, 800), far)
			for i in 30:
				var wx := fposmod(i * 120.0 + t * 30.0, W + 200.0) - 100.0
				var wy := sea_y + 30 + (i % 5) * 50.0
				c.draw_arc(Vector2(wx, wy), 18, PI * 1.1, PI * 1.9, 8, Color(1, 1, 1, 0.5), 3)
			for i in 3:
				var gx := fposmod(i * 500.0 + t * 60.0, W + 200.0) - 100.0
				var gy := 300.0 + i * 60.0 + sin(t * 2.0 + i) * 10.0
				var flap := sin(t * 8.0 + i) * 8.0
				c.draw_polyline(PackedVector2Array([Vector2(gx - 20, gy - flap), Vector2(gx, gy), Vector2(gx + 20, gy - flap)]), Icons.INK, 3)
		"toys":
			for i in 12:
				c.draw_rect(Rect2(i * 170.0, -100, 85, H + 200), Color(1, 1, 1, 0.12))
			var letters := ["A", "B", "C", "1", "2", "3"]
			for i in 6:
				var bx := 120.0 + i * 300.0
				var by := 520.0 + (i % 2) * 120.0
				var col: Color = [Color(0.9, 0.45, 0.45), Color(0.45, 0.65, 0.95), Color(0.98, 0.8, 0.35), Color(0.5, 0.8, 0.5)][i % 4]
				Icons.panel(c, Rect2(bx, by, 130, 130), Color(col, 0.6), 10.0, 4.0)
				Icons.text(c, Vector2(bx + 65, by + 60), letters[i], 80, Color(1, 1, 1, 0.8), 6)
		"pipes":
			for i in 6:
				var py := 140.0 + i * 130.0
				c.draw_line(Vector2(-100, py), Vector2(W + 100, py), Color(far, 0.8), 30)
				c.draw_line(Vector2(-100, py - 8), Vector2(W + 100, py - 8), Color(1, 1, 1, 0.1), 6)
			for i in 4:
				var gc := Vector2(250 + i * 480, 330 + (i % 2) * 220)
				_gear(c, gc, 90 - i * 10, t * (0.6 if i % 2 == 0 else -0.6), Color(mid, 0.9))
		"moon":
			c.draw_circle(Vector2(1500, 220), 120, Color(0.98, 0.95, 0.8))
			c.draw_circle(Vector2(1460, 190), 22, Color(0.9, 0.86, 0.7))
			c.draw_circle(Vector2(1540, 260), 14, Color(0.9, 0.86, 0.7))
			for i in 60:
				c.draw_circle(Vector2(rng.randf_range(0, W), rng.randf_range(0, 600)), rng.randf_range(1, 3), Color(1, 1, 1, 0.5 + 0.5 * sin(t * 2.0 + i)))
			_hills(c, far, 880, 160, 0.004, 1.2)
			for i in 3:
				var bx := fposmod(i * 700.0 + t * 90.0, W + 300.0) - 150.0
				var by := 300.0 + sin(t * 2.0 + i * 2.0) * 50.0
				var flap := sin(t * 14.0 + i) * 14.0
				c.draw_circle(Vector2(bx, by), 10, Icons.INK)
				c.draw_polyline(PackedVector2Array([Vector2(bx - 32, by - flap), Vector2(bx - 16, by - 4), Vector2(bx, by)]), Icons.INK, 6)
				c.draw_polyline(PackedVector2Array([Vector2(bx + 32, by - flap), Vector2(bx + 16, by - 4), Vector2(bx, by)]), Icons.INK, 6)
		"cactus":
			c.draw_circle(Vector2(1450, 240), 110, Color(1.0, 0.85, 0.5))
			c.draw_colored_polygon(PackedVector2Array([Vector2(100, 900), Vector2(160, 520), Vector2(520, 520), Vector2(580, 900)]), far)
			c.draw_colored_polygon(PackedVector2Array([Vector2(1300, 900), Vector2(1360, 600), Vector2(1700, 600), Vector2(1760, 900)]), far)
			_hills(c, mid, 960, 60, 0.004, 0.4)
		"bubbles":
			_hills(c, far, 900, 150, 0.004, 0.9)
			for i in 10:
				var sx := 80.0 + i * 190.0
				var pts := PackedVector2Array()
				for j in 10:
					var k := float(j) / 9.0
					pts.append(Vector2(sx + sin(t * 1.5 + i + k * 4.0) * 25.0 * k, 960 - k * (220 + (i % 3) * 80)))
				c.draw_polyline(pts, Color(0.3, 0.6, 0.35), 12, true)
			for i in 40:
				var bx := fposmod(rng.randf_range(0, W) + sin(t * 2.0 + i) * 12.0, W)
				var by := fposmod(rng.randf_range(0, H) - t * rng.randf_range(40, 120), H + 100.0) - 50.0
				c.draw_arc(Vector2(bx, by), rng.randf_range(5, 14), 0, TAU, 12, Color(1, 1, 1, 0.5), 2.5)
			# fish swimming by
			for i in 3:
				var fx_ := fposmod(i * 650.0 + t * (70.0 + i * 20.0), W + 300.0) - 150.0
				var fy := 250.0 + i * 160.0
				c.draw_colored_polygon(Icons.ellipse(Vector2(fx_, fy), 36, 20), [Color(0.98, 0.6, 0.3), Color(0.98, 0.85, 0.35), Color(0.85, 0.5, 0.85)][i])
				c.draw_colored_polygon(PackedVector2Array([Vector2(fx_ - 30, fy), Vector2(fx_ - 60, fy - 18), Vector2(fx_ - 60, fy + 18)]), [Color(0.98, 0.6, 0.3), Color(0.98, 0.85, 0.35), Color(0.85, 0.5, 0.85)][i])
				c.draw_circle(Vector2(fx_ + 18, fy - 4), 4, Icons.INK)
		_:
			# meadow / playground / clouds: drifting clouds and hills
			for i in 6:
				var cx := fposmod(rng.randf_range(0, W) + t * rng.randf_range(10, 30), W + 400.0) - 200.0
				_cloud(c, Vector2(cx, rng.randf_range(80, 380)), rng.randf_range(0.7, 1.4), Color(1, 1, 1, 0.85))
			if theme_name != "clouds":
				_hills(c, far, 820, 140, 0.003, 0.3)
				_hills(c, mid, 930, 90, 0.005, 2.0)
				if theme_name == "playground":
					# swing set
					c.draw_line(Vector2(1500, 600), Vector2(1440, 900), Color(0.9, 0.4, 0.35), 10)
					c.draw_line(Vector2(1500, 600), Vector2(1560, 900), Color(0.9, 0.4, 0.35), 10)
					c.draw_line(Vector2(1500, 600), Vector2(1800, 600), Color(0.9, 0.4, 0.35), 10)
					var sw := sin(t * 1.8) * 0.5
					var seat := Vector2(1650, 600) + Vector2(sin(sw), cos(sw)) * 220.0
					c.draw_line(Vector2(1650, 600), seat, Icons.INK, 3)
					c.draw_rect(Rect2(seat - Vector2(25, 0), Vector2(50, 10)), Color(0.4, 0.55, 0.9))
			else:
				for i in 5:
					_cloud(c, Vector2(200 + i * 400, 1000 + sin(t + i) * 10.0), 2.2, Color(1, 1, 1, 0.7))


func _toilet(c: CanvasItem, base: Vector2) -> void:
	var ink := Icons.INK
	var white := Color(0.98, 0.98, 1.0)
	Icons.panel(c, Rect2(base + Vector2(-50, -230), Vector2(100, 110)), white, 10.0, 5.0)
	Icons.panel(c, Rect2(base + Vector2(-30, -110), Vector2(60, 110)), white, 8.0, 5.0)
	c.draw_colored_polygon(Icons.ellipse(base + Vector2(0, -118), 85, 30), ink)
	c.draw_colored_polygon(Icons.ellipse(base + Vector2(0, -118), 80, 25), white)
	c.draw_colored_polygon(Icons.ellipse(base + Vector2(0, -122), 58, 14), Color(0.55, 0.8, 0.9))
	c.draw_rect(Rect2(base + Vector2(20, -215), Vector2(22, 10)), Color(0.7, 0.7, 0.75))


func _gear(c: CanvasItem, p: Vector2, r: float, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var rr := r if (i / 2) % 2 == 0 else r * 0.8
		pts.append(p + Vector2.from_angle(rot + TAU * i / 32.0) * rr)
	c.draw_colored_polygon(pts, col)
	c.draw_circle(p, r * 0.3, (theme["sky1"] as Color))
