class_name Platform
extends AnimatableBody2D
## Ground, blocks and floating platforms. Kinds: solid, oneway, ice, conveyor, moving, bouncy.

var kind := "solid"
var size := Vector2(100, 26)
var speed := 0.0
var to := Vector2.ZERO
var period := 4.0
var theme: Dictionary
var theme_name := ""
var base := Vector2.ZERO
var t := 0.0
var _seed := 0


func setup(spec: Dictionary, th: Dictionary, th_name: String) -> void:
	kind = spec["k"]
	var r: Rect2 = spec["r"]
	size = r.size
	base = r.position
	position = base
	speed = spec.get("speed", 0.0)
	if kind == "conveyor" and speed == 0.0:
		speed = 140.0 if int(r.position.x) % 2 == 0 else -140.0
	to = spec.get("to", Vector2.ZERO)
	period = spec.get("period", 4.0)
	theme = th
	theme_name = th_name
	_seed = int(r.position.x * 7 + r.position.y * 13)


func is_thin() -> bool:
	return size.y <= 32.0


func is_oneway() -> bool:
	return is_thin()


func _ready() -> void:
	sync_to_physics = kind == "moving"
	collision_layer = 2 if is_oneway() else 1
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	cs.shape = shape
	cs.position = size * 0.5
	cs.one_way_collision = is_oneway()
	cs.one_way_collision_margin = 12.0
	add_child(cs)
	z_index = 2


func top_rect() -> Rect2:
	return Rect2(global_position, size)


func _physics_process(delta: float) -> void:
	t += delta
	if kind == "moving":
		position = base + to * (0.5 - 0.5 * cos(t * TAU / period))
	queue_redraw()
