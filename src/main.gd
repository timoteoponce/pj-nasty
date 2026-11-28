extends Node
## Endless party: the game boots straight into a fight between bots. Pressing any button on a
## keyboard side or gamepad takes over a character. Last one standing wins a crown, then on to
## the next scenario. Forever.
##
## User args (after `--`): --windowed  --scenario N  --rounds N (quit after N rounds, prints
## DEMO OK)  --scenario-test (visit every scenario quickly)  --join kb1  --fast  --shot FILE

const ROUND_HURRY := 55.0
const ROUND_STINK := 85.0

var arena: Arena
var hud: Hud
var scenarios := []
var order := []
var state := ""
var state_t := 0.0
var round_t := 0.0
var winner: Fighter
var level_count := 0
var _hitstop := 0.0
var _slowmo := 1.0
var _fast := 1.0
var _esc_t := 0.0
var _idle := {}
var _last_schooled := 0.0
var _stink_t := 0.0
var _rounds_done := 0
var _test := false
var _said_ready := false
var _shot_t := -1.0
var _clock := 0.0
var _phys_total := {"stuck": 0, "fell_through": 0, "frames": 0, "overlap": 0}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	scenarios = Scenarios.all()
	_test = Game.args.has("scenario-test") or Game.args.has("physics-test")
	if Game.args.has("fast") or _test:
		_fast = 3.0
	if DisplayServer.get_name() != "headless" and not Game.args.has("windowed") and not Game.args.has("shot"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if Game.args.has("shot"):
		_shot_t = float(Game.args.get("shot-at", "4.0"))
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	hud = Hud.new()
	hud.main = self
	layer.add_child(hud)
	order = range(scenarios.size())
	Game.scenario_index = clampi(int(Game.args.get("scenario", "1")) - 1, 0, scenarios.size() - 1)
	Input.joy_connection_changed.connect(_on_pad_changed)
	_start_round()
	if Game.args.has("join"):
		_join(String(Game.args["join"]))


func _on_pad_changed(id: int, connected: bool) -> void:
	if connected:
		hud.toast("Gamepad %d connected - press a button!" % (id + 1), Color(0.6, 0.85, 1.0))
	else:
		var d := "pad%d" % id
		var i := Game.control.find(d)
		if i >= 0:
			_drop(i)


# ------------------------------------------------------------------ rounds

func _start_round() -> void:
	if arena:
		arena.queue_free()
		remove_child(arena)
	var spec: Dictionary = scenarios[order[Game.scenario_index % order.size()]]
	level_count += 1
	arena = Arena.new()
	add_child(arena)
	arena.build(spec, self)
	var pts := arena.spawn_points(Game.FIGHTERS)
	pts.shuffle()
	for i in Game.FIGHTERS:
		var f := Fighter.create(i, arena)
		f.device = Game.control[i]
		f.position = Vector2(pts[i].x, -120.0 - randf() * 250.0)
		f.facing = 1.0 if pts[i].x < 960.0 else -1.0
		f.died.connect(_on_died)
		arena.add_fighter(f)
	state = "intro"
	state_t = 0.0
	round_t = 0.0
	_stink_t = 0.0
	_said_ready = false
	winner = null
	hud.winner_screen = false
	hud.nobody = false
	hud.winner_idx = -1
	hud.wipe_target = 0.0
	hud.level_num = level_count
	hud.level_name = spec["name"]
	hud.level_tags.clear()
	if spec.get("gravity", 1.0) < 0.9:
		hud.level_tags.append("Floaty!")
	if spec.get("wind", 0.0) != 0.0:
		hud.level_tags.append("Windy!")
	if spec.get("open", false):
		hud.level_tags.append("Don't fall off!")
	for p in spec["plats"]:
		if p["k"] == "ice":
			hud.level_tags.append("Slippery!")
			break
		if p["k"] == "bouncy":
			hud.level_tags.append("Bouncy!")
			break
	hud.level_card = 2.6
	_slowmo = 1.0
	Sfx.music(String(arena.theme.get("music", "fight")))
	Sfx.play("spawn")
	print("ROUND %d: %s" % [level_count, spec["name"]])


func _on_died(f: Fighter, how: String) -> void:
	var killer := f.last_attacker
	var now := Time.get_ticks_msec()
	var credited := killer != null and is_instance_valid(killer) and killer != f and now - f.last_hit_ms < 5000
	var at := f.global_position + Vector2(0, -f.h)
	if how != "ko":
		at.y = minf(at.y, 900.0)
	if credited:
		arena.fx.word(at, "SCHOOLED!", Color(1, 0.6, 0.45), 60)
		if state_t - _last_schooled > 1.2 or _last_schooled == 0.0:
			Sfx.announce("SCHOOLED")
			_last_schooled = state_t
		killer.wobble = 1.0
	elif how == "fall":
		arena.fx.word(at, "BYE BYE!", Color(0.8, 0.9, 1.0), 54)
	else:
		arena.fx.word(at, "OOPSIE!", Color(0.8, 0.9, 1.0), 54)
	shake(10.0)
	if f.is_human():
		hud.toast("P%d: back next round!" % Game.player_num[f.idx], Game.player_color(f.idx))


func _process(delta: float) -> void:
	var ud := delta / maxf(Engine.time_scale, 0.0001)
	_hitstop = maxf(0.0, _hitstop - ud)
	Engine.time_scale = _slowmo * _fast * (0.08 if _hitstop > 0.0 else 1.0)
	_esc_t = maxf(0.0, _esc_t - ud)
	state_t += ud * _fast
	_poll_joins(ud)
	_clock += ud
	if Game.args.has("fps") and int(_clock / 5.0) != int((_clock - ud) / 5.0):
		print("FPS %d process=%.1fms physics=%.1fms draws=%d" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	if _shot_t >= 0.0 and _clock > _shot_t:
		_shot_t = -1.0
		_screenshot(String(Game.args["shot"]))
	match state:
		"intro":
			if state_t > 1.0 and not _said_ready:
				_said_ready = true
				hud.banner("READY?", "", Color(0.7, 0.9, 1.0), 1.0, 130)
				Sfx.announce("READY")
			if state_t > (1.2 if _test else 2.4):
				state = "fight"
				state_t = 0.0
				arena.fighting = true
				hud.banner("FIGHT!", "", Color(1, 0.6, 0.4), 1.0, 170)
				Sfx.announce("FIGHT")
				Sfx.play("drum")
				shake(8.0)
		"fight":
			if Game.args.has("physics-test"):
				arena.debug_check()
			round_t += ud * _fast
			if round_t > ROUND_HURRY and not arena.hurry:
				arena.start_hurry()
				hud.banner("HURRY UP!", "Stuff is falling!", Color(1, 0.5, 0.45), 1.6, 130)
				Sfx.announce("HURRY UP")
			if round_t > ROUND_STINK:
				_stink_t -= ud * _fast
				if _stink_t <= 0.0:
					_stink_t = 2.5
					for f in arena.alive_fighters():
						f.hurt(1, Vector2(randf_range(-200, 200), -300), null, -1, "hazard")
			var alive := arena.alive_fighters()
			if alive.size() <= 1 or (_test and round_t > (20.0 if Game.args.has("physics-test") else 7.0)):
				print("ROUND TIME %.1fs" % round_t)
				winner = alive[0] if alive.size() == 1 else null
				if _test and alive.size() > 1:
					winner = alive[0]
				state = "finish"
				state_t = 0.0
				_slowmo = 0.35
				hud.banner("FINISHED!", "", Color(1, 0.85, 0.4), 1.2, 150)
				Sfx.announce("FINISHED")
				Sfx.play("ding")
		"finish":
			if state_t > 1.3:
				_slowmo = 1.0
				state = "winner"
				state_t = 0.0
				arena.fighting = false
				hud.winner_screen = true
				if winner:
					Game.crowns[winner.idx] += 1
					winner.crown_dance = true
					arena.view.focus(winner)
					winner.hp = maxi(winner.hp, 1)
					hud.winner_idx = winner.idx
					Sfx.play("fanfare")
					Sfx.announce("WINNER")
					Sfx.say(winner.data["word"], winner.data["pitch"])
					arena.fx.confetti(Rect2(0, -200, 1920, 300), 160)
				else:
					hud.nobody = true
					Sfx.play("sadtrombone")
					Sfx.announce("OOPS")
		"winner":
			if winner and state_t > 1.0 and fmod(state_t, 1.0) < ud * _fast:
				arena.fx.confetti(Rect2(0, -150, 1920, 100), 40)
				Sfx.say(winner.data["word"], winner.data["pitch"] * randf_range(0.95, 1.1), -4.0)
			if state_t > (1.0 if _test else 4.2):
				hud.wipe_target = 1.0
				state = "wipe"
				state_t = 0.0
		"wipe":
			if hud.wipe >= 1.0 or state_t > 1.5:
				_rounds_done += 1
				Game.rounds_played += 1
				print("ROUND DONE winner=%s" % (winner.data["name"] if winner else "nobody"))
				if Game.args.has("rounds") and _rounds_done >= int(Game.args["rounds"]):
					print("DEMO OK rounds=%d" % _rounds_done)
					get_tree().quit()
					return
				if Game.args.has("physics-test"):
					_phys_total["stuck"] += arena.debug_stats["stuck"]
					_phys_total["fell_through"] += arena.debug_stats["fell_through"]
					_phys_total["frames"] += arena.debug_stats["frames"]
					_phys_total["overlap"] += arena.debug_stats["overlap"]
					_phys_total["through"] = _phys_total.get("through", 0) + arena.debug_stats["through"]
				if _test and _rounds_done >= scenarios.size():
					if Game.args.has("physics-test"):
						print("PHYSICS frames=%d stuck=%d fell_through=%d through_platform=%d overlap=%d" % [_phys_total["frames"], _phys_total["stuck"], _phys_total["fell_through"], _phys_total.get("through", 0), _phys_total["overlap"]])
						if _phys_total["stuck"] * 1000 < _phys_total["frames"] and _phys_total["fell_through"] == 0 and _phys_total.get("through", 0) == 0:
							print("PHYSICS OK")
					print("SCENARIOS OK %d" % _rounds_done)
					get_tree().quit()
					return
				Game.scenario_index += 1
				if Game.scenario_index % scenarios.size() == 0:
					# after a full tour, mix up the order (keep it fresh)
					order.shuffle()
				_start_round()


func shake(amount: float) -> void:
	if arena:
		arena.view.shake(amount)


func hitstop(secs: float) -> void:
	_hitstop = maxf(_hitstop, secs)


# ------------------------------------------------------------------ players

func _poll_joins(ud: float) -> void:
	for d in Controls.devices():
		var i := Game.control.find(d)
		if i < 0:
			if Controls.active(d) and Game.humans() < Game.FIGHTERS:
				_join(d)
		else:
			if Controls.active(d):
				_idle[d] = 0.0
			else:
				_idle[d] = float(_idle.get(d, 0.0)) + ud
				if _idle[d] > 120.0:
					_drop(i)


func _join(d: String) -> void:
	if Game.device_in_use(d):
		return
	# take over a living bot (the one with most health), else any bot
	var pick := -1
	var best := -1
	for f in arena.fighters:
		if Game.control[f.idx] == "":
			var score := (100 if f.alive else 0) + f.hp
			if score > best:
				best = score
				pick = f.idx
	if pick < 0:
		return
	Game.control[pick] = d
	Game.player_num[pick] = Game.next_free_player_num()
	_idle[d] = 0.0
	var f: Fighter = arena.fighters[pick]
	f.device = d
	f._prev = Controls.read(d)   # don't fire an attack with the join press
	f.card_t = 7.0
	f.join_flash = 1.0
	if f.alive:
		f.heal(Fighter.MAX_HP)
		arena.fx.ring(f.global_position, Game.player_color(pick), 140)
		arena.fx.stars(f.global_position, 12)
	Sfx.play("join")
	Sfx.say(f.data["word"], f.data["pitch"])
	hud.toast("P%d is %s!" % [Game.player_num[pick], f.data["name"]], Game.player_color(pick))
	print("JOIN %s -> %s" % [d, f.data["name"]])


func _drop(i: int) -> void:
	var d := Game.control[i]
	hud.toast("P%d left - %s is a bot again" % [Game.player_num[i], Game.ROSTER[i]["name"]], Color(0.85, 0.85, 0.85))
	Game.control[i] = ""
	Game.player_num[i] = 0
	_idle.erase(d)
	if arena and i < arena.fighters.size():
		arena.fighters[i].device = ""


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:
				if _esc_t > 0.0:
					get_tree().quit()
				else:
					_esc_t = 2.0
					hud.quit_hint = 2.0
			KEY_F11:
				var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
			KEY_F5:
				# skip to the next scenario (handy for grown-ups)
				if state in ["fight", "intro"]:
					for f in arena.alive_fighters():
						f.die("ko")


func _screenshot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT %s" % path)
	if not Game.args.has("keep"):
		get_tree().quit()
