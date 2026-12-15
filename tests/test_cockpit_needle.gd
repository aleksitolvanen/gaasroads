# Cockpit speed needle (GAAS-61 plan, "a working speed needle on the right
# dial"): lower left at speed 0, straight up at 15, lower right at 30.
#
# Run:  godot --headless --audio-driver Dummy --path . -s tests/test_cockpit_needle.gd
# Pass: "COCKPIT NEEDLE OK", exit code 0.
extends SceneTree

func _initialize():
	var size := Vector2(1428, 862)
	var c := Vector2(814, 703)
	var r := Vector2(30.5, 33.0)
	var fails := 0
	var cases := {0.0: Vector2(-1, 1) / sqrt(2.0), 15.0: Vector2(0, -1), 30.0: Vector2(1, 1) / sqrt(2.0)}
	for spd in cases:
		var want: Vector2 = c + cases[spd] * r
		var got := CockpitNeedle.tip(spd, size)
		if got.distance_to(want) > 0.01:
			fails += 1
			printerr("FAIL: speed %s tip %s, expected %s" % [spd, got, want])
	print("COCKPIT NEEDLE OK" if fails == 0 else "COCKPIT NEEDLE FAILED")
	quit(1 if fails else 0)
