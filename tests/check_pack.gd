# Fails when an exported .pck lists a path outside the game's own folders.
#   godot --headless --path . -s tests/check_pack.gd -- Builds/GaasRoads.pck
extends SceneTree

# The menu has one background, b; the pictures of any other only add to the download
const FOLDERS := [".godot/", "Backdrop/b_", "Levels/", "Scenes/", "Scripts/", "Sounds/"]
# The web page plays the song from its own file; in the pack the engine would decode it whole, about 250 MB on a phone
const KEPT_OUT := "pointless_return"
const ROOT_FILES := ["project.binary", "cockpit.png.import", "icon.svg", "icon.svg.import"]

func _init():
	var args := OS.get_cmdline_user_args()
	var paths := _pack_paths(args[0]) if args.size() == 1 else PackedStringArray()
	if paths.is_empty():
		printerr("PACK CHECK FAILED: no file list read from %s" % str(args))
		quit(1)
		return
	var stray := Array(paths).filter(func(p: String) -> bool:
		return not (p in ROOT_FILES or FOLDERS.any(func(f: String) -> bool: return p.begins_with(f))))
	for p in stray:
		printerr("outside the game's folders: %s" % p)
	for p in paths:
		if KEPT_OUT in p and p not in stray:
			printerr("the song is in the pack: %s" % p)
			stray.append(p)
	if stray.is_empty():
		print("PACK OK: %d files" % paths.size())
	else:
		printerr("PACK CHECK FAILED: %d of %d files" % [stray.size(), paths.size()])
	quit(0 if stray.is_empty() else 1)

# Godot has no API that lists one pack alone, so read its directory (format 3).
func _pack_paths(path: String) -> PackedStringArray:
	var paths := PackedStringArray()
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_buffer(4).get_string_from_ascii() != "GDPC" or file.get_32() != 3:
		return paths
	file.seek(32)  # past engine version, pack flags and file base
	file.seek(file.get_64())
	for i in file.get_32():
		paths.append(file.get_buffer(file.get_32()).get_string_from_utf8().trim_prefix("res://"))
		file.seek(file.get_position() + 36)  # offset, size, md5, flags
	return paths
