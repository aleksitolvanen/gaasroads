class_name SceneryKit
extends RefCounted

# Builds one indexed mesh surface out of tubes, lathes, petals and boxes, for
# scenery that is drawn by flora.gdshader or hull.gdshader.
#
#   COLOR.rgb  paint            COLOR.a  glow mask (0 matte .. 1 lit)
#   UV         pattern coords   UV2.x    sway weight   UV2.y  pattern id
#
# A builder only has to point its normals outward: every face is wound to
# match them.

# The road's edges, for scenery that keeps its distance: ten tiles of 2 m,
# the first column centred on x = 0
const ROAD_LEFT := -1.0
const ROAD_RIGHT := 19.0

var xf := Transform3D.IDENTITY
var glow := 0.0
var pattern := 0.0
var sway := 0.0

var _p := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _i := PackedInt32Array()
var _head_from := 0

func _add(p: Vector3, n: Vector3, col: Color, uv: Vector2, w: float):
	_p.append(xf * p)
	_n.append((xf.basis * n).normalized())
	_c.append(Color(col.r, col.g, col.b, glow))
	_uv.append(uv)
	_uv2.append(Vector2(w, pattern))

# Godot's front faces wind clockwise: seen from the side the normals point
# to, a front face runs a, c, b
func _is_front(a: int, b: int, c: int) -> bool:
	return (_p[b] - _p[a]).cross(_p[c] - _p[a]).dot(_n[a] + _n[b] + _n[c]) >= 0.0

func _has_area(a: int, b: int, c: int) -> bool:
	return (_p[b] - _p[a]).cross(_p[c] - _p[a]).length_squared() > 1e-12

# Joins rows x cols vertices, laid down row by row from first, into quads.
# wrap joins each row's last vertex to its first. A pole is a row whose
# vertices all sit in one place: its quads are single triangles.
func _grid(first: int, rows: int, cols: int, wrap: bool, pole_first := false, pole_last := false):
	var span := cols if wrap else cols - 1
	# One surface turns one way, so its first face with any area decides
	var front := true
	for r in rows - 1:
		var a := first + r * cols
		var c := a + cols + 1
		if _has_area(a, a + 1, c):
			front = _is_front(a, a + 1, c)
			break
		if _has_area(a, c, a + cols):
			front = _is_front(a, c, a + cols)
			break
	for r in rows - 1:
		var upper := not (pole_first and r == 0)
		var lower := not (pole_last and r == rows - 2)
		var row := first + r * cols
		for k in span:
			var a := row + k
			var b := row + (k + 1) % cols
			var c := b + cols
			var d := a + cols
			if front:
				if upper:
					_i.append(a)
					_i.append(c)
					_i.append(b)
				if lower:
					_i.append(a)
					_i.append(d)
					_i.append(c)
			else:
				if upper:
					_i.append(a)
					_i.append(b)
					_i.append(c)
				if lower:
					_i.append(a)
					_i.append(c)
					_i.append(d)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3,
		ca: Color, cb: Color, cc: Color, cd: Color, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO, ud := Vector2.ZERO):
	var first := _p.size()
	_add(a, na, ca, ua, sway)
	_add(b, nb, cb, ub, sway)
	_add(d, nd, cd, ud, sway)
	_add(c, nc, cc, uc, sway)
	_grid(first, 2, 2, false)

# A flat-shaded quad
func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color):
	quad(a, b, c, d, n, n, n, n, col, col, col, col, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))

# A box of the given size centred on at's origin, flat shaded
func box(size: Vector3, at: Transform3D, col: Color):
	var keep := xf
	xf = xf * at
	var h := size * 0.5
	for axis in 3:
		for sgn in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = sgn
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var w := Vector3.ZERO
			w[(axis + 2) % 3] = 1.0
			var c := n * h
			var du := u * h
			var dw := w * h
			face(c - du - dw, c + du - dw, c + du + dw, c - du + dw, n, col)
	xf = keep

# A tapered box: the +Z end is scaled by taper (x, y) and moved by shift; flat
# shaded. Nose cones, fins, wedges.
func wedge(size: Vector3, at: Transform3D, col: Color, taper: Vector2, shift := Vector2.ZERO):
	var keep := xf
	xf = xf * at
	var h := size * 0.5
	var pts: Array[Vector3] = []
	for zi in 2:
		var sx := 1.0 if zi == 0 else taper.x
		var sy := 1.0 if zi == 0 else taper.y
		var z := -h.z if zi == 0 else h.z
		var o := Vector2.ZERO if zi == 0 else shift
		pts.append(Vector3(-h.x * sx + o.x, -h.y * sy + o.y, z))
		pts.append(Vector3(h.x * sx + o.x, -h.y * sy + o.y, z))
		pts.append(Vector3(h.x * sx + o.x, h.y * sy + o.y, z))
		pts.append(Vector3(-h.x * sx + o.x, h.y * sy + o.y, z))
	var centre := Vector3(shift.x * 0.5, shift.y * 0.5, 0.0)
	for f: Array in [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [3, 2, 6, 7], [0, 3, 7, 4], [1, 2, 6, 5]]:
		var a := pts[f[0]]
		var b := pts[f[1]]
		var c := pts[f[2]]
		var d := pts[f[3]]
		var n := (b - a).cross(c - a)
		if n.length_squared() < 1e-10:
			n = (c - a).cross(d - a)
		n = n.normalized()
		if n.dot((a + b + c + d) * 0.25 - centre) < 0.0:
			n = -n
		face(a, b, c, d, n, col)
	xf = keep

# A tube along a path, with one radius per path point. Colour runs from c0 at
# the first point to c1 at the last and the sway weight from sway0 to sway1,
# both by distance along the path. UV.x is that distance as 0..1, or the
# tube's radius there when radius_in_uv is set (flora.gdshader's stems).
func tube(path: PackedVector3Array, radii: PackedFloat32Array, sides: int, c0: Color, c1: Color, sway0 := 0.0, sway1 := 0.0, radius_in_uv := false):
	var n := path.size()
	var run := PackedFloat32Array()
	run.resize(n)
	for i in range(1, n):
		run[i] = run[i - 1] + path[i].distance_to(path[i - 1])
	var total := maxf(run[n - 1], 0.0001)
	var cs := PackedFloat32Array()
	var sn := PackedFloat32Array()
	for k in sides:
		cs.append(cos(TAU * k / sides))
		sn.append(sin(TAU * k / sides))
	var first := _p.size()
	var side := Vector3.ZERO
	for i in n:
		var t := (path[mini(i + 1, n - 1)] - path[maxi(i - 1, 0)]).normalized()
		if i == 0:
			side = t.cross(Vector3.FORWARD if absf(t.y) > 0.7 else Vector3.UP).normalized()
		else:
			# The cross-section is carried along the path, so the tube neither
			# twists nor pinches where the path turns over, as a hoop's does
			side = (side - t * side.dot(t)).normalized()
		var up := side.cross(t)
		var f := run[i] / total
		var col := c0.lerp(c1, f)
		var w := lerpf(sway0, sway1, f)
		var u := radii[i] if radius_in_uv else f
		for k in sides:
			var d := side * cs[k] + up * sn[k]
			_add(path[i] + d * radii[i], d, col, Vector2(u, float(k) / sides), w)
	_grid(first, n, sides, true)

# Turns a profile of (radius, height) points about the Y axis. cols has one
# colour per profile point. UV.x runs along the profile, UV.y around. squash
# scales x and z. flip turns the normals inward (the underside of a cap).
func lathe(profile: PackedVector2Array, sides: int, cols: Array, squash := Vector2.ONE, flip := false):
	var m := profile.size()
	var cs := PackedFloat32Array()
	var sn := PackedFloat32Array()
	for k in sides:
		cs.append(cos(TAU * k / sides))
		sn.append(sin(TAU * k / sides))
	var first := _p.size()
	for j in m:
		var pr := profile[j]
		var along := profile[mini(j + 1, m - 1)] - profile[maxi(j - 1, 0)]
		var n2 := Vector2(along.y, -along.x).normalized()
		if flip:
			n2 = -n2
		var col: Color = cols[j]
		var u := float(j) / (m - 1)
		# One more column than sides: the seam needs both ends of UV.y
		for k in sides + 1:
			var c := cs[k % sides]
			var s := sn[k % sides]
			_add(Vector3(pr.x * c * squash.x, pr.y, pr.x * s * squash.y), Vector3(n2.x * c, n2.y, n2.x * s), col, Vector2(u, float(k) / sides), sway)
	_grid(first, m, sides + 1, false, is_zero_approx(profile[0].x), is_zero_approx(profile[m - 1].x))

# A petal or leaf: a strip that leaves base along out, lifted by pitch and
# bending by curl (radians, positive curls up and in). Width follows a leaf
# outline, widest at fat (0..1 along). UV.x runs base to tip, UV.y across.
# sway0 and sway1 give the sway weight at base and tip; left out, the petal
# takes the kit's.
func petal(base: Vector3, out: Vector3, up: Vector3, length: float, width: float, pitch: float, curl: float, segs: int,
		c0: Color, c1: Color, fat := 0.45, cup := 0.18, sway0 := -1.0, sway1 := -1.0):
	out = out.normalized()
	up = up.normalized()
	var side := out.cross(up).normalized()
	var pos := base
	var ang := pitch
	var step := length / segs
	var first := _p.size()
	for i in segs + 1:
		var t := float(i) / segs
		var dir := out * cos(ang) + up * sin(ang)
		var nrm := (up * cos(ang) - out * sin(ang)).normalized()
		# Leaf outline: rises fast to the widest point, then narrows to a tip
		var w: float
		if i == segs:
			w = 0.0
		elif t < fat:
			w = (0.25 + 0.75 * sin(t / fat * PI * 0.5)) * width * 0.5
		else:
			w = maxf(cos((t - fat) / (1.0 - fat) * PI * 0.5), 0.0) * width * 0.5
		var col := c0.lerp(c1, t)
		var weight := lerpf(sway0, sway1, t) if sway0 >= 0.0 else sway
		_add(pos - side * w, nrm - side * cup * 2.0, col, Vector2(t, 0.0), weight)
		_add(pos - nrm * (cup * w), nrm, col, Vector2(t, 0.5), weight)
		_add(pos + side * w, nrm + side * cup * 2.0, col, Vector2(t, 1.0), weight)
		pos += dir * step
		ang += curl / segs
	_grid(first, segs + 1, 3, false, false, true)

# A flat ring or disc in the XZ plane (r0 = 0 gives a disc), facing +Y
func ring(r0: float, r1: float, sides: int, c0: Color, c1: Color, y := 0.0):
	var first := _p.size()
	for row in 2:
		var r := r0 if row == 0 else r1
		var col := c0 if row == 0 else c1
		for k in sides + 1:
			var a := TAU * (k % sides) / sides
			_add(Vector3(cos(a) * r, y, sin(a) * r), Vector3.UP, col, Vector2(row, float(k) / sides), sway)
	_grid(first, 2, sides + 1, false, is_zero_approx(r0))

# The mesh seen from above: the convex outline of its vertices as (x, z)
func outline() -> PackedVector2Array:
	var flat := PackedVector2Array()
	flat.resize(_p.size())
	for i in _p.size():
		flat[i] = Vector2(_p[i].x, _p[i].z)
	return Geometry2D.convex_hull(flat)

# What is added from here on is the plant's head
func start_head():
	_head_from = _p.size()

# How far the head and the leaves reach from the plant's axis, which is every
# part but the stalk, and the lowest and highest point of the head
func head_extent(stalk_pattern: float) -> Vector3:
	var reach := 0.0
	var low := INF
	var high := -INF
	for i in _p.size():
		if _uv2[i].y != stalk_pattern:
			reach = maxf(reach, Vector2(_p[i].x, _p[i].z).length())
		if i >= _head_from:
			low = minf(low, _p[i].y)
			high = maxf(high, _p[i].y)
	return Vector3(reach, low, high)

func commit(material: Material, mesh := ArrayMesh.new()) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _p
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _uv2
	arrays[Mesh.ARRAY_INDEX] = _i
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	return mesh
