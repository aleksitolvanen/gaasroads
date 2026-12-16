# Cockpit speed needle (GAAS-61 plan, "a working speed needle on the right
# dial"): lower left at speed 0, straight up at 15, lower right at 30. The user
# asked for it to stay inside the dial drawn in the cockpit picture, "the
# speedometer doesnt really match the shop image, it goes over it".
#
# Run:  godot --headless --audio-driver Dummy --path . -s tests/test_cockpit_needle.gd
# Pass: "COCKPIT NEEDLE OK", exit code 0.
extends SceneTree

# The right dial's face in the 1920 x 1080 cockpit picture: its center, then one
# radius to the right and one down (it leans back), and where its ticks end
const PICTURE := Vector2(1920, 1080)
const CENTER := Vector2(1095.4, 868.3)
const RIGHT := Vector2(42.9, 0.0)
const DOWN := Vector2(3.8, 35.2)
const TICKS_END := 0.86

var _fails := 0

func _check(cond: bool, what: String):
	if not cond:
		_fails += 1
		printerr("FAIL: " + what)

func _initialize():
	var tips := {0.0: Vector2(1073.3, 888.2), 15.0: Vector2(1092.4, 840.1), 30.0: Vector2(1121.8, 888.2)}
	for spd in tips:
		# The picture stretches with the window, so the needle must too
		for stretch in [Vector2.ONE, Vector2(2560.0 / 1920.0, 1.0), Vector2(0.6, 0.6)]:
			var want: Vector2 = tips[spd] * stretch
			var got := CockpitMeters.tip(spd, PICTURE * stretch)
			_check(got.distance_to(want) < 0.15, "speed %s in %s: tip %s, expected %s" % [spd, PICTURE * stretch, got, want])
	var face := Transform2D(RIGHT, DOWN, CENTER).affine_inverse()
	for i in range(-20, 141):
		var spd := i * 0.25
		var on_face: Vector2 = face * CockpitMeters.tip(spd, PICTURE)
		_check(on_face.length() < TICKS_END, "speed %s: the tip is at %.2f of the dial's radius" % [spd, on_face.length()])
	print("COCKPIT NEEDLE OK" if _fails == 0 else "COCKPIT NEEDLE FAILED")
	quit(1 if _fails else 0)
