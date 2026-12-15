extends Node

# The full-screen button on phones, in two kinds:
#   "fullscreen": the browser can take the page full screen (Android Chrome,
#     iPad). The page goes full screen and the screen is locked sideways;
#     leaving full screen unlocks it.
#   "turn": the browser cannot (iPhone Safari offers a page neither full
#     screen nor a sideways lock; checked against WebKit bugs 206854 and
#     257695). The game's own picture is turned a quarter turn while the phone
#     is held upright, and touches are mapped back to match.
# The page script is injected from here so the web page itself needs no change.

signal changed

const POLL_SECONDS := 0.25

var mode := ""         # "", "fullscreen" or "turn"; empty where the button can do nothing
var on := false        # full screen, or the picture turned
var upright := false   # the phone is held upright, so turning can help
var standalone := false  # opened from the home screen, so no browser bars remain
var _poll := 0.0

# The page side. The turn swaps what the page reports as the window size so
# Godot sizes its picture sideways, then turns the canvas a quarter turn to
# fill the screen. It switches itself off when the phone is held sideways.
const PAGE_SCRIPT := """
(function(){
if (window.__gaasScreen) return;
var de = document.documentElement, cv = document.getElementById('canvas') || document.querySelector('canvas');
var wd = Object.getOwnPropertyDescriptor(window, 'innerWidth'), hd = Object.getOwnPropertyDescriptor(window, 'innerHeight');
var S = {turned: false};
S.canTurn = !!(wd && wd.get && hd && hd.get && cv);
function rw(){ return S.canTurn ? wd.get.call(window) : window.innerWidth; }
function rh(){ return S.canTurn ? hd.get.call(window) : window.innerHeight; }
var req = de.requestFullscreen || de.webkitRequestFullscreen;
var fsOn = function(){ return !!(document.fullscreenElement || document.webkitFullscreenElement); };
S.fsCan = !!(req && (document.fullscreenEnabled || document.webkitFullscreenEnabled));
S.coarse = window.matchMedia('(pointer: coarse)').matches;
S.standalone = !!(navigator.standalone || window.matchMedia('(display-mode: standalone)').matches);
S.upright = function(){ return rw() < rh(); };
S.fs = fsOn;
function apply(){
  if (S.turned && !S.upright()) S.turned = false;
  var st = cv.style;
  if (S.turned) {
    st.position = 'fixed'; st.left = '0'; st.top = '0'; st.transformOrigin = '0 0';
    st.transform = 'translate(' + rw() + 'px,0) rotate(90deg)';
  } else {
    st.position = ''; st.left = ''; st.top = ''; st.transformOrigin = ''; st.transform = '';
  }
}
if (S.canTurn) {
  Object.defineProperty(window, 'innerWidth', {configurable: true, get: function(){ return S.turned ? rh() : rw(); }});
  Object.defineProperty(window, 'innerHeight', {configurable: true, get: function(){ return S.turned ? rw() : rh(); }});
  window.addEventListener('resize', function(){ if (S.turned) apply(); });
}
S.turn = function(on){
  if (!S.canTurn) return;
  S.turned = !!on && S.upright();
  apply();
  window.dispatchEvent(new Event('resize'));
};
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
document.addEventListener('fullscreenchange', function(){ if (!fsOn()) { try { screen.orientation.unlock(); } catch (e) {} } });
window.__gaasScreen = S;
})();
"""

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval(PAGE_SCRIPT)
	standalone = bool(JavaScriptBridge.eval("window.__gaasScreen.standalone"))
	_read()

func _process(delta: float):
	if not OS.has_feature("web"):
		return
	_poll += delta
	if _poll >= POLL_SECONDS:
		_poll = 0.0
		_read()

func _read():
	var s := "window.__gaasScreen"
	var m := ""
	var coarse := bool(JavaScriptBridge.eval(s + ".coarse"))
	if coarse and bool(JavaScriptBridge.eval(s + ".fsCan")):
		m = "fullscreen"
	elif coarse and bool(JavaScriptBridge.eval(s + ".canTurn")):
		m = "turn"
	var now_on := false
	if m == "fullscreen":
		now_on = bool(JavaScriptBridge.eval(s + ".fs()"))
	elif m == "turn":
		now_on = bool(JavaScriptBridge.eval(s + ".turned"))
	var up := false
	if m == "turn" and not now_on:
		up = bool(JavaScriptBridge.eval(s + ".upright()"))
	if m != mode or now_on != on or up != upright:
		mode = m
		on = now_on
		upright = up
		changed.emit()

# Only on a touch screen, and for the turn only while it can help: with the
# phone held upright, or to turn back
func button_shown() -> bool:
	if not GameState.touch_active or mode == "":
		return false
	return mode == "fullscreen" or on or upright

# The short words are for a bar too narrow for the long ones
func button_label(compact := false) -> String:
	if mode == "turn":
		return ("Turn" if compact else "Upright") if on else ("Turn" if compact else "Sideways")
	return ("Exit" if compact else "Windowed") if on else ("Full" if compact else "Fullscreen")

# One line for the player while the picture is turned: Safari's bars stay
func tip() -> String:
	if mode == "turn" and on and not standalone:
		return "Add this page to your Home Screen to hide the browser bars."
	return ""

func toggle():
	if not OS.has_feature("web"):
		return
	var s := "window.__gaasScreen"
	if mode == "fullscreen":
		JavaScriptBridge.eval(s + (".exit()" if on else ".enter()"))
	elif mode == "turn":
		JavaScriptBridge.eval(s + ".turn(" + ("false" if on else "true") + ")")
	_read()

func is_turned() -> bool:
	return mode == "turn" and on

# A touch position as the game sees it. While the picture is turned the page
# reports positions of the upright screen, scaled to the sideways picture.
func map_position(pos: Vector2) -> Vector2:
	if not is_turned():
		return pos
	var size := get_viewport().get_visible_rect().size
	return Vector2(pos.y / size.y * size.x, (1.0 - pos.x / size.x) * size.y)

func map_relative(rel: Vector2) -> Vector2:
	if not is_turned():
		return rel
	var size := get_viewport().get_visible_rect().size
	return Vector2(rel.y / size.y * size.x, -rel.x / size.x * size.y)

# Safe-area insets (left, top, right, bottom) of the upright screen as they
# fall on the turned picture: its left is the screen's top, its top the
# screen's right, its right the screen's bottom and its bottom the screen's left
func map_insets(v: Vector4) -> Vector4:
	if not is_turned():
		return v
	return Vector4(v.y, v.z, v.w, v.x)
