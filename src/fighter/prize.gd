class_name Prize
extends Node2D
## A gift that floats down on a parachute. Touch it to power up a move (or heal with a heart).

const KINDS := ["fart", "barf", "slap", "scream", "heart"]

var kind := "fart"
var arena: Arena
var age := 0.0
var landed := false
var vy := 150.0
var _x0 := 0.0


func _ready() -> void:
	z_index = 4
	_x0 = global_position.x


func _physics_process(delta: float) -> void:
	age += delta
	if not landed:
		var nxt := global_position + Vector2(0, vy * delta)
		nxt.x = _x0 + sin(age * 2.0) * 40.0
		var hit := arena.ray(global_position, nxt + Vector2(0, 32), 1 | 2)
		if not hit.is_empty() and hit["normal"].y < -0.5:
			landed = true
			global_position = Vector2(nxt.x, hit["position"].y - 32)
			Sfx.play("pop", 1.4, -10.0)
		else:
			global_position = nxt
		if global_position.y > 1200:
			queue_free()
			return
	for f in arena.fighters:
		if f.alive and f.hurt_rect().grow(20).has_point(global_position):
			f.give_power(kind)
			arena.fx.ring(global_position, Icons.COLORS[kind], 90)
			arena.fx.stars(global_position, 8)
			queue_free()
			return
	if age > 16.0:
		arena.fx.puffs(global_position, Color(1, 1, 1, 0.8), 6, 100)
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if age > 13.0 and fmod(age, 0.25) < 0.12:
		return
	var bob := sin(age * 4.0) * 5.0 if landed else 0.0
	var c := Vector2(0, bob)
	if not landed:
		# parachute
		var top := Vector2(0, -95)
		var canopy := PackedVector2Array()
		for i in 13:
			var a := PI + PI * i / 12.0
			canopy.append(top + Vector2(cos(a) * 62, sin(a) * 38))
		var outline := PackedVector2Array()
		for p in canopy:
			outline.append(top + (p - top) * 1.08)
		draw_colored_polygon(outline, Icons.INK)
		draw_colored_polygon(canopy, Color(0.98, 0.96, 0.92))
		for i in 3:
			var x := -40.0 + i * 40.0
			draw_colored_polygon(PackedVector2Array([top + Vector2(x - 12, 0), top + Vector2(x, -36 + absf(x) * 0.25), top + Vector2(x + 12, 0)]), Icons.COLORS[kind].lightened(0.2))
		for x in [-60.0, 0.0, 60.0]:
			draw_line(top + Vector2(x, 0), c + Vector2(x * 0.3, -26), Icons.INK, 2.0)
	# glowing bubble with the icon
	var pulse := 1.0 + 0.08 * sin(age * 8.0)
	draw_circle(c, 42 * pulse, Color(Icons.COLORS[kind], 0.25))
	draw_circle(c, 33, Icons.INK)
	draw_circle(c, 29, Color(0.99, 0.97, 0.9))
	Icons.draw(self, kind, c, 17.0)
	if landed:
		for i in 3:
			var a := age * 2.0 + i * TAU / 3.0
			var sp := c + Vector2.from_angle(a) * 50.0
			draw_circle(sp, 4, Color(1, 1, 0.8, 0.8))
