class_name Stage3D
extends Node3D
## The 3D world for one arena. Gameplay runs on an invisible 2D plane (pixels, y down); this
## mirrors it in 3D (metres, y up): lit platforms with depth, goo pools, scenery, stick-men,
## hazards, flying things, puddles, particles and the camera (shake + winner close-up).

const PX := 0.01
const CAM_POS := Vector3(0, 5.3, 15.6)
const CAM_LOOK := Vector3(0, 4.0, 0)

var arena: Arena
var theme: Dictionary
var cam: Camera3D
var fx: Fx3D
var t := 0.0
var _shake := 0.0
var _focus: Node2D
var _punch := 0.0
var _plat_nodes := []     # [Platform, Node3D, jelly?]
var _goo := []            # [Node3D top surface, base y]
var _puddles: Array[MeshInstance3D] = []
var _puddle_mat: StandardMaterial3D
var _anim := []           # callables run every frame by scenery
var _lights := []


static func to3(p: Vector2, z := 0.0) -> Vector3:
	return Vector3((p.x - 960.0) * PX, (Scenarios.FLOOR - p.y) * PX, z)


func build(a: Arena) -> void:
	arena = a
	theme = a.theme
	_environment()
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.near = 0.1
	cam.far = 400.0
	add_child(cam)
	cam.position = CAM_POS
	cam.look_at(CAM_LOOK)
	cam.make_current()
	fx = Fx3D.new()
	add_child(fx)
	for p in a.platforms:
		_platform(p)
	for h in a.hazards:
		if h.type == "goo":
			_goo_pool(h)
		elif h.type != "rain":
			var hv := HazardView.new()
			add_child(hv)
			hv.setup(h, self)
			Mats.shadows(hv)
	_puddle_mat = Mats.own(Color(0.6, 0.78, 0.3, 0.85), true)
	Backdrop.build(self, a)


func _environment() -> void:
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	var s0: Color = theme["sky0"]
	var s1: Color = theme["sky1"]
	s0 = Mats.muted(s0)
	s1 = Mats.muted(s1).lightened(0.08)
	sky_mat.sky_top_color = s0
	sky_mat.sky_horizon_color = s1
	sky_mat.ground_horizon_color = s1
	sky_mat.ground_bottom_color = (theme["mid"] as Color).darkened(0.3)
	sky_mat.sun_angle_max = 20.0
	sky_mat.sky_energy_multiplier = 1.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = s1.lerp(Color.WHITE, 0.5)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = s1
	env.fog_depth_begin = 30.0
	env.fog_depth_end = 140.0
	env.fog_density = 0.55
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_hdr_threshold = 1.2
	if arena.theme_name == "underwater":
		env.fog_depth_begin = 14.0
		env.fog_depth_end = 55.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_energy = 0.9
	sun.light_color = Color(1.0, 0.97, 0.9)
	if arena.theme_name in ["haunted", "space"]:
		sun.light_color = Color(0.75, 0.8, 1.0)
		sun.light_energy = 0.8
		env.ambient_light_energy = 0.5
	elif arena.theme_name == "volcano":
		sun.light_color = Color(1.0, 0.75, 0.6)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 45.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)


func _platform(p: Platform) -> void:
	var root := Node3D.new()
	add_child(root)
	var top: Color = Mats.bold(theme["top"])
	var body: Color = Mats.bold(theme["body"]).darkened(0.12)
	var w := p.size.x * PX
	var thin := p.is_thin()
	var depth := 2.2 if thin else 3.4
	var hgt := p.size.y * PX
	if not thin and p.base.y + p.size.y >= 1080.0:
		hgt += 2.0   # ground reaches well below the screen edge
	var tn: String = arena.theme_name
	if thin and tn == "clouds":
		var cm := Mats.solid(Color(0.99, 0.99, 1.0), 0.9)
		var n := int(w / 0.45) + 1
		for i in n:
			var x := -w * 0.5 + (i + 0.5) * w / n
			Mats.mi(Mats.sphere(0.38), cm, root, Vector3(x, -0.06 + sin(i * 1.7) * 0.05, sin(i * 2.3) * 0.5), Vector3(1.2, 0.75, 1.6))
		_plat_nodes.append([p, root, false])
		return
	var band_col := top
	var body_col := body
	var rough := 0.85
	if p.kind == "ice":
		band_col = Color(0.85, 0.95, 1.0)
		body_col = body.lerp(Color(0.8, 0.92, 1.0), 0.5)
		rough = 0.15
	elif p.kind == "bouncy":
		band_col = Color(0.95, 0.55, 0.75).lerp(top, 0.25)
	elif p.kind == "moving":
		band_col = top.lerp(Color(0.95, 0.82, 0.5), 0.3)
	var band_h := 0.22 if thin else 0.28
	Mats.mi(Mats.box(Vector3(w, hgt - band_h * 0.5, depth)), Mats.toon(body_col, 0.9), root, Vector3(0, -band_h * 0.5 - (hgt - band_h * 0.5) * 0.5, 0))
	var band := Mats.mi(Mats.box(Vector3(w + 0.04, band_h, depth + 0.06)), Mats.toon(band_col, rough), root, Vector3(0, -band_h * 0.5 + 0.01, 0))
	Mats.shadows(root)
	# little bumps / grass tufts / drips on the front edge for character
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p.base.x * 13 + p.base.y)
	if tn in ["meadow", "jungle", "playground"]:
		var gm := Mats.solid(top.darkened(0.15))
		for i in int(w / 1.1):
			var x := rng.randf_range(-w * 0.5 + 0.1, w * 0.5 - 0.1)
			Mats.mi(Mats.cyl(0.0, 0.05, 0.16, 5), gm, root, Vector3(x, 0.07, depth * 0.5 - rng.randf_range(0.0, 0.4)))
			if rng.randf() < 0.25:
				Mats.mi(Mats.sphere(0.06), Mats.solid([Color(1, 0.85, 0.3), Color(1, 0.6, 0.7), Color(1, 1, 1)][rng.randi() % 3], 0.6), root, Vector3(x + 0.1, 0.08, depth * 0.5 - 0.1))
	elif tn in ["candy", "snow"]:
		for i in int(w / 0.7):
			var x := -w * 0.5 + 0.35 + i * 0.7
			Mats.mi(Mats.sphere(rng.randf_range(0.08, 0.16)), Mats.solid(band_col, rough), root, Vector3(x, -band_h, depth * 0.5 + 0.02), Vector3(1, 1.4, 0.5))
	if p.kind == "conveyor":
		var rm := Mats.solid(Color(0.3, 0.3, 0.36), 0.4, 0.0, 0.5)
		for i in int(w / 0.4):
			var roller := Mats.mi(Mats.cyl(0.07, 0.07, depth + 0.1, 10), rm, root, Vector3(-w * 0.5 + 0.2 + i * 0.4, -band_h * 0.5, 0))
			roller.rotation.x = PI * 0.5
		var stripes := Node3D.new()
		root.add_child(stripes)
		for i in int(w / 0.5):
			Mats.mi(Mats.box(Vector3(0.12, 0.02, depth * 0.9)), Mats.solid(Color(0.25, 0.25, 0.3)), stripes, Vector3(-w * 0.5 + 0.25 + i * 0.5, 0.02, 0))
		var spd := p.speed * PX
		_anim.append(func(tt: float):
			for i in stripes.get_child_count():
				var c: Node3D = stripes.get_child(i)
				c.position.x = fposmod(-w * 0.5 + 0.25 + i * 0.5 + spd * tt + w * 0.5, w) - w * 0.5)
	if p.kind == "moving":
		var pm := Mats.solid(Icons.INK)
		for x in [-w * 0.3, w * 0.3]:
			var prop := Node3D.new()
			prop.position = Vector3(x, -0.38, 0)
			root.add_child(prop)
			Mats.mi(Mats.cyl(0.03, 0.03, 0.2), pm, root, Vector3(x, -0.26, 0))
			Mats.mi(Mats.box(Vector3(0.7, 0.03, 0.12)), Mats.solid(Color(0.95, 0.85, 0.3)), prop)
			_anim.append(func(tt: float): prop.rotation.y = tt * 22.0)
	_plat_nodes.append([p, root, p.kind == "bouncy", band])


func _goo_pool(h: Hazard) -> void:
	var x0: float = h.spec["x"]
	var w: float = h.spec["w"]
	var y: float = h.spec["y"]
	var c: Color = theme["goo"]
	var lava := arena.theme_name == "volcano"
	var root := Node3D.new()
	add_child(root)
	var top := to3(Vector2(x0 + w * 0.5, y), 0.0)
	var depth := 4.0
	var mat: StandardMaterial3D
	if lava:
		mat = Mats.solid(c.darkened(0.1), 0.6, 0.5)
	else:
		mat = Mats.own(Color(c, 0.85), true)
		mat.roughness = 0.1
		mat.metallic_specular = 0.9
	var surf := Mats.mi(Mats.box(Vector3(w * PX, 3.0, depth)), mat, root, top + Vector3(0, -1.5, 0))
	surf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_goo.append([surf, surf.position.y])
	# bubbles
	var bm := Mats.clear(Color(c.lightened(0.4), 0.8)) if not lava else Mats.solid(c.lightened(0.3), 0.5, 2.0)
	for i in int(w / 80.0) + 2:
		var b := Mats.mi(Mats.sphere(0.07 + randf() * 0.05), bm, root)
		var bx := randf_range(-w * PX * 0.45, w * PX * 0.45)
		var bz := randf_range(-1.5, 1.5)
		var ph := randf() * 3.0
		_anim.append(func(tt: float):
			var k := fmod(tt * 0.5 + ph, 1.0)
			b.position = top + Vector3(bx, -0.1 + k * 0.15, bz)
			b.scale = Vector3.ONE * (1.0 - k))
	if arena.theme_name == "pirate":
		var fin := Mats.mi(Mats.cyl(0.0, 0.35, 0.6, 3), Mats.solid(Color(0.45, 0.52, 0.62)), root)
		_anim.append(func(tt: float):
			fin.position = top + Vector3(sin(tt * 0.8) * w * PX * 0.35, 0.2, 0.6)
			fin.rotation.y = 0.0 if cos(tt * 0.8) > 0.0 else PI)


func _process(delta: float) -> void:
	t += delta
	for item in _plat_nodes:
		var p: Platform = item[0]
		var root: Node3D = item[1]
		if not is_instance_valid(p):
			continue
		root.position = to3(p.global_position + Vector2(p.size.x * 0.5, 0), 0.0)
		if item[2]:
			root.scale.y = 1.0 + sin(t * 7.0 + p.base.x) * 0.04
	for g in _goo:
		var n: MeshInstance3D = g[0]
		n.position.y = g[1] + sin(t * 2.0) * 0.03
	for a in _anim:
		a.call(t)
	_update_puddles()
	_camera(delta)


func _update_puddles() -> void:
	var n := arena.puddles.size()
	while _puddles.size() < n:
		var m := Mats.mi(Mats.cyl(0.5, 0.5, 0.02, 18), _puddle_mat, self)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_puddles.append(m)
	for i in _puddles.size():
		var m := _puddles[i]
		if i >= n:
			m.visible = false
			continue
		var pd: Dictionary = arena.puddles[i]
		var a := clampf(1.0 - (pd["age"] - 4.5) / 1.5, 0.0, 1.0)
		m.visible = true
		m.position = to3(pd["p"], 0.3) + Vector3(0, 0.02, 0)
		var r: float = pd["r"] * PX * 2.0 * a
		m.scale = Vector3(r, 1, r * 0.8)


func track(n: Node2D) -> void:
	var v := ThingView.new()
	add_child(v)
	v.setup(n, self)


func add_fighter(f: Fighter) -> void:
	var s := StickMan.new()
	add_child(s)
	s.setup(f, self)


# ------------------------------------------------------------------ camera

func shake(amount: float) -> void:
	_shake = minf(28.0, maxf(_shake, amount))


## Quick camera push-in on big hits.
func punch(amount: float) -> void:
	_punch = maxf(_punch, amount)


func focus(n: Node2D) -> void:
	_focus = n


func _camera(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 30.0)
	_punch = maxf(0.0, _punch - delta * 3.0)
	var target_pos := CAM_POS
	var target_look := CAM_LOOK
	# frame the action: zoom in when the fighters are close together, out when spread
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var n := 0
	for f in arena.fighters:
		if f.alive and f.global_position.y < 1100.0:
			lo = lo.min(f.global_position)
			hi = hi.max(f.global_position)
			n += 1
	if n > 0 and not Game.args.has("nozoom"):
		var aspect := get_viewport().get_visible_rect().size.aspect()
		var c3 := to3((lo + hi) * 0.5, 0.0)
		var need_h := maxf((hi.y - lo.y) * PX + 4.8, ((hi.x - lo.x) * PX + 7.0) / aspect)
		need_h = clampf(need_h, 7.2, 11.4)
		var half_w := need_h * 0.5 * aspect
		var half_h := need_h * 0.5
		c3.x = clampf(c3.x, -9.9 + half_w, 9.9 - half_w) if half_w < 9.9 else 0.0
		c3.y = clampf(c3.y + 0.5, -1.4 + half_h, 9.6 - half_h)
		var dist := half_h / tan(deg_to_rad(cam.fov * 0.5))
		target_look = Vector3(c3.x, c3.y, 0)
		target_pos = target_look + Vector3(0, 1.3, dist).normalized() * dist
	if _focus and is_instance_valid(_focus):
		var fp := to3(_focus.global_position, 0.0)
		fp.x = clampf(fp.x, -6.0, 6.0)
		fp.y = clampf(fp.y, 0.5, 6.0)
		target_look = fp + Vector3(0, 0.4, 0)
		target_pos = fp + Vector3(0, 1.5, 6.5)
	var k := 1.0 - exp(-delta * 3.2)
	var cur_look: Vector3 = cam.get_meta("look", CAM_LOOK)
	var new_pos := cam.position.lerp(target_pos, k)
	var new_look := cur_look.lerp(target_look, k)
	cam.set_meta("look", new_look)
	var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.006
	cam.position = new_pos
	cam.look_at(new_look + off)
	cam.position += off + (new_look - new_pos).normalized() * _punch * 1.2


## Screen position (viewport pixels) of a gameplay point.
func screen(p: Vector2, z := 0.0) -> Vector2:
	return cam.unproject_position(to3(p, z))


func behind_camera(p: Vector2) -> bool:
	return cam.is_position_behind(to3(p))
