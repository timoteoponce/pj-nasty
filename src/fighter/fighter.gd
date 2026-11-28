class_name Fighter
extends CharacterBody2D
## A wobbly blob fighter. Body colour = health. Four attacks: slap, burp, fart, scream.
## Controlled by a device (human) or by a Bot brain.

signal died(f: Fighter, how: String)

const MAX_HP := 12
const RUN := 520.0
const JUMP_V := -1180.0
const GRAV := 2700.0
const POWER_TIME := 10.0
const INK := Color(0.15, 0.12, 0.20)

const COOLDOWN := {"slap": 0.32, "burp": 0.95, "fart": 0.75, "scream": 1.0}
const SCREAMS := ["BRO", "FAH", "DUDE", "BURP", "YO", "HEY", "WHAT", "NOPE", "OOF", "BLEH", "WOW", "YIKES", "BOOGER", "POOP"]

var idx := 0
var data: Dictionary
var arena: Arena
var device := ""          # "" = bot
var brain: Bot
var hp := MAX_HP
var alive := true
var facing := 1.0
var w := 96.0
var h := 110.0

var powers := {}          # kind -> seconds left
var cd := {"slap": 0.0, "burp": 0.0, "fart": 0.0, "scream": 0.0}
var air_jumps := 1
var air_farts := 1
var coyote := 0.0
var jump_buf := 0.0
var hitstun := 0.0
var invuln := 0.0
var idle_t := 0.0
var card_t := 0.0         # show the controls card above the head
var join_flash := 0.0
# silly states (read by the 3D stick-man)
var spin_t := 0.0         # somersault (double jump / super slap)
var trip_t := 0.0         # slipped and fell on its back
var bubble_t := 0.0       # trapped in a burp bubble: floats up, can barely move
var dizzy_t := 0.0        # smelled a fart: stars around the head, wobbly walk
var handprint_t := 0.0    # red slap mark on the face
var head_spin_t := 0.0    # head spins round after a slap
var hat_off := false      # a scream blew the hat away
var still_t := 0.0        # standing around -> idle dance
var combo := 0
var _combo_t := 0.0
var _dust_t := 0.0
var _skid_t := 0.0
var _last_step := 0
var last_attacker: Fighter
var last_hit_ms := 0
var seen_attacks := {}    # attack id -> time
var floor_kind := ""
var floor_speed := 0.0
var _prev := {}
var _was_floor := false
var _vy_before := 0.0
var _last_power_beep := 0.0

# animation state
var t := 0.0
var walk_ph := 0.0
var sq := Vector2.ONE     # squash/stretch
var sq_v := Vector2.ZERO
var lean := 0.0
var lean_v := 0.0
var wobble := 0.0
var flash := 0.0
var hurt_face := 0.0
var blink := 0.0
var next_blink := 2.0
var act := ""             # current attack animation
var act_t := 0.0
var scream_word := ""
var ghost_t := 0.0
var crown_dance := false
var look := Vector2.RIGHT


static func create(i: int, a: Arena) -> Fighter:
	var f := Fighter.new()
	f.idx = i
	f.data = Game.ROSTER[i]
	f.arena = a
	f.w = f.data["w"]
	f.h = f.data["h"]
	f.brain = Bot.new()
	f.brain.me = f
	f.brain.skill = randf_range(0.55, 0.85)
	return f


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	floor_snap_length = 12.0
	floor_max_angle = deg_to_rad(50)
	var cs := CollisionShape2D.new()
	# flat-bottomed box as wide as the stick legs: stands solidly on ledges (a capsule would
	# roll off corners or look like it hovers past the edge)
	var box := RectangleShape2D.new()
	box.size = Vector2(maxf(34.0, w * 0.42), h)
	cs.shape = box
	add_child(cs)
	# the big round head is solid too, so it bonks on platforms instead of poking through
	var hcs := CollisionShape2D.new()
	var head := CircleShape2D.new()
	head.radius = head_r() * 0.92
	hcs.shape = head
	hcs.position = Vector2(0, head_center_y())
	add_child(hcs)
	next_blink = randf_range(1.0, 4.0)
	z_index = 5


## Size of the big 3D head (shared with StickMan so hits match what you see).
func head_r() -> float:
	return h * 0.22 + w * 0.09


## Head centre relative to the body centre (matches the 3D head).
func head_center_y() -> float:
	return h * 0.5 - (h * 0.56 + head_r() * 1.95) + head_r() * 0.98


## The solid outline used for physics: legs/body box plus the head on top.
func solid_rect() -> Rect2:
	var half := maxf(maxf(34.0, w * 0.42) * 0.5, head_r() * 0.92)
	var top := head_center_y() - head_r() * 0.92
	return Rect2(global_position + Vector2(-half, top), Vector2(half * 2.0, h * 0.5 - top))


## Where hits land: from the feet up to the top of the big head, as wide as the head.
func hurt_rect() -> Rect2:
	var top := h * 0.5 - (h * 0.56 + head_r() * 1.95)
	var half := maxf(head_r() * 1.05, w * 0.3)
	return Rect2(global_position + Vector2(-half, top), Vector2(half * 2.0, h * 0.5 - top))


func feet() -> Vector2:
	return global_position + Vector2(0, h * 0.5)


func is_human() -> bool:
	return device != ""


func power(kind: String) -> bool:
	return powers.get(kind, 0.0) > 0.0


func hp_frac() -> float:
	return float(hp) / MAX_HP


# ------------------------------------------------------------------ simulation

func _physics_process(delta: float) -> void:
	t += delta
	if not alive:
		ghost_t += delta
		_anim(delta)
		queue_redraw()
		return
	var inp: Dictionary
	if device != "":
		inp = Controls.read(device)
		if Controls.active(device):
			idle_t = 0.0
		else:
			idle_t += delta
	elif arena.fighting:
		inp = brain.think(delta)
	else:
		inp = {"x": 0.0, "jump": false, "slap": false, "burp": false, "fart": false, "scream": false, "down": false}
	if not arena.fighting and arena.state_allows_move == false:
		for k in inp:
			inp[k] = 0.0 if k == "x" else false
	var pressed := {}
	for k in ["jump", "slap", "burp", "fart", "scream"]:
		pressed[k] = bool(inp.get(k, false)) and not bool(_prev.get(k, false))
	_prev = inp

	for k in cd:
		cd[k] = maxf(0.0, cd[k] - delta)
	for k in powers.keys():
		powers[k] -= delta
		if powers[k] <= 0.0:
			powers.erase(k)
			Sfx.play("powerdown", 1.0, -6.0)
	hitstun = maxf(0.0, hitstun - delta)
	invuln = maxf(0.0, invuln - delta)
	card_t = maxf(0.0, card_t - delta)
	var was_bubbled := bubble_t > 0.0
	for k in ["spin_t", "trip_t", "bubble_t", "dizzy_t", "handprint_t", "head_spin_t", "_combo_t", "_dust_t", "_skid_t"]:
		set(k, maxf(0.0, get(k) - delta))
	join_flash = maxf(0.0, join_flash - delta)
	if was_bubbled and bubble_t <= 0.0 and alive:
		Sfx.play("pop", randf_range(0.7, 0.9), -3.0)
		arena.fx.sparkle(hurt_rect().get_center(), 10)
		arena.fx.ring(hurt_rect().get_center(), Icons.BURP, 90.0)

	var on_floor := is_on_floor()
	var grav := GRAV * arena.gravity
	var x_in: float = inp["x"] if hitstun <= 0.0 else 0.0
	var locked := act in ["burp", "scream"] and act_t < 0.25
	if locked:
		x_in *= 0.25
	if bubble_t > 0.0:
		x_in *= 0.35
	if dizzy_t > 0.0:
		x_in = x_in * 0.65 + sin(t * 9.0) * 0.35   # wobbly zig-zag walk
	if trip_t > 0.0:
		x_in = 0.0

	# --- horizontal
	var slippery := floor_kind == "ice"
	var target_vx := x_in * RUN
	if on_floor and floor_kind == "conveyor":
		target_vx += floor_speed
	var accel := 5200.0 if on_floor else 2800.0
	if hitstun > 0.0:
		accel = 600.0
	elif slippery and on_floor:
		accel = 900.0 if absf(x_in) > 0.1 else 380.0
	velocity.x = move_toward(velocity.x, target_vx, accel * delta)
	velocity.x += arena.wind_now * delta * (0.5 if on_floor else 1.0)
	# cartoon skid when turning around at full speed
	if on_floor and absf(x_in) > 0.5 and signf(x_in) != signf(velocity.x) and absf(velocity.x) > 330.0 and _skid_t <= 0.0:
		_skid_t = 0.35
		Sfx.play("skid", randf_range(0.9, 1.2), -9.0)
		arena.fx.puffs(feet(), Color(1, 1, 1, 0.8), 5, 160.0)
		# skidding on ice can end in a pratfall
		if slippery and trip_t <= 0.0 and hitstun <= 0.0 and randf() < 0.35:
			_trip()
	if absf(x_in) > 0.1 and not (act == "slap" and act_t < 0.15):
		facing = signf(x_in)
	# running dust and squeaky steps
	if on_floor and absf(velocity.x) > 280.0:
		if _dust_t <= 0.0:
			_dust_t = 0.12
			arena.fx.puffs(feet() + Vector2(-signf(velocity.x) * 20.0, 0), Color(1, 1, 1, 0.55), 1, 70.0)
		var step := int(walk_ph / PI)
		if step != _last_step:
			_last_step = step
			Sfx.play("step", randf_range(0.8, 1.3) * data["pitch"], -16.0)
	if on_floor and absf(velocity.x) < 20.0 and absf(float(inp["x"])) < 0.1 and act == "" and hitstun <= 0.0:
		still_t += delta
	else:
		still_t = 0.0

	# --- vertical
	if on_floor:
		coyote = 0.1
		air_jumps = 1
		air_farts = 1
	else:
		coyote -= delta
	if pressed["jump"]:
		jump_buf = 0.13
	else:
		jump_buf -= delta
	var jv := JUMP_V * lerpf(1.0, sqrt(arena.gravity), 0.6)
	if jump_buf > 0.0 and hitstun <= 0.0:
		if coyote > 0.0:
			velocity.y = jv
			coyote = 0.0
			jump_buf = 0.0
			_stretch(Vector2(0.75, 1.3))
			Sfx.play("jump", randf_range(0.9, 1.1) / sqrt(data["pitch"]) * 1.1, -8.0)
		elif air_jumps > 0:
			velocity.y = jv * 0.92
			air_jumps -= 1
			jump_buf = 0.0
			_stretch(Vector2(1.25, 0.8))
			spin_t = 0.42   # somersault!
			arena.fx.puffs(feet(), Color(1, 1, 1, 0.8), 5, 60.0)
			arena.fx.sparkle(feet(), 6)
			Sfx.play("spin", randf_range(0.95, 1.1), -6.0)
	if not inp.get("jump", false) and velocity.y < jv * 0.45 and hitstun <= 0.0:
		velocity.y = lerpf(velocity.y, jv * 0.45, 0.35)
	if bubble_t > 0.0:
		# float gently upward inside the bubble
		grav = -260.0
		velocity.y = maxf(velocity.y, -170.0)
		velocity.x *= 1.0 - 2.5 * delta
	velocity.y += grav * delta
	var max_fall := 1500.0
	if arena.drag > 0.0:
		velocity *= 1.0 - arena.drag * delta * 0.8
		max_fall = 520.0
	velocity.y = minf(velocity.y, max_fall)

	# --- attacks
	if hitstun <= 0.0:
		for k in ["slap", "burp", "fart", "scream"]:
			if pressed[k] and cd[k] <= 0.0:
				_attack(k)
				break

	_vy_before = velocity.y
	move_and_slide()
	_push_from_movers()
	_after_move()
	_bump_others(delta)

	if global_position.y > 1170.0:
		die("fall")
	elif global_position.y < -500.0:
		global_position.y = -500.0
	if arena.open_sides and (global_position.x < -260.0 or global_position.x > 2180.0):
		die("fall")
	_anim(delta)
	queue_redraw()


## Fighters don't walk through each other: they get softly pushed apart, and landing on
## someone's head is a bouncy STOMP.
func _bump_others(delta: float) -> void:
	var me := hurt_rect()
	for o in arena.fighters:
		if o == self or not o.alive:
			continue
		var other := o.hurt_rect()
		if not me.intersects(other):
			continue
		var dx := global_position.x - o.global_position.x
		var my_feet := global_position.y + h * 0.5
		# stomp: falling onto the top part of their head
		if _vy_before > 250.0 and my_feet < other.position.y + other.size.y * 0.3 and absf(dx) < other.size.x * 0.6:
			velocity.y = -980.0 * lerpf(1.0, sqrt(arena.gravity), 0.6)
			air_jumps = 1
			_stretch(Vector2(0.7, 1.35))
			if o.hurt(1, Vector2(signf(-dx) * 120.0, 200.0), self, arena.new_attack_id(), "stomp"):
				o.sq = Vector2(1.6, 0.45)
				Sfx.play("boing", randf_range(1.2, 1.5), -3.0)
				arena.fx.word(o.global_position + Vector2(0, -o.h), ["STOMP!", "BOING!", "HEAD BONK!"].pick_random(), Color(1, 0.8, 0.4), 44)
			continue
		# side by side: push apart (stronger the more they overlap)
		var overlap := (me.size.x + other.size.x) * 0.5 - absf(dx)
		if overlap > 0.0 and absf(global_position.y - o.global_position.y) < h * 0.7:
			var dir := signf(dx) if absf(dx) > 0.5 else (1.0 if idx > o.idx else -1.0)
			move_and_collide(Vector2(dir * minf(overlap * 0.2, 5.0), 0))


func _after_move() -> void:
	var on_floor := is_on_floor()
	floor_kind = ""
	floor_speed = 0.0
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y < -0.6 and c.get_collider() is Platform:
			var p: Platform = c.get_collider()
			floor_kind = p.kind
			floor_speed = p.speed
	if on_floor and not _was_floor:
		var impact := clampf(_vy_before / 1400.0, 0.0, 1.0)
		if floor_kind == "bouncy" and _vy_before > 250.0:
			velocity.y = -maxf(1050.0, _vy_before * 0.95)
			_stretch(Vector2(1.5, 0.6))
			Sfx.play("boing", randf_range(0.9, 1.2), -6.0)
			arena.fx.puffs(feet(), Color(1, 1, 1, 0.6), 4, 80.0)
		elif impact > 0.25:
			_stretch(Vector2(1.0 + impact * 0.5, 1.0 - impact * 0.4))
			Sfx.play("land", randf_range(0.8, 1.2), -10.0 + impact * 6.0)
			arena.fx.puffs(feet(), Color(1, 1, 1, 0.5), int(2 + impact * 5), 90.0)
	# head bonk on the underside of a platform
	if is_on_ceiling() and _vy_before < -300.0 and alive:
		_stretch(Vector2(1.3, 0.7))
		Sfx.play("thud", randf_range(1.3, 1.6), -8.0)
		arena.fx.stars(global_position + Vector2(0, head_center_y() - head_r()), 4)
		if randf() < 0.35:
			arena.fx.word(global_position + Vector2(0, -h), ["BONK!", "OUCH!", "DONK!"].pick_random(), Color(1, 0.85, 0.5), 34)
	# squashed between a floor and a ceiling (moving platform): squirt out sideways
	if on_floor and is_on_ceiling():
		_squish_out()
	_was_floor = is_on_floor()


## Moving platforms are solid but don't shove CharacterBodies by themselves: when one moves
## into us (from the side or from above), push ourselves out of it the short way.
func _push_from_movers() -> void:
	var me := solid_rect()
	for p in arena.platforms:
		if p.kind != "moving":
			continue
		var r := p.top_rect()
		if not me.intersects(r):
			continue
		var push_l := me.end.x - r.position.x
		var push_r := r.end.x - me.position.x
		var push_d := r.end.y - me.position.y
		var push_u := me.end.y - r.position.y
		var best := minf(minf(push_l, push_r), minf(push_d, push_u))
		var mv := Vector2(0, -push_u)
		if best == push_u:
			# riding it: a rising platform runs a frame ahead, so step up on top of it
			if push_u < 0.5 or push_u > 12.0 or velocity.y < -1.0:
				continue
		else:
			mv = Vector2(-push_l, 0) if best == push_l else (Vector2(push_r, 0) if best == push_r else Vector2(0, push_d))
		add_collision_exception_with(p)
		var blocked := move_and_collide(mv) != null
		remove_collision_exception_with(p)
		if blocked:
			_squish_out()
		elif mv.y > 0.0:
			velocity.y = maxf(velocity.y, 0.0)
		me = solid_rect()


func _squish_out() -> void:
	var dir := facing
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.6 and c.get_collider() is Platform:
			var r := (c.get_collider() as Platform).top_rect()
			dir = -1.0 if global_position.x - r.position.x < r.end.x - global_position.x else 1.0
	velocity.x = dir * 700.0
	move_and_collide(Vector2(dir * 8.0, 0))
	if _skid_t <= 0.0:
		_skid_t = 0.4
		sq = Vector2(1.6, 0.5)
		Sfx.play("squeak", randf_range(0.9, 1.2), -6.0)
		arena.fx.word(global_position + Vector2(0, -h), "SQUISH!", Color(1, 0.8, 0.9), 36)


## Slip and land flat on your back (skidding on ice).
func _trip() -> void:
	trip_t = 0.8
	hitstun = 0.7
	velocity.y = -420.0
	Sfx.play("trip", randf_range(0.9, 1.1), -4.0)
	arena.fx.word(global_position + Vector2(0, -h * 0.8), ["WHOOPS!", "OOPSIE!", "SLIPPY!"].pick_random(), Color(0.7, 0.9, 1.0), 40)


# ------------------------------------------------------------------ attacks

func _attack(kind: String) -> void:
	cd[kind] = COOLDOWN[kind] * (0.7 if power(kind) else 1.0)
	act = kind
	act_t = 0.0
	var id := arena.new_attack_id()
	var big := power(kind)
	match kind:
		"slap":
			combo = combo + 1 if _combo_t > 0.0 else 1
			_combo_t = 0.7
			var super_slap := combo >= 3
			if super_slap:
				combo = 0
				spin_t = 0.4
				Sfx.play("spin", 1.3, -4.0)
			Sfx.play("whoosh", randf_range(0.9, 1.2), -6.0)
			_stretch(Vector2(1.2, 0.9))
			# the hit lands a tiny bit later so the arm visibly swings
			get_tree().create_timer(0.06, false).timeout.connect(_slap_hit.bind(id, big, super_slap))
		"burp":
			Sfx.play("bigburp" if big else "burp", randf_range(0.9, 1.15) * (1.0 / sqrt(data["pitch"])), -1.0)
			arena.fx.word(global_position + Vector2(facing * 60.0, -h * 0.9), "BIG BUUURP!" if big else ["BUUURP!", "BURP!", "URRRP!"].pick_random(), Icons.BURP, 46 if big else 38)
			var n := 5 if big else 3
			var mouth := global_position + Vector2(facing * w * 0.3, -h * 0.5 - head_r())
			for i in n:
				var b := Projectile.burp(self, id, big)
				b.global_position = mouth
				b.velocity = Vector2(facing * randf_range(560, 820) * (1.2 if big else 1.0), randf_range(-160, 60)) + velocity * 0.3
				arena.add_projectile(b, i * 0.07)
			_stretch(Vector2(0.85, 1.2))
		"fart":
			Sfx.play("bigfart" if big else "fart", randf_range(0.85, 1.2), 0.0 if big else -2.0)
			var cloud := FartCloud.new()
			cloud.owner_f = self
			cloud.attack_id = id
			cloud.big = big
			cloud.global_position = global_position + Vector2(-facing * w * 0.45, h * 0.25)
			arena.add_effect(cloud)
			# fart propulsion: a boost forward and, in the air, a rocket hop
			velocity.x += facing * (520.0 if big else 380.0)
			if not is_on_floor() and (air_farts > 0 or big):
				velocity.y = minf(velocity.y, -900.0 if big else -760.0)
				air_farts -= 1
			_stretch(Vector2(0.8, 1.25))
			arena.shake(6.0 if big else 2.0)
		"scream":
			var word: String = data["word"] if randf() < 0.45 else SCREAMS[randi() % SCREAMS.size()]
			if randf() < 0.08:
				word = "WHATEVER"
			scream_word = word
			Sfx.say(word if word != "WHATEVER" else "WHAT", data["pitch"] * randf_range(0.95, 1.08), 0.0)
			var p := Projectile.word(self, id, big, word + "!")
			p.global_position = global_position + Vector2(facing * w * 0.5, -h * 0.05)
			p.velocity = Vector2(facing * (1050.0 if big else 900.0), 0)
			arena.add_projectile(p)
			arena.fx.shockwave(global_position + Vector2(facing * w * 0.4, -h * 0.35), 3 if big else 2)
			arena.shake(5.0 if big else 3.0)
			_stretch(Vector2(1.1, 1.15))


func _slap_hit(id: int, big: bool, super_slap := false) -> void:
	if not alive:
		return
	var reach := 170.0 if big else 105.0
	if super_slap:
		reach += 40.0
	var tall := 150.0 if big else 100.0
	var r := Rect2(global_position + Vector2(w * 0.3 if facing > 0.0 else -w * 0.3 - reach, -tall * 0.6), Vector2(reach, tall))
	var hit_any := false
	for o in arena.fighters:
		if o == self or not o.alive:
			continue
		if r.intersects(o.hurt_rect()):
			var k := Vector2(facing * (1050.0 if big else 620.0), -560.0 if big else -380.0)
			if super_slap:
				k *= 1.5
			if o.hurt((2 if big else 1) + (1 if super_slap else 0), k, self, id, "slap"):
				hit_any = true
	if hit_any:
		Sfx.play("bigslap" if big else "slap", randf_range(0.9, 1.15), 2.0)
		var at := global_position + Vector2(facing * (w * 0.5 + reach * 0.6), -h * 0.6)
		if super_slap:
			arena.fx.word(at + Vector2(0, -40), "SUPER SLAP!", Color(1.0, 0.5, 0.8), 60)
			arena.fx.shockwave(at, 2)
			Sfx.play("combo", 1.0, -2.0)
			arena.punch(0.6)
		else:
			arena.fx.word(at, ["SLAP!", "WHAP!", "SMACK!", "BONK!"].pick_random(), Color(1.0, 0.85, 0.5), 52 if big else 40)
		arena.fx.impact(at)
		arena.hitstop(0.09 if big else 0.05)
		arena.shake(10.0 if big else 5.0)


## Returns true if the hit landed.
func hurt(dmg: int, knock: Vector2, src: Fighter, attack_id: int, kind: String) -> bool:
	if not alive or invuln > 0.0:
		return false
	if attack_id >= 0:
		if seen_attacks.has(attack_id):
			return false
		seen_attacks[attack_id] = t
		if seen_attacks.size() > 40:
			seen_attacks.clear()
			seen_attacks[attack_id] = t
	hp -= dmg
	invuln = 0.06
	flash = 0.16
	hurt_face = 0.45
	wobble = 1.0
	hitstun = 0.2 + 0.03 * dmg
	var mult := 1.0 + (1.0 - hp_frac()) * 0.7
	velocity = knock * mult
	if is_on_floor() and velocity.y > -200.0:
		velocity.y = -260.0
	_stretch(Vector2(1.35, 0.7))
	if src != null:
		last_attacker = src
		last_hit_ms = Time.get_ticks_msec()
	Sfx.play("hit", data["pitch"] * randf_range(0.9, 1.1), -3.0)
	arena.fx.stars(global_position + Vector2(0, -h * 0.4), 5 + dmg * 2)
	match kind:
		"slap":
			handprint_t = 3.0
			head_spin_t = 0.5
		"burp":
			if bubble_t <= 0.0:
				Sfx.play("whee", randf_range(1.2, 1.4), -6.0)
				arena.fx.word(global_position + Vector2(0, -h * 0.9), ["BUBBLED!", "FLOATY!", "WHEEE!", "BLOOP!"].pick_random(), Icons.BURP, 40)
			bubble_t = 1.1
		"fart":
			if dizzy_t <= 0.0:
				Sfx.say("BLEH", data["pitch"] * 1.1, -6.0)
			dizzy_t = 1.6
		"word":
			if not hat_off:
				hat_off = true
				Sfx.play("hatpop", randf_range(0.9, 1.1), -2.0)
				arena.fx.word(global_position + Vector2(0, -h * 1.1), "MY HAT!", Color(0.7, 0.85, 1.0), 40)
	if dmg >= 2:
		arena.punch(0.35)
	if kind == "hazard":
		arena.fx.word(global_position + Vector2(0, -h * 0.7), ["OUCH!", "OWIE!", "YOWCH!"].pick_random(), Color(1, 0.7, 0.6), 38)
	if hp <= 0:
		hp = 0
		die("ko")
	elif hp <= 3 and hp + dmg > 3:
		arena.fx.word(global_position + Vector2(0, -h), "UH OH!", Color(1, 0.6, 0.55), 36)
	return true


func heal(n: int) -> void:
	hp = mini(MAX_HP, hp + n)
	flash = 0.1
	arena.fx.hearts(global_position + Vector2(0, -h * 0.3))


func give_power(kind: String) -> void:
	if kind == "heart":
		heal(5)
		Sfx.play("heal")
		return
	powers[kind] = POWER_TIME
	Sfx.play("pickup")
	wobble = 0.6
	arena.fx.word(global_position + Vector2(0, -h * 0.9), {"slap": "GIANT SLAP!", "burp": "BIG BURP!", "fart": "SUPER FART!", "scream": "LOUD MOUTH!"}[kind], Icons.COLORS[kind], 40)


func die(how: String) -> void:
	if not alive:
		return
	alive = false
	ghost_t = 0.0
	powers.clear()
	velocity = Vector2.ZERO
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	if how == "fall":
		Sfx.play("whee", data["pitch"], -2.0)
		if Game.args.has("physics-test"):
			arena.debug_fall(self)
	elif how == "goo":
		Sfx.play("splash", 1.0, -2.0)
	else:
		Sfx.play("poof", data["pitch"])
		arena.fx.poof(global_position)
	died.emit(self, how)


# ------------------------------------------------------------------ animation

func _stretch(s: Vector2) -> void:
	sq = s


func _anim(delta: float) -> void:
	# springs
	var k := 260.0
	var d := 14.0
	sq_v += (Vector2.ONE - sq) * k * delta - sq_v * d * delta
	sq += sq_v * delta
	var want_lean := clampf(velocity.x / RUN, -1.5, 1.5) * 0.14 if alive else 0.0
	lean_v += (want_lean - lean) * 180.0 * delta - lean_v * 12.0 * delta
	lean += lean_v * delta
	wobble = maxf(0.0, wobble - delta * 1.6)
	flash = maxf(0.0, flash - delta)
	hurt_face = maxf(0.0, hurt_face - delta)
	act_t += delta
	if act_t > 0.45:
		act = ""
	if is_on_floor() and absf(velocity.x) > 30.0:
		walk_ph += absf(velocity.x) * delta * 0.022
	else:
		walk_ph = lerpf(walk_ph, roundf(walk_ph / PI) * PI, 0.1)
	next_blink -= delta
	if next_blink <= 0.0:
		blink = 0.12
		next_blink = randf_range(1.5, 4.5)
	blink = maxf(0.0, blink - delta)
	var tgt := look
	if brain and is_instance_valid(brain.target) and brain.target is Fighter:
		tgt = (brain.target.global_position - global_position).normalized()
	elif absf(velocity.x) > 10.0:
		tgt = Vector2(signf(velocity.x), 0.15)
	else:
		tgt = Vector2(facing, 0.1)
	look = look.lerp(tgt, 0.12)


func _face_state() -> Dictionary:
	var mouth := "smile"
	if hp <= 4:
		mouth = "worried"
	match act:
		"scream":
			mouth = "shout"
		"burp":
			mouth = "burp"
		"fart":
			mouth = "fart"
		"slap":
			mouth = "grit"
	if crown_dance:
		mouth = "grin"
	var eyes := "open"
	if hurt_face > 0.0:
		eyes = "hurt"
	elif act == "fart" and act_t < 0.4:
		eyes = "squint"
	elif blink > 0.0:
		eyes = "blink"
	return {"mouth": mouth, "eyes": eyes, "look": look, "facing": facing, "hp": hp, "act_t": act_t}


## Draws the body blob, face and hat. Shared by the fighter and the HUD portraits.
static func paint(ci: CanvasItem, c: Vector2, s: float, d: Dictionary, col: Color, face: Dictionary, squash := Vector2.ONE, wob := 0.0, time := 0.0) -> void:
	var bw: float = d["w"] * s * 0.5 * squash.x
	var bh: float = d["h"] * s * 0.5 * squash.y
	var center := c + Vector2(0, d["h"] * s * 0.5 * (1.0 - squash.y))
	var pts := PackedVector2Array()
	var n := 30
	for i in n:
		var a := TAU * i / n
		var r := 1.0 + wob * 0.09 * sin(a * 3.0 + time * 22.0) + 0.015 * sin(a * 2.0 + time * 3.0)
		# slightly pear shaped: wider at the bottom
		var widen := 1.0 + 0.08 * sin(a)
		pts.append(center + Vector2(cos(a) * bw * r * widen, sin(a) * bh * r))
	var outline := PackedVector2Array()
	for p in pts:
		outline.append(center + (p - center) * (1.0 + 4.5 / maxf(bw, 1.0)))
	ci.draw_colored_polygon(outline, INK)
	ci.draw_colored_polygon(pts, col)
	# belly and highlight
	ci.draw_colored_polygon(Icons.ellipse(center + Vector2(0, bh * 0.35), bw * 0.55, bh * 0.42, 20), col.lightened(0.18))
	ci.draw_colored_polygon(Icons.ellipse(center + Vector2(-bw * 0.42, -bh * 0.5), bw * 0.16, bh * 0.12, 12), Color(1, 1, 1, 0.35))
	var hp: int = face.get("hp", MAX_HP)
	# bandage when hurt a lot
	if hp <= 5 and hp > 0:
		var bc := Color(0.98, 0.95, 0.85)
		var p0 := center + Vector2(bw * 0.15, bh * 0.15)
		ci.draw_line(p0 + Vector2(-bw * 0.28, -bh * 0.1), p0 + Vector2(bw * 0.28, bh * 0.1), INK, 16 * s)
		ci.draw_line(p0 + Vector2(-bw * 0.28, -bh * 0.1), p0 + Vector2(bw * 0.28, bh * 0.1), bc, 11 * s)
		ci.draw_line(p0 + Vector2(-bw * 0.28, bh * 0.1), p0 + Vector2(bw * 0.28, -bh * 0.1), INK, 16 * s)
		ci.draw_line(p0 + Vector2(-bw * 0.28, bh * 0.1), p0 + Vector2(bw * 0.28, -bh * 0.1), bc, 11 * s)
	# eyes
	var facing: float = face.get("facing", 1.0)
	var lk: Vector2 = face.get("look", Vector2(facing, 0))
	var eye_y := center.y - bh * 0.32
	var eye_r := 15.0 * s
	var ex := []
	match int(d["eyes"]):
		1:
			ex = [[0.0, 1.6]]
		3:
			ex = [[-0.36, 0.9], [0.36, 0.9], [0.0, 0.75]]
		_:
			ex = [[-0.3, 1.0], [0.3, 1.1]]
	var shift := facing * bw * 0.12
	var es: String = face.get("eyes", "open")
	for i in ex.size():
		var e: Array = ex[i]
		var ep := Vector2(center.x + shift + float(e[0]) * bw * 1.05, eye_y - (bh * 0.28 if i == 2 else 0.0))
		var r: float = eye_r * float(e[1])
		match es:
			"hurt", "dead":
				var q := r * 0.7
				if es == "dead":
					ci.draw_line(ep + Vector2(-q, -q), ep + Vector2(q, q), INK, 5 * s)
					ci.draw_line(ep + Vector2(-q, q), ep + Vector2(q, -q), INK, 5 * s)
				else:
					var sgn := -1.0 if float(e[0]) < 0.0 else 1.0
					ci.draw_polyline(PackedVector2Array([ep + Vector2(-q * sgn, -q), ep + Vector2(q * sgn, 0), ep + Vector2(-q * sgn, q)]), INK, 5 * s)
			"blink", "squint":
				ci.draw_line(ep + Vector2(-r, 0), ep + Vector2(r, 0), INK, 5 * s)
			_:
				ci.draw_circle(ep, r + 3 * s, INK)
				ci.draw_circle(ep, r, Color(1, 1, 1))
				ci.draw_circle(ep + lk.limit_length(1.0) * r * 0.45, r * 0.5, INK)
				ci.draw_circle(ep + lk.limit_length(1.0) * r * 0.45 + Vector2(-r * 0.15, -r * 0.18), r * 0.15, Color(1, 1, 1))
	# cheeks
	ci.draw_circle(center + Vector2(shift - bw * 0.55, -bh * 0.02), 9 * s, Color(0.95, 0.45, 0.5, 0.35))
	ci.draw_circle(center + Vector2(shift + bw * 0.55, -bh * 0.02), 9 * s, Color(0.95, 0.45, 0.5, 0.35))
	# mouth
	var m := center + Vector2(shift, bh * 0.05)
	var mw := bw * 0.38
	var at: float = face.get("act_t", 1.0)
	match String(face.get("mouth", "smile")):
		"shout":
			var o := 1.0 + 0.2 * sin(at * 50.0)
			ci.draw_colored_polygon(Icons.ellipse(m + Vector2(0, 4 * s), mw * 0.75 + 4 * s, mw * 0.85 * o + 4 * s), INK)
			ci.draw_colored_polygon(Icons.ellipse(m + Vector2(0, 4 * s), mw * 0.75, mw * 0.85 * o), Color(0.55, 0.12, 0.2))
			ci.draw_colored_polygon(Icons.ellipse(m + Vector2(0, mw * 0.5 * o), mw * 0.45, mw * 0.25, 12), Color(0.95, 0.5, 0.55))
		"burp":
			ci.draw_colored_polygon(Icons.ellipse(m + Vector2(facing * 4, 4 * s), mw * 0.7 + 4 * s, mw * 0.6 + 4 * s), INK)
			ci.draw_colored_polygon(Icons.ellipse(m + Vector2(facing * 4, 4 * s), mw * 0.7, mw * 0.6), Icons.BURP)
		"fart":
			ci.draw_circle(m, 8 * s, INK)
			ci.draw_circle(m, 4 * s, Color(0.55, 0.12, 0.2))
		"grit":
			var rr := Rect2(m - Vector2(mw * 0.8, 8 * s), Vector2(mw * 1.6, 16 * s))
			ci.draw_rect(rr.grow(3 * s), INK)
			ci.draw_rect(rr, Color(1, 1, 1))
			ci.draw_line(Vector2(rr.position.x, m.y), Vector2(rr.end.x, m.y), INK, 2 * s)
		"worried":
			var wp := PackedVector2Array()
			for i in 9:
				var x := -mw + 2.0 * mw * i / 8.0
				wp.append(m + Vector2(x, 4 * s * sin(i * 1.6) + 6 * s))
			ci.draw_polyline(wp, INK, 5 * s, true)
		"grin":
			var gp := PackedVector2Array()
			for i in 13:
				var a := PI * i / 12.0
				gp.append(m + Vector2(cos(a) * mw, sin(a) * mw * 0.9))
			ci.draw_colored_polygon(gp, INK)
			var gi := PackedVector2Array()
			for i in 13:
				var a := PI * i / 12.0
				gi.append(m + Vector2(cos(a) * (mw - 4 * s), sin(a) * (mw * 0.9 - 4 * s)) + Vector2(0, 1))
			ci.draw_colored_polygon(gi, Color(0.55, 0.12, 0.2))
			ci.draw_colored_polygon(Icons.ellipse(m + Vector2(0, mw * 0.55), mw * 0.45, mw * 0.2, 12), Color(0.95, 0.5, 0.55))
		_:
			var sp := PackedVector2Array()
			for i in 11:
				var a := PI * 0.15 + PI * 0.7 * i / 10.0
				sp.append(m + Vector2(cos(a) * mw, sin(a) * mw * 0.6 - mw * 0.2))
			ci.draw_polyline(sp, INK, 5 * s, true)
	_paint_hat(ci, center, bw, bh, s, d, facing, time)


static func _paint_hat(ci: CanvasItem, center: Vector2, bw: float, bh: float, s: float, d: Dictionary, facing: float, time: float) -> void:
	var top := center + Vector2(0, -bh * 0.92)
	var ac: Color = d["accent"]
	match String(d["hat"]):
		"cap":
			ci.draw_colored_polygon(Icons.ellipse(top + Vector2(0, 2 * s), bw * 0.62 + 4 * s, bh * 0.3 + 4 * s), INK)
			var cap := PackedVector2Array()
			for i in 13:
				var a := PI + PI * i / 12.0
				cap.append(top + Vector2(cos(a) * bw * 0.62, sin(a) * bh * 0.32 + 6 * s))
			ci.draw_colored_polygon(cap, ac)
			var brim := Rect2(top + Vector2(bw * 0.2 if facing > 0.0 else -bw * 0.95, 0), Vector2(bw * 0.75, 12 * s))
			ci.draw_rect(brim.grow(3 * s), INK)
			ci.draw_rect(brim, ac.darkened(0.2))
			ci.draw_circle(top + Vector2(0, -bh * 0.3), 6 * s, ac.lightened(0.3))
		"propeller":
			var cap2 := PackedVector2Array()
			for i in 13:
				var a := PI + PI * i / 12.0
				cap2.append(top + Vector2(cos(a) * bw * 0.45, sin(a) * bh * 0.32 + 8 * s))
			ci.draw_colored_polygon(Icons.ellipse(top + Vector2(0, 2 * s), bw * 0.45 + 4 * s, bh * 0.32 + 4 * s), INK)
			ci.draw_colored_polygon(cap2, ac)
			ci.draw_line(top + Vector2(0, -bh * 0.2), top + Vector2(0, -bh * 0.45), INK, 5 * s)
			var spin := cos(time * 18.0)
			ci.draw_line(top + Vector2(-bw * 0.5 * spin, -bh * 0.47), top + Vector2(bw * 0.5 * spin, -bh * 0.43), INK, 10 * s)
			ci.draw_line(top + Vector2(-bw * 0.5 * spin, -bh * 0.47), top + Vector2(bw * 0.5 * spin, -bh * 0.43), Color(0.95, 0.85, 0.3), 6 * s)
		"mohawk":
			for i in 5:
				var x := (i - 2) * bw * 0.13
				var tipp := top + Vector2(x - facing * 6 * s, -bh * 0.42 - (10 - absf(i - 2) * 4) * s)
				var base0 := top + Vector2(x - bw * 0.08, bh * 0.15)
				var base1 := top + Vector2(x + bw * 0.08, bh * 0.15)
				ci.draw_colored_polygon(PackedVector2Array([base0 + Vector2(-3, 2), tipp + Vector2(0, -4), base1 + Vector2(3, 2)]), INK)
				ci.draw_colored_polygon(PackedVector2Array([base0, tipp, base1]), ac)
		"bow":
			var bc := top + Vector2(bw * 0.35, bh * 0.15)
			for sgn in [-1.0, 1.0]:
				var tri := PackedVector2Array([bc, bc + Vector2(sgn * 30 * s, -20 * s), bc + Vector2(sgn * 30 * s, 20 * s)])
				var tri_o := PackedVector2Array([bc, bc + Vector2(sgn * 36 * s, -25 * s), bc + Vector2(sgn * 36 * s, 25 * s)])
				ci.draw_colored_polygon(tri_o, INK)
				ci.draw_colored_polygon(tri, ac)
			ci.draw_circle(bc, 10 * s, INK)
			ci.draw_circle(bc, 7 * s, ac.lightened(0.25))
		"pirate":
			var hat := PackedVector2Array([top + Vector2(-bw * 0.85, bh * 0.15), top + Vector2(-bw * 0.4, -bh * 0.35), top + Vector2(0, -bh * 0.2),
				top + Vector2(bw * 0.4, -bh * 0.35), top + Vector2(bw * 0.85, bh * 0.15)])
			var hat_o := PackedVector2Array()
			for p in hat:
				hat_o.append(top + (p - top) * 1.1 + Vector2(0, 2))
			ci.draw_colored_polygon(hat_o, INK)
			ci.draw_colored_polygon(hat, ac)
			ci.draw_circle(top + Vector2(0, -bh * 0.1), 8 * s, Color(0.95, 0.95, 0.9))
			ci.draw_line(top + Vector2(-9 * s, bh * 0.02), top + Vector2(9 * s, bh * 0.08), Color(0.95, 0.95, 0.9), 3 * s)
			ci.draw_line(top + Vector2(9 * s, bh * 0.02), top + Vector2(-9 * s, bh * 0.08), Color(0.95, 0.95, 0.9), 3 * s)
			# mustache
			var mc := center + Vector2(facing * bw * 0.12, -bh * 0.08)
			for sgn in [-1.0, 1.0]:
				ci.draw_colored_polygon(Icons.ellipse(mc + Vector2(sgn * 14 * s, 0), 16 * s, 7 * s, 12), Color(0.3, 0.2, 0.15))
		"chef":
			var base := Rect2(top + Vector2(-bw * 0.4, -bh * 0.1), Vector2(bw * 0.8, bh * 0.28))
			ci.draw_rect(base.grow(4 * s), INK)
			for p in [Vector2(-0.28, -0.3), Vector2(0.28, -0.3), Vector2(0, -0.45)]:
				ci.draw_circle(top + Vector2(p.x * bw, p.y * bh), bw * 0.3 + 4 * s, INK)
			for p in [Vector2(-0.28, -0.3), Vector2(0.28, -0.3), Vector2(0, -0.45)]:
				ci.draw_circle(top + Vector2(p.x * bw, p.y * bh), bw * 0.3, ac)
			ci.draw_rect(base, ac)


# ------------------------------------------------------------------ screen overlay

## Drawn by the HUD at `o` = screen point just above the head: power-up timers (icon + draining
## ring), the player badge, the controls card after joining and sweat drops when nearly out.
func draw_overlay(ci: CanvasItem, o: Vector2, screen_w: float) -> void:
	# little health bar (green -> red) over every character
	var bw := 76.0
	var bar := Rect2(o.x - bw * 0.5, o.y + 14.0, bw, 12.0)
	Icons.panel(ci, bar, Color(0.15, 0.12, 0.2, 0.75), 6.0, 2.5)
	if hp > 0:
		var fill := Rect2(bar.position, Vector2(bw * hp_frac(), bar.size.y))
		var hcol := Game.health_color(hp_frac())
		if hp <= 3 and fmod(t, 0.4) < 0.2:
			hcol = Color(1, 1, 1)
		Icons.panel(ci, fill, hcol, 6.0, 0.0)
	var keys := powers.keys()
	var y := o.y - 6.0
	if keys.size() > 0:
		var x0 := o.x - (keys.size() - 1) * 26.0
		for i in keys.size():
			var k: String = keys[i]
			var c := Vector2(x0 + i * 52.0, y)
			var left: float = powers[k] / POWER_TIME
			var blinking: bool = powers[k] < 2.5 and fmod(t, 0.3) < 0.15
			ci.draw_circle(c, 24.0, Icons.INK)
			ci.draw_circle(c, 20.0, Color(0.98, 0.96, 0.9) if not blinking else Color(1, 0.7, 0.7))
			ci.draw_arc(c, 22.0, -PI * 0.5, -PI * 0.5 + TAU * left, 32, Icons.COLORS[k].darkened(0.1), 5.0, true)
			Icons.draw(ci, k, c, 11.0)
		y -= 52.0
	if device != "":
		var pc := Game.player_color(idx)
		var label := "P%d" % Game.player_num[idx]
		var bob := sin(t * 5.0) * 4.0 - (join_flash * 30.0)
		var r := Rect2(Vector2(o.x - 34, y - 26 + bob), Vector2(68, 44))
		Icons.panel(ci, r, pc, 14.0, 4.0)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(o.x - 14, y + 18 + bob), Vector2(o.x + 14, y + 18 + bob), Vector2(o.x, y + 34 + bob)]), Icons.INK)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(o.x - 9, y + 17 + bob), Vector2(o.x + 9, y + 17 + bob), Vector2(o.x, y + 27 + bob)]), pc)
		Icons.text(ci, Vector2(o.x, y - 6 + bob), label, 30, Color.WHITE if pc.get_luminance() < 0.8 else Icons.INK, 5)
		y -= 60.0
		if card_t > 0.0:
			_draw_card(ci, Vector2(o.x, y), screen_w)
	if hp <= 3 and hp > 0 and fmod(t, 0.8) < 0.5:
		var sd := o + Vector2(w * 0.4, 50.0 + fmod(t, 0.8) * 30.0)
		ci.draw_circle(sd, 7, Icons.INK)
		ci.draw_circle(sd, 5, Color(0.6, 0.85, 1.0))


func _draw_card(ci: CanvasItem, at: Vector2, screen_w: float) -> void:
	var hs := Controls.hint_set(device)
	var items := [["move", hs["move"]], ["jump", hs["jump"]], ["slap", hs["slap"]], ["burp", hs["burp"]], ["fart", hs["fart"]], ["scream", hs["scream"]]]
	var cw := 92.0
	var total := cw * items.size()
	var a := clampf(card_t, 0.0, 1.0)
	var r := Rect2(Vector2(at.x - total * 0.5, at.y - 118), Vector2(total, 112))
	r.position.x = clampf(r.position.x, 10.0, screen_w - 10.0 - r.size.x)
	r.position.y = maxf(r.position.y, 110.0)
	Icons.panel(ci, r, Color(0.98, 0.96, 0.9, a), 16.0, 4.0)
	for i in items.size():
		var c := Vector2(r.position.x + cw * (i + 0.5), r.position.y + 36)
		Icons.draw(ci, items[i][0], c, 24.0)
		Icons.key_cap(ci, c + Vector2(0, 50), items[i][1], 20)
