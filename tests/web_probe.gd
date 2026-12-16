extends Node

# Added as an autoload only to the throwaway copy that test_web_touch.py exports:
# tells the page what the game sees, in points of the picture.

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(_delta):
	if not OS.has_feature("web"):
		return
	var d: float = TouchControls.dots()
	var rect := func(r: Rect2) -> Array: return [r.position.x / d, r.position.y / d, r.size.x / d, r.size.y / d]
	var held := []
	for action in ["ui_left", "ui_right", "ui_up", "ui_down", "ui_accept"]:
		if Input.is_action_pressed(action):
			held.append(action.trim_prefix("ui_"))
	var scene := get_tree().current_scene
	var size := get_viewport().get_visible_rect().size / d
	var insets: Vector4 = TouchControls.insets
	var out := {
		"scene": scene.name if scene else &"", "size": [size.x, size.y], "held": held,
		"paused": get_tree().paused, "turned": ScreenMode.turned, "full": ScreenMode.on,
		"stick": [TouchControls._origin.x / d, TouchControls._origin.y / d],
		"insets": [insets.x, insets.y, insets.z, insets.w],
	}
	if scene and scene.name == "MainMenu":
		out["controls"] = scene._controls != null
		out["sel"] = scene._sel
		out["rows"] = scene._sub_labels.map(func(label): return label.text)
		out["names"] = scene._name_bands.map(rect)
		out["cells"] = scene._cells.map(rect)
		out["screen_button"] = rect.call(Rect2(scene._buttons["screen"].position, scene._buttons["screen"].size)) if scene._buttons["screen"].visible else []
	elif scene:
		out["ready"] = scene.get("_level_ready") == true
		out["seed"] = GameState.gen_params.get("seed", -1)
		out["track"] = GameState.generated_content
	JavaScriptBridge.eval("window.gaasProbe = %s" % JSON.stringify(out))
