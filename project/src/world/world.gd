class_name World extends Node2D
## The park: map data, what you can stand on, and the ground picture (one quad and a lookup shader).
const T := 16
static var IDS := ["meadow", "snack", "cove", "dino", "galaxy"]
enum { FREE, BLOCK, HOP, DOOR, MAT }
var w := 0
var h := 0
var walk: PackedByteArray
var hole_at: PackedByteArray
var reg: PackedByteArray
var info: Dictionary
var courses: Array = []
var holes: Array[Hole] = []
var pos: Array[Vector2i] = [] ## tile where each hole's top left corner is
var navs := {}
var taken := {} ## tiles people stand on
var mat: ShaderMaterial
var chunk := {} ## Vector2i -> props, already sorted by depth
const SH := """shader_type canvas_item;
uniform sampler2D map : filter_nearest; uniform sampler2D atlas : filter_nearest; uniform float frame = 0.0; uniform vec2 size; varying vec2 wp;
void vertex() { wp = VERTEX; }
vec4 pick(int v, ivec2 p) { int i = v & 1023; if (v >= 1024) i += int(frame); return texelFetch(atlas, ivec2(i % 32, i / 32) * 16 + p, 0); }
void fragment() {
	ivec2 q = ivec2(floor(wp)); ivec2 t = q / 16; if (wp.x < 0.0 || wp.y < 0.0 || wp.x >= size.x || wp.y >= size.y) { COLOR = vec4(0.05, 0.05, 0.09, 1.0); } else {
	ivec4 m = ivec4(texelFetch(map, t, 0) * 255.0 + 0.5); ivec2 p = q - t * 16; vec4 g = pick(m.r + m.g * 256, p); int d = m.b + m.a * 256; if (d > 0) { vec4 o = pick(d, p); g.rgb = mix(g.rgb, o.rgb, o.a); } COLOR = vec4(g.rgb, 1.0); }
}"""
func _init() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json")); w = int(info.w); h = int(info.h); var b := FileAccess.get_file_as_bytes("res://data/world.bin"); var n := w * h
	var im := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, b.slice(0, n * 4)); walk = b.slice(n * 4, n * 5); hole_at = b.slice(n * 5, n * 6); reg = b.slice(n * 6, n * 7)
	mat = ShaderMaterial.new(); var s := Shader.new(); s.code = SH; mat.shader = s; mat.set_shader_parameter("map", ImageTexture.create_from_image(im)); mat.set_shader_parameter("atlas", load("res://art/tiles.png")); mat.set_shader_parameter("size", Vector2(w * T, h * T)); material = mat
	for i in 5:
		var c := Hole.parse_course(FileAccess.get_file_as_string("res://data/courses/%s.txt" % IDS[i]), i); courses.append(c)
		for x: Hole in c.holes: var q: Array = info.holes[holes.size()]; pos.append(Vector2i(int(q[0]), int(q[1]))); holes.append(x)
	for p in info.props:
		var k := Vector2i(int(p[1]) >> 7, int(p[2]) >> 7)
		if not chunk.has(k): chunk[k] = []
		chunk[k].append(p)
var view := Rect2()
func look_at_rect(r: Rect2, clock: float) -> void:
	mat.set_shader_parameter("frame", float(int(clock * 6.0) % 4))
	if r != view: view = r; queue_redraw()
func _draw() -> void: draw_rect(view, Color.WHITE)
func nav(i: int) -> Nav:
	if not navs.has(i): navs[i] = Nav.new(holes[i])
	return navs[i]
func region(tx: int, ty: int) -> int: return reg[ty * w + tx] if tx >= 0 and ty >= 0 and tx < w and ty < h else 0
func hole_ix(tx: int, ty: int) -> int: return int(hole_at[ty * w + tx]) - 1 if tx >= 0 and ty >= 0 and tx < w and ty < h else -1
func surface(tx: int, ty: int) -> int: ## what a hole has at this world tile
	var i := hole_ix(tx, ty)
	if i < 0: return -1
	var p := pos[i]; return holes[i].g[(ty - p.y) * holes[i].w + tx - p.x]
## Can someone stand here?
func stand(tx: int, ty: int) -> bool:
	if tx < 0 or ty < 0 or tx >= w or ty >= h or taken.has(Vector2i(tx, ty)): return false
	var s := surface(tx, ty)
	if s >= 0:
		if s in [Hole.WALL, Hole.BLOCK, Hole.WATER, Hole.LAVA, Hole.PIT] or s >= Hole.SQ: return false
		var i := hole_ix(tx, ty); var c := Vector2((tx - pos[i].x) * T + 8, (ty - pos[i].y) * T + 8)
		for o in holes[i].objs:
			if o.kind == "big" and c.distance_to(o.a) < o.r + 4.0: return false
		return true
	var v := walk[ty * w + tx]; return v == 0 or v == 3 or v == 7
## One step from a tile. Returns [what, tiles moved]
func step(tx: int, ty: int, d: int) -> Array:
	var x: int = tx + Hole.DX[d]; var y: int = ty + Hole.DY[d]
	if x < 0 or y < 0 or x >= w or y >= h: return [BLOCK, 0]
	if stand(x, y): return [MAT if walk[y * w + x] == 7 and hole_ix(x, y) < 0 and y >= int(info.h0) else FREE, 1]
	if taken.has(Vector2i(x, y)): return [BLOCK, 0]
	var v := walk[y * w + x]; var s := surface(x, y)
	if s < 0:
		if v == 6 and d == 0: return [DOOR, 1]
		if v == 4 and d == 2 and stand(x, y + 1): return [HOP, 2]
		return [BLOCK, 0]
	# low walls and little hazards: jump them
	if s == Hole.MILL or s == Hole.POST or s == Hole.BUMPER: return [BLOCK, 0]
	for k in range(2, 4):
		var X: int = tx + Hole.DX[d] * k; var Y: int = ty + Hole.DY[d] * k
		if stand(X, Y): return [HOP, k]
		var q := surface(X, Y)
		if q == Hole.MILL or q == Hole.POST or q == Hole.BUMPER or (q < 0 and walk[clampi(Y * w + X, 0, w * h - 1)] != 0): return [BLOCK, 0]
	return [BLOCK, 0]
func door(tx: int, ty: int) -> bool: return tx >= 0 and ty >= 0 and tx < w and ty < h and walk[ty * w + tx] == 6 and hole_ix(tx, ty) < 0
## Is this patch of ground clear? c is its middle, b half its size.
func room_for(c: Vector2, b: Vector2) -> bool:
	var x0 := floori((c.x - b.x) / T); var x1 := floori((c.x + b.x) / T); var y0 := floori((c.y - b.y) / T); var y1 := floori((c.y + b.y) / T)
	return stand(x0, y0) and (x1 == x0 or stand(x1, y0)) and (y1 == y0 or stand(x0, y1) and (x1 == x0 or stand(x1, y1)))
func clear_line(a: Vector2, b: Vector2) -> bool: ## could someone walk straight from one corner to the other?
	var n := maxi(1, ceili(a.distance_to(b) / 7.0))
	for i in range(1, n + 1): if not room_for(a.lerp(b, float(i) / n) + Walker.MID, Walker.BOX): return false
	return true
## Shortest walk from a corner to a tile, as straight lines and hops for Walker.route. Empty when there is none nearby.
func path(at: Vector2, b: Vector2i, reach := 34) -> Array:
	var a := Walker.under(at); var from := {a: Vector3i(0, 0, -1)}; var q: Array[Vector2i] = [a]; var i := 0; var out: Array = []
	while i < q.size() and i < 4200:
		var c := q[i]; i += 1
		if c == b: break
		for d in 4:
			var r := step(c.x, c.y, d)
			if r[0] != FREE and r[0] != HOP: continue
			var n := c + Vector2i(Hole.DX[d], Hole.DY[d]) * int(r[1])
			if from.has(n) or absi(n.x - a.x) > reach or absi(n.y - a.y) > reach: continue
			from[n] = Vector3i(c.x, c.y, 1 if r[0] == HOP else 0); q.append(n)
	if not from.has(b) or a == b: return out
	var L: Array = []; var c := b
	while c != a: var f: Vector3i = from[c]; L.append([Vector2(c) * T, 11.0 if f.z == 1 else 0.0]); c = Vector2i(f.x, f.y)
	L.reverse(); var here := at; i = 0
	while i < L.size(): ## cut the corners off wherever a straight line is clear
		var j := i
		if L[i][1] == 0.0:
			var stop := i; while stop + 1 < L.size() and L[stop + 1][1] == 0.0: stop += 1
			for k in [24, 16, 11, 8, 6, 4, 3, 2, 1]: if i + k <= stop and clear_line(here, L[i + k][0]): j = i + k; break
		out.append(L[j]); here = L[j][0]; i = j + 1
	return out
## The closest standable tile to a pixel position.
func near_tile(p: Vector2, avoid := Vector2i(-9, -9)) -> Vector2i:
	var c := Vector2i(int(p.x) / T, int(p.y) / T); var best := c; var bd := INF
	for y in range(-5, 6):
		for x in range(-5, 6):
			var t := c + Vector2i(x, y); var d := (Vector2(t) * T + Vector2(8, 8)).distance_to(p)
			if d < bd and t != avoid and stand(t.x, t.y): bd = d; best = t
	return best
