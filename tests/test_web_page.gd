# The lighter web page, from the task "make the GaasRoads web page light enough
# for phones": glow starts off on a touch screen and on a computer, and on the
# web a landing thud is spaced so repeated sample playback cannot pile up (Godot
# issue 116750). Both are read straight from the code that decides them.
#
# Run:  godot --headless --audio-driver Dummy --path . -s tests/test_web_page.gd
# Pass: "WEB PAGE OK", exit code 0.
extends SceneTree

var _failed := false

func _check(ok: bool, what: String):
	if not ok:
		_failed = true
		printerr("FAIL: " + what)

func _initialize():
	var gs = root.get_node("GameState")
	gs.start_on_device(true)
	_check(gs.touch_active and not gs.glow_enabled, "a touch screen starts in touch mode with glow off")
	gs.start_on_device(false)
	_check(not gs.touch_active and gs.glow_enabled, "a computer starts with glow on")

	var ship = load("res://Scripts/ship.gd").new()
	# A thud lasts 150 ms: one 100 ms behind another is heard as the same, one 300 ms behind is new
	_check(ship.land_sound_due(true, 10000), "the first landing thud on the web plays")
	_check(not ship.land_sound_due(true, 10100), "a thud 100 ms after another is dropped on the web")
	_check(ship.land_sound_due(true, 10300), "a thud 300 ms after the last played one plays on the web")
	# The computer's version keeps every thud
	for t in 5:
		_check(ship.land_sound_due(false, 20000 + t), "thud %d plays off the web" % t)
	ship.free()

	if _failed:
		quit(1)
	else:
		print("WEB PAGE OK")
		quit(0)
