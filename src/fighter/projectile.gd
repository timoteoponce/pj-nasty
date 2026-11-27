class_name Projectile
extends Node2D
## Flying things: barf chunks, scream words, cannon balls and stuff raining from the sky.

var kind := "barf"
var owner_f: Fighter
var attack_id := -1
var big := false
var velocity := Vector2.ZERO
var grav := 1800.0
var radius := 14.0
var life := 3.0
var age := 0.0
var text := ""
var obj := "apple"
var dmg := 1
var ground_y := INF
var spin := 0.0
var col := Color.WHITE
var arena: Arena
var _hit_some := false


static func barf(f: Fighter, id: int, is_big: bool) -> Projectile:
	var p := Projectile.new()
	p.kind = "barf"
	p.owner_f = f
	p.attack_id = id
	p.big = is_big
	p.radius = randf_range(11, 17) * (1.4 if is_big else 1.0)
	p.dmg = 2 if is_big else 1
	p.col = Icons.BARF.lerp(Color(0.85, 0.78, 0.35), randf() * 0.5)
	p.life = 1.6
	return p


static func word(f: Fighter, id: int, is_big: bool, s: String) -> Projectile:
	var p := Projectile.new()
	p.kind = "word"
	p.owner_f = f
	p.attack_id = id
	p.big = is_big
	p.text = s
	p.grav = 0.0
	p.radius = 52.0 if is_big else 36.0
	p.dmg = 2 if is_big else 1
	p.life = 0.75 if is_big else 0.6
	return p


static func ball(dir: float) -> Projectile:
	var p := Projectile.new()
	p.kind = "ball"
	p.grav = 500.0
	p.radius = 22.0
	p.dmg = 2
	p.velocity = Vector2(dir * 820.0, -120.0)
	p.life = 4.0
	return p


static func rain(what: String) -> Projectile:
	var p := Projectile.new()
	p.kind = "rain"
	p.obj = what
	p.grav = 900.0
	p.radius = 26.0
	p.dmg = 2
	p.velocity = Vector2(randf_range(-40, 40), 80)
	p.life = 6.0
	p.spin = randf_range(-4, 4)
	return p


func _ready() -> void:
	z_index = 6
	if kind == "rain":
		var hit := arena.ray(global_position, global_position + Vector2(0, 1400), 1 | 2)
		if not hit.is_empty():
			ground_y = hit["position"].y


func _physics_process(delta: float) -> void:
	age += delta
	if age > life:
		queue_free()
		return
	var old := global_position
	velocity.y += grav * arena.gravity * delta
	if kind == "rain" and arena.drag > 0.0:
		velocity.y = minf(velocity.y, 420.0)
	var nxt := old + velocity * delta
	rotation += spin * delta
	# hit fighters
	for f in arena.fighters:
		if f == owner_f or not f.alive:
			continue
		var r := f.hurt_rect().grow(radius * 0.6)
		if r.has_point(nxt):
			var dir := signf(velocity.x) if absf(velocity.x) > 1.0 else (1.0 if f.global_position.x > nxt.x else -1.0)
			var k := Vector2.ZERO
			match kind:
				"barf":
					k = Vector2(dir * (520.0 if big else 360.0), -260.0)
				"word":
					k = Vector2(dir * (1000.0 if big else 720.0), -330.0)
				"ball":
					k = Vector2(dir * 900.0, -500.0)
				"rain":
					k = Vector2(randf_range(-300, 300), -350.0)
			var id := attack_id if attack_id >= 0 else arena.new_attack_id()
			if f.hurt(dmg, k, owner_f, id, "hazard" if owner_f == null else kind):
				_hit_some = true
				match kind:
					"barf":
						Sfx.play("splat", randf_range(0.9, 1.3), -6.0)
						arena.fx.splat(nxt, col, 6)
						arena.hitstop(0.03)
					"word":
						arena.fx.word(nxt + Vector2(0, -40), "POW!", Color(1, 0.9, 0.5), 38)
						arena.hitstop(0.05)
						arena.shake(4.0)
					"ball":
						Sfx.play("boom", 1.0, -4.0)
						arena.fx.burst(nxt, Color(0.4, 0.4, 0.45), 14, 300.0)
						arena.shake(8.0)
					"rain":
						Sfx.play("thud", 1.2, -2.0)
						arena.fx.word(nxt + Vector2(0, -50), "BONK!", Color(1, 0.85, 0.5), 40)
				if not (kind == "word" and big):
					queue_free()
					return
	# hit the world
	if kind != "word":
		var mask := 1 | (2 if velocity.y > 0.0 else 0)
		var hit := arena.ray(old, nxt, mask)
		if not hit.is_empty():
			var p: Vector2 = hit["position"]
			match kind:
				"barf":
					if hit["normal"].y < -0.5:
						arena.add_puddle(p, col)
					arena.fx.splat(p, col, 3)
					queue_free()
					return
				"ball":
					Sfx.play("boom", 1.1, -8.0)
					arena.fx.burst(p, Color(0.45, 0.42, 0.45), 12, 260.0)
					queue_free()
					return
				"rain":
					Sfx.play("thud", randf_range(0.9, 1.2), -6.0)
					arena.fx.burst(p, _rain_color(), 12, 300.0)
					arena.shake(2.0)
					queue_free()
					return
	elif nxt.x < -200 or nxt.x > 2120:
		queue_free()
		return
	global_position = nxt
	if global_position.y > 1300:
		queue_free()
	queue_redraw()


func _rain_color() -> Color:
	match obj:
		"apple": return Color(0.85, 0.3, 0.3)
		"coconut": return Color(0.5, 0.35, 0.22)
		"snowball": return Color(0.96, 0.97, 1.0)
		"rock", "meteor": return Color(0.5, 0.45, 0.45)
		"duck", "chicken": return Color(0.98, 0.85, 0.3)
		"cupcake": return Color(0.95, 0.6, 0.75)
		"soap": return Color(0.95, 0.7, 0.85)
		"egg": return Color(0.98, 0.95, 0.88)
		"barrel": return Color(0.6, 0.42, 0.25)
		"bolt": return Color(0.7, 0.72, 0.76)
		"pumpkin": return Color(0.95, 0.55, 0.2)
		"melon": return Color(0.35, 0.65, 0.3)
		"fish": return Color(0.98, 0.6, 0.3)
		"ball": return Color(0.9, 0.35, 0.4)
	return Color(0.8, 0.8, 0.8)


func _draw() -> void:
	var ink := Icons.INK
	match kind:
		"barf":
			draw_circle(Vector2.ZERO, radius + 3, ink)
			draw_circle(Vector2.ZERO, radius, col)
			draw_circle(Vector2(-radius * 0.3, -radius * 0.3), radius * 0.3, Color(1, 1, 1, 0.4))
			draw_circle(Vector2(radius * 0.3, radius * 0.2), radius * 0.22, Color(0.85, 0.6, 0.35))
		"word":
			var a := clampf(1.0 - (age / life - 0.7) / 0.3, 0.0, 1.0)
			var size := int((44.0 if big else 34.0) * (1.0 + age * 1.2))
			# sound wave rings
			var dir := signf(velocity.x)
			for i in 3:
				var rr := 26.0 + i * 16.0 + fmod(age * 120.0, 16.0)
				draw_arc(Vector2(-dir * 40.0, 0), rr, -0.7 if dir > 0 else PI - 0.7, 0.7 if dir > 0 else PI + 0.7, 12, Color(1, 1, 1, 0.5 * a), 4.0)
			var wob := Vector2(0, sin(age * 30.0) * 4.0)
			Icons.text(self, wob, text, size, Color(1.0, 0.92, 0.45, a) if not big else Color(1.0, 0.55, 0.45, a), maxi(5, size / 5), Color(Icons.INK, a))
		"ball":
			draw_circle(Vector2.ZERO, radius + 3, ink)
			draw_circle(Vector2.ZERO, radius, Color(0.3, 0.3, 0.35))
			draw_circle(Vector2(-7, -7), 6, Color(1, 1, 1, 0.35))
		"rain":
			# warning shadow on the ground
			if ground_y < INF:
				var gy := ground_y - global_position.y
				var near := clampf(1.0 - gy / 900.0, 0.2, 1.0)
				draw_set_transform(Vector2(0, gy).rotated(-rotation), -rotation, Vector2.ONE)
				draw_colored_polygon(Icons.ellipse(Vector2.ZERO, 34.0 * near, 9.0 * near, 16), Color(0, 0, 0, 0.35 * near))
				draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
			_draw_obj()


func _draw_obj() -> void:
	var ink := Icons.INK
	var c := _rain_color()
	var r := radius
	match obj:
		"duck", "chicken":
			draw_colored_polygon(Icons.ellipse(Vector2(0, 4), r * 1.1 + 3, r * 0.8 + 3), ink)
			draw_colored_polygon(Icons.ellipse(Vector2(0, 4), r * 1.1, r * 0.8), c)
			draw_circle(Vector2(r * 0.6, -r * 0.6), r * 0.55 + 3, ink)
			draw_circle(Vector2(r * 0.6, -r * 0.6), r * 0.55, c)
			draw_colored_polygon(PackedVector2Array([Vector2(r * 1.0, -r * 0.7), Vector2(r * 1.6, -r * 0.5), Vector2(r * 1.0, -r * 0.35)]), Color(0.95, 0.5, 0.2))
			draw_circle(Vector2(r * 0.75, -r * 0.75), 3, ink)
		"egg", "soap":
			draw_colored_polygon(Icons.ellipse(Vector2.ZERO, r * 0.8 + 3, r + 3), ink)
			draw_colored_polygon(Icons.ellipse(Vector2.ZERO, r * 0.8, r), c)
			draw_circle(Vector2(-r * 0.3, -r * 0.4), r * 0.2, Color(1, 1, 1, 0.6))
		"barrel":
			var rect := Rect2(-r * 0.8, -r, r * 1.6, r * 2)
			draw_rect(rect.grow(3), ink)
			draw_rect(rect, c)
			draw_line(Vector2(-r * 0.8, -r * 0.4), Vector2(r * 0.8, -r * 0.4), ink, 3)
			draw_line(Vector2(-r * 0.8, r * 0.4), Vector2(r * 0.8, r * 0.4), ink, 3)
		"cupcake":
			draw_colored_polygon(PackedVector2Array([Vector2(-r * 0.8, 0), Vector2(r * 0.8, 0), Vector2(r * 0.6, r), Vector2(-r * 0.6, r)]), Color(0.7, 0.5, 0.35))
			draw_circle(Vector2(0, -r * 0.1), r * 0.85 + 3, ink)
			draw_circle(Vector2(0, -r * 0.1), r * 0.85, c)
			draw_circle(Vector2(0, -r * 0.9), r * 0.25, Color(0.9, 0.2, 0.3))
		"fish":
			draw_colored_polygon(Icons.ellipse(Vector2.ZERO, r * 1.2 + 3, r * 0.7 + 3), ink)
			draw_colored_polygon(Icons.ellipse(Vector2.ZERO, r * 1.2, r * 0.7), c)
			draw_colored_polygon(PackedVector2Array([Vector2(-r, 0), Vector2(-r * 1.7, -r * 0.6), Vector2(-r * 1.7, r * 0.6)]), c.darkened(0.2))
			draw_circle(Vector2(r * 0.6, -r * 0.15), 4, ink)
		_:
			draw_circle(Vector2.ZERO, r + 3, ink)
			draw_circle(Vector2.ZERO, r, c)
			match obj:
				"apple":
					draw_colored_polygon(Icons.ellipse(Vector2(r * 0.3, -r * 1.05), r * 0.35, r * 0.18, 10), Color(0.35, 0.65, 0.3))
				"coconut":
					for p in [Vector2(-6, -6), Vector2(6, -6), Vector2(0, 4)]:
						draw_circle(p, 3.5, ink)
				"pumpkin":
					draw_line(Vector2(0, -r), Vector2(4, -r - 10), Color(0.35, 0.5, 0.25), 5)
					draw_arc(Vector2.ZERO, r * 0.5, -PI * 0.5 - 0.6, -PI * 0.5 + 0.6, 8, c.darkened(0.25), 3)
				"melon":
					for i in 3:
						draw_arc(Vector2.ZERO, r * (0.35 + i * 0.25), -1.2, 1.2, 10, Color(0.2, 0.45, 0.2), 3)
				"meteor":
					for i in 4:
						draw_circle(Vector2(0, -r - i * 12).rotated(-rotation), r * (0.7 - i * 0.15), Color(1.0, 0.6 - i * 0.1, 0.2, 0.6))
				"ball":
					draw_line(Vector2(-r, 0), Vector2(r, 0), Color(1, 1, 1), 5)
			draw_circle(Vector2(-r * 0.35, -r * 0.35), r * 0.25, Color(1, 1, 1, 0.4))
