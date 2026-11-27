class_name Hud
extends Control
## Screen overlay: character cards with crowns, big banners, join hints, winner screen, wipes.

var main: Node
var banners := []
var toasts := []
var t := 0.0
var winner_idx := -1
var winner_screen := false
var nobody := false
var wipe := 0.0         # 0 = open, 1 = closed
var wipe_target := 0.0
var level_card := 0.0
var level_num := 1
var level_name := ""
var level_tags: Array[String] = []
var quit_hint := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func banner(text: String, sub := "", col := Color(1, 0.92, 0.5), dur := 1.4, size := 150) -> void:
	banners.append({"text": text, "sub": sub, "c": col, "t": 0.0, "dur": dur, "size": size})


func toast(text: String, col := Color.WHITE) -> void:
	toasts.append({"text": text, "c": col, "t": 0.0})
	if toasts.size() > 4:
		toasts.pop_front()


func _process(delta: float) -> void:
	var ud := delta / maxf(Engine.time_scale, 0.001)
	t += ud
	for b in banners:
		b["t"] += ud
	banners = banners.filter(func(b): return b["t"] < b["dur"])
	for x in toasts:
		x["t"] += ud
	toasts = toasts.filter(func(x): return x["t"] < 3.5)
	wipe = move_toward(wipe, wipe_target, ud * 2.6)
	level_card = maxf(0.0, level_card - ud)
	quit_hint = maxf(0.0, quit_hint - ud)
	queue_redraw()


func _draw() -> void:
	var vs := get_viewport_rect().size
	_draw_world_overlays(vs)
	_draw_cards(vs)
	if winner_screen:
		_draw_winner(vs)
	if level_card > 0.0:
		_draw_level_card(vs)
	for b in banners:
		_draw_banner(vs, b)
	_draw_toasts(vs)
	_draw_join(vs)
	if quit_hint > 0.0:
		Icons.panel(self, Rect2(vs.x * 0.5 - 330, vs.y * 0.5 - 50, 660, 100), Color(0.98, 0.96, 0.9), 20.0, 5.0)
		Icons.text(self, Vector2(vs.x * 0.5, vs.y * 0.5 - 4), "Press Esc again to quit", 46, Icons.INK, 1, Color(0, 0, 0, 0))
	if wipe > 0.0:
		_draw_wipe(vs)


func _draw_world_overlays(vs: Vector2) -> void:
	var arena: Arena = main.arena
	if arena == null or arena.view == null or winner_screen:
		return
	for f in arena.fighters:
		if not f.alive:
			continue
		var top := f.global_position + Vector2(0, -f.h * 0.5 - 20.0)
		if arena.view.behind_camera(top):
			continue
		var o := arena.view.screen(top) + Vector2(0, -40)
		f.draw_overlay(self, o, vs.x)


func _draw_cards(vs: Vector2) -> void:
	var arena: Arena = main.arena
	if arena == null:
		return
	var n := arena.fighters.size()
	var cw := 190.0
	var gap := 14.0
	var total := n * cw + (n - 1) * gap
	var x0 := (vs.x - total) * 0.5
	for f in arena.fighters:
		var i := f.idx
		var r := Rect2(x0 + i * (cw + gap), 10, cw, 84)
		var human := f.is_human()
		var bg := Color(0.98, 0.96, 0.9, 0.92) if f.alive else Color(0.7, 0.68, 0.72, 0.8)
		var border := Game.player_color(i) if human else Icons.INK
		Icons.panel(self, r, bg, 16.0, 5.0 if human else 3.0)
		if human:
			draw_rect(Rect2(r.position + Vector2(4, 4), Vector2(6, r.size.y - 8)), border)
		var col := Game.body_color(i, f.hp_frac()) if f.alive else Color(0.75, 0.75, 0.78)
		var face := {"mouth": "smile" if f.alive else "worried", "eyes": "open" if f.alive else "dead", "look": Vector2(1, 0), "facing": 1.0, "hp": f.hp}
		Fighter.paint(self, r.position + Vector2(46, 46), 0.42, f.data, col, face, Vector2.ONE, 0.0, t)
		var name_col := Icons.INK if f.alive else Color(0.35, 0.33, 0.38)
		var label: String = f.data["name"]
		var f_font := Icons.font()
		var lx := r.position.x + 88
		draw_string(f_font, Vector2(lx, r.position.y + 34), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, name_col)
		if human:
			var pn := "P%d" % Game.player_num[i]
			var pr := Rect2(Vector2(r.position.x + 2, r.position.y - 6), Vector2(42, 28))
			Icons.panel(self, pr, border, 8.0, 3.0)
			Icons.text(self, pr.get_center() + Vector2(0, -2), pn, 20, Color.WHITE if border.get_luminance() < 0.8 else Icons.INK, 3)
		# crowns
		var c := Game.crowns[i]
		_crown(Vector2(lx + 14, r.position.y + 60), 13.0, c > 0)
		draw_string(f_font, Vector2(lx + 32, r.position.y + 70), "x %d" % c, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, name_col)
		# health pips (tiny, secondary to colour)
		if f.alive:
			var pw := 74.0 * f.hp_frac()
			draw_rect(Rect2(lx + 1, r.position.y + 76, 74, 6), Color(0, 0, 0, 0.15))
			draw_rect(Rect2(lx + 1, r.position.y + 76, pw, 6), Game.health_color(f.hp_frac()))


func _crown(c: Vector2, s: float, gold: bool) -> void:
	var pts := PackedVector2Array([c + Vector2(-s, s * 0.6), c + Vector2(-s, -s * 0.4), c + Vector2(-s * 0.5, s * 0.05), c + Vector2(0, -s * 0.7),
		c + Vector2(s * 0.5, s * 0.05), c + Vector2(s, -s * 0.4), c + Vector2(s, s * 0.6)])
	var o := PackedVector2Array()
	for p in pts:
		o.append(c + (p - c) * 1.25)
	draw_colored_polygon(o, Icons.INK)
	draw_colored_polygon(pts, Color(1.0, 0.82, 0.25) if gold else Color(0.75, 0.75, 0.75))
	draw_circle(c + Vector2(0, s * 0.25), s * 0.18, Color(0.9, 0.3, 0.4))


func _draw_banner(vs: Vector2, b: Dictionary) -> void:
	var k: float = b["t"] / b["dur"]
	var pop := 1.0 + 0.5 * maxf(0.0, 1.0 - b["t"] * 5.0)
	var a := clampf((1.0 - k) * 5.0, 0.0, 1.0)
	var c := Vector2(vs.x * 0.5, vs.y * 0.42)
	draw_set_transform(c, sin(t * 6.0) * 0.03, Vector2(pop, pop))
	Icons.text(self, Vector2.ZERO, b["text"], b["size"], Color(b["c"], a), int(b["size"] / 6) + 4, Color(Icons.INK, a))
	if b["sub"] != "":
		Icons.text(self, Vector2(0, b["size"] * 0.75), b["sub"], 54, Color(1, 1, 1, a), 8, Color(Icons.INK, a))
	draw_set_transform(Vector2.ZERO)


func _draw_level_card(vs: Vector2) -> void:
	var a := clampf(level_card * 2.0, 0.0, 1.0)
	var slide := (1.0 - clampf((2.6 - level_card) * 4.0, 0.0, 1.0)) * -400.0
	var r := Rect2(vs.x * 0.5 - 520 + slide, vs.y * 0.2, 1040, 200)
	Icons.panel(self, r, Color(0.98, 0.96, 0.9, 0.95 * a), 30.0, 6.0)
	Icons.text(self, r.position + Vector2(r.size.x * 0.5, 44), "LEVEL %d" % level_num, 40, Color(0.55, 0.5, 0.6, a), 1, Color(0, 0, 0, 0))
	Icons.text(self, r.position + Vector2(r.size.x * 0.5, 112), level_name, 80, Color(1, 0.75, 0.4, a), 10, Color(Icons.INK, a))
	if level_tags.size() > 0:
		Icons.text(self, r.position + Vector2(r.size.x * 0.5, 172), "  ".join(level_tags), 34, Color(0.4, 0.6, 0.95, a), 1, Color(0, 0, 0, 0))


func _draw_toasts(vs: Vector2) -> void:
	var y := vs.y - 170.0
	for x in toasts:
		var a := clampf((3.5 - x["t"]) * 2.0, 0.0, 1.0)
		var w := Icons.font().get_string_size(x["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x + 60
		Icons.panel(self, Rect2(vs.x * 0.5 - w * 0.5, y - 32, w, 64), Color(0.98, 0.96, 0.9, 0.95 * a), 18.0, 4.0)
		Icons.text(self, Vector2(vs.x * 0.5, y - 4), x["text"], 38, Color(x["c"], a), 6, Color(Icons.INK, a))
		y -= 80.0


func _draw_join(vs: Vector2) -> void:
	var free_devices: Array[String] = []
	for d in Controls.devices():
		if not Game.device_in_use(d):
			free_devices.append(d)
	if free_devices.is_empty() or Game.humans() >= Game.FIGHTERS:
		return
	var pulse := 0.5 + 0.5 * sin(t * 4.0)
	var r := Rect2(vs.x * 0.5 - 560, vs.y - 92, 1120, 76)
	Icons.panel(self, r, Color(0.16, 0.13, 0.24, 0.78), 22.0, 3.0)
	Icons.text(self, Vector2(r.position.x + 205, r.position.y + 36), "JOIN THE FUN!", 40, Color(1, 0.85, 0.4).lerp(Color.WHITE, pulse * 0.5), 6)
	var x := r.position.x + 450
	var cy := r.position.y + 38
	if "kb1" in free_devices:
		for k in ["W", "A", "S", "D"]:
			Icons.key_cap(self, Vector2(x, cy), k, 22)
			x += 40
		x += 40
	if "kb2" in free_devices:
		for k in ["←", "↑", "↓", "→"]:
			Icons.key_cap(self, Vector2(x, cy), k, 22)
			x += 40
		x += 40
	var has_pad := false
	for d in free_devices:
		if d.begins_with("pad"):
			has_pad = true
	if has_pad or Input.get_connected_joypads().is_empty():
		_pad_icon(Vector2(x + 30, cy), 1.0)
		draw_string(Icons.font(), Vector2(x + 75, cy + 12), "any button", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1, 1, 1, 0.9))


func _pad_icon(c: Vector2, s: float) -> void:
	var body := Rect2(c - Vector2(36, 20) * s, Vector2(72, 40) * s)
	Icons.panel(self, body, Color(0.85, 0.85, 0.9), 18.0 * s, 3.0)
	draw_rect(Rect2(c + Vector2(-26, -4) * s, Vector2(16, 6) * s), Icons.INK)
	draw_rect(Rect2(c + Vector2(-21, -9) * s, Vector2(6, 16) * s), Icons.INK)
	draw_circle(c + Vector2(16, -5) * s, 5 * s, Color(0.4, 0.75, 0.45))
	draw_circle(c + Vector2(25, 3) * s, 5 * s, Color(0.9, 0.4, 0.4))


func _draw_winner(vs: Vector2) -> void:
	# soft vignette
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.1, 0.08, 0.16, 0.25))
	if nobody:
		Icons.text(self, Vector2(vs.x * 0.5, vs.y * 0.3), "NOBODY WINS!", 130, Color(0.75, 0.8, 1.0), 20)
		Icons.text(self, Vector2(vs.x * 0.5, vs.y * 0.3 + 110), "Everybody got schooled!", 54, Color.WHITE, 8)
		return
	if winner_idx < 0:
		return
	var f: Fighter = main.arena.fighters[winner_idx]
	var bounce := absf(sin(t * 5.0)) * 12.0
	Icons.text(self, Vector2(vs.x * 0.5, vs.y * 0.2 - bounce), "WINNER!", 150, Color(1, 0.85, 0.35), 22)
	var who: String = f.data["name"]
	if f.is_human():
		who = "P%d  %s" % [Game.player_num[winner_idx], who]
	Icons.text(self, Vector2(vs.x * 0.5, vs.y * 0.2 + 110), who, 70, Game.player_color(winner_idx) if f.is_human() else Color.WHITE, 10)
	# crown above the winner on screen
	var sp: Vector2 = main.arena.view.screen(f.global_position + Vector2(0, -f.h * 0.5 - 50))
	draw_set_transform(sp + Vector2(0, -bounce), sin(t * 3.0) * 0.15, Vector2.ONE)
	_crown(Vector2.ZERO, 46.0, true)
	draw_set_transform(Vector2.ZERO)


func _draw_wipe(vs: Vector2) -> void:
	# iris wipe made of polka dots
	var cols := [Color(0.95, 0.55, 0.45), Color(0.98, 0.82, 0.4), Color(0.5, 0.75, 0.95), Color(0.65, 0.5, 0.9)]
	var step := 120.0
	var rows := int(vs.y / step) + 2
	var colsn := int(vs.x / step) + 2
	for yi in rows:
		for xi in colsn:
			var p := Vector2(xi * step + (step * 0.5 if yi % 2 == 1 else 0.0), yi * step)
			var d := p.distance_to(vs * 0.5) / vs.length() * 0.6
			var k := clampf((wipe - d) * 2.4, 0.0, 1.0)
			if k > 0.0:
				draw_circle(p, step * 0.9 * k, cols[(xi + yi) % 4])
	if wipe > 0.9:
		Icons.text(self, vs * 0.5, "GET READY...", 80, Color.WHITE, 12)
