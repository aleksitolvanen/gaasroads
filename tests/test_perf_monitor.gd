# PerfMonitor must report how long a freeze really lasted. The engine caps the
# delta it hands to _process well below the length of a shader compile stall.
#
# Run:  godot --headless --audio-driver Dummy --path . -s tests/test_perf_monitor.gd
# Pass: "PERF MONITOR OK".
extends SceneTree

const STALL_MSEC := 700

var _frame := 0

func _process(_delta) -> bool:
	_frame += 1
	if _frame == 5:
		OS.delay_msec(STALL_MSEC)
	if _frame < 8:
		return false
	var spikes: Array = root.get_node("PerfMonitor")._spikes
	var longest := 0
	for line: String in spikes:
		longest = maxi(longest, line.get_slice("spike ", 1).to_int())
	if longest < STALL_MSEC:
		printerr("FAIL: a %d ms freeze was reported as %d ms" % [STALL_MSEC, longest])
		quit(1)
		return true
	print("PERF MONITOR OK: %d ms" % longest)
	return true
