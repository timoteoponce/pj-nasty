class_name Mats
## Material and mesh helpers for the 3D view (cached so hundreds of parts share a few resources).

static var _cache := {}
static var _meshes := {}


static func solid(c: Color, rough := 0.75, emit := 0.0, metal := 0.0) -> StandardMaterial3D:
	var key := "s%s|%s|%s|%s" % [c.to_html(), rough, emit, metal]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	_cache[key] = m
	return m


## Background version of a colour: muted and darker, so players and platforms stand out.
static func muted(c: Color) -> Color:
	var g := c.get_luminance()
	return c.lerp(Color(g, g, g), 0.35).darkened(0.28)


static func bg(c: Color, rough := 1.0, emit := 0.0, metal := 0.0) -> StandardMaterial3D:
	return solid(muted(c), rough, emit * 0.6, metal)


## Bold version of a colour for gameplay surfaces.
static func bold(c: Color) -> Color:
	return Color.from_hsv(c.h, minf(1.0, c.s * 1.2 + 0.05), clampf(c.v * 0.9, 0.0, 1.0))


static var _outline: StandardMaterial3D


## Cartoon ink outline (inverted hull) shared by everything that wants one.
static func outline_mat() -> StandardMaterial3D:
	if _outline == null:
		_outline = StandardMaterial3D.new()
		_outline.albedo_color = Icons.INK
		_outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_outline.cull_mode = BaseMaterial3D.CULL_FRONT
		_outline.grow = true
		_outline.grow_amount = 0.03
	return _outline


## Solid colour with a dark cartoon outline (for characters, hazards and gameplay things).
static func toon(c: Color, rough := 0.6, emit := 0.0) -> StandardMaterial3D:
	var key := "t%s|%s|%s" % [c.to_html(), rough, emit]
	if _cache.has(key):
		return _cache[key]
	var m := solid(c, rough, emit).duplicate() as StandardMaterial3D
	m.next_pass = outline_mat()
	_cache[key] = m
	return m


static func clear(c: Color, unshaded := false) -> StandardMaterial3D:
	var key := "c%s|%s" % [c.to_html(), unshaded]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.6
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cache[key] = m
	return m


## A fresh material the caller may animate (colour/alpha per frame).
static func own(c: Color, transparent := false, unshaded := false, outlined := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	if outlined:
		m.next_pass = outline_mat()
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


static func sphere(r := 0.5, hemi := false) -> SphereMesh:
	var key := "sp%s%s" % [r, hemi]
	if not _meshes.has(key):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * (1.0 if hemi else 2.0)
		m.is_hemisphere = hemi
		m.radial_segments = 24
		m.rings = 12
		_meshes[key] = m
	return _meshes[key]


static func box(size := Vector3.ONE) -> BoxMesh:
	var key := "bx%s" % size
	if not _meshes.has(key):
		var m := BoxMesh.new()
		m.size = size
		_meshes[key] = m
	return _meshes[key]


static func cyl(top := 0.5, bottom := 0.5, h := 1.0, seg := 20) -> CylinderMesh:
	var key := "cy%s|%s|%s|%s" % [top, bottom, h, seg]
	if not _meshes.has(key):
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = h
		m.radial_segments = seg
		m.rings = 1
		_meshes[key] = m
	return _meshes[key]


static func torus(inner: float, outer: float) -> TorusMesh:
	var key := "to%s|%s" % [inner, outer]
	if not _meshes.has(key):
		var m := TorusMesh.new()
		m.inner_radius = inner
		m.outer_radius = outer
		m.rings = 32
		m.ring_segments = 12
		_meshes[key] = m
	return _meshes[key]


static func mi(mesh: Mesh, mat: Material, parent: Node3D = null, pos := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.scale = scl
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parent:
		parent.add_child(m)
	return m


## Turns shadow casting on for a node and its mesh children (main shapes only: shadows cost draws).
static func shadows(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for c in n.get_children():
		shadows(c)


## Orients a unit-height (Y) mesh instance so it spans from a to b.
static func span(node: Node3D, a: Vector3, b: Vector3, thick := 1.0) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.0001:
		node.visible = false
		return
	node.visible = true
	var y := d / l
	var x := y.cross(Vector3(0, 0, 1))
	if x.length() < 0.01:
		x = y.cross(Vector3(1, 0, 0))
	x = x.normalized()
	var z := x.cross(y).normalized()
	node.transform = Transform3D(Basis(x * thick, y * l, z * thick), (a + b) * 0.5)


## Tiling grid texture for walls (bathroom tiles, kitchen tiles, wallpaper stripes).
static func grid_texture(base: Color, line: Color, cells := 8, stripes := false) -> ImageTexture:
	var key := "gt%s%s%s%s" % [base.to_html(), line.to_html(), cells, stripes]
	if _cache.has(key):
		return _cache[key]
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(base)
	var step := n / cells
	for i in n:
		for k in 3:
			if stripes:
				if (i / step) % 2 == 0:
					for y in n:
						img.set_pixel(i, y, base.lerp(line, 0.35))
			else:
				var p := (i / step) * step + k
				if p < n:
					img.set_pixel(p, i, line)
					img.set_pixel(i, p, line)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
