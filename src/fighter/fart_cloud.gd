class_name FartCloud
extends Node2D
## A stinky cloud that blasts away anyone nearby (except the farter) during its first moments.

var owner_f: Fighter
var attack_id := -1
var big := false
var age := 0.0
var arena: Arena
var puffs := []


func _ready() -> void:
	z_index = 7
	var n := 10 if big else 6
	for i in n:
		puffs.append({"o": Vector2(randf_range(-1, 1), randf_range(-0.6, 0.6)), "r": randf_range(0.45, 0.75), "s": randf_range(0.8, 1.4)})
	arena.fx.puffs(global_position, Color(0.72, 0.68, 0.38, 0.8), 6 if big else 3, 200.0)


func radius() -> float:
	var full := 165.0 if big else 100.0
	return full * minf(1.0, 0.35 + age / 0.18)


func _physics_process(delta: float) -> void:
	age += delta
	global_position.y -= delta * 20.0
	if age < 0.3:
		var r := radius()
		for f in arena.fighters:
			if f == owner_f or not f.alive:
				continue
			var fc := f.global_position
			var closest := Vector2(clampf(global_position.x, fc.x - f.w * 0.5, fc.x + f.w * 0.5), clampf(global_position.y, fc.y - f.h * 0.5, fc.y + f.h * 0.5))
			if closest.distance_to(global_position) < r:
				var dir := (fc - global_position).normalized()
				if dir.length() < 0.1:
					dir = Vector2(-owner_f.facing if owner_f else 1.0, 0)
				var k := Vector2(dir.x * (1100.0 if big else 720.0), -420.0 - maxf(0.0, -dir.y) * 300.0)
				if f.hurt(2 if big else 1, k, owner_f, attack_id, "fart"):
					arena.fx.word(fc + Vector2(0, -f.h * 0.6), ["PFFT!", "PEE-YOO!", "STINKY!", "TOOT!"].pick_random(), Color(0.85, 0.82, 0.45), 40 if big else 34)
					arena.hitstop(0.05)
					arena.shake(5.0)
	if age > (2.0 if big else 1.4):
		queue_free()
	queue_redraw()


func _draw() -> void:
	var r := radius()
	var a := clampf(1.0 - (age - 0.6) / 0.8, 0.0, 1.0)
	var base := Color(0.70, 0.66, 0.36, 0.55 * a)
	var dark := Color(0.52, 0.48, 0.25, 0.45 * a)
	for p in puffs:
		var pr: float = p["r"] * r * (1.0 + age * 0.4)
		var pos: Vector2 = p["o"] * r * 0.75 + Vector2(0, -age * 14.0 * p["s"])
		draw_circle(pos, pr + 4, dark)
	for p in puffs:
		var pr: float = p["r"] * r * (1.0 + age * 0.4)
		var pos: Vector2 = p["o"] * r * 0.75 + Vector2(0, -age * 14.0 * p["s"])
		draw_circle(pos, pr, base)
		draw_circle(pos + Vector2(-pr * 0.3, -pr * 0.3), pr * 0.35, Color(1, 1, 0.8, 0.15 * a))
	# stink lines
	for i in 3:
		var x := (i - 1) * r * 0.5
		var pts := PackedVector2Array()
		for j in 6:
			pts.append(Vector2(x + sin(age * 9.0 + j + i) * 8.0, -r * 0.6 - j * 10.0 - age * 40.0))
		draw_polyline(pts, Color(0.45, 0.55, 0.25, 0.8 * a), 4.0, true)
