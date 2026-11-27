extends SceneTree
## Prints connected game controllers (./build.sh pads).
func _initialize() -> void:
	await process_frame
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		print("  (none found - plug in a USB controller)")
	for id in pads:
		print("  Gamepad %d: %s" % [id + 1, Input.get_joy_name(id)])
	quit()
