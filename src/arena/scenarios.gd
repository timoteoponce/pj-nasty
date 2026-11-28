class_name Scenarios
## All arenas. The world is 1920x1080; the main floor top is at y=940; falling below y=1150 is out.
##
## Platform kinds: solid, ice, conveyor, moving, bouncy. Every platform is solid from all sides:
## you can stand on it and bonk your head on it, never pass through it.
## Hazards: spikes, goo (kill liquid), spinner, hammer, crusher, fan, bouncer, cannon, zapper,
## bumper, rain. Arena modifiers: gravity (multiplier), drag (water), wind, open (no side walls).

const FLOOR := 940.0

## Themes: colours are soft and mid-bright so characters (dark outlines) always stand out.
const THEMES := {
	"meadow": {"sky0": Color(0.50, 0.72, 0.90), "sky1": Color(0.82, 0.90, 0.88), "far": Color(0.55, 0.72, 0.62), "mid": Color(0.45, 0.66, 0.45),
		"top": Color(0.46, 0.74, 0.36), "body": Color(0.58, 0.42, 0.30), "goo": Color(0.32, 0.58, 0.85), "deco": "clouds", "rain": "apple", "music": "fight"},
	"jungle": {"sky0": Color(0.36, 0.58, 0.52), "sky1": Color(0.70, 0.82, 0.62), "far": Color(0.28, 0.48, 0.36), "mid": Color(0.25, 0.42, 0.30),
		"top": Color(0.38, 0.66, 0.30), "body": Color(0.45, 0.33, 0.24), "goo": Color(0.45, 0.55, 0.25), "deco": "vines", "rain": "coconut", "music": "fight3"},
	"bathroom": {"sky0": Color(0.72, 0.86, 0.92), "sky1": Color(0.86, 0.94, 0.95), "far": Color(0.62, 0.80, 0.86), "mid": Color(0.95, 0.95, 0.95),
		"top": Color(0.70, 0.80, 0.90), "body": Color(0.36, 0.55, 0.70), "goo": Color(0.40, 0.70, 0.75), "deco": "tiles", "rain": "soap", "music": "fight2"},
	"candy": {"sky0": Color(0.93, 0.70, 0.82), "sky1": Color(0.98, 0.88, 0.80), "far": Color(0.85, 0.60, 0.78), "mid": Color(0.70, 0.52, 0.80),
		"top": Color(0.98, 0.72, 0.84), "body": Color(0.52, 0.32, 0.26), "goo": Color(0.92, 0.45, 0.60), "deco": "candy", "rain": "cupcake", "music": "fight3"},
	"snow": {"sky0": Color(0.62, 0.74, 0.90), "sky1": Color(0.90, 0.93, 0.98), "far": Color(0.78, 0.84, 0.94), "mid": Color(0.88, 0.92, 0.98),
		"top": Color(0.96, 0.98, 1.0), "body": Color(0.62, 0.76, 0.90), "goo": Color(0.35, 0.55, 0.80), "deco": "snow", "rain": "snowball", "music": "fight"},
	"volcano": {"sky0": Color(0.30, 0.18, 0.24), "sky1": Color(0.75, 0.38, 0.28), "far": Color(0.38, 0.22, 0.24), "mid": Color(0.30, 0.20, 0.22),
		"top": Color(0.82, 0.62, 0.48), "body": Color(0.44, 0.32, 0.30), "goo": Color(0.98, 0.50, 0.15), "deco": "embers", "rain": "rock", "music": "fight2"},
	"space": {"sky0": Color(0.10, 0.10, 0.22), "sky1": Color(0.25, 0.20, 0.42), "far": Color(0.35, 0.30, 0.55), "mid": Color(0.55, 0.55, 0.65),
		"top": Color(0.92, 0.92, 0.98), "body": Color(0.62, 0.62, 0.74), "goo": Color(0.45, 0.85, 0.60), "deco": "stars", "rain": "meteor", "music": "fight3"},
	"kitchen": {"sky0": Color(0.96, 0.88, 0.70), "sky1": Color(0.98, 0.94, 0.84), "far": Color(0.88, 0.76, 0.60), "mid": Color(0.80, 0.62, 0.48),
		"top": Color(0.88, 0.88, 0.86), "body": Color(0.66, 0.48, 0.36), "goo": Color(0.95, 0.62, 0.25), "deco": "kitchen", "rain": "egg", "music": "fight"},
	"pirate": {"sky0": Color(0.45, 0.70, 0.92), "sky1": Color(0.95, 0.88, 0.72), "far": Color(0.40, 0.62, 0.80), "mid": Color(0.32, 0.55, 0.75),
		"top": Color(0.72, 0.52, 0.34), "body": Color(0.52, 0.36, 0.24), "goo": Color(0.22, 0.48, 0.75), "deco": "sea", "rain": "barrel", "music": "fight2"},
	"toyroom": {"sky0": Color(0.80, 0.78, 0.92), "sky1": Color(0.95, 0.92, 0.85), "far": Color(0.70, 0.66, 0.85), "mid": Color(0.62, 0.78, 0.72),
		"top": Color(0.90, 0.40, 0.40), "body": Color(0.40, 0.55, 0.85), "goo": Color(0.50, 0.45, 0.80), "deco": "toys", "rain": "duck", "music": "fight3"},
	"factory": {"sky0": Color(0.50, 0.52, 0.58), "sky1": Color(0.74, 0.72, 0.68), "far": Color(0.44, 0.46, 0.50), "mid": Color(0.40, 0.40, 0.44),
		"top": Color(0.95, 0.75, 0.25), "body": Color(0.46, 0.48, 0.54), "goo": Color(0.55, 0.85, 0.35), "deco": "pipes", "rain": "bolt", "music": "fight2"},
	"clouds": {"sky0": Color(0.55, 0.70, 0.95), "sky1": Color(0.98, 0.82, 0.78), "far": Color(0.95, 0.92, 0.98), "mid": Color(0.98, 0.95, 1.0),
		"top": Color(0.99, 0.99, 1.0), "body": Color(0.85, 0.88, 0.96), "goo": Color(0.6, 0.7, 0.95), "deco": "clouds", "rain": "chicken", "music": "fight"},
	"haunted": {"sky0": Color(0.20, 0.16, 0.32), "sky1": Color(0.45, 0.32, 0.55), "far": Color(0.25, 0.20, 0.36), "mid": Color(0.22, 0.18, 0.30),
		"top": Color(0.82, 0.68, 0.92), "body": Color(0.46, 0.36, 0.56), "goo": Color(0.55, 0.85, 0.50), "deco": "moon", "rain": "pumpkin", "music": "fight3"},
	"desert": {"sky0": Color(0.55, 0.75, 0.92), "sky1": Color(0.98, 0.86, 0.66), "far": Color(0.90, 0.70, 0.50), "mid": Color(0.86, 0.62, 0.42),
		"top": Color(0.96, 0.82, 0.55), "body": Color(0.82, 0.60, 0.40), "goo": Color(0.85, 0.70, 0.45), "deco": "cactus", "rain": "melon", "music": "fight2"},
	"underwater": {"sky0": Color(0.18, 0.42, 0.62), "sky1": Color(0.35, 0.68, 0.78), "far": Color(0.20, 0.48, 0.60), "mid": Color(0.25, 0.55, 0.55),
		"top": Color(0.92, 0.84, 0.62), "body": Color(0.70, 0.58, 0.45), "goo": Color(0.20, 0.30, 0.45), "deco": "bubbles", "rain": "fish", "music": "fight3"},
	"playground": {"sky0": Color(0.52, 0.78, 0.95), "sky1": Color(0.90, 0.95, 0.85), "far": Color(0.60, 0.80, 0.55), "mid": Color(0.50, 0.72, 0.48),
		"top": Color(0.45, 0.72, 0.38), "body": Color(0.90, 0.78, 0.55), "goo": Color(0.92, 0.84, 0.60), "deco": "clouds", "rain": "ball", "music": "fight"},
}


# ------------------------------------------------------------------ builders

static func G(x0: float, x1: float, kind := "solid") -> Dictionary:
	return {"k": kind, "r": Rect2(x0, FLOOR, x1 - x0, 240)}

static func P(x: float, y: float, w: float, kind := "solid") -> Dictionary:
	return {"k": kind, "r": Rect2(x, y, w, 26)}

static func B(x: float, y: float, w: float, h: float, kind := "solid") -> Dictionary:
	return {"k": kind, "r": Rect2(x, y, w, h)}

static func M(x: float, y: float, w: float, dx: float, dy: float, period := 4.0) -> Dictionary:
	return {"k": "moving", "r": Rect2(x, y, w, 28), "to": Vector2(dx, dy), "period": period}

static func C(x0: float, x1: float, y: float, speed: float, h := 240.0) -> Dictionary:
	return {"k": "conveyor", "r": Rect2(x0, y, x1 - x0, h), "speed": speed}

static func goo(x0: float, x1: float, y := 1010.0) -> Dictionary:
	return {"t": "goo", "x": x0, "w": x1 - x0, "y": y}


static func all() -> Array:
	var L := []
	# 1 ------------------------------------------------------------------
	L.append({"name": "Sunny Meadow", "theme": "meadow",
		"plats": [G(0, 1920), P(330, 700, 330), P(1260, 700, 330), P(795, 470, 330)],
		"hazards": [{"t": "bouncer", "x": 900, "y": FLOOR, "w": 120}]})
	L.append({"name": "Stinky Swamp", "theme": "jungle",
		"plats": [G(0, 700), G(1220, 1920), P(760, 730, 400), P(200, 560, 260), P(1460, 560, 260)],
		"hazards": [goo(700, 1220), {"t": "rain", "every": 3.5}]})
	L.append({"name": "Toilet Trouble", "theme": "bathroom",
		"plats": [G(0, 1920), P(620, 650, 260), P(1040, 650, 260), P(830, 420, 260)],
		"hazards": [{"t": "fan", "x": 260, "y": FLOOR, "w": 150, "h": 600}, {"t": "fan", "x": 1510, "y": FLOOR, "w": 150, "h": 600}],
		"props": ["toilet"]})
	L.append({"name": "Cupcake Canyon", "theme": "candy",
		"plats": [G(0, 560), G(760, 1160), G(1360, 1920), P(500, 690, 320), P(1100, 690, 320), P(810, 460, 300)],
		"hazards": [goo(560, 760), goo(1160, 1360), {"t": "bouncer", "x": 900, "y": FLOOR, "w": 120}]})
	L.append({"name": "Frosty Slip", "theme": "snow",
		"plats": [G(0, 860, "ice"), G(1060, 1920, "ice"), P(280, 690, 320, "ice"), P(1320, 690, 320, "ice"), P(800, 520, 320)],
		"hazards": [goo(860, 1060), {"t": "rain", "every": 3.0}]})
	L.append({"name": "Lava Lamp Land", "theme": "volcano",
		"plats": [G(0, 500), G(720, 1200), G(1420, 1920), M(520, 760, 180, 0, -260, 3.6), M(1220, 760, 180, 0, -260, 3.6), P(810, 560, 300)],
		"hazards": [goo(500, 720), goo(1200, 1420), {"t": "spikes", "x": 900, "y": FLOOR, "w": 120}, {"t": "rain", "every": 4.0}]})
	L.append({"name": "Moon Bounce", "theme": "space", "gravity": 0.45, "open": true,
		"plats": [B(140, 820, 580, 60), B(1200, 820, 580, 60), B(760, 580, 400, 50), P(180, 450, 280), P(1460, 450, 280), P(820, 280, 280)],
		"hazards": [{"t": "bumper", "x": 960, "y": 860, "r": 55}]})
	L.append({"name": "Kitchen Chaos", "theme": "kitchen",
		"plats": [G(0, 1920), B(0, 640, 380, 40), B(1540, 640, 380, 40), P(700, 680, 520), P(820, 430, 280)],
		"hazards": [{"t": "crusher", "x": 860, "w": 200, "top": 120, "bottom": FLOOR, "period": 4.5},
			{"t": "spinner", "a": Vector2(420, 900), "b": Vector2(1500, 900), "r": 42, "period": 6.0}]})
	L.append({"name": "Pirate Plank", "theme": "pirate", "open": true,
		"plats": [G(220, 1700), P(360, 690, 300), P(1260, 690, 300), B(900, 480, 120, 460), P(760, 420, 400)],
		"hazards": [goo(0, 220), goo(1700, 1920), {"t": "cannon", "x": 270, "y": 640, "dir": 1, "period": 3.2}, {"t": "cannon", "x": 1650, "y": 640, "dir": -1, "period": 3.2}]})
	L.append({"name": "Toy Box", "theme": "toyroom",
		"plats": [G(0, 1920), B(300, 810, 170, 130), B(1450, 810, 170, 130), B(860, 690, 200, 250), P(560, 560, 230), P(1130, 560, 230), P(830, 380, 260)],
		"hazards": [{"t": "bumper", "x": 160, "y": 860, "r": 50}, {"t": "bumper", "x": 1760, "y": 860, "r": 50}, {"t": "rain", "every": 3.0}]})
	# 11 -----------------------------------------------------------------
	L.append({"name": "Junk Factory", "theme": "factory",
		"plats": [C(0, 760, FLOOR, 160), C(1160, 1920, FLOOR, -160), P(700, 700, 520), P(250, 520, 280, "conveyor"), P(1390, 520, 280, "conveyor")],
		"hazards": [goo(760, 1160), {"t": "zapper", "x": 960, "y0": 420, "y1": 700, "period": 4.0}]})
	L.append({"name": "Cloud Kingdom", "theme": "clouds", "open": true,
		"plats": [P(120, 820, 420, "bouncy"), P(750, 900, 420, "bouncy"), P(1380, 820, 420, "bouncy"), P(430, 580, 300), P(1190, 580, 300), P(810, 360, 300)],
		"hazards": [{"t": "fan", "x": 590, "y": 1100, "w": 120, "h": 700}, {"t": "fan", "x": 1210, "y": 1100, "w": 120, "h": 700}]})
	L.append({"name": "Spooky Giggles", "theme": "haunted",
		"plats": [G(0, 820), G(1100, 1920), P(820, 760, 280), P(260, 600, 280), P(1380, 600, 280), P(820, 420, 280)],
		"hazards": [goo(820, 1100), {"t": "hammer", "x": 560, "y": 60, "len": 560, "amp": 55, "period": 3.4},
			{"t": "hammer", "x": 1360, "y": 60, "len": 560, "amp": 55, "period": 3.4, "phase": 0.5}]})
	L.append({"name": "Cactus Cowboy", "theme": "desert", "wind": 520.0,
		"plats": [G(0, 1920), P(300, 680, 300), P(1320, 680, 300), P(810, 500, 300)],
		"hazards": [{"t": "spikes", "x": 640, "y": FLOOR, "w": 90}, {"t": "spikes", "x": 1190, "y": FLOOR, "w": 90}, {"t": "rain", "every": 4.0}]})
	L.append({"name": "Bubble Reef", "theme": "underwater", "gravity": 0.55, "drag": 0.9,
		"plats": [G(0, 1920), B(560, 760, 220, 180), B(1140, 760, 220, 180), P(200, 560, 260), P(1460, 560, 260), P(830, 470, 260)],
		"hazards": [{"t": "spinner", "a": Vector2(960, 300), "b": Vector2(960, 860), "r": 46, "period": 5.0},
			{"t": "fan", "x": 880, "y": FLOOR, "w": 160, "h": 500}]})
	L.append({"name": "Slide Park", "theme": "playground",
		"plats": [G(0, 1920), B(160, 760, 200, 180), B(360, 600, 200, 340), P(760, 560, 400), B(1360, 600, 200, 340), B(1560, 760, 200, 180)],
		"hazards": [{"t": "bouncer", "x": 600, "y": FLOOR, "w": 120}, {"t": "bouncer", "x": 1200, "y": FLOOR, "w": 120}, {"t": "rain", "every": 4.0}]})
	L.append({"name": "Lava Elevators", "theme": "volcano",
		"plats": [B(0, 700, 300, 60), B(1620, 700, 300, 60), M(380, 820, 200, 0, -420, 4.0), M(860, 300, 200, 0, 360, 4.0), M(1340, 820, 200, 0, -420, 4.0), P(820, 860, 280)],
		"hazards": [goo(0, 1920, 990), {"t": "rain", "every": 5.0}]})
	L.append({"name": "Wobbly Bridge", "theme": "jungle",
		"plats": [B(0, 640, 520, 600), B(1400, 640, 520, 600), P(520, 650, 880), P(830, 400, 260)],
		"hazards": [goo(520, 1400), {"t": "hammer", "x": 760, "y": 0, "len": 500, "amp": 50, "period": 3.0},
			{"t": "hammer", "x": 1160, "y": 0, "len": 500, "amp": 50, "period": 3.0, "phase": 0.5}]})
	L.append({"name": "Snowman Tower", "theme": "snow",
		"plats": [G(0, 1920, "ice"), B(830, 560, 260, 380), P(560, 740, 270), P(1090, 740, 270), P(300, 520, 260), P(1360, 520, 260), P(830, 330, 260)],
		"hazards": [{"t": "rain", "every": 2.6}, {"t": "spikes", "x": 900, "y": 560, "w": 120}]})
	L.append({"name": "Pinball Party", "theme": "toyroom", "open": true,
		"plats": [G(0, 760), G(1160, 1920), P(840, 700, 240), P(300, 520, 260), P(1360, 520, 260)],
		"hazards": [{"t": "bumper", "x": 520, "y": 760, "r": 55}, {"t": "bumper", "x": 1400, "y": 760, "r": 55}, {"t": "bumper", "x": 960, "y": 470, "r": 55},
			{"t": "bumper", "x": 200, "y": 300, "r": 45}, {"t": "bumper", "x": 1720, "y": 300, "r": 45}]})
	# 21 -----------------------------------------------------------------
	L.append({"name": "Windy Hilltop", "theme": "meadow", "open": true, "wind": 650.0,
		"plats": [G(240, 1680), B(780, 780, 360, 160), P(380, 620, 300), P(1240, 620, 300)],
		"hazards": [{"t": "rain", "every": 4.0}]})
	L.append({"name": "Zappy Lab", "theme": "factory",
		"plats": [G(0, 1920), M(300, 650, 240, 380, 0, 5.0), M(1380, 650, 240, -380, 0, 5.0), P(820, 440, 280)],
		"hazards": [{"t": "zapper", "x": 640, "y0": 700, "y1": FLOOR, "period": 3.6}, {"t": "zapper", "x": 1280, "y0": 700, "y1": FLOOR, "period": 3.6, "phase": 0.5},
			{"t": "crusher", "x": 860, "w": 200, "top": 80, "bottom": FLOOR, "period": 5.0}]})
	L.append({"name": "Rocket Garden", "theme": "space", "gravity": 0.5,
		"plats": [G(0, 1920), P(250, 650, 320), P(1350, 650, 320), P(800, 470, 320), P(800, 760, 320)],
		"hazards": [{"t": "cannon", "x": 60, "y": 880, "dir": 1, "period": 2.8}, {"t": "cannon", "x": 1860, "y": 560, "dir": -1, "period": 2.8, "phase": 0.5},
			{"t": "rain", "every": 3.0}]})
	L.append({"name": "Soap Slide", "theme": "bathroom",
		"plats": [G(0, 620, "ice"), G(860, 1060, "ice"), G(1300, 1920, "ice"), P(560, 700, 360), P(1000, 700, 360), P(820, 470, 280)],
		"hazards": [goo(620, 860), goo(1060, 1300), {"t": "rain", "every": 3.5}], "props": ["toilet"]})
	L.append({"name": "Candy Crusher", "theme": "candy",
		"plats": [G(0, 1920), P(250, 680, 300), P(1370, 680, 300), P(810, 480, 300)],
		"hazards": [{"t": "crusher", "x": 620, "w": 180, "top": 60, "bottom": FLOOR, "period": 3.8}, {"t": "crusher", "x": 1120, "w": 180, "top": 60, "bottom": FLOOR, "period": 3.8, "phase": 0.5}]})
	L.append({"name": "Shark Bay", "theme": "pirate", "open": true,
		"plats": [G(120, 560), G(760, 1160), G(1360, 1800), P(540, 700, 240), P(1140, 700, 240), P(820, 470, 280)],
		"hazards": [goo(0, 120), goo(560, 760), goo(1160, 1360), goo(1800, 1920), {"t": "cannon", "x": 960, "y": 900, "dir": 1, "period": 3.5}]})
	L.append({"name": "Haunted Stairs", "theme": "haunted",
		"plats": [G(0, 1920), B(0, 800, 300, 140), B(0, 660, 160, 140), B(1620, 800, 300, 140), B(1760, 660, 160, 140), P(400, 560, 300), P(1220, 560, 300), P(810, 360, 300)],
		"hazards": [{"t": "spinner", "a": Vector2(400, 880), "b": Vector2(1520, 880), "r": 40, "period": 5.5}, {"t": "spinner", "a": Vector2(960, 200), "b": Vector2(960, 700), "r": 40, "period": 4.0}]})
	L.append({"name": "Geyser Gulch", "theme": "desert",
		"plats": [G(0, 1920), B(700, 780, 520, 160), P(220, 600, 300), P(1400, 600, 300)],
		"hazards": [{"t": "fan", "x": 450, "y": FLOOR, "w": 140, "h": 700}, {"t": "fan", "x": 1330, "y": FLOOR, "w": 140, "h": 700},
			{"t": "spikes", "x": 880, "y": 780, "w": 160}]})
	L.append({"name": "Jelly Jump", "theme": "candy",
		"plats": [G(0, 1920, "bouncy"), P(300, 600, 300), P(1320, 600, 300), P(810, 380, 300)],
		"hazards": [{"t": "spikes", "x": 900, "y": FLOOR, "w": 120}, {"t": "rain", "every": 3.5}]})
	L.append({"name": "Disco Dungeon", "theme": "haunted", "disco": true,
		"plats": [G(0, 1920), P(250, 690, 320), P(1350, 690, 320), M(800, 520, 320, 0, -180, 3.0)],
		"hazards": [{"t": "zapper", "x": 960, "y0": 720, "y1": FLOOR, "period": 3.0}, {"t": "bumper", "x": 120, "y": 600, "r": 50}, {"t": "bumper", "x": 1800, "y": 600, "r": 50}]})
	# 31 -----------------------------------------------------------------
	L.append({"name": "Ice Cream Volcano", "theme": "snow",
		"plats": [G(0, 700, "ice"), G(1220, 1920, "ice"), B(860, 640, 200, 300), P(620, 560, 240), P(1060, 560, 240)],
		"hazards": [goo(700, 860, 1000), goo(1060, 1220, 1000), {"t": "fan", "x": 900, "y": 640, "w": 120, "h": 420}, {"t": "rain", "every": 3.0}]})
	L.append({"name": "Noodle Sky", "theme": "clouds", "open": true,
		"plats": [P(120, 760, 360), P(1440, 760, 360), M(560, 860, 260, 540, 0, 5.0), M(1100, 560, 260, -540, 0, 5.0), P(810, 320, 300)],
		"hazards": [{"t": "bumper", "x": 960, "y": 700, "r": 45}]})
	L.append({"name": "Dunk Tank", "theme": "underwater", "gravity": 0.6, "drag": 0.8,
		"plats": [G(0, 520), G(1400, 1920), M(560, 820, 260, 540, 0, 4.5), P(280, 600, 280), P(1360, 600, 280), P(820, 420, 280)],
		"hazards": [goo(520, 1400), {"t": "spinner", "a": Vector2(600, 260), "b": Vector2(1320, 260), "r": 44, "period": 4.5}]})
	return L
