class_name Nav extends RefCounted
## How far every tile is from the cup, following lanes, jumps, ledges and pipes. Computer players read this.
const FAR := 9999.0
var hole: Hole
var cost: PackedFloat32Array = []

func _init(hh: Hole) -> void:
	hole = hh; var n := hh.w * hh.h; cost.resize(n); cost.fill(FAR); var back: Array = []; back.resize(n)
	for i in n: back[i] = []
	for y in hh.h:
		for x in hh.w:
			var i := y * hh.w + x
			if not _floor(x, y): continue
			var s := hh.g[i]; var c := _here(x, y, s)
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					if (dx == 0 and dy == 0) or not _floor(x + dx, y + dy): continue
					if dx != 0 and dy != 0 and not (_floor(x + dx, y) and _floor(x, y + dy)): continue
					var q := hh.g[(y + dy) * hh.w + x + dx]; var e := c * (1.414 if dx != 0 and dy != 0 else 1.0)
					if q >= Hole.LEDGE and q < Hole.JELLY and dx * Hole.DX[q - Hole.LEDGE] + dy * Hole.DY[q - Hole.LEDGE] < 0: continue
					if s >= Hole.LEDGE and s < Hole.JELLY and dx * Hole.DX[s - Hole.LEDGE] + dy * Hole.DY[s - Hole.LEDGE] < 0: continue
					if s >= Hole.BELT and s < Hole.BOOST: e *= 1.0 - 0.45 * (dx * Hole.DX[s - Hole.BELT] + dy * Hole.DY[s - Hole.BELT])
					if s >= Hole.SLOPE and s < Hole.BELT: e *= 1.0 - 0.3 * (dx * Hole.DX[s - Hole.SLOPE] + dy * Hole.DY[s - Hole.SLOPE])
					back[(y + dy) * hh.w + x + dx].append([i, e])
			if s >= Hole.RAMP and s < Hole.LEDGE: _jump(back, i, x, y, s - Hole.RAMP, 12, 1.6)
			if s == Hole.JELLY:
				for k in 4: _jump(back, i, x, y, k, 5, 1.4)
	for o in hh.takers:
		if o.kind == "loop" or not o.has_b: continue
		var a := _ix(o.a); var b := _ix(o.b); back[b].append([a, 2.0 if o.kind != "gey" else 3.0])
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				var j: int = a + dy * hh.w + dx
				if j >= 0 and j < n and o.kind == "gey": back[b].append([j, 3.0])
	var start := _ix(hh.cup); cost[start] = 0.0; var heap: Array = [[0.0, start]]
	while not heap.is_empty():
		var best := 0
		for k in range(1, heap.size()):
			if heap[k][0] < heap[best][0]: best = k
		var top: Array = heap[best]; heap[best] = heap[heap.size() - 1]; heap.pop_back(); var u: int = top[1]
		if top[0] > cost[u] + 0.001: continue
		for e in back[u]:
			var c: float = top[0] + e[1]
			if c < cost[e[0]] - 0.0001: cost[e[0]] = c; heap.append([c, e[0]])

func _ix(p: Vector2) -> int: return int(p.y / 16.0) * hole.w + int(p.x / 16.0)

func _floor(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= hole.w or y >= hole.h: return false
	var s := hole.g[y * hole.w + x]
	if s == Hole.VOID or s == Hole.WALL or s == Hole.BLOCK or s == Hole.WATER or s == Hole.LAVA or s == Hole.PIT or s >= Hole.POST: return false
	for o in hole.objs:
		if o.kind == "big" and Vector2(x * 16 + 8, y * 16 + 8).distance_to(o.a) < o.r + 4.0: return false
	return true

func _here(x: int, y: int, s: int) -> float:
	var c := 1.0
	if s == Hole.SAND: c = 1.8
	elif s == Hole.TAR: c = 2.4
	for k in 4:
		var q := hole.at((x + Hole.DX[k]) * 16.0 + 8.0, (y + Hole.DY[k]) * 16.0 + 8.0)
		if q == Hole.WATER or q == Hole.LAVA or q == Hole.PIT: c += 0.5
		elif q != Hole.FELT and not _floor(x + Hole.DX[k], y + Hole.DY[k]): c += 0.12
	return c

func _jump(back: Array, i: int, x: int, y: int, k: int, most: int, c: float) -> void:
	var gap := false
	for d in range(1, most):
		var tx: int = x + Hole.DX[k] * d; var ty: int = y + Hole.DY[k] * d
		if tx < 0 or ty < 0 or tx >= hole.w or ty >= hole.h or hole.g[ty * hole.w + tx] == Hole.WALL or hole.g[ty * hole.w + tx] == Hole.VOID: return
		if not _floor(tx, ty): gap = true
		elif gap: back[ty * hole.w + tx].append([i, c + d * 0.6]); return

## Pixels to go, roughly.
func dist(px: float, py: float) -> float:
	var x := int(px / 16.0); var y := int(py / 16.0); var m := FAR * 16.0
	for ty in range(maxi(0, y - 1), mini(hole.h, y + 2)):
		for tx in range(maxi(0, x - 1), mini(hole.w, x + 2)):
			var c := cost[ty * hole.w + tx]
			if c < FAR and _open(px, py, tx, ty): m = minf(m, c * 16.0 + Vector2(px - tx * 16.0 - 8.0, py - ty * 16.0 - 8.0).length())
	return m

func _open(px: float, py: float, tx: int, ty: int) -> bool: # no wall between here and that tile's centre
	var s := hole.at((px + tx * 16.0 + 8.0) * 0.5, (py + ty * 16.0 + 8.0) * 0.5); return s != Hole.WALL and s != Hole.BLOCK and s != Hole.MILL

## A sensible direction to face from here: straight at the cup when that is open, else down the lane.
func lead(px: float, py: float) -> float:
	var here := dist(px, py); var v := hole.cup - Vector2(px, py)
	if here < v.length() * 1.15 + 10.0:
		var clear := true; var n := int(v.length() / 8.0)
		for i in range(1, n): var q := Vector2(px, py) + v * (float(i) / n); if dist(q.x, q.y) > 9000.0: clear = false; break
		if clear: return v.angle()
	var best := -PI / 2.0; var bs := INF
	for i in 24:
		var a := TAU * i / 24.0; var s := 0.0
		for d: float in [18.0, 36.0]: var q := dist(px + cos(a) * d, py + sin(a) * d); s += 160.0 if q > 9000.0 else q - here
		if s < bs: bs = s; best = a
	return best
