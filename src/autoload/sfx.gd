extends Node
## Every sound is synthesized at startup: farts, burps, slaps, boings, a tiny formant
## "voice" that says the scream words and announcer lines, and chiptune music. No asset files.

const RATE := 22050

var sounds := {}       # name -> Array[AudioStreamWAV] (variants)
var _pool: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _songs := {}
var _want_song := ""
var _thread: Thread
var voice_ready := false

# Scream words for fighters, and announcer lines.
const WORDS := {
	"BRO": [["b", 50], ["r", 70], ["o", 330]],
	"FAH": [["f", 130], ["a", 380]],
	"DUDE": [["d", 40], ["u", 340], ["d", 60]],
	"BURP": [["b", 40], ["R", 300], ["p", 60]],
	"YO": [["y", 70], ["o", 330]],
	"HEY": [["h", 80], ["e", 200], ["i", 140]],
	"WHAT": [["w", 70], ["U", 230], ["t", 60]],
	"NOPE": [["n", 80], ["o", 240], ["p", 60]],
	"OOF": [["u", 280], ["f", 140]],
	"BLEH": [["b", 40], ["l", 60], ["e", 300]],
	"WOW": [["w", 80], ["a", 170], ["u", 170]],
	"YIKES": [["y", 60], ["a", 140], ["i", 100], ["k", 50], ["s", 130]],
	"BOOGER": [["b", 40], ["u", 160], ["g", 40], ["R", 220]],
	"POOP": [["p", 50], ["u", 280], ["p", 60]],
}
const ANNOUNCER := {
	"READY": [["r", 90], ["e", 170], ["d", 40], ["i", 300]],
	"FIGHT": [["f", 150], ["a", 230], ["i", 160], ["t", 80]],
	"FINISHED": [["f", 110], ["i", 90], ["n", 70], ["i", 90], ["S", 170], ["t", 60]],
	"WINNER": [["w", 90], ["i", 140], ["n", 90], ["R", 360]],
	"SCHOOLED": [["s", 130], ["k", 50], ["u", 260], ["l", 120], ["d", 60]],
	"HURRY UP": [["h", 70], ["R", 170], ["i", 110], ["_", 40], ["U", 150], ["p", 70]],
	"OOPS": [["u", 280], ["p", 50], ["s", 160]],
	"GO": [["g", 40], ["o", 420]],
	"YAY": [["y", 80], ["a", 200], ["i", 240]],
}

# Formants F1, F2, F3 and voicing for each phoneme.
const PH := {
	"a": [750, 1150, 2600], "A": [700, 1700, 2600], "e": [550, 1850, 2550], "i": [290, 2250, 2900],
	"o": [480, 900, 2400], "u": [320, 850, 2250], "U": [620, 1200, 2550], "R": [470, 1350, 1700],
	"r": [450, 1200, 1600], "l": [360, 1000, 2500], "w": [300, 700, 2200], "y": [280, 2200, 2900],
	"n": [280, 1100, 2300], "m": [280, 1000, 2200],
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "SFX", "Voice"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), -13.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Voice"), 1.0)
	for i in 24:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	_make_sounds()
	_thread = Thread.new()
	_thread.start(_background_work)


func _exit_tree() -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()


func play(sname: String, pitch := 1.0, vol_db := 0.0, bus := "SFX") -> void:
	if not sounds.has(sname):
		return
	var arr: Array = sounds[sname]
	for p in _pool:
		if not p.playing:
			p.stream = arr[randi() % arr.size()]
			p.pitch_scale = clampf(pitch, 0.25, 4.0)
			p.volume_db = vol_db
			p.bus = bus
			p.play()
			return


## A fighter shouting a word (pitch per character) or the announcer.
func say(word: String, pitch := 1.0, vol_db := 0.0) -> void:
	play("w_" + word, pitch, vol_db, "Voice")


func announce(word: String) -> void:
	play("a_" + word, 1.0, 2.0, "Voice")


func music(song: String) -> void:
	_want_song = song
	if _songs.has(song) and (_music.stream != _songs[song] or not _music.playing):
		_music.stream = _songs[song]
		_music.play()


func stop_music() -> void:
	_want_song = ""
	_music.stop()


# ------------------------------------------------------------------ helpers

static func _wav(s: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(s.size() * 2)
	for i in s.size():
		bytes.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = s.size()
	return w


func _add(sname: String, s: PackedFloat32Array) -> void:
	if not sounds.has(sname):
		sounds[sname] = []
	sounds[sname].append(_wav(s))


static func _env(i: int, n: int, attack := 0.005, decay := 3.0) -> float:
	var t := float(i) / RATE
	return minf(1.0, t / attack) * exp(-decay * float(i) / n)


## Tone sweep. kind: 0 square, 1 triangle, 2 noise, 3 sine, 4 saw
static func _tone(dur: float, f0: float, f1: float, kind := 0, vol := 0.5, decay := 4.0) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var nz := 0.0
	for i in n:
		var t := float(i) / n
		var f := lerpf(f0, f1, t)
		ph += f / RATE
		var v := 0.0
		match kind:
			0: v = 1.0 if fposmod(ph, 1.0) < 0.5 else -1.0
			1: v = 4.0 * absf(fposmod(ph, 1.0) - 0.5) - 1.0
			2:
				if i % maxi(1, int(RATE / maxf(f * 2.0, 1.0))) == 0:
					nz = randf_range(-1, 1)
				v = nz
			3: v = sin(ph * TAU)
			4: v = 2.0 * fposmod(ph, 1.0) - 1.0
		out[i] = v * vol * minf(1.0, i / (RATE * 0.004)) * exp(-decay * t)
	return out


static func _mix(a: PackedFloat32Array, b: PackedFloat32Array, offset := 0) -> PackedFloat32Array:
	var out := a.duplicate()
	if b.size() + offset > out.size():
		out.resize(b.size() + offset)
	for i in b.size():
		out[i + offset] += b[i]
	return out


static func _seq(parts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for p in parts:
		out.append_array(p)
	return out


# ------------------------------------------------------------------ effects

## Farts: a buzzy low pulse wave whose pitch wobbles, with sputtering amplitude.
static func _fart(dur: float, f0: float, wob: float, sputter: float, vol := 0.7) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var lp := 0.0
	var wob_ph := randf() * TAU
	for i in n:
		var t := float(i) / n
		var f := f0 * (1.0 + wob * sin(wob_ph + t * 38.0 + sin(t * 11.0) * 2.0)) * lerpf(1.1, 0.75, t)
		f *= 1.0 + randf_range(-0.12, 0.12)
		ph += f / RATE
		var p := fposmod(ph, 1.0)
		var v := (1.0 if p < 0.22 else -0.35) + randf_range(-0.35, 0.35)
		lp += (v - lp) * 0.28
		var amp := 1.0 - sputter * (0.5 + 0.5 * sin(t * 70.0 + sin(t * 23.0) * 3.0))
		var env := minf(1.0, t * 25.0) * minf(1.0, (1.0 - t) * 6.0)
		out[i] = tanh(lp * 2.2) * amp * env * vol
	return out


static func _burp(dur: float, vol := 0.6) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var y1 := 0.0
	var y2 := 0.0
	var rattle_ph := 0.0
	for i in n:
		var t := float(i) / n
		# a rattly, bubbly "BUUURP": low pulse that flutters, through an "ur" resonance
		var f0 := lerpf(118.0, 82.0, t) * (1.0 + 0.04 * sin(t * 40.0))
		ph += f0 / RATE
		rattle_ph += lerpf(28.0, 18.0, t) / RATE
		var pulse := 1.0 if fposmod(ph, 1.0) < 0.22 else -0.28
		var flutter := 0.55 + 0.45 * sin(rattle_ph * TAU) + randf_range(-0.12, 0.12)
		var src := pulse * flutter
		var fc := lerpf(560.0, 430.0, t)
		var r := exp(-PI * 160.0 / RATE)
		var b1 := 2.0 * r * cos(TAU * fc / RATE)
		var y := (1.0 - r) * src + b1 * y1 - r * r * y2
		y2 = y1
		y1 = y
		var env := minf(1.0, t * 30.0) * minf(1.0, (1.0 - t) * 5.0)
		out[i] = tanh(y * 6.0 + src * 0.12) * env * vol
	return out


static func _slap(vol := 0.8, size := 1.0) -> PackedFloat32Array:
	var crack := _tone(0.09 * size, 3000, 900, 2, vol, 14)
	var body := _tone(0.12 * size, 260 / size, 90 / size, 3, vol * 0.8, 9)
	return _mix(crack, body)


func _make_sounds() -> void:
	for i in 5:
		_add("fart", _fart(randf_range(0.35, 0.7), randf_range(70, 120), randf_range(0.15, 0.35), randf_range(0.2, 0.7)))
	for i in 3:
		_add("bigfart", _fart(randf_range(1.0, 1.4), randf_range(48, 65), 0.4, 0.5, 0.85))
	for i in 2:
		_add("toot", _fart(randf_range(0.12, 0.2), randf_range(180, 260), 0.1, 0.1, 0.5))
	for i in 3:
		_add("burp", _burp(randf_range(0.5, 0.75)))
	_add("bigburp", _burp(1.2, 0.75))
	for i in 3:
		_add("slap", _slap(0.8, randf_range(0.9, 1.1)))
	_add("bigslap", _mix(_slap(0.9, 1.6), _tone(0.4, 120, 40, 3, 0.7, 5)))
	_add("whoosh", _tone(0.18, 500, 1800, 2, 0.18, 4))
	_add("jump", _tone(0.16, 300, 700, 1, 0.3, 3))
	_add("jump2", _tone(0.18, 500, 1100, 1, 0.28, 3))
	_add("land", _tone(0.12, 160, 60, 3, 0.45, 8))
	_add("boing", _seq([_tone(0.35, 180, 620, 3, 0.5, 2)]))
	for i in 3:
		var f := randf_range(500, 700)
		_add("hit", _mix(_tone(0.16, f, f * 0.4, 3, 0.55, 6), _tone(0.08, 2000, 500, 2, 0.25, 10)))
	_add("splat", _mix(_tone(0.25, 900, 150, 2, 0.5, 7), _tone(0.2, 200, 70, 3, 0.4, 8)))
	_add("poof", _mix(_tone(0.45, 1500, 200, 2, 0.45, 5), _tone(0.5, 900, 1800, 3, 0.2, 4)))
	_add("whee", _seq([_tone(0.9, 1400, 250, 3, 0.4, 0.8)]))   # slide whistle falling into a hole
	_add("splash", _mix(_tone(0.6, 2500, 300, 2, 0.5, 4), _tone(0.3, 180, 60, 3, 0.5, 6)))
	_add("sizzle", _tone(0.7, 6000, 4000, 2, 0.35, 2))
	_add("zap", _mix(_tone(0.3, 120, 110, 0, 0.3, 3), _tone(0.3, 3000, 2000, 2, 0.25, 3)))
	_add("clang", _mix(_tone(0.5, 880, 860, 1, 0.35, 5), _tone(0.5, 1320, 1290, 3, 0.25, 6)))
	_add("thud", _tone(0.25, 120, 40, 3, 0.7, 6))
	_add("boom", _mix(_tone(0.6, 400, 40, 2, 0.6, 4), _tone(0.5, 90, 30, 3, 0.7, 4)))
	_add("pop", _tone(0.12, 1200, 300, 3, 0.4, 6))
	_add("spawn", _seq([_tone(0.06, 523, 523, 1, 0.3, 2), _tone(0.06, 784, 784, 1, 0.3, 2), _tone(0.14, 1046, 1046, 1, 0.3, 3)]))
	_add("pickup", _seq([_tone(0.05, 784, 784, 0, 0.22, 2), _tone(0.05, 988, 988, 0, 0.22, 2), _tone(0.05, 1175, 1175, 0, 0.22, 2), _tone(0.16, 1568, 1568, 0, 0.22, 4)]))
	_add("heal", _seq([_tone(0.08, 660, 660, 3, 0.35, 2), _tone(0.08, 880, 880, 3, 0.35, 2), _tone(0.25, 1320, 1320, 3, 0.35, 3)]))
	_add("powerdown", _tone(0.35, 900, 300, 1, 0.25, 3))
	_add("join", _seq([_tone(0.07, 659, 659, 0, 0.25, 2), _tone(0.07, 880, 880, 0, 0.25, 2), _tone(0.2, 1318, 1318, 0, 0.25, 3)]))
	_add("tick", _tone(0.05, 1000, 1000, 0, 0.18, 6))
	_add("drum", _mix(_tone(0.15, 180, 50, 3, 0.6, 6), _tone(0.06, 3000, 1000, 2, 0.15, 10)))
	_add("fanfare", _seq([_tone(0.12, 523, 523, 0, 0.25, 1), _tone(0.12, 659, 659, 0, 0.25, 1), _tone(0.12, 784, 784, 0, 0.25, 1),
		_tone(0.24, 1046, 1046, 0, 0.25, 1), _tone(0.12, 784, 784, 0, 0.25, 1), _tone(0.6, 1046, 1046, 0, 0.25, 1.5)]))
	_add("sadtrombone", _seq([_tone(0.3, 392, 380, 4, 0.25, 1), _tone(0.3, 370, 360, 4, 0.25, 1), _tone(0.3, 349, 340, 4, 0.25, 1), _tone(0.9, 330, 300, 4, 0.25, 1.5)]))
	_add("ding", _mix(_tone(0.5, 1568, 1568, 3, 0.3, 4), _tone(0.5, 2093, 2093, 3, 0.15, 5)))
	_add("blip", _tone(0.04, 1500, 1500, 0, 0.12, 6))
	_add("honk", _mix(_tone(0.3, 300, 280, 4, 0.35, 2), _tone(0.3, 450, 420, 0, 0.2, 2)))
	_add("quack", _mix(_tone(0.18, 900, 500, 4, 0.3, 3), _tone(0.18, 600, 300, 2, 0.15, 4)))
	_add("squeak", _tone(0.15, 1800, 2600, 3, 0.3, 3))
	for i in 4:
		_add("step", _tone(0.05, randf_range(1300, 1900), randf_range(2200, 2800), 3, 0.25, 6))
	_add("skid", _mix(_tone(0.35, 2600, 1800, 2, 0.25, 3), _tone(0.35, 1400, 1100, 0, 0.08, 3)))
	_add("spin", _tone(0.4, 600, 2200, 3, 0.3, 1.5))          # slide whistle up
	_add("trip", _seq([_tone(0.35, 1800, 500, 3, 0.3, 1.0), _tone(0.2, 140, 50, 3, 0.6, 7)]))
	_add("squelch", _mix(_tone(0.3, 300, 120, 2, 0.4, 4), _tone(0.3, 220, 90, 1, 0.3, 4)))
	_add("hatpop", _seq([_tone(0.08, 400, 1600, 3, 0.4, 3), _tone(0.3, 1600, 2400, 3, 0.2, 3)]))
	_add("combo", _seq([_tone(0.06, 784, 784, 0, 0.25, 2), _tone(0.06, 1046, 1046, 0, 0.25, 2), _tone(0.06, 1318, 1318, 0, 0.25, 2), _tone(0.2, 1568, 1568, 0, 0.25, 3)]))


# ------------------------------------------------------------------ formant voice

## Synthesizes a word from [phoneme, ms] segments. Vowels and approximants are voiced and go through
## three resonators; f/s/S are hiss; h aspiration; b/d/g/p/t/k are bursts with a silence gap.
func _voice(segs: Array, f0: float, shout: float, rise: float) -> PackedFloat32Array:
	# expand segments into a per-sample parameter track
	var total := 0
	for s in segs:
		total += int(float(s[1]) / 1000.0 * RATE)
	var tail := int(0.05 * RATE)
	var n := total + tail
	var out := PackedFloat32Array()
	out.resize(n)
	var F := [500.0, 1500.0, 2500.0]
	var y1 := [0.0, 0.0, 0.0]
	var y2 := [0.0, 0.0, 0.0]
	var ph := 0.0
	var voice_amp := 0.0
	var hiss_lp := 0.0
	var hiss_prev := 0.0
	var idx := 0
	var pos := 0
	for si in segs.size():
		var p: String = segs[si][0]
		var seg_n := int(float(segs[si][1]) / 1000.0 * RATE)
		# find the next vowel formants for consonant transitions
		var tgt: Array = PH.get(p, [])
		if tgt.is_empty():
			for sj in range(si + 1, segs.size()):
				if PH.has(segs[sj][0]):
					tgt = PH[segs[sj][0]]
					break
			if tgt.is_empty():
				tgt = [500, 1500, 2500]
		var voiced := PH.has(p) or p in ["b", "d", "g"]
		var vamp := 1.0
		if p in ["n", "m", "l", "w", "y", "r"]:
			vamp = 0.55
		for i in seg_n:
			var t := float(i) / maxf(1.0, seg_n)
			var gt := float(pos) / total
			# formant glide
			for k in 3:
				F[k] = lerpf(F[k], float(tgt[k]), 0.004)
			var want_v := 0.0
			var hiss := 0.0
			var asp := 0.0
			match p:
				"b", "d", "g":
					want_v = 0.0 if t < 0.5 else 0.7
					if t > 0.45 and t < 0.75:
						asp = 0.35
					if p == "b":
						F[1] = lerpf(F[1], 800.0, 0.02)
					elif p == "d":
						F[1] = lerpf(F[1], 1700.0, 0.02)
				"p", "t", "k":
					if t > 0.55:
						hiss = 0.55 if p == "t" else 0.35
						asp = 0.4
				"f":
					hiss = 0.22
				"s":
					hiss = 0.5
				"S":
					hiss = 0.45
				"h":
					asp = 0.6
				"_":
					pass
				_:
					want_v = vamp
			voice_amp = lerpf(voice_amp, want_v, 0.01)
			# pitch: shouted words rise then fall
			var pitch := f0 * (1.0 + rise * sin(gt * PI) - 0.25 * gt) * (1.0 + 0.03 * sin(float(pos) / RATE * TAU * 5.5))
			ph += pitch / RATE
			var glot := (2.0 * fposmod(ph, 1.0) - 1.0)
			glot = glot - 0.6 * (2.0 * fposmod(ph + 0.5, 1.0) - 1.0) * 0.2
			var nz := randf_range(-1.0, 1.0)
			var src := glot * voice_amp + nz * asp
			var y := 0.0
			for k in 3:
				var bw := 90.0 + 40.0 * k
				var r := exp(-PI * bw / RATE)
				var b1 := 2.0 * r * cos(TAU * float(F[k]) / RATE)
				var yy: float = (1.0 - r) * src + b1 * float(y1[k]) - r * r * float(y2[k])
				y2[k] = y1[k]
				y1[k] = yy
				y += yy * [1.0, 0.6, 0.35][k]
			# hiss: s = high-passed noise, S/f = band-ish noise
			var h := 0.0
			if hiss > 0.0:
				if p == "s" or p == "t":
					h = (nz - hiss_prev) * 0.5
				elif p == "S":
					hiss_lp += (nz - hiss_lp) * 0.45
					h = hiss_lp - hiss_prev * 0.3
				else:
					hiss_lp += (nz - hiss_lp) * 0.6
					h = hiss_lp * 0.6
				hiss_prev = nz
			var v := y * 7.0 + h * hiss
			out[idx] = v
			idx += 1
			pos += 1
	# fade tail
	for i in tail:
		out[idx + i] = 0.0
	# normalise, then a little saturation so shouted words sound shouty without buzzing
	var peak := 0.0001
	for i in n:
		peak = maxf(peak, absf(out[i]))
	var drive := 1.0 + shout * 1.2
	for i in n:
		out[i] = tanh(out[i] / peak * drive) / tanh(drive) * 0.85
	var fade := int(0.012 * RATE)
	for i in mini(fade, total):
		out[total - 1 - i] *= float(i) / fade
	return out


# ------------------------------------------------------------------ music

static func _hz(m: float) -> float:
	return 440.0 * pow(2.0, (m - 69.0) / 12.0)


## Bouncy 8-bar loop: oom-pah bass, arpeggio and a pentatonic melody (seeded).
func _compose(bpm: float, roots: Array, seed_v: int, swing := 0.0) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var beat := 60.0 / bpm
	var step := beat / 2.0
	var bars := roots.size() * 2
	var n := int(bars * 4 * beat * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var penta := [0, 2, 4, 7, 9, 12, 14, 16]
	var melody := []
	var cur := 3
	for i in 8 * 2:
		cur = clampi(cur + rng.randi_range(-2, 2), 0, penta.size() - 1)
		melody.append(-1 if rng.randf() < 0.25 else cur)
	for bar in bars:
		var root: int = roots[bar % roots.size()]
		for s in 8:
			var t0 := (bar * 8 + s) * step + (swing * step if s % 2 == 1 else 0.0)
			var i0 := int(t0 * RATE)
			# bass oom-pah
			var bnote := root - 24 + (7 if s % 4 == 2 else 0)
			if s % 2 == 0:
				_put(out, i0, _tone(step * 0.9, _hz(bnote), _hz(bnote), 1, 0.32, 3))
			# drums
			if s % 4 == 0:
				_put(out, i0, _tone(0.12, 150, 45, 3, 0.55, 6))
			elif s % 4 == 2:
				_put(out, i0, _tone(0.08, 4000, 2000, 2, 0.18, 9))
			else:
				_put(out, i0, _tone(0.03, 8000, 8000, 2, 0.06, 10))
			# arpeggio
			var chord := [0, 4, 7, 12]
			var an: int = root + chord[(s + bar) % 4]
			_put(out, i0, _tone(step * 0.5, _hz(an), _hz(an), 0, 0.06, 5))
			# melody
			var m: int = melody[(bar % 2) * 8 + s]
			if m >= 0:
				var mn: int = root + 12 + penta[m]
				_put(out, i0, _tone(step * 0.85, _hz(mn), _hz(mn), 0, 0.1, 2.5))
	for i in n:
		out[i] = tanh(out[i] * 1.2) * 0.8
	return _wav(out, true)


static func _put(out: PackedFloat32Array, at: int, s: PackedFloat32Array) -> void:
	for i in s.size():
		var j := at + i
		if j >= out.size():
			return
		out[j] += s[i]


func _background_work() -> void:
	var v := {}
	for w in WORDS:
		v["w_" + w] = _wav(_voice(WORDS[w], 210.0, 0.8, 0.35))
	for w in ANNOUNCER:
		v["a_" + w] = _wav(_voice(ANNOUNCER[w], 120.0, 0.6, 0.25))
	call_deferred("_voices_ready", v)
	var fight := _compose(138, [60, 65, 67, 60], 7, 0.12)
	call_deferred("_song_ready", "fight", fight)
	var fight2 := _compose(150, [57, 53, 55, 52], 21, 0.0)
	call_deferred("_song_ready", "fight2", fight2)
	var fight3 := _compose(126, [62, 67, 69, 62], 5, 0.2)
	call_deferred("_song_ready", "fight3", fight3)


func _voices_ready(v: Dictionary) -> void:
	for k in v:
		sounds[k] = [v[k]]
	voice_ready = true


func _song_ready(sname: String, stream: AudioStreamWAV) -> void:
	_songs[sname] = stream
	if _want_song == sname:
		music(sname)
