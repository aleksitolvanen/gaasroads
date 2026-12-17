class_name LevelPaths
extends RefCounted

# Where a ship flies on a level wider than ten columns: along its road, and
# over each gap straight from the road's end to every road ahead that a jump
# from it can reach. Scenery that stands between the paths asks here how near
# they are.

# No world's jump carries further ahead or to the side than this, in metres
const _AHEAD := 80.0
const _ASIDE := 24.0
# The ways of a fork may begin this many rows apart
const _FORK_ROWS := 7

# For each row of the level, runway included, its paths from left to right:
# [left x, right x, height of the road]
var rows: Array[Array] = []
# The furthest any path goes to the left and to the right
var left := INF
var right := -INF

var _tile: float

# grid holds each row's tile heights in steps of step metres; its column
# first_col stands at x = 0, and a tile is tile metres long and wide
func _init(grid: Array[Array], first_col: int, tile: float, step: float):
	_tile = tile
	var roads: Array[Array] = []
	for heights in grid:
		var found := []
		var c := 0
		while c < heights.size():
			var from := c
			var top := 0
			while c < heights.size() and heights[c] > 0:
				top = maxi(top, heights[c])
				c += 1
			if top > 0:
				found.append([(from - first_col - 0.5) * tile, (c - 1 - first_col + 0.5) * tile, top * step])
			c += 1
		roads.append(found)
		rows.append(found.duplicate())
	for r in roads.size() - 1:
		for road: Array in roads[r]:
			if not _overlaps(road, roads[r + 1]):
				_add_jumps(roads, r, road)
	for row in rows:
		row.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for path: Array in row:
			left = minf(left, path[0])
			right = maxf(right, path[1])

func _overlaps(road: Array, others: Array) -> bool:
	for other: Array in others:
		if other[0] < road[1] and other[1] > road[0]:
			return true
	return false

# The paths over the gap behind row r, where road ends
func _add_jumps(roads: Array[Array], r: int, road: Array):
	var last := mini(r + int(_AHEAD / _tile), roads.size() - 1)
	var q := r + 2
	while q <= last:
		for next: Array in roads[q]:
			if _overlaps(next, roads[q - 1]) or absf(road[0] + road[1] - next[0] - next[1]) * 0.5 > _ASIDE:
				continue
			for m in range(r + 1, q):
				var t := float(m - r) / (q - r)
				rows[m].append([lerpf(road[0], next[0], t), lerpf(road[1], next[1], t), lerpf(road[2], next[2], t)])
			last = mini(last, q + _FORK_ROWS)
		q += 1

# The paths of the row at z. Before the first row and behind the last the ship
# flies straight on.
func at(z: float) -> Array:
	return rows[clampi(roundi(-z / _tile), 0, rows.size() - 1)]

# Metres from a point to the nearest path seen from above, or within if none
# is that near
func distance(x: float, z: float, within: float) -> float:
	var best := within
	var reach := int(within / _tile) + 1
	var here := roundi(-z / _tile)
	for r in range(here - reach, here + reach + 1):
		var dz := maxf(absf(-r * _tile - z) - _tile * 0.5, 0.0)
		if dz >= best:
			continue
		for path: Array in rows[clampi(r, 0, rows.size() - 1)]:
			var dx := maxf(maxf(path[0] - x, x - path[1]), 0.0)
			best = minf(best, sqrt(dx * dx + dz * dz))
	return best

# The lowest and the highest road among the paths nearer to a point than
# within
func heights(x: float, z: float, within: float) -> Vector2:
	var found := Vector2(INF, -INF)
	var reach := int(within / _tile) + 1
	var here := roundi(-z / _tile)
	for r in range(here - reach, here + reach + 1):
		var dz := maxf(absf(-r * _tile - z) - _tile * 0.5, 0.0)
		for path: Array in rows[clampi(r, 0, rows.size() - 1)]:
			var dx := maxf(maxf(path[0] - x, x - path[1]), 0.0)
			if dx * dx + dz * dz < within * within:
				found = Vector2(minf(found.x, path[2]), maxf(found.y, path[2]))
	return found

# The middle of all the paths between z - reach and z + reach
func middle(z: float, reach: float) -> float:
	var lo := INF
	var hi := -INF
	for r in range(roundi(-(z + reach) / _tile), roundi(-(z - reach) / _tile) + 1):
		for path: Array in rows[clampi(r, 0, rows.size() - 1)]:
			lo = minf(lo, path[0])
			hi = maxf(hi, path[1])
	return (lo + hi) * 0.5 if lo < hi else (left + right) * 0.5
