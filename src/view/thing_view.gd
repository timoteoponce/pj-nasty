class_name ThingView
extends Node3D
## 3D look of a moving gameplay thing: burp bubble, scream word, cannon ball, falling object,
## prize on a parachute or a fart cloud. Follows its node and frees itself when it's gone.

var node: Node2D
var stage: Stage3D
var body: Node3D
var label: Label3D
var shadow: MeshInstance3D
var puffs := []
var mat: StandardMaterial3D
var mat2: StandardMaterial3D
var flies: Array[MeshInstance3D] = []
var spin := Vector3.ZERO
var _chute: Node3D


func setup(n: Node2D, st: Stage3D) -> void:
	node = n
	stage = st
	body = Node3D.new()
	add_child(body)
	var ink := Mats.toon(Icons.INK)
	if n is Projectile:
		var p := n as Projectile
		var r := p.radius * Stage3D.PX
		match p.kind:
			"burp":
				# see-through soap bubble with a shiny highlight
				Mats.mi(Mats.sphere(r), Mats.own(Color(p.col, 0.42), true), body)
				Mats.mi(Mats.sphere(r * 0.28), Mats.own(Color(1, 1, 1, 0.9), true, true), body, Vector3(-r * 0.4, r * 0.45, r * 0.55))
				spin = Vector3(0, 0, 0)
			"word":
				label = Label3D.new()
				label.font = Icons.font()
				label.text = p.text
				label.font_size = 110 if p.big else 84
				label.outline_size = 22
				label.outline_modulate = Icons.INK
				label.modulate = Color(1.0, 0.55, 0.45) if p.big else Color(1.0, 0.92, 0.45)
				label.pixel_size = 0.0045
				label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				label.no_depth_test = true
				label.render_priority = 8
				body.add_child(label)
				# sound-wave rings
				for i in 3:
					var ring := Mats.mi(Mats.torus(0.85, 1.0), Mats.clear(Color([Color(1, 0.4, 0.5), Color(1, 0.9, 0.3), Color(0.3, 0.8, 1)][i], 0.55), true), body)
					ring.rotation.y = PI * 0.5
					puffs.append(ring)
			"ball":
				Mats.mi(Mats.sphere(r), Mats.toon(Color(0.28, 0.28, 0.33), 0.3, 0.0), body)
			"rain":
				_rain_obj(p.obj, r)
				spin = Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3))
				shadow = Mats.mi(Mats.cyl(0.5, 0.5, 0.01, 16), Mats.own(Color(0, 0, 0, 0.3), true, true), stage)
	elif n is Prize:
		var pz := n as Prize
		var c: Color = Icons.COLORS[pz.kind]
		var gift := Node3D.new()
		body.add_child(gift)
		Mats.mi(Mats.box(Vector3(0.5, 0.5, 0.5)), Mats.toon(c, 0.4), gift)
		Mats.mi(Mats.box(Vector3(0.52, 0.1, 0.52)), Mats.toon(Color(1, 1, 1), 0.4), gift)
		Mats.mi(Mats.box(Vector3(0.1, 0.52, 0.52)), Mats.toon(Color(1, 1, 1), 0.4), gift)
		for sx in [-1.0, 1.0]:
			Mats.mi(Mats.sphere(0.1), Mats.toon(Color(1, 1, 1)), gift, Vector3(sx * 0.1, 0.3, 0), Vector3(1.4, 0.8, 0.6))
		label = Label3D.new()
		label.font = Icons.font()
		label.text = {"fart": "FART", "burp": "BURP", "slap": "SLAP", "scream": "YELL", "heart": "♥"}[pz.kind]
		label.font_size = 64 if pz.kind != "heart" else 120
		label.outline_size = 14
		label.outline_modulate = Icons.INK
		label.modulate = Color(1, 1, 1)
		label.pixel_size = 0.005
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = Vector3(0, 0.6, 0)
		label.no_depth_test = true
		body.add_child(label)
		var glow := Mats.mi(Mats.sphere(0.5), Mats.clear(Color(c, 0.18), true), body)
		puffs.append(glow)
		_chute = Node3D.new()
		body.add_child(_chute)
		Mats.mi(Mats.sphere(0.65, true), Mats.toon(Color(0.98, 0.96, 0.92), 0.8), _chute, Vector3(0, 1.0, 0), Vector3(1, 0.6, 1))
		for a in [0.0, 2.1, 4.2]:
			var line := Mats.mi(Mats.cyl(0.01, 0.01, 1.0, 4), ink, _chute)
			Mats.span(line, Vector3(cos(a) * 0.6, 1.0, sin(a) * 0.6), Vector3(0, 0.25, 0))
	elif n is FartCloud:
		# green + purple stink, with flies buzzing around
		mat = Mats.own(Color(0.55, 0.85, 0.30, 0.55), true)
		mat2 = Mats.own(Color(0.70, 0.45, 0.90, 0.5), true)
		var fc := n as FartCloud
		var i := 0
		for pdata in fc.puffs:
			var m := Mats.mi(Mats.sphere(1.0), mat if i % 3 != 0 else mat2, body)
			puffs.append([m, pdata, randf_range(-0.4, 0.4)])
			i += 1
		for j in 4:
			flies.append(Mats.mi(Mats.sphere(0.035), Mats.solid(Icons.INK), body))
	_follow(0.0)


func _rain_obj(kind: String, r: float) -> void:
	var col: Color = (node as Projectile)._rain_color()
	var m := Mats.toon(col, 0.5)
	match kind:
		"duck", "chicken":
			Mats.mi(Mats.sphere(r), m, body, Vector3.ZERO, Vector3(1.3, 0.9, 1.0))
			Mats.mi(Mats.sphere(r * 0.6), m, body, Vector3(r * 0.7, r * 0.7, 0))
			Mats.mi(Mats.cyl(0.0, r * 0.25, r * 0.6, 8), Mats.toon(Color(0.95, 0.5, 0.2)), body, Vector3(r * 1.35, r * 0.65, 0)).rotation.z = -PI * 0.5
			for zz in [-0.2, 0.2]:
				Mats.mi(Mats.sphere(r * 0.12), Mats.toon(Icons.INK), body, Vector3(r * 0.95, r * 0.85, zz * r * 2.0))
		"barrel":
			Mats.mi(Mats.cyl(r * 0.8, r * 0.8, r * 2.0, 14), m, body)
			for yy in [-0.5, 0.5]:
				Mats.mi(Mats.cyl(r * 0.84, r * 0.84, r * 0.15, 14), Mats.toon(Icons.INK), body, Vector3(0, yy * r, 0))
		"egg", "soap":
			Mats.mi(Mats.sphere(r), m, body, Vector3.ZERO, Vector3(0.8, 1.05, 0.8))
		"cupcake":
			Mats.mi(Mats.cyl(r * 0.8, r * 0.6, r, 12), Mats.toon(Color(0.7, 0.5, 0.35)), body, Vector3(0, -r * 0.4, 0))
			Mats.mi(Mats.sphere(r * 0.85), m, body, Vector3(0, r * 0.2, 0))
			Mats.mi(Mats.sphere(r * 0.25), Mats.toon(Color(0.9, 0.2, 0.3)), body, Vector3(0, r, 0))
		"fish":
			Mats.mi(Mats.sphere(r), m, body, Vector3.ZERO, Vector3(1.3, 0.75, 0.5))
			Mats.mi(Mats.cyl(0.0, r * 0.6, r * 0.8, 4), m, body, Vector3(-r * 1.4, 0, 0)).rotation.z = PI * 0.5
		"meteor":
			Mats.mi(Mats.sphere(r), m, body)
			Mats.mi(Mats.sphere(r * 1.3), Mats.clear(Color(1.0, 0.55, 0.2, 0.5), true), body, Vector3(0, r * 0.6, 0), Vector3(0.9, 1.6, 0.9))
		"pumpkin":
			Mats.mi(Mats.sphere(r), m, body, Vector3.ZERO, Vector3(1.2, 0.9, 1.2))
			Mats.mi(Mats.cyl(0.03, 0.04, r * 0.6), Mats.toon(Color(0.35, 0.5, 0.25)), body, Vector3(0, r, 0))
		"melon":
			Mats.mi(Mats.sphere(r), m, body, Vector3.ZERO, Vector3(1.25, 1, 1))
		"bolt":
			Mats.mi(Mats.cyl(r * 0.7, r * 0.7, r * 0.6, 6), Mats.toon(col, 0.3, 0.0), body)
		_:
			Mats.mi(Mats.sphere(r), m, body)
			if kind == "apple":
				Mats.mi(Mats.sphere(r * 0.3), Mats.toon(Color(0.35, 0.65, 0.3)), body, Vector3(r * 0.3, r, 0), Vector3(1.4, 0.5, 0.8))
			elif kind == "ball":
				Mats.mi(Mats.torus(r * 0.98, r * 1.04), Mats.toon(Color(1, 1, 1)), body)


func _process(delta: float) -> void:
	if not is_instance_valid(node) or node.is_queued_for_deletion() or not node.is_inside_tree():
		if is_instance_valid(shadow):
			shadow.queue_free()
		queue_free()
		return
	_follow(delta)


func _follow(delta: float) -> void:
	position = Stage3D.to3(node.global_position, 0.0)
	body.rotation += spin * delta
	if node is Projectile:
		var p := node as Projectile
		if p.kind == "burp":
			# wobbly jelly bubble that grows in a quick pop-out
			var g := minf(1.0, p.age * 8.0)
			var wob := sin(p.age * 14.0 + float(p.attack_id)) * 0.09
			body.scale = Vector3(1.0 + wob, 1.0 - wob, 1.0) * (0.3 + 0.7 * g)
		if p.kind == "word":
			var k := p.age / p.life
			label.scale = Vector3.ONE * (1.0 + p.age * 1.2)
			var hue := Color.from_hsv(fmod(p.age * 2.5 + float(p.attack_id % 7) * 0.13, 1.0), 0.55, 1.0)
			label.modulate = hue
			label.modulate.a = clampf(1.0 - (k - 0.7) / 0.3, 0.0, 1.0)
			label.outline_modulate.a = label.modulate.a
			label.position.y = sin(p.age * 30.0) * 0.04
			for i in puffs.size():
				var ring: MeshInstance3D = puffs[i]
				var rr := 0.3 + i * 0.16 + fmod(p.age * 1.2, 0.16)
				ring.scale = Vector3.ONE * rr
				ring.position = Vector3(-signf(p.velocity.x) * 0.45, 0, 0)
		elif p.kind == "rain" and shadow:
			if p.ground_y < INF:
				var gy := p.ground_y - p.global_position.y
				var near := clampf(1.0 - gy / 900.0, 0.2, 1.0)
				shadow.visible = true
				shadow.position = Stage3D.to3(Vector2(p.global_position.x, p.ground_y), 0.0) + Vector3(0, 0.02, 0)
				shadow.scale = Vector3(0.7, 1, 0.5) * near
				(shadow.material_override as StandardMaterial3D).albedo_color = Color(0, 0, 0, 0.4 * near)
			else:
				shadow.visible = false
	elif node is Prize:
		var pz := node as Prize
		body.rotation.y = pz.age * 1.5
		body.position.y = sin(pz.age * 4.0) * 0.06 if pz.landed else 0.0
		_chute.visible = not pz.landed
		body.visible = not (pz.age > 13.0 and fmod(pz.age, 0.25) < 0.12)
		(puffs[0] as MeshInstance3D).scale = Vector3.ONE * (1.0 + 0.1 * sin(pz.age * 8.0))
	elif node is FartCloud:
		var fc := node as FartCloud
		var r := fc.radius() * Stage3D.PX
		var a := clampf(1.0 - (fc.age - 0.6) / 0.8, 0.0, 1.0)
		mat.albedo_color = Color(0.55, 0.85, 0.30, 0.55 * a)
		mat2.albedo_color = Color(0.70, 0.45, 0.90, 0.5 * a)
		for j in flies.size():
			var ang := fc.age * (9.0 + j) + j * 1.7
			flies[j].position = Vector3(cos(ang) * r * 0.9, sin(ang * 1.3) * r * 0.5 + r * 0.4, sin(ang) * 0.5)
			flies[j].visible = a > 0.05
		for item in puffs:
			var m: MeshInstance3D = item[0]
			var pd: Dictionary = item[1]
			var pr: float = pd["r"] * r * (1.0 + fc.age * 0.4)
			var o: Vector2 = pd["o"]
			m.position = Vector3(o.x * r * 0.75, -o.y * r * 0.75 + fc.age * 0.14 * pd["s"], item[2])
			m.scale = Vector3.ONE * pr
