extends Node

# The picture on a phone or tablet, which is always sideways. While the page is
# held upright its own script (web/GaasRoads.page.js) draws the picture a quarter
# turn round; here touches and safe-area insets are mapped back to match.
# Also the full-screen button, where the browser offers full screen (Android,
# iPad): the page goes full screen and the screen is locked sideways.

signal changed

const POLL_SECONDS := 0.25

var can_full := false    # the browser can take the page full screen
var on := false          # it is full screen now
var turned := false      # the picture is drawn a quarter turn round
var standalone := false  # opened from the home screen, so no browser bars remain
var browser := false     # running as a web page; tests set it for the home-screen line
var _poll := 0.0

const PAGE_SCRIPT := """
(function(){
if (window.__gaasScreen) return;
var de = document.documentElement;
var req = de.requestFullscreen || de.webkitRequestFullscreen;
var S = {};
S.on = function(){ return !!(document.fullscreenElement || document.webkitFullscreenElement); };
S.can = !!(req && (document.fullscreenEnabled || document.webkitFullscreenEnabled)) && window.matchMedia('(pointer: coarse)').matches;
S.standalone = !!(navigator.standalone || window.matchMedia('(display-mode: standalone)').matches || window.matchMedia('(display-mode: fullscreen)').matches);
S.enter = function(){
  var p = req.call(de, {navigationUI: 'hide'});
  var lock = function(){ try { var l = screen.orientation.lock('landscape'); if (l && l.catch) l.catch(function(){}); } catch (e) {} };
  if (p && p.then) p.then(lock).catch(function(){}); else lock();
};
S.exit = function(){
  try { screen.orientation.unlock(); } catch (e) {}
  var x = document.exitFullscreen || document.webkitExitFullscreen;
  if (x) x.call(document);
};
document.addEventListener('fullscreenchange', function(){ if (!S.on()) { try { screen.orientation.unlock(); } catch (e) {} } });
window.__gaasScreen = S;
})();
"""

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	browser = OS.has_feature("web")
	if not browser:
		return
	JavaScriptBridge.eval(PAGE_SCRIPT)
	standalone = bool(JavaScriptBridge.eval("window.__gaasScreen.standalone"))
	can_full = bool(JavaScriptBridge.eval("window.__gaasScreen.can"))
	# At once when the phone turns, so no touch is read by the old picture
	get_viewport().size_changed.connect(_read)
	_read()

func _process(delta: float):
	if not OS.has_feature("web"):
		return
	_poll += delta
	if _poll >= POLL_SECONDS:
		_poll = 0.0
		_read()

func _read():
	var now_on := can_full and bool(JavaScriptBridge.eval("window.__gaasScreen.on()"))
	var now_turned := bool(JavaScriptBridge.eval("window.gaasPicture.turned()"))
	if now_on != on or now_turned != turned:
		on = now_on
		turned = now_turned
		changed.emit()

func button_shown() -> bool:
	return GameState.touch_active and can_full

# The short words are for a bar too narrow for the long ones
func button_label(compact := false) -> String:
	return ("Exit" if compact else "Windowed") if on else ("Full" if compact else "Fullscreen")

# One line for the player where only the home screen can hide the browser's bars
func tip() -> String:
	if browser and GameState.touch_active and not can_full and not standalone:
		return "Add to Home Screen to hide the browser bars."
	return ""

func toggle():
	if can_full:
		JavaScriptBridge.eval("window.__gaasScreen" + (".exit()" if on else ".enter()"))
		_read()

# A touch position as the game sees it. While the picture is turned the page
# reports positions of the upright screen, scaled to the sideways picture.
func map_position(pos: Vector2) -> Vector2:
	if not turned:
		return pos
	var size := get_viewport().get_visible_rect().size
	return Vector2(pos.y / size.y * size.x, (1.0 - pos.x / size.x) * size.y)

func map_relative(rel: Vector2) -> Vector2:
	if not turned:
		return rel
	var size := get_viewport().get_visible_rect().size
	return Vector2(rel.y / size.y * size.x, -rel.x / size.x * size.y)

# Safe-area insets (left, top, right, bottom) of the upright screen as they
# fall on the turned picture: its left is the screen's top, its top the
# screen's right, its right the screen's bottom and its bottom the screen's left
func map_insets(v: Vector4) -> Vector4:
	if not turned:
		return v
	return Vector4(v.y, v.z, v.w, v.x)
