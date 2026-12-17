# Medal times, from the approved medal plan the owner chose "gold at your pace"
# in: each level's quickest run x the pace 1.22 x 1.06 gold, 1.2 silver and 1.5
# bronze, rounded up to 0.1 s; a best time slower than bronze, or none, earns
# nothing.
#
# Run:  godot --headless --path . -s tests/test_medals.gd
# Pass: "MEDALS OK", exit code 0.
extends SceneTree

const GameStateScript := preload("res://Scripts/game_state.gd")
# The Grid's Bootstrap: its quickest run, and the plan's table of its targets
const QUICKEST := 19.62
const TARGETS := [25.4, 28.8, 36.0]  # gold, silver, bronze
# Best time -> medal, 0 gold to 2 bronze, -1 none. A time counts as the menu shows
# it, cut to hundredths: 25.409 reads 0:25.40, which is the gold target.
const EARNED := [[0.0, -1], [19.62, 0], [25.4, 0], [25.409, 0], [25.415, 1], [28.8, 1], [28.815, 2],
		[36.0, 2], [36.015, -1]]

func _initialize():
	var fails := 0
	var times: Array = GameStateScript.medal_times(QUICKEST)
	for i in TARGETS.size():
		fails += _check(is_equal_approx(times[i], TARGETS[i]), "target %d is %f, not %.1f" % [i, times[i], TARGETS[i]])
	for case in EARNED:
		var got: int = GameStateScript.medal_for(case[0], QUICKEST)
		fails += _check(got == case[1], "%.3f s earns %d, not %d" % [case[0], got, case[1]])
	print("MEDALS %s" % ("OK" if fails == 0 else "FAIL (%d checks)" % fails))
	quit(0 if fails == 0 else 1)

func _check(cond: bool, what: String) -> int:
	if cond:
		return 0
	printerr("FAIL: " + what)
	return 1
