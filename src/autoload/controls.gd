extends Node
## Input devices: "kb1" (WASD side of the keyboard), "kb2" (arrows side), "padN" (USB gamepad N).
## Each device drives one fighter. Any button on an unused device joins the game.

const KB1 := {
	"left": [KEY_A], "right": [KEY_D], "jump": [KEY_W, KEY_SPACE], "down": [KEY_S],
	"slap": [KEY_F], "burp": [KEY_E], "fart": [KEY_S, KEY_G], "scream": [KEY_Q],
}
const KB2 := {
	"left": [KEY_LEFT], "right": [KEY_RIGHT], "jump": [KEY_UP], "down": [KEY_DOWN],
	"slap": [KEY_COMMA, KEY_M, KEY_KP_1], "burp": [KEY_PERIOD, KEY_KP_2],
	"fart": [KEY_DOWN, KEY_KP_0], "scream": [KEY_SLASH, KEY_KP_3],
}
# SDL standard layout: A=Cross B=Circle X=Square Y=Triangle.
const PAD := {
	"jump": [JOY_BUTTON_A], "slap": [JOY_BUTTON_X], "fart": [JOY_BUTTON_B, JOY_BUTTON_DPAD_DOWN],
	"burp": [JOY_BUTTON_Y], "scream": [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER],
	"down": [JOY_BUTTON_DPAD_DOWN],
}
const BUTTONS := ["jump", "slap", "burp", "fart", "scream", "down"]

## Short labels for the on-screen control cards.
const HINTS := {
	"kb1": {"move": "A D", "jump": "W", "slap": "F", "burp": "E", "fart": "S", "scream": "Q"},
	"kb2": {"move": "← →", "jump": "↑", "slap": ",", "burp": ".", "fart": "↓", "scream": "/"},
	"pad": {"move": "Stick", "jump": "✕ A", "slap": "▢ X", "burp": "△ Y", "fart": "○ B", "scream": "L1 R1"},
}

var _raw_keys := {}  # physical keycode -> pressed, from events (works with physical_keycode for both KB sides)


func _input(e: InputEvent) -> void:
	if e is InputEventKey and not e.echo:
		var k: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		_raw_keys[k] = e.pressed


func _key(k: int) -> bool:
	return _raw_keys.get(k, false) or Input.is_physical_key_pressed(k)


func hint_set(device: String) -> Dictionary:
	if device.begins_with("pad"):
		return HINTS["pad"]
	return HINTS.get(device, HINTS["kb1"])


## Current held state of a device: {x: -1..1, jump, slap, burp, fart, scream, down: bool}
func read(device: String) -> Dictionary:
	var s := {"x": 0.0}
	if device == "kb1" or device == "kb2":
		var m: Dictionary = KB1 if device == "kb1" else KB2
		for b in BUTTONS:
			s[b] = false
			for k in m[b]:
				if _key(k):
					s[b] = true
		var x := 0.0
		for k in m["left"]:
			if _key(k):
				x -= 1.0
		for k in m["right"]:
			if _key(k):
				x += 1.0
		s["x"] = clampf(x, -1.0, 1.0)
	elif device.begins_with("pad"):
		var id := int(device.substr(3))
		for b in BUTTONS:
			s[b] = false
			for btn in PAD[b]:
				if Input.is_joy_button_pressed(id, btn):
					s[b] = true
		var x := Input.get_joy_axis(id, JOY_AXIS_LEFT_X)
		if absf(x) < 0.3:
			x = 0.0
		if Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_LEFT):
			x = -1.0
		if Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_RIGHT):
			x = 1.0
		s["x"] = x
		# triggers also scream (kids press everything)
		if Input.get_joy_axis(id, JOY_AXIS_TRIGGER_LEFT) > 0.5 or Input.get_joy_axis(id, JOY_AXIS_TRIGGER_RIGHT) > 0.5:
			s["scream"] = true
	else:
		for b in BUTTONS:
			s[b] = false
	return s


## True if the device has any button/move held (used for join and idle detection).
func active(device: String) -> bool:
	var s := read(device)
	if absf(float(s["x"])) > 0.5:
		return true
	for b in BUTTONS:
		if s[b]:
			return true
	return false


func devices() -> Array[String]:
	var out: Array[String] = ["kb1", "kb2"]
	for id in Input.get_connected_joypads():
		out.append("pad%d" % id)
	return out


func label(device: String) -> String:
	match device:
		"kb1":
			return "Keyboard WASD"
		"kb2":
			return "Keyboard Arrows"
	if device.begins_with("pad"):
		return "Gamepad %d" % (int(device.substr(3)) + 1)
	return device
