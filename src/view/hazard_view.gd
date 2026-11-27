class_name HazardView
extends Node3D
## 3D look for one Hazard (spikes/cactus, spinner, boxing glove, crusher, fan, trampoline,
## bumper, cannon, zapper). Goo pools are built by the stage; rain has no body of its own.

var h: Hazard
var stage: Stage3D
var parts := {}
var _mat_a: StandardMaterial3D
var _mat_b: StandardMaterial3D
var _wind: Array[MeshInstance3D] = []


func setup(hz: Hazard, st: Stage3D) -> void:
	h = hz
	stage = st
	var ink := Mats.toon(Icons.INK, 0.4)
	var white := Mats.toon(Color(1, 1, 1), 0.3)
	var s := h.spec
	match h.type:
		"spikes":
			var x0: float = s["x"]
			var w: float = s["w"]
			var y: float = s["y"]
			if stage.arena.theme_name == "desert":
				var green := Mats.toon(Color(0.40, 0.68, 0.38))
				var c := Stage3D.to3(Vector2(x0 + w * 0.5, y), 0.0)
				Mats.mi(Mats.cyl(0.26, 0.28, 1.2), green, self, c + Vector3(0, 0.6, 0))
				Mats.mi(Mats.sphere(0.26), green, self, c + Vector3(0, 1.2, 0))
				for sx in [-1.0, 1.0]:
					var arm := Mats.mi(Mats.cyl(0.13, 0.13, 0.5), green, self, c + Vector3(sx * 0.42, 0.75 + sx * 0.08, 0))
					Mats.mi(Mats.cyl(0.13, 0.13, 0.32), green, self, c + Vector3(sx * 0.27, 0.55 + sx * 0.08, 0)).rotation.z = PI * 0.5
					Mats.mi(Mats.sphere(0.13), green, self, arm.position + Vector3(0, 0.25, 0))
				for sx in [-0.1, 0.1]:
					Mats.mi(Mats.sphere(0.04), ink, self, c + Vector3(sx, 1.05, 0.25))
				for i in 14:
					var a := randf() * TAU
					var sp := Mats.mi(Mats.cyl(0.0, 0.015, 0.12, 4), Mats.toon(Color(1, 1, 0.85)), self, c + Vector3(cos(a) * 0.27, randf_range(0.2, 1.2), sin(a) * 0.27))
					sp.rotation = Vector3(sin(a) * 1.4, 0, -cos(a) * 1.4)
			else:
				var n := maxi(2, int(w / 28.0))
				var metal := Mats.toon(Color(0.82, 0.84, 0.9), 0.25, 0.0)
				for i in n:
					for zz in [-0.5, 0.0, 0.5]:
						var x := x0 + (i + 0.5) * w / n
						Mats.mi(Mats.cyl(0.0, 0.13, 0.42, 8), metal, self, Stage3D.to3(Vector2(x, y), zz) + Vector3(0, 0.21, 0))
		"spinner":
			var r: float = s.get("r", 42.0) * Stage3D.PX
			var rot := Node3D.new()
			add_child(rot)
			parts["rot"] = rot
			var metal := Mats.toon(Color(0.85, 0.86, 0.92), 0.3, 0.0)
			var disc := Mats.mi(Mats.cyl(r * 0.8, r * 0.8, 0.18, 24), metal, rot)
			disc.rotation.x = PI * 0.5
			for i in 10:
				var a := TAU * i / 10.0
				var tooth := Mats.mi(Mats.cyl(0.0, r * 0.22, r * 0.35, 4), metal, rot, Vector3(cos(a), sin(a), 0) * r * 0.9)
				tooth.rotation.z = a - PI * 0.5
			var hub := Mats.mi(Mats.cyl(r * 0.5, r * 0.5, 0.24, 20), Mats.toon(Color(0.95, 0.55, 0.4)), self)
			hub.rotation.x = PI * 0.5
			for sx in [-1.0, 1.0]:
				Mats.mi(Mats.sphere(r * 0.12), white, self, Vector3(sx * r * 0.2, r * 0.05, 0.13))
				Mats.mi(Mats.sphere(r * 0.07), ink, self, Vector3(sx * r * 0.2, r * 0.05, 0.19))
				var brow := Mats.mi(Mats.box(Vector3(r * 0.3, r * 0.07, 0.05)), ink, self, Vector3(sx * r * 0.22, r * 0.25, 0.14))
				brow.rotation.z = sx * -0.4
		"hammer":
			var rope := Mats.mi(Mats.cyl(0.03, 0.03, 1.0, 8), Mats.toon(Color(0.6, 0.5, 0.35)), self)
			parts["rope"] = rope
			var glove := Node3D.new()
			add_child(glove)
			parts["glove"] = glove
			var red := Mats.toon(Color(0.9, 0.3, 0.3), 0.35)
			Mats.mi(Mats.sphere(0.45), red, glove, Vector3(0, -0.1, 0), Vector3(1.0, 0.95, 0.9))
			Mats.mi(Mats.sphere(0.2), red, glove, Vector3(-0.38, 0.05, 0.1))
			Mats.mi(Mats.cyl(0.3, 0.3, 0.22), Mats.toon(Color(0.98, 0.98, 0.95)), glove, Vector3(0, 0.38, 0))
		"crusher":
			var w: float = s["w"] * Stage3D.PX
			var blk := Node3D.new()
			add_child(blk)
			parts["blk"] = blk
			Mats.mi(Mats.box(Vector3(w, 1.6, 1.8)), Mats.toon(Color(0.55, 0.55, 0.62), 0.5, 0.0), blk, Vector3(0, 0.8, 0))
			Mats.mi(Mats.box(Vector3(w + 0.06, 0.25, 1.86)), Mats.toon(Color(0.42, 0.42, 0.5)), blk, Vector3(0, 0.12, 0))
			for sx in [-1.0, 1.0]:
				Mats.mi(Mats.sphere(0.13), white, blk, Vector3(sx * 0.3, 0.95, 0.88))
				Mats.mi(Mats.sphere(0.07), ink, blk, Vector3(sx * 0.28, 0.93, 0.98))
				var brow := Mats.mi(Mats.box(Vector3(0.4, 0.08, 0.08)), ink, blk, Vector3(sx * 0.32, 1.2, 0.92))
				brow.rotation.z = sx * -0.35
			Mats.mi(Mats.box(Vector3(0.5, 0.07, 0.06)), ink, blk, Vector3(0, 0.55, 0.92))
			parts["chain"] = Mats.mi(Mats.cyl(0.07, 0.07, 1.0, 8), Mats.toon(Color(0.6, 0.6, 0.65), 0.3, 0.0), self)
		"fan":
			var x0: float = s["x"]
			var w: float = s["w"]
			var y: float = s["y"]
			var c := Stage3D.to3(Vector2(x0 + w * 0.5, y), 0.0)
			Mats.mi(Mats.box(Vector3(w * Stage3D.PX, 0.22, 1.6)), Mats.toon(Color(0.6, 0.62, 0.7), 0.4, 0.0), self, c + Vector3(0, 0.11, 0))
			for i in 5:
				Mats.mi(Mats.box(Vector3(0.04, 0.05, 1.5)), ink, self, c + Vector3((i - 2) * w * Stage3D.PX * 0.18, 0.23, 0))
			var wm := Mats.clear(Color(1, 1, 1, 0.45), true)
			for i in 10:
				var streak := Mats.mi(Mats.box(Vector3(0.04, 0.5, 0.04)), wm, self)
				_wind.append(streak)
			parts["c"] = c
		"bouncer":
			var x0: float = s["x"]
			var w: float = s["w"]
			var y: float = s["y"]
			var c := Stage3D.to3(Vector2(x0 + w * 0.5, y), 0.0)
			for sx in [-1.0, 1.0]:
				Mats.mi(Mats.cyl(0.04, 0.04, 0.2), ink, self, c + Vector3(sx * w * Stage3D.PX * 0.38, 0.1, 0))
			parts["pad"] = Mats.mi(Mats.cyl(w * Stage3D.PX * 0.5, w * Stage3D.PX * 0.5, 0.12, 24), Mats.toon(Color(0.35, 0.65, 0.95), 0.4), self, c + Vector3(0, 0.26, 0), Vector3(1, 1, 0.8))
			parts["c"] = c
		"bumper":
			var r: float = s["r"] * Stage3D.PX
			var b := Node3D.new()
			add_child(b)
			parts["b"] = b
			var outer := Mats.mi(Mats.cyl(r, r, 0.5, 24), Mats.toon(Color(0.95, 0.45, 0.5), 0.3), b)
			outer.rotation.x = PI * 0.5
			var inner := Mats.mi(Mats.cyl(r * 0.62, r * 0.62, 0.56, 24), Mats.toon(Color(0.98, 0.78, 0.4), 0.3, 0.3), b)
			inner.rotation.x = PI * 0.5
			var l := Label3D.new()
			l.text = "100"
			l.font = Icons.font()
			l.font_size = 64
			l.outline_size = 12
			l.pixel_size = 0.005
			l.position = Vector3(0, 0, 0.3)
			b.add_child(l)
		"cannon":
			var dir: float = s["dir"]
			var body := Node3D.new()
			add_child(body)
			parts["body"] = body
			var barrel := Mats.mi(Mats.cyl(0.2, 0.26, 1.0, 16), Mats.toon(Color(0.3, 0.3, 0.36), 0.35, 0.0), body, Vector3(dir * 0.25, 0.35, 0))
			barrel.rotation.z = -dir * (PI * 0.5 - 0.15)
			for zz in [-0.3, 0.3]:
				var wheel := Mats.mi(Mats.cyl(0.26, 0.26, 0.1, 16), Mats.toon(Color(0.55, 0.38, 0.25)), self, Vector3(-dir * 0.1, 0.0, zz))
				wheel.rotation.x = PI * 0.5
		"zapper":
			var x: float = s["x"]
			var a := Stage3D.to3(Vector2(x, s["y0"]), 0.0)
			var b := Stage3D.to3(Vector2(x, s["y1"]), 0.0)
			for p in [a, b]:
				Mats.mi(Mats.box(Vector3(0.44, 0.28, 0.9)), Mats.toon(Color(0.45, 0.45, 0.55), 0.4, 0.0), self, p)
				parts["lamp%d" % parts.size()] = Mats.mi(Mats.sphere(0.09), Mats.own(Color(0.3, 0.35, 0.4)), self, p + Vector3(0, 0, 0.46))
			_mat_a = Mats.own(Color(0.6, 0.95, 1.0, 0.9), true, true)
			var beam := Mats.mi(Mats.cyl(0.08, 0.08, 1.0, 8), _mat_a, self)
			Mats.span(beam, a + Vector3(0, -0.14, 0), b + Vector3(0, 0.14, 0))
			parts["beam"] = beam
			_mat_b = Mats.own(Color(0.6, 0.95, 1.0, 0.3), true, true)
			var glow := Mats.mi(Mats.cyl(0.22, 0.22, 1.0, 8), _mat_b, self)
			Mats.span(glow, a, b)
			parts["glow"] = glow


func _process(_delta: float) -> void:
	if not is_instance_valid(h):
		queue_free()
		return
	var t := h.t
	match h.type:
		"spinner":
			position = Stage3D.to3(h.global_position, 0.0)
			parts["rot"].rotation.z = -t * 9.0
		"hammer":
			var anchor := Stage3D.to3(h.global_position, 0.0)
			var head := Stage3D.to3(h.global_position + h._head, 0.0)
			Mats.span(parts["rope"], anchor, head)
			var g: Node3D = parts["glove"]
			g.position = head
			g.rotation.z = (head - anchor).angle_to(Vector3.DOWN) * signf(head.x - anchor.x)
		"crusher":
			var st := h.crusher_state()
			var s := h.spec
			var bh := 160.0
			var yb: float = lerpf(s["top"], s["bottom"] - bh, st[0]) + bh
			var shake := randf_range(-4, 4) if st[2] else 0.0
			var bottom := Stage3D.to3(Vector2(s["x"] + s["w"] * 0.5 + shake, yb), 0.0)
			parts["blk"].position = bottom
			Mats.span(parts["chain"], bottom + Vector3(0, 1.6, 0), Vector3(bottom.x, 12.0, 0))
		"fan":
			var s := h.spec
			var c: Vector3 = parts["c"]
			var hgt: float = s["h"] * Stage3D.PX
			var w: float = s["w"] * Stage3D.PX
			for i in _wind.size():
				var k := fmod(t * 1.1 + i * 0.137, 1.0)
				_wind[i].position = c + Vector3((fmod(i * 0.37, 1.0) - 0.5) * w * 0.9, 0.3 + k * hgt, (fmod(i * 0.61, 1.0) - 0.5) * 1.2)
				_wind[i].scale = Vector3(1, 1, 1) * (1.0 - k)
		"bouncer":
			var dip := h._pop * 0.14
			parts["pad"].position = parts["c"] + Vector3(0, 0.26 - dip, 0)
		"bumper":
			position = Stage3D.to3(h.global_position, 0.0)
			parts["b"].scale = Vector3.ONE * (1.0 + h._pop * 0.25)
		"cannon":
			position = Stage3D.to3(h.global_position, 0.0)
			var c := h.cyc()
			var recoil := (1.0 - c / 0.2) * 0.15 if c < 0.2 else 0.0
			var shake := randf_range(-0.02, 0.02) if c > 0.85 else 0.0
			parts["body"].position = Vector3(-h.spec["dir"] * recoil + shake, 0, 0)
		"zapper":
			var st := h.zapper_state()
			var on := st == 2 or (st == 1 and fmod(t, 0.16) < 0.08)
			parts["beam"].visible = on
			parts["glow"].visible = st == 2
			if st == 2:
				parts["beam"].scale.x = randf_range(0.6, 1.4)
