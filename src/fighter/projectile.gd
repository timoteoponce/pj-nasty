class_name Projectile
extends Node2D
## Flying things: burp bubbles, scream words, cannon balls and stuff raining from the sky.

var kind := "burp"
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


static func burp(f: Fighter, id: int, is_big: bool) -> Projectile:
	var p := Projectile.new()
	p.kind = "burp"
	p.owner_f = f
	p.attack_id = id
	p.big = is_big
	p.radius = randf_range(20, 30) * (1.45 if is_big else 1.0)
	p.dmg = 2 if is_big else 1
	# soap bubbles in candy colours; they float, slow down and pop
	p.col = [Color(1.0, 0.55, 0.75), Color(0.55, 0.85, 1.0), Icons.BURP, Color(0.6, 1.0, 0.8), Color(1.0, 0.9, 0.5)].pick_random()
	p.grav = -90.0
	p.life = randf_range(1.0, 1.4)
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
		var hit := arena.ray(global_position, global_position + Vector2(0, 1400), 1)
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
	if kind == "burp":
		velocity.x *= 1.0 - 1.6 * delta
		velocity.y = maxf(velocity.y * (1.0 - 2.0 * delta), -140.0)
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
				"burp":
					k = Vector2(dir * (480.0 if big else 340.0), -300.0)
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
					"burp":
						_pop(nxt)
						arena.hitstop(0.03)
					"word":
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
		var hit := arena.ray(old, nxt, 1)
		if not hit.is_empty():
			var p: Vector2 = hit["position"]
			match kind:
				"burp":
					_pop(p)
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
	if kind == "burp" and age > life - delta * 1.5:
		_pop(nxt)
	if global_position.y > 1300:
		queue_free()
	queue_redraw()


## Bubble pops: a little sparkle, a ring and a "pop!".
func _pop(at: Vector2) -> void:
	Sfx.play("pop", randf_range(0.9, 1.5), -8.0)
	arena.fx.sparkle(at, 5)
	arena.fx.ring(at, col, radius * 1.4)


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
