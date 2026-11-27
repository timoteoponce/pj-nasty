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
