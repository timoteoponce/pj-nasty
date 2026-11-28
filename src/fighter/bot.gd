class_name Bot
extends RefCounted
## Simple, beatable CPU brain. Produces the same input dictionary a gamepad would.

var me: Fighter
var skill := 0.7
var target: Node2D
var _think := 0.0
var _x := 0.0
var _jump_hold := 0.0
var _press := {}
var _retarget := 0.0
var _mood_t := 0.0
var _wander := 0.0


func think(delta: float) -> Dictionary:
	var out := {"x": 0.0, "jump": false, "slap": false, "burp": false, "fart": false, "scream": false, "down": false}
	_think -= delta
	_retarget -= delta
	_jump_hold -= delta
	if _think <= 0.0:
		_think = lerpf(0.34, 0.12, skill) * randf_range(0.8, 1.3)
		_press.clear()
		_decide()
	out["x"] = _x
	out["jump"] = _jump_hold > 0.0
	for k in _press:
		out[k] = _press[k]
	_safety(out)
	return out


func _valid(n: Variant) -> bool:
	if n == null or not is_instance_valid(n) or (n as Node).is_queued_for_deletion():
		return false
	if n is Fighter:
		return (n as Fighter).alive
	return true


func _pick_target() -> void:
	var a := me.arena
	# go for a nearby prize sometimes
	for p in a.prizes:
		if is_instance_valid(p) and p.global_position.distance_to(me.global_position) < 650.0 and randf() < 0.55:
			target = p
			return
	var best: Fighter
	var best_s := INF
	for f in a.fighters:
		if f == me or not f.alive:
			continue
		var s := f.global_position.distance_to(me.global_position) * randf_range(0.6, 1.4)
		if f.is_human():
			s *= 1.25  # be a little nicer to kids
		if s < best_s:
			best_s = s
			best = f
	target = best
	_retarget = randf_range(2.0, 5.0)


func _decide() -> void:
	if not _valid(target) or _retarget <= 0.0:
		_pick_target()
	if not _valid(target):
		_x = 0.0
		return
	var a := me.arena
	var tp := target.global_position
	var d := tp - me.global_position
	var on_floor := me.is_on_floor()
	var range_x := 90.0 if target is Fighter else 10.0
	if absf(d.x) > range_x:
		_x = signf(d.x)
	else:
		_x = signf(d.x) * 0.12  # just turn to face
	# wander a little so bots don't clump perfectly
	_wander -= _think
	if randf() < 0.05:
		_x = -_x
	# climb toward targets above: platforms are solid, so first step out from under any
	# platform overhead (toward its nearest edge), then jump up beside it
	var roof := _roof_above()
	if on_floor and d.y < -130.0 and roof != Rect2():
		var gx_l := roof.position.x - me.w * 0.5 - 30.0
		var gx_r := roof.end.x + me.w * 0.5 + 30.0
		var gx := gx_l if absf(me.global_position.x - gx_l) < absf(me.global_position.x - gx_r) else gx_r
		_x = signf(gx - me.global_position.x)
	elif on_floor and d.y < -130.0 and randf() < 0.75:
		_jump_hold = randf_range(0.2, 0.35)
	elif not on_floor and me.velocity.y > 50.0 and d.y < -100.0 and me.air_jumps > 0 and randf() < 0.5:
		_press["jump"] = true
		_jump_hold = 0.2
	# random hop for life
	if on_floor and randf() < 0.04:
		_jump_hold = 0.15
	# get down to targets below: walk off the nearest edge of what we stand on
	if on_floor and d.y > 180.0 and absf(d.x) < 260.0:
		var fl := _floor_rect()
		if fl != Rect2() and fl.position.y < 900.0:
			_x = -1.0 if me.global_position.x - fl.position.x < fl.end.x - me.global_position.x else 1.0
	# hazards nearby: back off
	var hz := a.hazard_push(me.global_position)
	if hz != 0.0:
		_x = hz
		if on_floor and randf() < 0.5:
			_jump_hold = 0.25
	if not target is Fighter:
		return
	var f := target as Fighter
	var aggr := skill * (0.75 if f.is_human() else 1.0)
	var same_level := absf(d.y) < 95.0
	var facing_ok := signf(d.x) == me.facing or absf(d.x) < 20.0
	if same_level and absf(d.x) < 135.0 and facing_ok and randf() < aggr:
		_press["slap"] = true
	elif same_level and absf(d.x) < 520.0 and facing_ok and randf() < aggr * 0.45:
		_press["burp" if randf() < 0.5 else "scream"] = true
	elif absf(d.x) < 170.0 and not facing_ok and absf(d.y) < 120.0 and randf() < aggr * 0.6:
		_press["fart"] = true
	elif randf() < 0.025:
		_press["fart"] = true
	if me.powers.size() > 0 and randf() < aggr * 0.5 and absf(d.x) < 400.0:
		var k: String = me.powers.keys()[0]
		if k != "heart":
			_press[k] = true


## Platform right above our head (within a jump), or an empty Rect2.
func _roof_above() -> Rect2:
	var top := me.solid_rect().position.y
	var hit := me.arena.ray(Vector2(me.global_position.x, top - 2.0), Vector2(me.global_position.x, top - 260.0), 1)
	if not hit.is_empty() and hit["collider"] is Platform:
		return (hit["collider"] as Platform).top_rect()
	return Rect2()


## The platform we're standing on, or an empty Rect2.
func _floor_rect() -> Rect2:
	var fp := me.feet()
	var hit := me.arena.ray(fp + Vector2(0, -4), fp + Vector2(0, 30), 1)
	if not hit.is_empty() and hit["collider"] is Platform:
		return (hit["collider"] as Platform).top_rect()
	return Rect2()


## Runs every frame: don't walk off ledges, and try to rescue a fall.
func _safety(out: Dictionary) -> void:
	var a := me.arena
	var on_floor := me.is_on_floor()
	var gp := me.global_position
	var feet := me.feet()
	if on_floor and absf(float(out["x"])) > 0.2:
		var dir := signf(float(out["x"]))
		var ahead := Vector2(gp.x + dir * (me.w * 0.6 + 30.0), feet.y - 10.0)
		if not a.safe_ground(ahead, 360.0):
			# is there safe ground a jump away?
			var far := Vector2(gp.x + dir * 300.0, feet.y - 160.0)
			if a.safe_ground(far, 500.0) and randf() < 0.8 + skill * 0.2:
				out["jump"] = true
				_jump_hold = 0.35
				me._prev["jump"] = false
			else:
				out["x"] = 0.0
				_x = -dir * 0.3
	elif not on_floor and me.velocity.y > -100.0:
		if not a.safe_ground(Vector2(gp.x, feet.y), 1400.0):
			var sx := a.nearest_safe_x(gp.x, feet.y)
			out["x"] = signf(sx - gp.x)
			if me.air_jumps > 0 and me.velocity.y > 100.0:
				out["jump"] = true
				_jump_hold = 0.0
				me._prev["jump"] = false
			elif me.air_farts > 0 and me.velocity.y > 150.0 and me.cd["fart"] <= 0.0:
				# fart rocket home: face away from safety first is too clever, just blast
				out["fart"] = true
				me._prev["fart"] = false
				me.facing = signf(sx - gp.x)
