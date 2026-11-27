class_name Hazard
extends Node2D
## Scenario dangers and toys: spikes, goo (instant out), spinner, swinging glove, crusher, fan,
## trampoline, cannon, zapper, bumper and stuff raining from the sky.

var spec: Dictionary
var type := ""
var arena: Arena
var t := 0.0
var phase := 0.0
var period := 4.0
var _cool := {}       # fighter -> seconds until it can be hurt by this hazard again
var _rain_t := 2.0
var _fired := false
var _was_on := false
var _pop := 0.0
var _head := Vector2.ZERO
var _head_prev := Vector2.ZERO
var _body: AnimatableBody2D
var _body_cs: CollisionShape2D


func setup(s: Dictionary, a: Arena) -> void:
	spec = s
	type = s["t"]
	arena = a
	period = s.get("period", 4.0)
	phase = s.get("phase", 0.0)
	_rain_t = randf_range(1.5, 3.0)
	z_index = 3 if type != "goo" else 8
	if type == "crusher":
		# the block is solid: you can stand on it and can't walk through it
		_body = AnimatableBody2D.new()
		_body.collision_layer = 1
		_body.collision_mask = 0
		_body.sync_to_physics = true
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(float(s["w"]) - 8.0, 150.0)
		cs.shape = r
		cs.position = Vector2(float(s["w"]) * 0.5, 80.0)
		_body.add_child(cs)
		_body_cs = cs
		_body.position = Vector2(s["x"], s["top"])
		add_child(_body)


func _cooldown(f: Fighter, secs: float) -> bool:
	var left: float = _cool.get(f, 0.0)
	if left > t:
		return false
	_cool[f] = t + secs
	return true


func cyc() -> float:
	return fposmod(t / period + phase, 1.0)


## Crusher height 0 (up) .. 1 (down), and whether it is slamming down right now.
func crusher_state() -> Array:
	var c := cyc()
	if c < 0.45:
		return [0.0, false, c > 0.3]   # up, warning shake in the last part
	if c < 0.53:
		var k := (c - 0.45) / 0.08
		return [k * k, true, false]
	if c < 0.75:
		return [1.0, false, false]
	return [1.0 - (c - 0.75) / 0.25, false, false]


func zapper_state() -> int:
	var c := cyc()
	if c < 0.5:
		return 0
	if c < 0.65:
		return 1   # warning flicker
	return 2


func _physics_process(delta: float) -> void:
	t += delta
	match type:
		"spikes":
			var x0: float = spec["x"]
			var w: float = spec["w"]
			var y: float = spec["y"]
			for f in arena.fighters:
				if not f.alive:
					continue
				var fp := f.feet()
				if fp.x > x0 - f.w * 0.3 and fp.x < x0 + w + f.w * 0.3 and fp.y > y - 40 and fp.y < y + 20:
					if _cooldown(f, 0.7):
						var dir := signf(fp.x - (x0 + w * 0.5))
						if f.hurt(3, Vector2(dir * 350.0, -1000.0), null, -1, "hazard"):
							Sfx.play("squeak", 0.8)
		"goo":
			var x0: float = spec["x"]
			var w: float = spec["w"]
			var y: float = spec["y"]
			for f in arena.fighters:
				if f.alive and f.global_position.x > x0 and f.global_position.x < x0 + w and f.global_position.y > y:
					arena.fx.splat(Vector2(f.global_position.x, y), arena.theme["goo"], 18)
					arena.fx.word(Vector2(f.global_position.x, y - 80), ["SPLOOSH!", "SPLASH!", "GLUB!"].pick_random(), Color(0.85, 0.95, 1), 46)
					if arena.theme_name == "volcano":
						Sfx.play("sizzle")
					f.die("goo")
		"spinner":
			var a: Vector2 = spec["a"]
			var b: Vector2 = spec["b"]
			var r: float = spec.get("r", 42.0)
			position = a.lerp(b, 0.5 - 0.5 * cos(cyc() * TAU))
			for f in arena.fighters:
				if f.alive and _dist_rect(global_position, f.hurt_rect()) < r * 0.9 and _cooldown(f, 0.6):
					var d := (f.global_position - global_position).normalized()
					if f.hurt(3, Vector2(d.x * 900.0 + signf(d.x) * 200.0, -600.0), null, -1, "hazard"):
						Sfx.play("clang")
						arena.shake(6.0)
		"hammer":
			var L: float = spec["len"]
			var amp := deg_to_rad(spec.get("amp", 55.0))
			var ang := amp * sin(cyc() * TAU)
			_head_prev = _head
			_head = Vector2(sin(ang), cos(ang)) * L
			var hp := global_position + _head
			var v := (_head - _head_prev) / maxf(delta, 0.001)
			for f in arena.fighters:
				if f.alive and _dist_rect(hp, f.hurt_rect()) < 46.0 and _cooldown(f, 0.6):
					var k := Vector2(signf(v.x) * 1300.0 if absf(v.x) > 50.0 else signf(f.global_position.x - hp.x) * 900.0, -620.0)
					if f.hurt(2, k, null, -1, "hazard"):
						Sfx.play("boing", 0.7)
						arena.fx.word(hp + Vector2(0, -60), "BOING!", Color(1, 0.8, 0.5), 44)
						arena.shake(9.0)
		"crusher":
			var st := crusher_state()
			var x0: float = spec["x"]
			var w: float = spec["w"]
			var top: float = spec["top"]
			var bottom: float = spec["bottom"]
			var bh := 160.0
			var by := lerpf(top, bottom - bh, st[0]) + bh   # bottom edge of the block
			_body.position = Vector2(x0, by - bh)
			# not solid while slamming, or while someone is caught under/inside it
			var block := Rect2(x0 + 6, by - bh + 4, w - 12, bh - 8)
			var clear: bool = not st[1]
			for f in arena.fighters:
				if f.alive:
					var fr := Rect2(f.global_position - Vector2(f.w * 0.21, f.h * 0.5), Vector2(f.w * 0.42, f.h))
					if fr.intersects(block):
						clear = false
			if _body_cs.disabled == clear:
				_body_cs.set_deferred("disabled", not clear)
			if st[1]:
				for f in arena.fighters:
					var r := f.hurt_rect()
					if f.alive and r.end.x > x0 + 10 and r.position.x < x0 + w - 10 and r.position.y < by and r.end.y > by - 60 and _cooldown(f, 1.0):
						var dir := signf(f.global_position.x - (x0 + w * 0.5))
						if dir == 0.0:
							dir = 1.0
						f.sq = Vector2(1.8, 0.35)
						f.hurt(4, Vector2(dir * 900.0, -300.0), null, -1, "hazard")
						arena.fx.word(Vector2(f.global_position.x, by - 40), "SQUISH!", Color(1, 0.75, 0.6), 50)
			if st[1] and not _fired and st[0] > 0.9:
				_fired = true
				Sfx.play("thud", 0.7, 2.0)
				arena.shake(12.0)
				arena.fx.puffs(Vector2(x0 + w * 0.5, bottom), Color(1, 1, 1, 0.7), 10, 260.0)
			if not st[1]:
				_fired = false
		"fan":
			var x0: float = spec["x"]
			var w: float = spec["w"]
			var y: float = spec["y"]
			var hgt: float = spec["h"]
			for f in arena.fighters:
				var p := f.global_position
				if f.alive and p.x > x0 - 10 and p.x < x0 + w + 10 and p.y < y and p.y > y - hgt:
					f.velocity.y = maxf(f.velocity.y - 5200.0 * delta * arena.gravity, -950.0)
					f.air_jumps = maxi(f.air_jumps, 1)
		"bouncer":
			var x0: float = spec["x"]
			var w: float = spec["w"]
			var y: float = spec["y"]
			_pop = maxf(0.0, _pop - delta * 4.0)
			for f in arena.fighters:
				var fp := f.feet()
				if f.alive and fp.x > x0 - 10 and fp.x < x0 + w + 10 and absf(fp.y - y) < 26.0 and f.velocity.y >= -10.0:
					f.velocity.y = -1700.0 * lerpf(1.0, sqrt(arena.gravity), 0.6)
					f.air_jumps = 1
					f.air_farts = 1
					f._stretch(Vector2(0.6, 1.5))
					_pop = 1.0
					Sfx.play("boing", randf_range(1.0, 1.3), -3.0)
		"bumper":
			var r: float = spec["r"]
			_pop = maxf(0.0, _pop - delta * 4.0)
			for f in arena.fighters:
				if f.alive and _dist_rect(global_position, f.hurt_rect()) < r and _cooldown(f, 0.25):
					var d := (f.global_position - global_position).normalized()
					f.velocity = d * 1150.0 + Vector2(0, -250.0)
					f.hitstun = 0.15
					f.wobble = 1.0
					_pop = 1.0
					Sfx.play("boing", randf_range(1.3, 1.6), -2.0)
					arena.fx.ring(global_position, Color(1, 0.9, 0.5), r * 2.0)
		"cannon":
			var c := cyc()
			if c > 0.97 and not _fired:
				_fired = true
				var b := Projectile.ball(spec["dir"])
				b.global_position = global_position + Vector2(spec["dir"] * 60.0, -18.0)
				arena.add_projectile(b)
				Sfx.play("boom", 1.0, -3.0)
				arena.fx.puffs(b.global_position, Color(0.9, 0.9, 0.9, 0.8), 8, 200.0)
				arena.shake(4.0)
			elif c < 0.5:
				_fired = false
		"zapper":
			var st := zapper_state()
			if st == 2 and not _was_on:
				Sfx.play("zap", 1.0, -6.0)
			_was_on = st == 2
			if st == 2:
				var x: float = spec["x"]
				var beam := Rect2(x - 14, spec["y0"], 28, spec["y1"] - spec["y0"])
				for f in arena.fighters:
					if f.alive and beam.intersects(f.hurt_rect()) and _cooldown(f, 0.8):
						var dir := signf(f.global_position.x - x)
						if f.hurt(2, Vector2(dir * 700.0, -500.0), null, -1, "hazard"):
							Sfx.play("zap")
							arena.fx.word(f.global_position + Vector2(0, -70), "BZZT!", Color(0.7, 0.95, 1.0), 44)
		"rain":
			_rain_t -= delta
			var every: float = spec.get("every", 4.0) * (0.25 if arena.hurry else 1.0)
			if _rain_t <= 0.0:
				_rain_t = every * randf_range(0.7, 1.3)
				var p := Projectile.rain(arena.theme["rain"])
				p.global_position = Vector2(randf_range(80, 1840), -80)
				arena.add_projectile(p)
	queue_redraw()


static func _dist_rect(p: Vector2, r: Rect2) -> float:
	var c := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
	return c.distance_to(p)


## Centre point bots use to keep away (or INF if harmless right now).
func danger_point() -> Vector2:
	match type:
		"spinner", "bumper":
			return global_position
		"hammer":
			return global_position + _head
		"crusher":
			var st := crusher_state()
			if st[2] or st[1]:
				return Vector2(spec["x"] + spec["w"] * 0.5, spec["bottom"] - 60)
		"zapper":
			if zapper_state() > 0:
				return Vector2(spec["x"], spec["y1"] - 60)
		"spikes":
			return Vector2(spec["x"] + spec["w"] * 0.5, spec["y"] - 40)
	return Vector2.INF
