class_name StickMan
extends Node3D
## 3D look of a Fighter: a stick-man with a big round head (face + hat), springy floppy limbs,
## a ragdoll flop when knocked out and a little ghost floating up afterwards.
## Joints are simulated in the gameplay plane (pixels) plus a depth (metres) and drawn in 3D.

const LIMB := 0.075
const JOINTS := ["head", "neck", "hip", "el_f", "el_b", "ha_f", "ha_b", "kn_f", "kn_b", "ft_f", "ft_b"]
const BONES := [["neck", "hip", 0.085], ["neck", "el_f", LIMB], ["el_f", "ha_f", LIMB], ["neck", "el_b", LIMB], ["el_b", "ha_b", LIMB],
	["hip", "kn_f", LIMB], ["kn_f", "ft_f", LIMB], ["hip", "kn_b", LIMB], ["kn_b", "ft_b", LIMB], ["head", "neck", 0.08]]
const DEPTH := {"head": 0.0, "neck": 0.0, "hip": 0.0, "el_f": 0.2, "ha_f": 0.24, "el_b": -0.2, "ha_b": -0.24,
	"kn_f": 0.11, "ft_f": 0.12, "kn_b": -0.11, "ft_b": -0.12}

var f: Fighter
var stage: Stage3D
var head_r := 30.0
var leg_l := 40.0
var torso_l := 22.0
var arm_l := 40.0

var p := {}      # joint -> Vector2 (gameplay px, world)
var v := {}      # joint -> Vector2 velocity
var _posed := false
var rag := false
var rag_t := 0.0
var _prev := {}
var _rest := {}
var _last_vel := Vector2.ZERO

var mat_body: StandardMaterial3D
var mat_hand: StandardMaterial3D
var bone_nodes := []
var joint_balls := {}
var head_node: Node3D
var head_ball: MeshInstance3D
var eyes := []     # [white, pupil]
var xeyes: Node3D
var mouth: MeshInstance3D
var mouth_mat: StandardMaterial3D
var hat: Node3D
var prop_blade: Node3D
var hands := {}
var feet := {}
var shadow: MeshInstance3D
var ghost: Node3D
var ghost_mat: StandardMaterial3D
var _ghost_from := Vector2.ZERO
var _poofed := false
var handprint: Node3D
var handprint_mat: StandardMaterial3D
var dizzy_stars: Array[MeshInstance3D] = []
var bubble: Node3D
var _hat_vel := Vector3.ZERO
var _hat_flying := false
var _hat_t := 0.0


func setup(fighter: Fighter, st: Stage3D) -> void:
	f = fighter
	stage = st
	head_r = f.head_r()
	leg_l = f.h * 0.36
	torso_l = f.h * 0.2
	arm_l = f.h * 0.36
	var ink := Icons.INK
	mat_body = Mats.own(Game.body_color(f.idx, 1.0), false, false, true)
	mat_hand = Mats.own(Color(0.98, 0.98, 0.96), false, false, true)   # white cartoon gloves
	var shirt := _shirt_material(f.idx)
	var shorts := Mats.toon((Game.SHIRTS[f.idx % 6][1] as Color).darkened(0.1))
	for i in BONES.size():
		var b: Array = BONES[i]
		var torso := i == 0
		var n := Mats.mi(Mats.cyl(0.15 if torso else b[2], 0.17 if torso else b[2], 1.0, 14 if torso else 10), shirt if torso else mat_body, self)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		bone_nodes.append(n)
	for jn in ["el_f", "el_b", "kn_f", "kn_b", "neck", "hip"]:
		joint_balls[jn] = Mats.mi(Mats.sphere(0.17 if jn == "hip" else LIMB), shorts if jn == "hip" else mat_body, self)
	var shoe := Mats.toon(Game.SNEAKERS[f.idx % 6])
	for side in ["f", "b"]:
		hands[side] = Mats.mi(Mats.sphere(0.12), mat_hand, self)
		# a little thumb makes the glove read as a hand
		Mats.mi(Mats.sphere(0.05), mat_hand, hands[side], Vector3(0.0, 0.08, 0.06))
		feet[side] = Mats.mi(Mats.sphere(0.12), shoe, self, Vector3.ZERO, Vector3(1.6, 0.75, 1.0))
		Mats.mi(Mats.sphere(0.12), Mats.solid(Color(1, 1, 1)), feet[side], Vector3(0, -0.04, 0), Vector3(1.02, 0.5, 1.02))
	# head
	head_node = Node3D.new()
	add_child(head_node)
	var hr := head_r * Stage3D.PX
	head_ball = Mats.mi(Mats.sphere(hr), mat_body, head_node)
	head_ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var white := Mats.toon(Color(1, 1, 1), 0.3)
	var black := Mats.solid(ink, 0.3)
	var specs := []
	match int(f.data["eyes"]):
		1:
			specs = [[0.0, 0.25, 0.42]]
		3:
			specs = [[-0.36, 0.15, 0.27], [0.36, 0.15, 0.27], [0.0, 0.52, 0.22]]
		_:
			specs = [[-0.34, 0.2, 0.29], [0.34, 0.22, 0.31]]
	for e in specs:
		var dir := Vector3(e[0], e[1], 0.0)
		dir.z = sqrt(maxf(0.05, 1.0 - dir.x * dir.x - dir.y * dir.y))
		var er: float = e[2] * hr
		var w := Mats.mi(Mats.sphere(er), white, head_node, dir.normalized() * hr * 0.92)
		var pu := Mats.mi(Mats.sphere(er * 0.5), black, w, Vector3(0, 0, er * 0.62))
		eyes.append([w, pu, er])
	xeyes = Node3D.new()
	head_node.add_child(xeyes)
	for e in specs:
		var c := Vector3(e[0], e[1], 0.0)
		c.z = sqrt(maxf(0.05, 1.0 - c.x * c.x - c.y * c.y))
		var pos := c.normalized() * hr * 1.0
		for a in [0.785, -0.785]:
			var bar := Mats.mi(Mats.box(Vector3(hr * 0.42, hr * 0.1, hr * 0.1)), black, xeyes, pos)
			bar.rotation.z = a
	xeyes.visible = false
	mouth_mat = Mats.own(Color(0.35, 0.08, 0.12))
	mouth = Mats.mi(Mats.sphere(hr * 0.3), mouth_mat, head_node, Vector3(0, -hr * 0.38, hr * 0.86))
	# cheeks
	for sx in [-0.55, 0.55]:
		Mats.mi(Mats.sphere(hr * 0.14), Mats.clear(Color(0.95, 0.45, 0.5, 0.45)), head_node, Vector3(sx * hr, -hr * 0.12, hr * 0.8), Vector3(1, 0.7, 0.4))
	_build_hat(hr)
	# red slap handprint on the cheek
	handprint = Node3D.new()
	head_node.add_child(handprint)
	handprint_mat = Mats.own(Color(0.95, 0.15, 0.25, 0.8), true, true)
	handprint.position = Vector3(hr * 0.35, -hr * 0.05, hr * 0.88)
	Mats.mi(Mats.sphere(hr * 0.22), handprint_mat, handprint, Vector3.ZERO, Vector3(1, 1, 0.25))
	for i in 4:
		var fing := Mats.mi(Mats.cyl(hr * 0.05, hr * 0.05, hr * 0.28, 6), handprint_mat, handprint, Vector3((i - 1.5) * hr * 0.12, hr * 0.28, 0))
		fing.rotation.z = (i - 1.5) * 0.2
	handprint.visible = false
	for i in 3:
		dizzy_stars.append(Mats.mi(Mats.sphere(0.06), Mats.solid([Color(1, 0.9, 0.2), Color(1, 0.5, 0.8), Color(0.4, 0.9, 1)][i], 0.5, 1.5), self))
	# soap bubble you get trapped in when burped on
	bubble = Node3D.new()
	add_child(bubble)
	Mats.mi(Mats.sphere(1.0), Mats.own(Color(Icons.BURP, 0.28), true), bubble)
	Mats.mi(Mats.sphere(0.22), Mats.own(Color(1, 1, 1, 0.8), true, true), bubble, Vector3(-0.45, 0.5, 0.6))
	bubble.visible = false
	# soft blob shadow
	shadow = Mats.mi(Mats.cyl(0.5, 0.5, 0.01, 20), Mats.clear(Color(0, 0, 0, 0.28), true), stage)


func _shirt_material(i: int) -> StandardMaterial3D:
	var cols: Array = Game.SHIRTS[i % 6]
	var img := Image.create(4, 8, false, Image.FORMAT_RGBA8)
	for y in 8:
		for x in 4:
			img.set_pixel(x, y, cols[0] if (y / 2) % 2 == 0 else cols[1])
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 0.7
	m.uv1_scale = Vector3(1, 1.5, 1)
	m.next_pass = Mats.outline_mat()
	return m


func _build_hat(hr: float) -> void:
	hat = Node3D.new()
	head_node.add_child(hat)
	var ac: Color = f.data["accent"]
	var m := Mats.toon(ac, 0.6)
	var top := Vector3(0, hr * 0.72, 0)
	match String(f.data["hat"]):
		"cap":
			Mats.mi(Mats.sphere(hr * 1.02, true), m, hat, Vector3(0, hr * 0.18, 0), Vector3(1, 0.75, 1))
			Mats.mi(Mats.box(Vector3(hr * 0.9, hr * 0.08, hr * 0.8)), Mats.solid(ac.darkened(0.25)), hat, Vector3(0, hr * 0.22, hr * 0.75))
			Mats.mi(Mats.sphere(hr * 0.12), Mats.solid(ac.lightened(0.3)), hat, Vector3(0, hr * 0.95, 0))
		"propeller":
			Mats.mi(Mats.sphere(hr * 0.75, true), m, hat, Vector3(0, hr * 0.5, 0), Vector3(1, 0.7, 1))
			Mats.mi(Mats.cyl(0.02, 0.02, hr * 0.5), Mats.solid(Icons.INK), hat, top + Vector3(0, hr * 0.3, 0))
			prop_blade = Node3D.new()
			prop_blade.position = top + Vector3(0, hr * 0.55, 0)
			hat.add_child(prop_blade)
			Mats.mi(Mats.box(Vector3(hr * 1.8, 0.02, hr * 0.25)), Mats.solid(Color(0.95, 0.85, 0.3)), prop_blade)
		"mohawk":
			for i in 5:
				var a := (i - 2) * 0.32
				var spike := Mats.mi(Mats.cyl(0.0, hr * 0.2, hr * 0.7, 8), m, hat, Vector3(0, cos(a) * hr * 1.05, sin(a) * hr * 1.05))
				spike.rotation.x = a
		"bow":
			var c := Vector3(hr * 0.5, hr * 0.75, hr * 0.2)
			for sgn in [-1.0, 1.0]:
				var cone := Mats.mi(Mats.cyl(0.0, hr * 0.3, hr * 0.55, 10), m, hat, c + Vector3(sgn * hr * 0.25, 0, 0))
				cone.rotation.z = sgn * PI * 0.5
			Mats.mi(Mats.sphere(hr * 0.14), Mats.solid(ac.lightened(0.25)), hat, c)
		"pirate":
			Mats.mi(Mats.cyl(hr * 1.2, hr * 1.2, hr * 0.1, 3), m, hat, top + Vector3(0, -hr * 0.05, 0))
			Mats.mi(Mats.cyl(hr * 0.6, hr * 0.75, hr * 0.45, 16), m, hat, top + Vector3(0, hr * 0.2, 0))
			Mats.mi(Mats.sphere(hr * 0.14), Mats.solid(Color(0.95, 0.95, 0.9)), hat, top + Vector3(0, hr * 0.22, hr * 0.62))
			# mustache
			for sx in [-1.0, 1.0]:
				Mats.mi(Mats.sphere(hr * 0.22), Mats.solid(Color(0.3, 0.2, 0.15)), head_node, Vector3(sx * hr * 0.22, -hr * 0.18, hr * 0.92), Vector3(1.3, 0.5, 0.5))
		"chef":
			var w := Mats.toon(Color(0.97, 0.97, 0.95), 0.9)
			Mats.mi(Mats.cyl(hr * 0.62, hr * 0.62, hr * 0.5, 16), w, hat, top + Vector3(0, hr * 0.15, 0))
			for o in [Vector3(-0.35, 0.65, 0), Vector3(0.35, 0.65, 0), Vector3(0, 0.8, 0), Vector3(0, 0.65, 0.3), Vector3(0, 0.65, -0.3)]:
				Mats.mi(Mats.sphere(hr * 0.42), w, hat, top + o * hr)


# ------------------------------------------------------------------ pose

func _local_pose() -> Dictionary:
	var fc := f.facing
	var H := f.h
	var t := f.t
	var on_floor := f.is_on_floor()
	var out := {}
	var feet_y := H * 0.5
	var hip := Vector2(0, feet_y - leg_l)
	var neck := hip + Vector2(fc * 4.0, -torso_l)
	var head := neck + Vector2(fc * 3.0, -head_r * 0.92)
	# breathing / idle bob
	head.y += sin(t * 3.0) * 1.5
	out["hip"] = hip
	out["neck"] = neck
	out["head"] = head
	# legs
	for side in ["f", "b"]:
		var ph := f.walk_ph + (0.0 if side == "f" else PI)
		var fx := sin(ph) * H * 0.2
		var lift := maxf(0.0, -cos(ph)) * H * 0.12
		if not on_floor:
			fx = (8.0 if side == "f" else -10.0) * fc + sin(t * 14.0 + (0.0 if side == "f" else 2.0)) * 6.0
			lift = H * (0.14 if side == "f" else 0.06)
		var foot := Vector2(fx * fc, feet_y - lift)
		out["ft_" + side] = foot
		out["kn_" + side] = _ik(hip, foot, leg_l * 0.52, fc, true)
	# arms
	var sh := neck + Vector2(0, 4)
	for side in ["f", "b"]:
		var sgn := 1.0 if side == "f" else -1.0
		var hand := sh + Vector2(fc * sgn * 10.0, arm_l * 0.85 + sin(t * 5.0 + sgn) * 3.0)
		if absf(f.velocity.x) > 30.0 and on_floor:
			hand.x += sin(f.walk_ph + (PI if side == "f" else 0.0)) * 16.0 * fc
		if not on_floor:
			hand = sh + Vector2(fc * sgn * 26.0, -arm_l * 0.55 + sin(t * 18.0 + sgn) * 10.0)
		elif absf(f.velocity.x) > 420.0:
			# windmill arms when sprinting
			var a := t * 16.0 + (0.0 if side == "f" else PI)
			hand = sh + Vector2(cos(a) * fc, sin(a)) * arm_l * 0.8
		if f.still_t > 3.0:
			# bored -> silly dance
			var beat := f.still_t * 7.0
			hand = sh + Vector2(fc * sgn * 26.0, -arm_l * (0.6 + 0.35 * sin(beat + sgn * 1.5)))
		if f.dizzy_t > 0.0:
			hand = sh + Vector2(sgn * 30.0 + sin(t * 8.0 + sgn) * 10.0, arm_l * 0.3 + cos(t * 7.0 + sgn) * 15.0)
		var big_slap := f.power("slap")
		match f.act:
			"slap":
				if side == "f":
					var k := clampf(f.act_t / 0.08, 0.0, 1.0) * (1.0 - clampf((f.act_t - 0.2) / 0.15, 0.0, 1.0))
					var reach := (170.0 if big_slap else 110.0)
					hand = hand.lerp(Vector2(fc * (f.w * 0.3 + reach * 0.75), -H * 0.1), k)
			"scream":
				hand = head + Vector2(fc * head_r * 0.9, head_r * 0.5 + sgn * 6.0)
			"burp":
				hand = hip + Vector2(fc * 10.0, -torso_l * 0.4)
			"fart":
				hand = hip + Vector2(-fc * 20.0, 4.0 + sgn * 6.0)
		if f.crown_dance:
			hand = sh + Vector2(fc * sgn * 22.0, -arm_l * 0.9 + sin(t * 12.0 + sgn * 1.5) * 12.0)
		out["ha_" + side] = hand
		out["el_" + side] = _ik(sh, hand, arm_l * 0.52, -fc, false)
	if f.still_t > 3.0:
		var beat := f.still_t * 7.0
		out["hip"] = out["hip"] + Vector2(sin(beat) * 6.0, -absf(sin(beat)) * 5.0)
		out["head"] = out["head"] + Vector2(sin(beat + 0.6) * 8.0, 0)
	# squash & stretch around the feet, lean around the hips
	var rot := Transform2D(f.lean, Vector2.ZERO)
	for k in out:
		var q: Vector2 = out[k]
		q = Vector2(q.x * f.sq.x, feet_y + (q.y - feet_y) * f.sq.y)
		if k != "ft_f" and k != "ft_b":
			q = hip + rot * (q - hip)
		out[k] = q
	# somersault (double jump / super slap) and pratfall (slipped on burp)
	if f.spin_t > 0.0:
		var ang := -fc * TAU * (1.0 - f.spin_t / 0.42)
		for k in out:
			out[k] = (out[k] as Vector2).rotated(ang)
	elif f.trip_t > 0.0:
		var fall := -fc * 1.45 * clampf((0.8 - f.trip_t) / 0.12, 0.0, 1.0) * clampf(f.trip_t / 0.15, 0.0, 1.0)
		var pivot := Vector2(0, feet_y)
		for k in out:
			out[k] = pivot + ((out[k] as Vector2) - pivot).rotated(fall)
	return out


## Two-bone IK: returns the middle joint between a and b for bones of length L.
func _ik(a: Vector2, b: Vector2, L: float, bend_dir: float, knee: bool) -> Vector2:
	var d := b - a
	var dist := d.length()
	var mid := (a + b) * 0.5
	if dist >= L * 2.0 or dist < 0.01:
		return mid
	var h := sqrt(L * L - dist * dist * 0.25)
	var perp := Vector2(-d.y, d.x) / dist
	if knee:
		if signf(perp.x) != signf(bend_dir):
			perp = -perp
	else:
		if perp.y < 0.0:
			perp = -perp
		perp = (perp + Vector2(bend_dir * 0.3, 0)).normalized()
	return mid + perp * h


# ------------------------------------------------------------------ update

func _process(delta: float) -> void:
	if not is_instance_valid(f) or not f.is_inside_tree():
		return
	delta = minf(delta, 1.0 / 20.0)
	if f.alive:
		_last_vel = f.velocity
		_update_alive(delta)
	else:
		if not rag:
			_start_ragdoll()
		_update_rag(delta)
	_render()


func _update_alive(delta: float) -> void:
	var gp := f.global_position
	var target := _local_pose()
	if not _posed:
		for k in JOINTS:
			p[k] = gp + target[k]
			v[k] = Vector2.ZERO
		_posed = true
	var stiff := 900.0
	var damp := 32.0
	for k in JOINTS:
		var want: Vector2 = gp + target[k]
		var kk := stiff
		if k in ["ha_f", "ha_b", "ft_f", "ft_b"]:
			kk = 1400.0
		if k == "head":
			kk = 520.0
		var vel: Vector2 = v[k]
		vel += ((want - p[k]) * kk - vel * damp) * delta
		if f.wobble > 0.5 and randf() < 0.3:
			vel += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 900.0 * f.wobble * delta * 10.0
		v[k] = vel
		p[k] = p[k] + vel * delta
		# never let joints drift too far (keeps the figure readable)
		var off: Vector2 = p[k] - want
		if off.length() > 40.0:
			p[k] = want + off.normalized() * 40.0


func _start_ragdoll() -> void:
	rag = true
	rag_t = 0.0
	_poofed = false
	for k in JOINTS:
		var vel: Vector2 = v.get(k, Vector2.ZERO) + _last_vel * 0.9 + Vector2(randf_range(-260, 260), randf_range(-500, -150))
		_prev[k] = p.get(k, f.global_position) - vel / 60.0
	_rest.clear()
	for b in BONES:
		_rest[b[0] + b[1]] = (p[b[0]] as Vector2).distance_to(p[b[1]])
	_ghost_from = p.get("head", f.global_position)


func _update_rag(delta: float) -> void:
	rag_t += delta
	var g := 2700.0 * f.arena.gravity
	var dt := minf(delta, 1.0 / 30.0)
	if rag_t < 2.2:
		for k in JOINTS:
			var cur: Vector2 = p[k]
			var vel: Vector2 = (cur - _prev[k]) * 0.995
			_prev[k] = cur
			var nxt: Vector2 = cur + vel + Vector2(0, g * dt * dt)
			var hit := f.arena.ray(cur, nxt + Vector2(0, 2), 1 | 2) if nxt.y < 1300.0 else {}
			if not hit.is_empty() and hit["normal"].y < -0.4:
				nxt = Vector2(cur.x + (nxt.x - cur.x) * 0.6, hit["position"].y - 2.0)
				_prev[k] = Vector2(_prev[k].x, nxt.y + (nxt.y - cur.y) * 0.3)
			p[k] = nxt
		for it in 4:
			for b in BONES:
				var a: Vector2 = p[b[0]]
				var c: Vector2 = p[b[1]]
				var rest: float = _rest[b[0] + b[1]]
				var d := c - a
				var l := maxf(d.length(), 0.001)
				var corr := d * (l - rest) / l * 0.5
				p[b[0]] = a + corr
				p[b[1]] = c - corr
	if rag_t > 2.2 and not _poofed:
		_poofed = true
		if p["hip"].y < 1100.0:
			f.arena.fx.puffs(p["hip"], Color(1, 1, 1, 0.9), 10, 200.0)


func _render() -> void:
	var hc := Game.body_color(f.idx, f.hp_frac())
	if f.hp <= 2 and f.alive:
		hc = hc.lerp(Color(1, 0.55, 0.55), 0.35 + 0.35 * sin(f.t * 14.0))
	if f.flash > 0.0:
		hc = hc.lerp(Color.WHITE, 0.75)
	if not f.alive:
		hc = hc.lerp(Color(0.75, 0.75, 0.8), 0.5)
	mat_body.albedo_color = hc
	var body_visible := not rag or rag_t < 2.2
	var big_hand := 1.8 if f.power("slap") else 1.0
	for i in BONES.size():
		var b: Array = BONES[i]
		var n: MeshInstance3D = bone_nodes[i]
		n.visible = body_visible
		if body_visible:
			Mats.span(n, _w(b[0]), _w(b[1]))
	for jn in joint_balls:
		joint_balls[jn].visible = body_visible
		joint_balls[jn].position = _w(jn)
	for side in ["f", "b"]:
		hands[side].visible = body_visible
		hands[side].position = _w("ha_" + side)
		var hs := big_hand if side == "f" else 1.0
		if f.act == "slap" and side == "f":
			hs *= 1.3
		hands[side].scale = Vector3.ONE * hs
		feet[side].visible = body_visible
		feet[side].position = _w("ft_" + side) + Vector3(f.facing * 0.05, 0.02, 0)
	# head: faces 3/4 toward the camera, turned toward where it's going
	head_node.visible = body_visible
	head_node.position = _w("head")
	var yaw := f.facing * 0.75
	var tilt := -f.lean * 0.8 + (sin(f.t * 30.0) * 0.15 * f.wobble)
	if rag:
		yaw = f.facing * 1.2
		tilt = (p["head"] - p["neck"]).angle() + PI * 0.5
	if f.head_spin_t > 0.0:
		yaw += TAU * 2.0 * (1.0 - f.head_spin_t / 0.5)
	head_node.rotation = Vector3(0, yaw, tilt)
	bubble.visible = f.bubble_t > 0.0 and f.alive
	if bubble.visible:
		var hrr := f.hurt_rect()
		var br := hrr.size.y * 0.58 * Stage3D.PX
		var wob := sin(f.t * 11.0) * 0.06
		var grow := minf(1.0, (1.1 - f.bubble_t) * 10.0)
		bubble.position = Stage3D.to3(hrr.get_center(), 0.0)
		bubble.scale = Vector3(1.0 + wob, 1.0 - wob, 1.0) * br * grow
	handprint.visible = f.handprint_t > 0.0 and body_visible
	handprint_mat.albedo_color = Color(0.95, 0.15, 0.25, 0.8 * minf(1.0, f.handprint_t))
	var dz := (f.dizzy_t > 0.0 or (f.hp <= 3 and f.alive)) and body_visible
	for i in dizzy_stars.size():
		var st := dizzy_stars[i]
		st.visible = dz
		if dz:
			var a := f.t * 6.0 + i * TAU / 3.0
			var hr := head_r * Stage3D.PX
			st.position = head_node.position + Vector3(cos(a) * hr * 1.2, hr * 1.1 + sin(a * 2.0) * 0.04, sin(a) * hr * 1.2)
	_hat()
	head_node.scale = Vector3(f.sq.x, f.sq.y, f.sq.x) if not rag else Vector3.ONE
	_face()
	if prop_blade:
		prop_blade.rotation.y = f.t * 18.0
	# blob shadow
	var feet_p: Vector2 = f.feet() if f.alive else p["hip"]
	var hit := f.arena.ray(feet_p + Vector2(0, -4), feet_p + Vector2(0, 700), 1 | 2)
	if not hit.is_empty() and body_visible:
		var gy: float = hit["position"].y
		var hgt := clampf((gy - feet_p.y) / 500.0, 0.0, 1.0)
		shadow.visible = true
		shadow.position = Stage3D.to3(Vector2(feet_p.x, gy), 0.0) + Vector3(0, 0.02, 0)
		var s := f.w * 0.011 * (1.0 - hgt * 0.6)
		shadow.scale = Vector3(s, 1, s * 0.6)
	else:
		shadow.visible = false
	_ghost()


func _w(j: String) -> Vector3:
	return Stage3D.to3(p[j], DEPTH[j])


func _face() -> void:
	var hr := head_r * Stage3D.PX
	var dead := not f.alive
	var squint := f.hurt_face > 0.0 or (f.act == "fart" and f.act_t < 0.4)
	xeyes.visible = dead
	for e in eyes:
		var w: MeshInstance3D = e[0]
		var pu: MeshInstance3D = e[1]
		var er: float = e[2]
		w.visible = not dead
		var sy := 1.0
		var es := 1.0
		if f.hurt_face > 0.0:
			es = 1.5   # eyes pop!
		elif f.blink > 0.0 or squint:
			sy = 0.15
		w.scale = Vector3(es, sy * es, es)
		# pupils look toward the action
		var lk := f.look.limit_length(1.0)
		pu.position = Vector3(lk.x * f.facing * er * 0.3 + (0.25 * er), -lk.y * er * 0.3, er * 0.6)
		if f.dizzy_t > 0.0:
			var a := f.t * 12.0
			pu.position = Vector3(cos(a) * er * 0.35, sin(a) * er * 0.35, er * 0.6)
		pu.scale = Vector3.ONE * (0.5 if f.hurt_face > 0.0 else (0.75 if f.hp <= 3 else 1.0))
	var ms := Vector3(1.0, 0.25, 0.4)
	var mc := Color(0.35, 0.08, 0.12)
	match f.act:
		"scream":
			ms = Vector3(1.0, 1.25 + 0.2 * sin(f.act_t * 50.0), 0.6)
		"burp":
			ms = Vector3(1.1, 0.9, 0.6)
			mc = Icons.BURP
		"fart":
			ms = Vector3(0.45, 0.45, 0.5)
		"slap":
			ms = Vector3(1.2, 0.35, 0.5)
			mc = Color(1, 1, 1)
	if f.crown_dance:
		ms = Vector3(1.3, 0.9, 0.6)
	if f.hp <= 4 and f.act == "":
		ms = Vector3(1.0, 0.2, 0.4)
	if dead:
		ms = Vector3(0.5, 0.5, 0.4)
	mouth.scale = ms
	mouth_mat.albedo_color = mc
	mouth.position = Vector3(0, -hr * 0.4, hr * 0.84)


func _hat() -> void:
	if hat == null:
		return
	if f.hat_off and not _hat_flying:
		_hat_flying = true
		var gt := hat.global_transform
		head_node.remove_child(hat)
		stage.add_child(hat)
		hat.global_transform = gt
		_hat_vel = Vector3(-f.facing * randf_range(1.5, 3.0), randf_range(4.0, 6.0), randf_range(0.5, 1.5))
	if _hat_flying and hat.visible:
		var dt := get_process_delta_time()
		_hat_t += dt
		_hat_vel.y -= 12.0 * dt
		hat.position += _hat_vel * dt
		hat.rotation += Vector3(7.0, 3.0, 9.0) * dt
		if _hat_t > 2.5:
			hat.visible = false


func _ghost() -> void:
	if f.alive:
		if ghost:
			ghost.visible = false
		return
	var gt := f.ghost_t - 0.8
	if gt <= 0.0:
		return
	if ghost == null:
		ghost = Node3D.new()
		stage.add_child(ghost)
		ghost_mat = Mats.own(Color(1, 1, 1, 0.7), true)
		var hr := head_r * Stage3D.PX
		Mats.mi(Mats.sphere(hr * 1.1), ghost_mat, ghost)
		Mats.mi(Mats.cyl(hr * 1.1, hr * 0.5, hr * 1.4, 16), ghost_mat, ghost, Vector3(0, -hr * 0.8, 0))
		var halo := Mats.mi(Mats.torus(hr * 0.55, hr * 0.75), Mats.solid(Color(1, 0.88, 0.35), 0.4, 1.0), ghost, Vector3(0, hr * 1.4, 0))
		halo.scale = Vector3(1, 0.4, 1)
		for sx in [-0.4, 0.4]:
			for a in [0.785, -0.785]:
				var bar := Mats.mi(Mats.box(Vector3(hr * 0.35, hr * 0.08, 0.02)), Mats.solid(Icons.INK), ghost, Vector3(sx * hr, hr * 0.15, hr * 1.05))
				bar.rotation.z = a
	var a := clampf(1.0 - (gt - 1.2) / 0.9, 0.0, 1.0)
	ghost.visible = a > 0.0
	ghost_mat.albedo_color = Color(1, 1, 1, 0.7 * a)
	var from := _ghost_from
	from.y = minf(from.y, 1050.0)
	from.x = clampf(from.x, 80.0, 1840.0)
	ghost.position = Stage3D.to3(from + Vector2(sin(gt * 5.0) * 18.0, -gt * 170.0), 0.3)
	ghost.rotation.z = sin(gt * 4.0) * 0.2


func _exit_tree() -> void:
	if is_instance_valid(shadow):
		shadow.queue_free()
	if _hat_flying and is_instance_valid(hat):
		hat.queue_free()
	if is_instance_valid(ghost):
		ghost.queue_free()
