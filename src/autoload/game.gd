extends Node
## Session state: the six wobbly characters, their crowns (wins), which device controls which
## character, and which scenario comes next.

const FIGHTERS := 6

## Each character keeps its look and voice. Body colour shows health (green → red), so identity
## comes from the shape, hat, eyes and the accent colour of the hat.
const ROSTER := [
	{"name": "Bobo", "w": 92.0, "h": 112.0, "hat": "cap", "eyes": 2, "accent": Color(0.30, 0.52, 0.86), "word": "BRO", "pitch": 1.0, "body": Color(0.15, 0.50, 1.00)},
	{"name": "Wiggles", "w": 110.0, "h": 92.0, "hat": "propeller", "eyes": 2, "accent": Color(0.93, 0.55, 0.20), "word": "YO", "pitch": 1.35, "body": Color(1.00, 0.55, 0.05)},
	{"name": "Noodle", "w": 74.0, "h": 132.0, "hat": "mohawk", "eyes": 3, "accent": Color(0.62, 0.38, 0.85), "word": "DUDE", "pitch": 1.15, "body": Color(0.62, 0.28, 1.00)},
	{"name": "Pickles", "w": 96.0, "h": 104.0, "hat": "bow", "eyes": 1, "accent": Color(0.90, 0.38, 0.62), "word": "HEY", "pitch": 1.55, "body": Color(1.00, 0.30, 0.70)},
	{"name": "Tootsie", "w": 104.0, "h": 108.0, "hat": "pirate", "eyes": 2, "accent": Color(0.25, 0.25, 0.32), "word": "FAH", "pitch": 0.78, "body": Color(0.92, 0.12, 0.18)},
	{"name": "Burpy", "w": 100.0, "h": 116.0, "hat": "chef", "eyes": 2, "accent": Color(0.95, 0.95, 0.92), "word": "BLEH", "pitch": 0.9, "body": Color(0.05, 0.78, 0.72)},
]

## Fun outfit colours per character: shirt stripes and sneakers.
const SHIRTS := [
	[Color(0.20, 0.55, 1.00), Color(1.00, 0.95, 0.30)],
	[Color(1.00, 0.45, 0.15), Color(0.55, 0.20, 0.90)],
	[Color(0.70, 0.25, 0.95), Color(0.20, 0.95, 0.85)],
	[Color(1.00, 0.30, 0.65), Color(1.00, 1.00, 1.00)],
	[Color(0.15, 0.15, 0.25), Color(1.00, 0.25, 0.25)],
	[Color(0.10, 0.80, 0.75), Color(1.00, 0.60, 0.20)],
]
const SNEAKERS := [Color(1.0, 0.25, 0.3), Color(0.2, 0.6, 1.0), Color(1.0, 0.8, 0.1), Color(0.4, 0.9, 0.3), Color(0.95, 0.4, 0.9), Color(1.0, 0.55, 0.1)]

## Badge colours for human players P1..P6 (kept away from the green/yellow/red health colours).
const PLAYER_COLORS := [
	Color(0.27, 0.56, 0.95), Color(0.93, 0.40, 0.72), Color(0.65, 0.45, 0.95),
	Color(0.20, 0.80, 0.85), Color(0.98, 0.98, 0.98), Color(0.98, 0.62, 0.20),
]

var crowns: Array[int] = [0, 0, 0, 0, 0, 0]
## character index -> device ("" = bot)
var control: Array[String] = ["", "", "", "", "", ""]
## character index -> player number (1-based, 0 = bot)
var player_num: Array[int] = [0, 0, 0, 0, 0, 0]
var scenario_index := 0
var rounds_played := 0
var args := {}


func _ready() -> void:
	randomize()
	var a := OS.get_cmdline_user_args()
	var i := 0
	while i < a.size():
		var k: String = a[i]
		if k.begins_with("--"):
			var key := k.substr(2)
			if i + 1 < a.size() and not a[i + 1].begins_with("--"):
				args[key] = a[i + 1]
				i += 1
			else:
				args[key] = "1"
		i += 1


func is_human(idx: int) -> bool:
	return control[idx] != ""


func device_in_use(device: String) -> bool:
	return control.has(device)


func next_free_player_num() -> int:
	for n in range(1, FIGHTERS + 1):
		if not player_num.has(n):
			return n
	return 0


func player_color(idx: int) -> Color:
	var n := player_num[idx]
	return PLAYER_COLORS[n - 1] if n > 0 else Color(0.85, 0.85, 0.85)


func humans() -> int:
	var c := 0
	for d in control:
		if d != "":
			c += 1
	return c


## Body colour: each character's own strong colour, fading toward a dull grey as health drops
## (health shows in the body, but players are always easy to tell apart).
static func body_color(idx: int, frac: float) -> Color:
	var c: Color = ROSTER[idx]["body"]
	var hurt := 1.0 - clampf(frac, 0.0, 1.0)
	return c.lerp(Color(0.55, 0.52, 0.55), hurt * 0.6).darkened(hurt * 0.2)


## Health colour: green (full) → yellow → orange → red (almost out). Soft, not neon.
static func health_color(frac: float) -> Color:
	var stops := [
		[1.0, Color(0.30, 0.85, 0.42)],
		[0.70, Color(0.72, 0.90, 0.25)],
		[0.50, Color(1.00, 0.82, 0.20)],
		[0.30, Color(1.00, 0.55, 0.18)],
		[0.0, Color(0.95, 0.22, 0.32)],
	]
	frac = clampf(frac, 0.0, 1.0)
	for i in stops.size() - 1:
		var a: Array = stops[i]
		var b: Array = stops[i + 1]
		if frac <= a[0] and frac >= b[0]:
			var t: float = (frac - b[0]) / maxf(0.001, a[0] - b[0])
			return (b[1] as Color).lerp(a[1], t)
	return stops[0][1]
