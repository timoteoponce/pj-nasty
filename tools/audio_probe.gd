extends SceneTree
## Dev helper: waits for the synthesized voices/music and reports timing and loudness.
func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var sfx = load("res://src/autoload/sfx.gd").new()
	root.add_child.call_deferred(sfx)
	while not (sfx.voice_ready and sfx._songs.size() >= 3):
		await process_frame
		if Time.get_ticks_msec() - t0 > 60000:
			print("TIMEOUT")
			quit(1)
			return
	print("audio ready in %d ms" % (Time.get_ticks_msec() - t0))
	for k in ["w_BRO", "w_FAH", "a_FIGHT", "a_WINNER", "fart", "burp"]:
		var w: AudioStreamWAV = sfx.sounds[k][0]
		var d := w.data
		var peak := 0
		var sum := 0.0
		for i in range(0, d.size(), 2):
			var v: int = absi(d.decode_s16(i))
			peak = maxi(peak, v)
			sum += v * v
		print("%s len=%.2fs peak=%d rms=%d" % [k, d.size() / 2.0 / 22050.0, peak, int(sqrt(sum / (d.size() / 2)))])
	quit()
