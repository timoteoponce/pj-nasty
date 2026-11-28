class_name Arena
extends Node2D
## Gameplay side of one scenario: an invisible 2D plane with platforms, hazards, prizes
## (physics + rules). Its 3D look lives in `view` (Stage3D). Also answers questions for
## bots ("is there safe ground there?").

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
var fx: Fx3D
var view: Stage3D
var main: Node
var t := 0.0

var _attack_seq := 0
var _prize_t := 5.0
var _layer_world: Node2D
var _layer_proj: Node2D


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
	visible = false   # the 2D plane is for gameplay only; Stage3D draws everything
	_layer_world = Node2D.new()
	add_child(_layer_world)
	_layer_proj = Node2D.new()
	add_child(_layer_proj)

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
	view = Stage3D.new()
	main.add_child(view)
	view.build(self)
	fx = view.fx


func _exit_tree() -> void:
	if is_instance_valid(view):
		view.queue_free()


func new_attack_id() -> int:
	_attack_seq += 1
	return _attack_seq


func add_fighter(f: Fighter) -> void:
	fighters.append(f)
	_layer_world.add_child(f)
	view.add_fighter(f)


func add_projectile(p: Projectile, delay := 0.0) -> void:
	p.arena = self
	if delay > 0.0:
		var gp := p.global_position
		get_tree().create_timer(delay, false).timeout.connect(func():
			if is_instance_valid(self):
				p.global_position = gp
				_layer_proj.add_child(p)
				view.track(p))
	else:
		_layer_proj.add_child(p)
		view.track(p)


func add_effect(n: Node2D) -> void:
	if "arena" in n:
		n.set("arena", self)
	_layer_proj.add_child(n)
	view.track(n)


func shake(amount: float) -> void:
	if view:
		view.shake(amount)


func punch(amount: float) -> void:
	if view:
		view.punch(amount)


func hitstop(secs: float) -> void:
	if main and main.has_method("hitstop"):
		main.hitstop(secs)


func ray(from: Vector2, to: Vector2, mask: int) -> Dictionary:
	if not is_inside_tree():
		return {}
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
	var hit := ray(p, p + Vector2(0, dist), 1)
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
	view.track(p)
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


# ------------------------------------------------------------------ physics self-test

var debug_stats := {"frames": 0, "stuck": 0, "fell_through": 0, "falls": 0, "overlap": 0, "through": 0}


## Counts fighters overlapping solid level geometry and falls that happened over solid ground.
func debug_check() -> void:
	debug_stats["frames"] += 1
	for i in fighters.size():
		for j in range(i + 1, fighters.size()):
			var a := fighters[i]
			var b := fighters[j]
			if a.alive and b.alive and a.is_on_floor() and b.is_on_floor() and absf(a.global_position.x - b.global_position.x) < 12.0 and absf(a.global_position.y - b.global_position.y) < 12.0:
				debug_stats["overlap"] += 1
	var space := get_world_2d().direct_space_state
	for f in fighters:
		if not f.alive:
			continue
		var stuck := false
		for cs in f.get_children():
			if not cs is CollisionShape2D:
				continue
			var q := PhysicsShapeQueryParameters2D.new()
			q.shape = (cs as CollisionShape2D).shape
			q.transform = (cs as CollisionShape2D).global_transform.translated(Vector2(0, -2))
			q.collision_mask = 1
			q.margin = -3.0
			q.exclude = _mover_rids()
			if not space.intersect_shape(q, 1).is_empty():
				stuck = true
		# moving platforms: the physics server runs a frame ahead of the node, so compare with
		# where it is drawn instead
		var sr := f.solid_rect().grow(-3.0)
		for p in platforms:
			if p.kind == "moving" and sr.intersects(p.top_rect()):
				stuck = true
		# a frame of overlap while a moving platform catches up is normal; stuck means it lasts
		var run: int = f.get_meta("dbg_stuck_run", 0) + 1 if stuck else 0
		f.set_meta("dbg_stuck_run", run)
		if run >= 4:
			debug_stats["stuck"] += 1
			if debug_stats["stuck"] % 60 == 1:
				print("STUCK %s at %s in %s" % [f.data["name"], f.global_position.round(), spec["name"]])
		# went up (or down) through a platform between two frames?
		var top := f.solid_rect().position.y
		var bot := f.global_position.y + f.h * 0.5
		var prev: Vector2 = f.get_meta("dbg_prev", Vector2(top, bot))
		for p in platforms:
			var r := p.top_rect()
			if f.global_position.x > r.position.x + 4.0 and f.global_position.x < r.end.x - 4.0:
				if (prev.x >= r.end.y and top < r.position.y) or (prev.y <= r.position.y and bot > r.end.y):
					debug_stats["through"] += 1
					print("THROUGH %s at %s in %s" % [f.data["name"], f.global_position.round(), spec["name"]])
		f.set_meta("dbg_prev", Vector2(top, bot))


func _mover_rids() -> Array[RID]:
	var out: Array[RID] = []
	for p in platforms:
		if p.kind == "moving":
			out.append(p.get_rid())
	return out


func debug_fall(f: Fighter) -> void:
	debug_stats["falls"] += 1
	# a fall is only legit if there's a hole / goo / open side under where it left the screen
	var x := f.global_position.x
	if x > 0.0 and x < W and safe_ground(Vector2(x, 0), 1080.0) and not _in_goo(x):
		var hit := ray(Vector2(x, 0), Vector2(x, 1080), 1)
		if not hit.is_empty() and hit["position"].y >= Scenarios.FLOOR - 1.0:
			debug_stats["fell_through"] += 1
			print("FELL THROUGH %s at x=%d in %s (vel %s)" % [f.data["name"], x, spec["name"], f.velocity.round()])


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
