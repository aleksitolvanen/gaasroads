class_name HullKit
extends RefCounted

# Lofts a ship hull out of point rings into ONE ArrayMesh of up to four
# surfaces, so a whole hull is a single MeshInstance3D instead of one
# instance per stock primitive:
#
#   PAINT  - lit body paint; vertex colours carry the livery
#   GLASS  - canopy
#   GLOW   - unshaded light bars
#   ENGINE - nozzle interiors, tinted by throttle from ship.gd
#
# Every face also belongs to a piece (see piece()); pieces() returns each one
# as its own mesh for the crash, when the hull has to fly apart.
#
# Nose points -Z, rear +Z, up +Y.

const PAINT := 0
const GLASS := 1
const GLOW := 2
const ENGINE := 3
const SURFACES := 4

const FLAT := -1   # every quad its own normal
const ROUND := -2  # smooth across the whole skin

var _piece := 0
var _piece_count := 1
var _group_base := 1
var _pos := PackedVector3Array()  # three per face
var _col := PackedColorArray()    # one per face
var _surface := PackedInt32Array()
var _owner := PackedInt32Array()  # piece id per face
var _group := PackedInt32Array()  # SurfaceTool smooth group per face
var _cut := PackedByteArray()     # 1 = exists only in the piece meshes

# Faces added from here on belong to piece id
func piece(id: int):
	_piece = id
	_piece_count = maxi(_piece_count, id + 1)

# a, b, c counter-clockwise seen from outside
func tri(surface: int, a: Vector3, b: Vector3, c: Vector3, col: Color, group := -1, cut_only := false):
	if (b - a).cross(c - a).length_squared() < 1e-12:
		return
	# Godot's front faces wind clockwise
	_pos.append(a)
	_pos.append(c)
	_pos.append(b)
	_col.append(col)
	_surface.append(surface)
	_owner.append(_piece)
	_group.append(group)
	_cut.append(1 if cut_only else 0)

func quad(surface: int, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, group := -1):
	tri(surface, a, b, c, col, group)
	tri(surface, a, c, d, col, group)

static func _centroid(ring: PackedVector3Array) -> Vector3:
	var s := Vector3.ZERO
	for p in ring:
		s += p
	return s / float(ring.size())

# Skins consecutive rings (same point count, closed loops). paint is a Color
# or a Callable(i: int, j: int) -> Color for the quad between rings i, i+1
# and columns j, j+1. smooth is FLAT, ROUND or an Array of per-column group
# ids (columns with equal ids blend). seg_pieces optionally names the piece
# of each ring-to-ring segment, for a skin that breaks apart in the crash.
func skin(surface: int, rings: Array, paint, smooth = FLAT, inward := false, seg_pieces: Array = []):
	var n: int = rings[0].size()
	var base := _group_base
	_group_base += 64
	var home := _piece
	for i in rings.size() - 1:
		if not seg_pieces.is_empty():
			piece(seg_pieces[i])
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		var mid := (_centroid(r0) + _centroid(r1)) * 0.5
		for j in n:
			var k := (j + 1) % n
			var a := r0[j]
			var b := r0[k]
			var c := r1[k]
			var d := r1[j]
			var center := (a + b + c + d) * 0.25
			var nrm := (b - a).cross(d - a) + (d - c).cross(b - c)
			var out := nrm.dot(center - mid) >= 0.0
			if inward:
				out = not out
			var col: Color = paint.call(i, j) if paint is Callable else paint
			var group := -1
			if smooth is Array:
				group = base + int(smooth[j])
			elif smooth == ROUND:
				group = base
			if out:
				quad(surface, a, b, c, d, col, group)
			else:
				quad(surface, a, d, c, b, col, group)
	_piece = home

# Closes a ring with a fan; outward is the direction the cap faces. cut_only
# caps exist only in the piece meshes: they close the hole a piece shows
# where it broke off, which the whole hull never shows.
func cap(surface: int, ring: PackedVector3Array, outward: Vector3, col: Color, cut_only := false):
	var c := _centroid(ring)
	var n := ring.size()
	for j in n:
		var a := ring[j]
		var b := ring[(j + 1) % n]
		if (a - c).cross(b - c).dot(outward) >= 0.0:
			tri(surface, c, a, b, col, -1, cut_only)
		else:
			tri(surface, c, b, a, col, -1, cut_only)

static func mirror(rings: Array) -> Array:
	var out: Array = []
	for r in rings:
		var m := PackedVector3Array()
		for p in r:
			m.append(Vector3(-p.x, p.y, p.z))
		out.append(m)
	return out

# Eight-point hull section at z: top deck, shoulders, chines, keel.
#   w/yc  chine half-width and height     ht/wt  deck height and half-width
#   hb/wb keel depth and half-width       sh     shoulder push-out 0..1
static func hull_ring(z: float, w: float, yc: float, ht: float, wt: float, hb: float, wb: float, sh := 0.55) -> PackedVector3Array:
	var ws := lerpf(wt, w, 0.5 + sh * 0.5)
	var ys := lerpf(yc, ht, 0.5 + sh * 0.3)
	return PackedVector3Array([
		Vector3(-wt, ht, z), Vector3(wt, ht, z),
		Vector3(ws, ys, z), Vector3(w, yc, z),
		Vector3(wb, -hb, z), Vector3(-wb, -hb, z),
		Vector3(-w, yc, z), Vector3(-ws, ys, z),
	])

# Ellipse of n points in the XY plane
static func oval_ring(center: Vector3, rx: float, ry: float, n := 10) -> PackedVector3Array:
	var r := PackedVector3Array()
	for j in n:
		var a := TAU * float(j) / float(n)
		r.append(center + Vector3(cos(a) * rx, sin(a) * ry, 0.0))
	return r

# Six-point bevelled wing section: le is the leading-edge point, the chord
# runs +Z, thick spreads along up (UP for wings, sideways for fins)
static func foil_ring(le: Vector3, chord: float, thick: float, up := Vector3.UP, crown := 0.35) -> PackedVector3Array:
	var h := up.normalized() * thick * 0.5
	var z := Vector3(0, 0, 1)
	return PackedVector3Array([
		le,
		le + z * chord * crown + h,
		le + z * chord * 0.78 + h * 0.8,
		le + z * chord,
		le + z * chord * 0.78 - h * 0.8,
		le + z * chord * crown - h,
	])

# Straight four-sided bar from a to b (light strips)
func bar(surface: int, a: Vector3, b: Vector3, width: float, height: float, col: Color, side := Vector3.RIGHT):
	var axis := (b - a).normalized()
	var s := (side - axis * side.dot(axis)).normalized() * width * 0.5
	var u := axis.cross(s).normalized() * height * 0.5
	var r0 := PackedVector3Array([a - s - u, a + s - u, a + s + u, a - s + u])
	var r1 := PackedVector3Array([b - s - u, b + s - u, b + s + u, b - s + u])
	skin(surface, [r0, r1], col, FLAT)
	cap(surface, r0, -axis, col)
	cap(surface, r1, axis, col)

# Engine bell seen from behind: outer shroud in PAINT, glowing throat in
# ENGINE. center is the nozzle exit; the shroud runs forward (-Z) by length.
func nozzle(center: Vector3, r: float, length: float, shroud_col: Color, n := 12):
	var rim := r * 0.16
	var lip := oval_ring(center, r, r, n)
	var lip_in := oval_ring(center, r - rim, r - rim, n)
	var fore := oval_ring(center - Vector3(0, 0, length), r * 0.8, r * 0.8, n)
	var throat := oval_ring(center - Vector3(0, 0, length * 0.75), (r - rim) * 0.5, (r - rim) * 0.5, n)
	skin(PAINT, [fore, lip], shroud_col, ROUND)
	skin(PAINT, [lip, lip_in], shroud_col, FLAT)
	skin(ENGINE, [lip_in, throat], Color.WHITE, ROUND, true)
	cap(ENGINE, throat, Vector3(0, 0, 1), Color.WHITE)
	# Seen only once the nozzle has torn off the hull
	cap(PAINT, fore, Vector3(0, 0, -1), shroud_col, true)

# The whole hull as one mesh; materials is indexed by surface constant
func mesh(materials: Array) -> ArrayMesh:
	return _commit(-1, Vector3.ZERO, materials)

# Each piece as {mesh, at}: its own mesh, centred on the piece so it tumbles
# about itself, and where that centre sits in the hull
func pieces(materials: Array) -> Array:
	var out: Array = []
	for id in _piece_count:
		var sum := Vector3.ZERO
		var count := 0
		for f in _owner.size():
			if _owner[f] == id:
				sum += _pos[f * 3] + _pos[f * 3 + 1] + _pos[f * 3 + 2]
				count += 3
		if count == 0:
			continue
		var at := sum / float(count)
		out.append({"mesh": _commit(id, at, materials), "at": at})
	return out

# only < 0 builds the whole hull without the cut-only faces
func _commit(only: int, origin: Vector3, materials: Array) -> ArrayMesh:
	var result: ArrayMesh = null
	for surface in SURFACES:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var used := false
		for f in _surface.size():
			if _surface[f] != surface:
				continue
			if (only < 0 and _cut[f] == 1) or (only >= 0 and _owner[f] != only):
				continue
			used = true
			for v in 3:
				st.set_smooth_group(_group[f])
				st.set_color(_col[f])
				st.add_vertex(_pos[f * 3 + v] - origin)
		if not used:
			continue
		st.generate_normals()
		st.index()
		st.set_material(materials[surface])
		result = st.commit(result)
	return result
