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


func setup(s: Dictionary, a: Arena) -> void:
	spec = s
	type = s["t"]
	arena = a
	period = s.get("period", 4.0)
	phase = s.get("phase", 0.0)
	_rain_t = randf_range(1.5, 3.0)
	z_index = 3 if type != "goo" else 8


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


func _draw() -> void:
	var ink := Icons.INK
	match type:
		"spikes":
			var x0: float = spec["x"] - position.x
			var w: float = spec["w"]
			var y: float = spec["y"] - position.y
			if arena.theme_name == "desert":
				# a fat cactus
				var cx := x0 + w * 0.5
				var body := Rect2(cx - 24, y - 120, 48, 120)
				Icons.panel(self, body, Color(0.40, 0.68, 0.38), 22.0, 4.0)
				Icons.panel(self, Rect2(cx - 62, y - 90, 30, 50), Color(0.40, 0.68, 0.38), 14.0, 4.0)
				Icons.panel(self, Rect2(cx + 32, y - 105, 30, 55), Color(0.40, 0.68, 0.38), 14.0, 4.0)
				for i in 8:
					var p := Vector2(cx + (i % 2 * 2 - 1) * 26, y - 110 + i * 13)
					draw_line(p, p + Vector2((i % 2 * 2 - 1) * 10, -4), Color(1, 1, 0.85), 3)
				draw_circle(Vector2(cx - 8, y - 85), 4, ink)
				draw_circle(Vector2(cx + 8, y - 85), 4, ink)
				draw_arc(Vector2(cx, y - 74), 8, PI * 1.15, PI * 1.85, 8, ink, 3)
			else:
				var n := maxi(2, int(w / 28.0))
				var sw := w / n
				for i in n:
					var bx := x0 + i * sw
					var tri := PackedVector2Array([Vector2(bx, y), Vector2(bx + sw * 0.5, y - 40), Vector2(bx + sw, y)])
					var tri_o := PackedVector2Array([Vector2(bx - 3, y + 2), Vector2(bx + sw * 0.5, y - 46), Vector2(bx + sw + 3, y + 2)])
					draw_colored_polygon(tri_o, ink)
					draw_colored_polygon(tri, Color(0.82, 0.84, 0.9))
					draw_line(Vector2(bx + sw * 0.5, y - 36), Vector2(bx + sw * 0.3, y - 6), Color(1, 1, 1, 0.6), 3)
		"goo":
			var x0: float = spec["x"] - position.x
			var w: float = spec["w"]
			var y: float = spec["y"] - position.y
			var gc: Color = arena.theme["goo"]
			var pts := PackedVector2Array()
			var steps := int(w / 20.0) + 1
			for i in steps + 1:
				var x := x0 + minf(w, i * 20.0)
				pts.append(Vector2(x, y + sin(t * 3.0 + x * 0.03) * 6.0))
			pts.append(Vector2(x0 + w, 1200 - position.y))
			pts.append(Vector2(x0, 1200 - position.y))
			draw_colored_polygon(pts, gc)
			draw_polyline(pts.slice(0, steps + 1), gc.lightened(0.35), 5.0, true)
			# bubbles
			for i in int(w / 70.0) + 1:
				var bx := x0 + fmod(i * 73.0 + t * 7.0, w)
				var by := y + 30 + fmod(-t * 40.0 + i * 37.0, 60.0)
				draw_circle(Vector2(bx, by), 5 + i % 3 * 2, Color(gc.lightened(0.4), 0.7))
			if arena.theme_name == "pirate":
				# a friendly-ish shark fin cruising
				var fx := x0 + w * 0.5 + sin(t * 0.8) * (w * 0.4)
				var fin := PackedVector2Array([Vector2(fx - 22, y + 4), Vector2(fx + 8, y - 42), Vector2(fx + 22, y + 4)])
				draw_colored_polygon(fin, Color(0.45, 0.52, 0.62))
				draw_polyline(fin, ink, 3.0)
			if arena.theme_name == "volcano":
				draw_rect(Rect2(x0, y - 60, w, 60), Color(1.0, 0.5, 0.1, 0.12))
		"spinner":
			var r: float = spec.get("r", 42.0)
			var rot := t * 9.0
			var pts := PackedVector2Array()
			var pts_o := PackedVector2Array()
			for i in 24:
				var rr := r if i % 2 == 0 else r * 0.72
				pts.append(Vector2.from_angle(rot + TAU * i / 24.0) * rr)
				pts_o.append(Vector2.from_angle(rot + TAU * i / 24.0) * (rr + 5))
			draw_colored_polygon(pts_o, ink)
			draw_colored_polygon(pts, Color(0.85, 0.85, 0.9))
			draw_circle(Vector2.ZERO, r * 0.55, Color(0.95, 0.55, 0.4))
			# angry little face
			draw_line(Vector2(-14, -12), Vector2(-4, -7), ink, 4)
			draw_line(Vector2(14, -12), Vector2(4, -7), ink, 4)
			draw_circle(Vector2(-8, -2), 4, ink)
			draw_circle(Vector2(8, -2), 4, ink)
			draw_arc(Vector2(0, 12), 8, PI * 1.1, PI * 1.9, 8, ink, 3)
		"hammer":
			draw_circle(Vector2.ZERO, 12, ink)
			# spring rope
			var pts := PackedVector2Array()
			var n := 24
			for i in n + 1:
				var k := float(i) / n
				var side := Vector2(_head.y, -_head.x).normalized() * (10.0 if i % 2 == 0 else -10.0) * (0.0 if i == 0 or i == n else 1.0)
				pts.append(_head * k + side)
			draw_polyline(pts, ink, 5.0)
			# big boxing glove
			var g := _head
			var ang := _head.angle() - PI * 0.5
			draw_set_transform(g, ang, Vector2.ONE)
			draw_colored_polygon(Icons.ellipse(Vector2(0, 10), 50, 46), ink)
			draw_colored_polygon(Icons.ellipse(Vector2(0, 10), 45, 41), Color(0.9, 0.3, 0.3))
			draw_colored_polygon(Icons.ellipse(Vector2(-30, 0), 18, 24), ink)
			draw_colored_polygon(Icons.ellipse(Vector2(-30, 0), 14, 20), Color(0.9, 0.3, 0.3))
			draw_rect(Rect2(-26, -42, 52, 22), ink)
			draw_rect(Rect2(-22, -38, 44, 14), Color(0.98, 0.98, 0.95))
			draw_circle(Vector2(12, 0), 10, Color(1, 1, 1, 0.3))
			draw_set_transform(Vector2.ZERO)
		"crusher":
			var st := crusher_state()
			var x0: float = spec["x"] - position.x
			var w: float = spec["w"]
			var top: float = spec["top"] - position.y
			var bottom: float = spec["bottom"] - position.y
			var bh := 160.0
			var y := lerpf(top, bottom - bh, st[0])
			var shake := Vector2(randf_range(-4, 4), 0) if st[2] else Vector2.ZERO
			draw_line(Vector2(x0 + w * 0.5, -200), Vector2(x0 + w * 0.5, y), ink, 14)
			draw_line(Vector2(x0 + w * 0.5, -200), Vector2(x0 + w * 0.5, y), Color(0.6, 0.6, 0.65), 8)
			var r := Rect2(Vector2(x0, y) + shake, Vector2(w, bh))
			Icons.panel(self, r, Color(0.55, 0.55, 0.62), 10.0, 5.0)
			draw_rect(Rect2(r.position + Vector2(0, bh - 26), Vector2(w, 26)), Color(0.42, 0.42, 0.5))
			# grumpy face
			var c := r.position + Vector2(w * 0.5, bh * 0.4)
			draw_line(c + Vector2(-40, -26), c + Vector2(-14, -14), ink, 6)
			draw_line(c + Vector2(40, -26), c + Vector2(14, -14), ink, 6)
			draw_circle(c + Vector2(-26, 2), 9, Color(1, 1, 1))
			draw_circle(c + Vector2(26, 2), 9, Color(1, 1, 1))
			draw_circle(c + Vector2(-24, 4), 5, ink)
			draw_circle(c + Vector2(24, 4), 5, ink)
			draw_line(c + Vector2(-20, 34), c + Vector2(20, 34), ink, 6)
			if st[2]:
				Icons.text(self, r.position + Vector2(w * 0.5, -30), "!", 50, Color(1, 0.4, 0.3))
			# shadow on the ground when coming down
			var sh := clampf(st[0] + 0.3, 0.0, 1.0)
			draw_colored_polygon(Icons.ellipse(Vector2(x0 + w * 0.5, bottom - 4), w * 0.5 * sh, 10 * sh, 16), Color(0, 0, 0, 0.25))
		"fan":
			var x0: float = spec["x"] - position.x
			var w: float = spec["w"]
			var y: float = spec["y"] - position.y
			var hgt: float = spec["h"]
			var grill := Rect2(x0, y - 22, w, 22)
			Icons.panel(self, grill, Color(0.6, 0.62, 0.7), 6.0, 4.0)
			for i in 5:
				draw_line(Vector2(x0 + 10 + i * (w - 20) / 4.0, y - 18), Vector2(x0 + 10 + i * (w - 20) / 4.0, y - 4), ink, 3)
			for i in 9:
				var lx := x0 + w * (0.1 + 0.8 * fmod(i * 0.37, 1.0))
				var ly := y - 30 - fmod(t * 520.0 + i * 97.0, hgt - 40.0)
				var a := 0.5 * (1.0 - (y - ly) / hgt)
				draw_line(Vector2(lx + sin(ly * 0.04) * 8, ly), Vector2(lx + sin((ly - 50) * 0.04) * 8, ly - 50), Color(1, 1, 1, a), 4.0)
			if arena.theme_name == "bathroom":
				Icons.text(self, Vector2(x0 + w * 0.5, y - 50), "FLUSH", 22, Color(0.7, 0.9, 1.0), 4)
		"bouncer":
			var x0: float = spec["x"] - position.x
			var w: float = spec["w"]
			var y: float = spec["y"] - position.y
			var dip := _pop * 14.0
			for i in 2:
				var lx := x0 + 14 + i * (w - 28)
				draw_line(Vector2(lx, y), Vector2(lx, y - 20 + dip), ink, 6)
			var pad := Rect2(x0, y - 30 + dip, w, 14)
			Icons.panel(self, pad, Color(0.35, 0.65, 0.95), 7.0, 4.0)
			draw_line(Vector2(x0 + 10, y - 26 + dip), Vector2(x0 + w - 10, y - 26 + dip), Color(1, 1, 1, 0.5), 3)
		"bumper":
			var r: float = spec["r"] * (1.0 + _pop * 0.25)
			draw_circle(Vector2.ZERO, r + 5, ink)
			draw_circle(Vector2.ZERO, r, Color(0.95, 0.45, 0.5).lerp(Color(1, 0.9, 0.5), _pop))
			draw_circle(Vector2.ZERO, r * 0.6, Color(0.98, 0.75, 0.4))
			draw_circle(Vector2(-r * 0.3, -r * 0.3), r * 0.2, Color(1, 1, 1, 0.5))
			Icons.text(self, Vector2(0, -2), "100", int(r * 0.45), Color.WHITE, 4)
		"cannon":
			var dir: float = spec["dir"]
			var c := cyc()
			var recoil := maxf(0.0, 1.0 - (c if c < 0.5 else 1.0) * 6.0) * 12.0 if c < 0.2 else 0.0
			var shake := randf_range(-2, 2) if c > 0.85 else 0.0
			draw_set_transform(Vector2(-dir * recoil + shake, 0), -0.12 * dir, Vector2(dir, 1))
			draw_rect(Rect2(-30, -40, 95, 44).grow(4), ink)
			draw_rect(Rect2(-30, -40, 95, 44), Color(0.3, 0.3, 0.36))
			draw_rect(Rect2(55, -46, 16, 56), ink)
			draw_set_transform(Vector2.ZERO)
			draw_circle(Vector2(-dir * 10, 8), 26, ink)
			draw_circle(Vector2(-dir * 10, 8), 21, Color(0.55, 0.38, 0.25))
			draw_circle(Vector2(-dir * 10, 8), 6, ink)
		"zapper":
			var x: float = spec["x"] - position.x
			var y0: float = spec["y0"] - position.y
			var y1: float = spec["y1"] - position.y
			var st := zapper_state()
			for yy in [y0, y1]:
				var r := Rect2(x - 22, yy - 14, 44, 28)
				Icons.panel(self, r, Color(0.45, 0.45, 0.55), 8.0, 4.0)
				draw_circle(Vector2(x, yy), 7, Color(0.6, 0.95, 1.0) if st > 0 else Color(0.3, 0.35, 0.4))
			if st == 1 and fmod(t, 0.16) < 0.08:
				draw_line(Vector2(x, y0 + 14), Vector2(x, y1 - 14), Color(0.6, 0.95, 1.0, 0.35), 4)
			elif st == 2:
				var pts := PackedVector2Array()
				var n := 14
				for i in n + 1:
					var yy := lerpf(y0 + 14, y1 - 14, float(i) / n)
					pts.append(Vector2(x + (randf_range(-12, 12) if i > 0 and i < n else 0.0), yy))
				draw_polyline(pts, Color(0.6, 0.95, 1.0, 0.5), 16.0)
				draw_polyline(pts, Color(1, 1, 1), 5.0)
