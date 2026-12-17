# Medal times, from the approved medal plan the owner chose "gold at your pace"
# in, and their ask to put their current times on the medals and give the levels
# without one something too: a level's par (the owner's best time) x 1.06 gold,
# 1.2 silver and 1.5 bronze, rounded up to 0.1 s; a level without a par takes its
# quickest run x the pace 1.04. A best time slower than bronze, or none, earns
# nothing.
#
# Run:  godot --headless --path . -s tests/test_medals.gd
# Pass: "MEDALS OK", exit code 0.
extends SceneTree

const GameStateScript := preload("res://Scripts/game_state.gd")
# The Grid's Bootstrap, finished by the owner in 0:19.61, and Overclock, which
# they had not finished, as GROUPS lists them, with their targets worked out by hand
const BOOTSTRAP := {"id": "bootstrap", "name": "Bootstrap", "quickest": 19.62, "par": 19.61}
const BOOTSTRAP_TARGETS := [20.8, 23.6, 29.5]  # gold, silver, bronze
const OVERCLOCK := {"id": "overclock", "name": "Overclock", "quickest": 60.42}
const OVERCLOCK_TARGETS := [66.7, 75.5, 94.3]
# Best time -> medal on Bootstrap, 0 gold to 2 bronze, -1 none. A time counts as the
# menu shows it, cut to hundredths: 20.809 reads 0:20.80, which is the gold target.
const EARNED := [[0.0, -1], [19.61, 0], [20.8, 0], [20.809, 0], [20.815, 1], [23.6, 1], [23.615, 2],
		[29.5, 2], [29.515, -1]]

func _initialize():
	var fails := 0
	for level in [[BOOTSTRAP, BOOTSTRAP_TARGETS], [OVERCLOCK, OVERCLOCK_TARGETS]]:
		var times: Array = GameStateScript.medal_times(GameStateScript.par_of(level[0]))
		for i in level[1].size():
			fails += _check(is_equal_approx(times[i], level[1][i]),
					"%s: target %d is %f, not %.1f" % [level[0]["name"], i, times[i], level[1][i]])
	var par: float = GameStateScript.par_of(BOOTSTRAP)
	for case in EARNED:
		var got: int = GameStateScript.medal_for(case[0], par)
		fails += _check(got == case[1], "%.3f s earns %d, not %d" % [case[0], got, case[1]])
	print("MEDALS %s" % ("OK" if fails == 0 else "FAIL (%d checks)" % fails))
	quit(0 if fails == 0 else 1)

func _check(cond: bool, what: String) -> int:
	if cond:
		return 0
	printerr("FAIL: " + what)
	return 1
