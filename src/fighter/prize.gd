class_name Prize
extends Node2D
## A gift that floats down on a parachute. Touch it to power up a move (or heal with a heart).

const KINDS := ["fart", "burp", "slap", "scream", "heart"]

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
