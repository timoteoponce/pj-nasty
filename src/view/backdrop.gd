class_name Backdrop
## Themed 3D scenery behind (and a little around) the fighting plane: hills, trees, clouds,
## toilets, lollipops, volcanoes, planets, ships, toys, gears, moons, cacti, seaweed...

static var _rng := RandomNumberGenerator.new()


static func build(st: Stage3D, a: Arena) -> void:
	var root := Node3D.new()
	st.add_child(root)
	_rng.seed = hash(a.spec["name"])
	var th := a.theme
	var tn := a.theme_name
	var far: Color = th["far"]
	var mid: Color = th["mid"]
	# distant ground and hills (not for sky levels)
	if tn != "clouds" and tn != "space":
		Mats.mi(Mats.box(Vector3(400, 1, 300)), Mats.solid(mid.darkened(0.05), 1.0), root, Vector3(0, -3.0, -155))
		for i in 9:
			var x := -60.0 + i * 15.0 + _rng.randf_range(-4, 4)
			var r := _rng.randf_range(8, 16)
			_hill(root, Vector3(x, -3.0, -40.0 - _rng.randf_range(0, 25)), r, far if i % 2 == 0 else far.lerp(mid, 0.4))
		for i in 7:
			var x := -45.0 + i * 15.0 + _rng.randf_range(-4, 4)
			_hill(root, Vector3(x, -3.0, -18.0 - _rng.randf_range(0, 6)), _rng.randf_range(4, 8), mid)
	match tn:
		"meadow", "playground":
			_clouds(st, root, 7)
			for i in 9:
				var x := -24.0 + i * 6.0 + _rng.randf_range(-1.5, 1.5)
				_tree(root, Vector3(x, -2.6, -14.0 - _rng.randf_range(0, 8)), _rng.randf_range(1.0, 1.6))
			if tn == "playground":
				_swing(st, root, Vector3(7, -1.4, -6))
			_sun(root, Vector3(18, 22, -60), Color(1.0, 0.92, 0.6))
		"jungle":
			for i in 10:
				_palm(root, Vector3(-26.0 + i * 5.5 + _rng.randf_range(-1, 1), -2.5, -7.0 - _rng.randf_range(0, 7)), _rng.randf_range(1.0, 1.5))
			for i in 8:
				_vine(st, root, Vector3(-11.0 + i * 3.1, 11.0, -2.5 - _rng.randf_range(0, 1)), _rng.randf_range(2, 4.5))
		"bathroom", "kitchen":
			var wall_c: Color = Color(0.42, 0.66, 0.76) if tn == "bathroom" else (th["sky1"] as Color).darkened(0.08)
			var wall := MeshInstance3D.new()
			wall.mesh = Mats.box(Vector3(80, 40, 0.5))
			var wm := StandardMaterial3D.new()
			wm.albedo_texture = Mats.grid_texture(wall_c, wall_c.darkened(0.12), 8)
			wm.uv1_scale = Vector3(12, 6, 1)
			wm.roughness = 0.4 if tn == "bathroom" else 0.7
			wall.material_override = wm
			wall.position = Vector3(0, 8, -6)
			root.add_child(wall)
			Mats.mi(Mats.box(Vector3(80, 0.5, 20)), Mats.solid(wall_c.darkened(0.3), 0.6), root, Vector3(0, -2.6, -2))
			if tn == "bathroom":
				Mats.mi(Mats.box(Vector3(3.4, 2.4, 0.1)), Mats.solid(Color(0.8, 0.92, 1.0), 0.05, 0.0, 0.8), root, Vector3(0, 6.5, -5.7))
				_toilet(root, Vector3(-11.2, 0, -2.6), 1.6)
				_toilet(root, Vector3(11.2, 0, -2.6), 1.6)
				_bubbles(st, root, 14)
			else:
				Mats.mi(Mats.box(Vector3(4.2, 2.8, 0.12)), Mats.solid(Color(0.6, 0.82, 0.98), 0.1, 0.6), root, Vector3(0, 6.6, -5.6))
				for i in 3:
					var pan := Node3D.new()
					pan.position = Vector3(-7.5 + i * 1.6, 9.5, -5.0)
					root.add_child(pan)
					Mats.mi(Mats.cyl(0.02, 0.02, 1.2), Mats.solid(Icons.INK), pan, Vector3(0, -0.6, 0))
					var disc := Mats.mi(Mats.cyl(0.5 - i * 0.07, 0.42 - i * 0.07, 0.15, 20), Mats.solid(Color(0.45, 0.45, 0.5), 0.3, 0.0, 0.7), pan, Vector3(0, -1.5, 0))
					disc.rotation.x = PI * 0.5
					var ph := i * 1.3
					st._anim.append(func(tt: float): pan.rotation.z = sin(tt * 1.2 + ph) * 0.12)
		"candy":
			_clouds(st, root, 5)
			for i in 9:
				var x := -22.0 + i * 5.5 + _rng.randf_range(-1, 1)
				var z := -6.0 - _rng.randf_range(0, 8)
				var hgt := _rng.randf_range(3, 6)
				Mats.mi(Mats.cyl(0.08, 0.08, hgt), Mats.solid(Color(0.98, 0.98, 0.95)), root, Vector3(x, -2.0 + hgt * 0.5, z))
				var pop := Mats.mi(Mats.cyl(1.0, 1.0, 0.3, 24), Mats.solid([Color(0.95, 0.5, 0.6), Color(0.6, 0.8, 0.95), Color(0.98, 0.85, 0.45)][i % 3], 0.3), root, Vector3(x, -2.0 + hgt, z))
				pop.rotation.x = PI * 0.5
				Mats.mi(Mats.torus(0.4, 0.6), Mats.solid(Color(1, 1, 1), 0.3), root, Vector3(x, -2.0 + hgt, z + 0.16)).rotation.x = PI * 0.5
			for i in 8:
				Mats.mi(Mats.sphere(_rng.randf_range(0.8, 1.6)), Mats.solid([Color(0.9, 0.4, 0.5), Color(0.5, 0.8, 0.5), Color(0.95, 0.8, 0.35)][i % 3], 0.2), root,
					Vector3(-20.0 + i * 6.0, -2.4, -14.0), Vector3(1, 0.8, 1))
		"snow":
			for i in 7:
				_mountain(root, Vector3(-48.0 + i * 16.0, -3.0, -45.0 - _rng.randf_range(0, 15)), _rng.randf_range(10, 18), far)
			for i in 12:
				_pine(root, Vector3(-26.0 + i * 4.6 + _rng.randf_range(-1, 1), -2.4, -7.0 - _rng.randf_range(0, 8)), _rng.randf_range(0.8, 1.4))
			_snowfall(st, root)
		"volcano":
			Mats.mi(Mats.cyl(3.0, 22.0, 26.0, 24), Mats.solid(far, 0.9), root, Vector3(0, 9.0, -60))
			Mats.mi(Mats.cyl(3.0, 3.0, 0.4, 24), Mats.solid(Color(1.0, 0.5, 0.15), 0.5, 3.0), root, Vector3(0, 22.1, -60))
			_embers(st, root)
			for i in 6:
				Mats.mi(Mats.sphere(_rng.randf_range(1.0, 2.2)), Mats.solid(mid.darkened(0.1)), root, Vector3(-20.0 + i * 8.0, -2.4, -9.0 - _rng.randf_range(0, 4)), Vector3(1.3, 0.7, 1))
		"space":
			_stars(root, 260)
			var planet := Mats.mi(Mats.sphere(9.0), Mats.solid(Color(0.85, 0.6, 0.5), 0.8), root, Vector3(26, 22, -80))
			var ring := Mats.mi(Mats.torus(11.0, 15.0), Mats.solid(Color(0.95, 0.85, 0.65), 0.6), root, Vector3(26, 22, -80), Vector3(1, 0.12, 1))
			ring.rotation.z = 0.35
			st._anim.append(func(tt: float): planet.rotation.y = tt * 0.1)
			Mats.mi(Mats.sphere(4.0), Mats.solid(Color(0.45, 0.65, 0.95), 0.6), root, Vector3(-30, 18, -70))
			Mats.mi(Mats.box(Vector3(400, 1, 300)), Mats.solid(Color(0.55, 0.55, 0.65), 1.0), root, Vector3(0, -4.0, -160))
			for i in 10:
				_hill(root, Vector3(-60.0 + i * 13.0, -4.0, -40.0 - _rng.randf_range(0, 20)), _rng.randf_range(5, 10), Color(0.6, 0.6, 0.7))
		"pirate":
			_sun(root, Vector3(-16, 18, -70), Color(1.0, 0.9, 0.6))
			_clouds(st, root, 5)
			var sea := Mats.mi(Mats.box(Vector3(400, 0.5, 300)), Mats.own(Color(far, 0.95), true), root, Vector3(0, -0.6, -150))
			st._anim.append(func(tt: float): sea.position.y = -0.6 + sin(tt * 0.8) * 0.1)
			_island(root, Vector3(-30, -0.8, -45))
			_island(root, Vector3(35, -0.8, -60))
			_ship(root, Vector3(16, -0.4, -30))
			for i in 3:
				var gull := Mats.mi(Mats.box(Vector3(0.8, 0.06, 0.2)), Mats.solid(Icons.INK), root)
				var ph := i * 2.0
				st._anim.append(func(tt: float):
					gull.position = Vector3(fposmod(tt * 2.0 + ph * 10.0, 60.0) - 30.0, 10.0 + i * 1.5 + sin(tt * 2.0 + ph) * 0.5, -15.0)
					gull.rotation.z = sin(tt * 8.0 + ph) * 0.4)
		"toyroom":
			var wall := MeshInstance3D.new()
			wall.mesh = Mats.box(Vector3(80, 40, 0.5))
			var wm := StandardMaterial3D.new()
			wm.albedo_texture = Mats.grid_texture(th["sky0"], th["sky1"], 8, true)
			wm.uv1_scale = Vector3(10, 5, 1)
			wall.material_override = wm
			wall.position = Vector3(0, 8, -8)
			root.add_child(wall)
			Mats.mi(Mats.box(Vector3(80, 0.5, 20)), Mats.solid(Color(0.75, 0.55, 0.4), 0.8), root, Vector3(0, -2.6, -2))
			var letters := ["A", "B", "C", "1", "2", "3"]
			var cols := [Color(0.9, 0.45, 0.45), Color(0.45, 0.65, 0.95), Color(0.98, 0.8, 0.35), Color(0.5, 0.8, 0.5)]
			for i in 6:
				var c := Vector3(-12.0 + i * 4.8, -1.4 + (i % 2) * 1.6, -6.5)
				Mats.mi(Mats.box(Vector3(1.6, 1.6, 1.6)), Mats.solid(cols[i % 4], 0.5), root, c)
				var l := Label3D.new()
				l.text = letters[i]
				l.font = Icons.font()
				l.font_size = 160
				l.outline_size = 20
				l.pixel_size = 0.006
				l.position = c + Vector3(0, 0, 0.81)
				root.add_child(l)
			for i in 3:
				Mats.mi(Mats.sphere(0.8), Mats.solid(cols[i], 0.3), root, Vector3(-9.0 + i * 9.0, -1.2, -4.0))
		"factory":
			Mats.mi(Mats.box(Vector3(80, 40, 0.5)), Mats.solid(far, 0.8), root, Vector3(0, 8, -9))
			for i in 6:
				var py := 0.5 + i * 1.8
				var pipe := Mats.mi(Mats.cyl(0.25, 0.25, 80, 16), Mats.solid(mid.lerp(Color(0.6, 0.4, 0.3), float(i % 2) * 0.5), 0.4, 0.0, 0.6), root, Vector3(0, py, -8.0))
				pipe.rotation.z = PI * 0.5
			for i in 4:
				var g := _gear(root, Vector3(-9.0 + i * 6.0, 4.0 + (i % 2) * 2.5, -7.5), 1.6 - i * 0.15, mid.lightened(0.15))
				var dir := 1.0 if i % 2 == 0 else -1.0
				st._anim.append(func(tt: float): g.rotation.z = tt * 0.6 * dir)
			Mats.mi(Mats.box(Vector3(80, 0.5, 20)), Mats.solid(mid.darkened(0.2), 0.6), root, Vector3(0, -2.6, -2))
		"clouds":
			_clouds(st, root, 14)
			for i in 10:
				Mats.mi(Mats.sphere(_rng.randf_range(2.5, 5.0)), Mats.solid(Color(0.9, 0.9, 0.96), 0.95), root,
					Vector3(-30.0 + i * 6.5, -5.0 - _rng.randf_range(0, 3), -8.0 - _rng.randf_range(0, 20)), Vector3(1.4, 0.6, 1))
			_rainbow(root, Vector3(0, -2, -45))
		"haunted":
			var moon := Mats.mi(Mats.sphere(5.0), Mats.solid(Color(0.98, 0.95, 0.8), 0.9, 1.3), root, Vector3(18, 20, -60))
			moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_stars(root, 90)
			for i in 7:
				_dead_tree(root, Vector3(-24.0 + i * 8.0 + _rng.randf_range(-1, 1), -2.4, -8.0 - _rng.randf_range(0, 6)))
			for i in 8:
				var stone := Mats.mi(Mats.box(Vector3(0.8, 1.1, 0.25)), Mats.solid(Color(0.55, 0.52, 0.6)), root, Vector3(-18.0 + i * 5.0, -1.9, -4.5 - _rng.randf_range(0, 2)))
				stone.rotation.z = _rng.randf_range(-0.15, 0.15)
			for i in 3:
				var bat := Node3D.new()
				root.add_child(bat)
				Mats.mi(Mats.sphere(0.18), Mats.solid(Icons.INK), bat)
				var wl := Mats.mi(Mats.box(Vector3(0.5, 0.04, 0.2)), Mats.solid(Icons.INK), bat, Vector3(-0.3, 0, 0))
				var wr := Mats.mi(Mats.box(Vector3(0.5, 0.04, 0.2)), Mats.solid(Icons.INK), bat, Vector3(0.3, 0, 0))
				var ph := i * 2.1
				st._anim.append(func(tt: float):
					bat.position = Vector3(sin(tt * 0.4 + ph) * 12.0, 8.0 + sin(tt * 1.3 + ph) * 1.5, -6.0)
					wl.rotation.z = sin(tt * 14.0) * 0.6
					wr.rotation.z = -sin(tt * 14.0) * 0.6)
		"desert":
			_sun(root, Vector3(14, 20, -60), Color(1.0, 0.85, 0.5))
			for i in 4:
				Mats.mi(Mats.box(Vector3(_rng.randf_range(8, 14), _rng.randf_range(6, 12), 6)), Mats.solid(far.darkened(0.05), 0.9), root,
					Vector3(-36.0 + i * 24.0, 0.0, -45.0 - _rng.randf_range(0, 10)))
			for i in 8:
				_cactus(root, Vector3(-24.0 + i * 6.5 + _rng.randf_range(-1, 1), -2.4, -8.0 - _rng.randf_range(0, 6)), _rng.randf_range(0.8, 1.3))
		"underwater":
			for i in 14:
				_seaweed(st, root, Vector3(-24.0 + i * 3.6 + _rng.randf_range(-1, 1), -2.4, -4.0 - _rng.randf_range(0, 8)))
			_bubbles(st, root, 30)
			for i in 4:
				var fish := Node3D.new()
				root.add_child(fish)
				var fc: Color = [Color(0.98, 0.6, 0.3), Color(0.98, 0.85, 0.35), Color(0.85, 0.5, 0.85), Color(0.5, 0.8, 0.95)][i]
				Mats.mi(Mats.sphere(0.5), Mats.solid(fc), fish, Vector3.ZERO, Vector3(1.4, 0.8, 0.5))
				Mats.mi(Mats.cyl(0.0, 0.4, 0.5, 4), Mats.solid(fc), fish, Vector3(-0.8, 0, 0)).rotation.z = PI * 0.5
				Mats.mi(Mats.sphere(0.08), Mats.solid(Icons.INK), fish, Vector3(0.4, 0.1, 0.22))
				var ph := i * 9.0
				var yy := 2.0 + i * 1.8
				st._anim.append(func(tt: float):
					fish.position = Vector3(fposmod(tt * (1.5 + i * 0.4) + ph, 50.0) - 25.0, yy + sin(tt + ph) * 0.4, -5.0 - i * 1.5))
	if a.disco:
		_disco(st, root)
	if a.wind != 0.0:
		_wind(st, root, a)


# ------------------------------------------------------------------ props

static func _hill(root: Node3D, c: Vector3, r: float, col: Color) -> void:
	var m := Mats.mi(Mats.sphere(1.0), Mats.solid(col, 1.0), root, c, Vector3(r * 1.6, r * 0.7, r))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _sun(root: Node3D, c: Vector3, col: Color) -> void:
	var s := Mats.mi(Mats.sphere(5.0), Mats.solid(col, 1.0, 1.6), root, c)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _clouds(st: Stage3D, root: Node3D, n: int) -> void:
	var cm := Mats.solid(Color(1, 1, 1), 1.0)
	for i in n:
		var cloud := Node3D.new()
		root.add_child(cloud)
		for j in 4:
			Mats.mi(Mats.sphere(1.0), cm, cloud, Vector3(j * 1.2 - 1.8, sin(j * 2.0) * 0.4, sin(j * 3.0) * 0.5), Vector3.ONE * _rng.randf_range(0.9, 1.6)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var y := _rng.randf_range(9, 18)
		var z := _rng.randf_range(-45, -15)
		var x0 := _rng.randf_range(-50, 50)
		var spd := _rng.randf_range(0.3, 0.9)
		cloud.scale = Vector3.ONE * _rng.randf_range(0.8, 1.6)
		st._anim.append(func(tt: float): cloud.position = Vector3(fposmod(x0 + tt * spd + 60.0, 120.0) - 60.0, y, z))


static func _tree(root: Node3D, c: Vector3, s: float) -> void:
	Mats.mi(Mats.cyl(0.18 * s, 0.25 * s, 2.0 * s, 10), Mats.solid(Color(0.5, 0.35, 0.25)), root, c + Vector3(0, s, 0))
	var g := Mats.solid([Color(0.35, 0.62, 0.32), Color(0.42, 0.7, 0.36), Color(0.3, 0.55, 0.3)][_rng.randi() % 3], 0.9)
	Mats.mi(Mats.sphere(1.1 * s), g, root, c + Vector3(0, 2.6 * s, 0))
	Mats.mi(Mats.sphere(0.8 * s), g, root, c + Vector3(0.7 * s, 2.2 * s, 0.2))
	Mats.mi(Mats.sphere(0.75 * s), g, root, c + Vector3(-0.7 * s, 2.3 * s, -0.2))


static func _pine(root: Node3D, c: Vector3, s: float) -> void:
	Mats.mi(Mats.cyl(0.12 * s, 0.15 * s, 0.8 * s), Mats.solid(Color(0.5, 0.35, 0.25)), root, c + Vector3(0, 0.4 * s, 0))
	var g := Mats.solid(Color(0.3, 0.55, 0.42))
	var w := Mats.solid(Color(0.97, 0.98, 1.0))
	for i in 3:
		Mats.mi(Mats.cyl(0.0, (1.1 - i * 0.25) * s, 1.2 * s, 12), g, root, c + Vector3(0, (1.2 + i * 0.75) * s, 0))
		Mats.mi(Mats.cyl(0.0, (0.5 - i * 0.12) * s, 0.5 * s, 12), w, root, c + Vector3(0, (1.6 + i * 0.75) * s, 0))


static func _palm(root: Node3D, c: Vector3, s: float) -> void:
	var trunk := Mats.mi(Mats.cyl(0.14 * s, 0.22 * s, 4.0 * s, 8), Mats.solid(Color(0.6, 0.45, 0.3)), root, c + Vector3(0.3 * s, 2.0 * s, 0))
	trunk.rotation.z = -0.15
	var top := c + Vector3(0.6 * s, 4.0 * s, 0)
	for i in 6:
		var a := TAU * i / 6.0
		var leaf := Mats.mi(Mats.box(Vector3(2.2 * s, 0.06, 0.5 * s)), Mats.solid(Color(0.3, 0.6, 0.3)), root, top + Vector3(cos(a), -0.2, sin(a)) * s)
		leaf.rotation = Vector3(0, -a, -0.35)
	for i in 3:
		Mats.mi(Mats.sphere(0.18 * s), Mats.solid(Color(0.5, 0.35, 0.22)), root, top + Vector3(i * 0.2 - 0.2, -0.3, 0.2) * s)


static func _vine(st: Stage3D, root: Node3D, top: Vector3, length: float) -> void:
	var vine := Node3D.new()
	vine.position = top
	root.add_child(vine)
	var g := Mats.solid(Color(0.25, 0.48, 0.25))
	Mats.mi(Mats.cyl(0.04, 0.04, length, 6), g, vine, Vector3(0, -length * 0.5, 0))
	for i in int(length / 0.6):
		Mats.mi(Mats.sphere(0.16), Mats.solid(Color(0.35, 0.62, 0.3)), vine, Vector3(0.12 * (1 if i % 2 == 0 else -1), -0.4 - i * 0.6, 0), Vector3(1.4, 0.6, 0.4))
	var ph := top.x
	st._anim.append(func(tt: float): vine.rotation.z = sin(tt * 1.1 + ph) * 0.06)


static func _mountain(root: Node3D, c: Vector3, s: float, col: Color) -> void:
	Mats.mi(Mats.cyl(0.0, s, s * 1.4, 7), Mats.solid(col, 1.0), root, c + Vector3(0, s * 0.7, 0))
	Mats.mi(Mats.cyl(0.0, s * 0.35, s * 0.49, 7), Mats.solid(Color(0.98, 0.98, 1.0), 0.9), root, c + Vector3(0, s * 1.4 - s * 0.245 + 0.05, 0))


static func _toilet(root: Node3D, c: Vector3, s: float) -> void:
	var w := Mats.solid(Color(0.98, 0.98, 1.0), 0.15)
	Mats.mi(Mats.box(Vector3(1.0, 1.2, 0.45) * s), w, root, c + Vector3(0, 1.5, -0.4) * s)
	Mats.mi(Mats.cyl(0.32 * s, 0.25 * s, 0.6 * s, 18), w, root, c + Vector3(0, 0.3, 0) * s)
	Mats.mi(Mats.cyl(0.55 * s, 0.4 * s, 0.4 * s, 20), w, root, c + Vector3(0, 0.75, 0.15) * s, Vector3(1, 1, 1.25))
	Mats.mi(Mats.cyl(0.45 * s, 0.45 * s, 0.05, 20), Mats.solid(Color(0.55, 0.8, 0.9), 0.05), root, c + Vector3(0, 0.96, 0.15) * s, Vector3(1, 1, 1.2))
	Mats.mi(Mats.box(Vector3(0.25, 0.08, 0.1) * s), Mats.solid(Color(0.75, 0.75, 0.8), 0.2, 0.0, 0.8), root, c + Vector3(0.35, 1.95, -0.15) * s)


static func _bubbles(st: Stage3D, root: Node3D, n: int) -> void:
	var bm := Mats.clear(Color(1, 1, 1, 0.35))
	for i in n:
		var b := Mats.mi(Mats.sphere(_rng.randf_range(0.08, 0.25)), bm, root)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var x := _rng.randf_range(-14, 14)
		var z := _rng.randf_range(-8, -1)
		var spd := _rng.randf_range(0.6, 1.4)
		var ph := _rng.randf() * 20.0
		st._anim.append(func(tt: float): b.position = Vector3(x + sin(tt + ph) * 0.3, fposmod(tt * spd + ph, 16.0) - 3.0, z))


static func _snowfall(st: Stage3D, root: Node3D) -> void:
	var sm := Mats.solid(Color(1, 1, 1), 1.0, 0.3)
	for i in 80:
		var f := Mats.mi(Mats.sphere(0.05), sm, root)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var x := _rng.randf_range(-14, 14)
		var z := _rng.randf_range(-10, 3)
		var spd := _rng.randf_range(0.5, 1.2)
		var ph := _rng.randf() * 14.0
		st._anim.append(func(tt: float): f.position = Vector3(x + sin(tt * 0.8 + ph) * 0.5, 11.0 - fposmod(tt * spd + ph, 14.0), z))


static func _embers(st: Stage3D, root: Node3D) -> void:
	var em := Mats.solid(Color(1.0, 0.6, 0.2), 0.5, 3.0)
	for i in 40:
		var e := Mats.mi(Mats.sphere(0.05), em, root)
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var x := _rng.randf_range(-14, 14)
		var z := _rng.randf_range(-12, 2)
		var spd := _rng.randf_range(0.5, 1.5)
		var ph := _rng.randf() * 14.0
		st._anim.append(func(tt: float): e.position = Vector3(x + sin(tt + ph) * 0.4, fposmod(tt * spd + ph, 14.0) - 2.0, z))


static func _stars(root: Node3D, n: int) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Mats.sphere(0.15)
	mm.instance_count = n
	for i in n:
		var p := Vector3(_rng.randf_range(-120, 120), _rng.randf_range(2, 70), -_rng.randf_range(80, 140))
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * _rng.randf_range(0.5, 2.0)), p))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Mats.solid(Color(1, 1, 0.9), 1.0, 2.0)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)


static func _island(root: Node3D, c: Vector3) -> void:
	Mats.mi(Mats.sphere(5.0), Mats.solid(Color(0.95, 0.85, 0.6)), root, c, Vector3(1.6, 0.35, 1))
	_palm(root, c + Vector3(0, 1.2, 0), 1.6)


static func _ship(root: Node3D, c: Vector3) -> void:
	var wood := Mats.solid(Color(0.55, 0.38, 0.25))
	Mats.mi(Mats.box(Vector3(6, 1.4, 2)), wood, root, c + Vector3(0, 0.4, 0))
	Mats.mi(Mats.cyl(0.12, 0.12, 6), wood, root, c + Vector3(0, 4, 0))
	Mats.mi(Mats.box(Vector3(3, 2.4, 0.08)), Mats.solid(Color(0.97, 0.95, 0.9)), root, c + Vector3(0, 4.3, 0.2))
	Mats.mi(Mats.box(Vector3(1.0, 0.6, 0.05)), Mats.solid(Icons.INK), root, c + Vector3(0, 7.0, 0))


static func _gear(root: Node3D, c: Vector3, r: float, col: Color) -> Node3D:
	var g := Node3D.new()
	g.position = c
	root.add_child(g)
	var m := Mats.solid(col, 0.4, 0.0, 0.6)
	Mats.mi(Mats.cyl(r, r, 0.3, 24), m, g).rotation.x = PI * 0.5
	for i in 12:
		var a := TAU * i / 12.0
		var tooth := Mats.mi(Mats.box(Vector3(r * 0.3, r * 0.3, 0.3)), m, g, Vector3(cos(a), sin(a), 0) * r)
		tooth.rotation.z = a
	Mats.mi(Mats.cyl(r * 0.3, r * 0.3, 0.34, 16), Mats.solid(col.darkened(0.4)), g).rotation.x = PI * 0.5
	return g


static func _rainbow(root: Node3D, c: Vector3) -> void:
	var cols := [Color(0.95, 0.45, 0.45), Color(0.98, 0.7, 0.4), Color(0.98, 0.9, 0.45), Color(0.5, 0.82, 0.5), Color(0.45, 0.65, 0.95), Color(0.7, 0.5, 0.9)]
	for i in cols.size():
		var r := 20.0 - i * 1.0
		var ring := Mats.mi(Mats.torus(r - 0.5, r + 0.5), Mats.solid(cols[i], 1.0, 0.3), root, c)
		ring.rotation.x = PI * 0.5
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _dead_tree(root: Node3D, c: Vector3) -> void:
	var m := Mats.solid(Color(0.25, 0.2, 0.3))
	Mats.mi(Mats.cyl(0.12, 0.25, 3.5, 8), m, root, c + Vector3(0, 1.75, 0))
	for i in 4:
		var b := Mats.mi(Mats.cyl(0.04, 0.09, 1.4, 6), m, root, c + Vector3((0.4 if i % 2 == 0 else -0.4), 2.2 + i * 0.4, 0))
		b.rotation.z = (-0.9 if i % 2 == 0 else 0.9)


static func _cactus(root: Node3D, c: Vector3, s: float) -> void:
	var g := Mats.solid(Color(0.40, 0.66, 0.38))
	Mats.mi(Mats.cyl(0.3 * s, 0.32 * s, 2.4 * s), g, root, c + Vector3(0, 1.2 * s, 0))
	Mats.mi(Mats.sphere(0.3 * s), g, root, c + Vector3(0, 2.4 * s, 0))
	Mats.mi(Mats.cyl(0.16 * s, 0.16 * s, 0.9 * s), g, root, c + Vector3(0.55 * s, 1.6 * s, 0))
	Mats.mi(Mats.cyl(0.16 * s, 0.16 * s, 0.5 * s), g, root, c + Vector3(0.38 * s, 1.2 * s, 0)).rotation.z = PI * 0.5


static func _seaweed(st: Stage3D, root: Node3D, c: Vector3) -> void:
	var g := Mats.solid(Color(0.3, 0.6, 0.38))
	var segs := []
	var n := _rng.randi_range(5, 9)
	for i in n:
		segs.append(Mats.mi(Mats.sphere(0.2), g, root, c, Vector3(1, 2.0, 0.6)))
	var ph := c.x
	st._anim.append(func(tt: float):
		for i in segs.size():
			var k := float(i) / segs.size()
			segs[i].position = c + Vector3(sin(tt * 1.4 + ph + k * 3.0) * k * 0.8, i * 0.62, 0))


static func _swing(st: Stage3D, root: Node3D, c: Vector3) -> void:
	var red := Mats.solid(Color(0.9, 0.4, 0.35))
	for x in [-1.8, 1.8]:
		for z in [-0.6, 0.6]:
			var leg := Mats.mi(Mats.cyl(0.07, 0.07, 1.0, 8), red, root)
			Mats.span(leg, c + Vector3(x, 3.4, 0), c + Vector3(x * 1.25, -0.8, z))
	var bar := Mats.mi(Mats.cyl(0.07, 0.07, 3.6, 8), red, root, c + Vector3(0, 3.4, 0))
	bar.rotation.z = PI * 0.5
	var seat := Node3D.new()
	seat.position = c + Vector3(0, 3.4, 0)
	root.add_child(seat)
	for x in [-0.3, 0.3]:
		Mats.mi(Mats.cyl(0.02, 0.02, 2.6, 4), Mats.solid(Icons.INK), seat, Vector3(x, -1.3, 0))
	Mats.mi(Mats.box(Vector3(0.8, 0.08, 0.35)), Mats.solid(Color(0.4, 0.55, 0.9)), seat, Vector3(0, -2.6, 0))
	st._anim.append(func(tt: float): seat.rotation.x = sin(tt * 1.8) * 0.5)


static func _disco(st: Stage3D, root: Node3D) -> void:
	var ball := Mats.mi(Mats.sphere(0.9), Mats.solid(Color(0.85, 0.85, 0.92), 0.05, 0.0, 1.0), root, Vector3(0, 9.6, -1))
	st._anim.append(func(tt: float): ball.rotation.y = tt * 1.5)
	var cols := [Color(1, 0.3, 0.5), Color(0.3, 0.8, 1), Color(1, 0.9, 0.3), Color(0.5, 1, 0.5)]
	# fake light beams (cheap: no real lights) sweeping from the ceiling, with a glowing spot
	for i in 4:
		var pivot := Node3D.new()
		pivot.position = Vector3(-9.0 + i * 6.0, 11.0, 1.0)
		root.add_child(pivot)
		var beam := Mats.mi(Mats.cyl(0.15, 1.6, 12.0, 16), Mats.clear(Color(cols[i], 0.16), true), pivot, Vector3(0, -6.0, 0))
		beam.material_override.set("cull_mode", BaseMaterial3D.CULL_DISABLED)
		var spot := Mats.mi(Mats.cyl(1.4, 1.4, 0.02, 20), Mats.clear(Color(cols[i], 0.35), true), root)
		var ph := i * 1.7
		st._anim.append(func(tt: float):
			pivot.rotation = Vector3(0, 0, sin(tt * 1.3 + ph) * 0.5)
			var d := pivot.basis * Vector3.DOWN
			var k := -pivot.position.y / minf(d.y, -0.1)
			spot.position = pivot.position + d * k + Vector3(0, 0.03, 0))


static func _wind(st: Stage3D, root: Node3D, a: Arena) -> void:
	var wm := Mats.clear(Color(1, 1, 1, 0.5), true)
	for i in 18:
		var s := Mats.mi(Mats.box(Vector3(1.2, 0.03, 0.03)), wm, root)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var y := _rng.randf_range(-0.5, 9.0)
		var z := _rng.randf_range(-3, 3)
		var ph := _rng.randf() * 30.0
		st._anim.append(func(tt: float):
			var str_ := a.wind_now / maxf(absf(a.wind), 1.0)
			s.visible = absf(str_) > 0.15
			s.position = Vector3(fposmod(ph + tt * 14.0 * signf(str_), 30.0) - 15.0, y + sin(tt * 3.0 + ph) * 0.1, z)
			s.scale.x = absf(str_) * 1.5)
	var weed := Node3D.new()
	root.add_child(weed)
	Mats.mi(Mats.torus(0.25, 0.32), Mats.solid(Color(0.65, 0.5, 0.3)), weed)
	Mats.mi(Mats.torus(0.15, 0.2), Mats.solid(Color(0.65, 0.5, 0.3)), weed).rotation.x = PI * 0.5
	st._anim.append(func(tt: float):
		var x := fposmod(tt * 4.0 * signf(a.wind_now), 30.0) - 15.0
		weed.position = Vector3(x, 0.35 + absf(sin(tt * 3.0)) * 0.6, 1.2)
		weed.rotation.z = -tt * 6.0 * signf(a.wind_now))
