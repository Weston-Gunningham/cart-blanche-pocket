class_name World extends Node2D
## The park: map data, what you can stand on, and the ground picture (one quad and a lookup shader).
const T := 16
static var IDS := ["meadow", "snack", "cove", "dino", "galaxy"]
enum { FREE, BLOCK, HOP, DOOR, MAT }
var w := 0
var h := 0
var raw: PackedByteArray ## the two picture layers, two bytes each
var walk: PackedByteArray ## 0 open, 1 solid, 2 water, 3 tall rough, 4 ledge, 5 trees and hedges, 6 door, 7 mat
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
uniform sampler2D map : filter_nearest; uniform sampler2D atlas : filter_nearest; uniform sampler2D soft : filter_linear, repeat_enable; uniform float frame = 0.0; uniform float out_h; uniform vec2 size; varying vec2 wp;
void vertex() { wp = VERTEX; }
vec4 pick(int v, ivec2 p) { int i = v & 8191; if (v >= 8192) i += int(frame); return texelFetch(atlas, ivec2(i % 32, i / 32) * 16 + p, 0); }
void fragment() {
	ivec2 q = ivec2(floor(wp)); ivec2 t = q / 16; if (wp.x < 0.0 || wp.y < 0.0 || wp.x >= size.x || wp.y >= size.y) { COLOR = vec4(0.05, 0.05, 0.09, 1.0); } else {
	ivec4 m = ivec4(texelFetch(map, t, 0) * 255.0 + 0.5); ivec2 p = q - t * 16; vec4 g = pick(m.r + m.g * 256, p); int d = m.b + m.a * 256; if (d > 0) { vec4 o = pick(d, p); g.rgb = mix(g.rgb, o.rgb, o.a); }
	if (wp.y < out_h) { float n = texture(soft, floor(wp / 4.0) * 4.0 / 1280.0).r * 0.6 + texture(soft, floor(wp / 4.0) * 4.0 / 410.0 + 0.3).r * 0.4; g.rgb *= 0.9 + 0.2 * floor(n * 14.0) / 14.0; } // broad light and dark patches, so no two lawns look the same
	COLOR = vec4(g.rgb, 1.0); }
}"""
const SKY := """shader_type canvas_item;
uniform sampler2D soft : filter_linear, repeat_enable; uniform vec2 drift; uniform float dark = 0.0; varying vec2 wp;
void vertex() { wp = VERTEX; }
void fragment() { vec2 q = floor(wp / 2.0) * 2.0 + drift; float n = texture(soft, q / 1500.0).r * 0.7 + texture(soft, q / 520.0 + 0.37).r * 0.3; COLOR = vec4(0.04, 0.06, 0.2, dark * floor(smoothstep(0.52, 0.64, n) * 4.0) / 4.0); }"""
var sky: ShaderMaterial ## slow cloud shadows, drawn over everything by whoever holds them
static func _soft() -> ImageTexture: ## smooth noise that repeats, 64 dots wide
	var r := RandomNumberGenerator.new(); r.seed = 77; var g: Array = []; var a := PackedFloat32Array(); a.resize(4096)
	for k in [4, 8, 16]:
		var q := PackedFloat32Array(); q.resize(k * k)
		for i in k * k: q[i] = r.randf()
		g.append([k, q, {4: 0.55, 8: 0.3, 16: 0.15}[k]])
	for i in 4096 * 3:
		var e: Array = g[i % 3]; var x := i / 3 % 64; var y := i / 192; var k: int = e[0]; var u := x * k / 64.0; var v := y * k / 64.0; var x0 := int(u); var y0 := int(v); var fx := smoothstep(0.0, 1.0, u - x0); var fy := smoothstep(0.0, 1.0, v - y0); var x1 := (x0 + 1) % k; var y1 := (y0 + 1) % k
		a[y * 64 + x] += e[2] * lerpf(lerpf(e[1][y0 * k + x0], e[1][y0 * k + x1], fx), lerpf(e[1][y1 * k + x0], e[1][y1 * k + x1], fx), fy)
	var lo := 9.0; var hi := -9.0; for v in a: lo = minf(lo, v); hi = maxf(hi, v)
	var b := PackedByteArray(); for v in a: b.append(int((v - lo) / (hi - lo) * 255.0))
	return ImageTexture.create_from_image(Image.create_from_data(64, 64, false, Image.FORMAT_L8, b))
func _init() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json")); w = int(info.w); h = int(info.h); var b := FileAccess.get_file_as_bytes("res://data/world.bin"); var n := w * h
	raw = b.slice(0, n * 4); var im := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, raw); walk = b.slice(n * 4, n * 5); hole_at = b.slice(n * 5, n * 6); reg = b.slice(n * 6, n * 7)
	mat = ShaderMaterial.new(); var s := Shader.new(); s.code = SH; mat.shader = s; mat.set_shader_parameter("map", ImageTexture.create_from_image(im)); mat.set_shader_parameter("atlas", load("res://art/tiles.png")); mat.set_shader_parameter("size", Vector2(w * T, h * T)); mat.set_shader_parameter("out_h", float(int(info.h0) * T)); material = mat
	var soft := _soft(); mat.set_shader_parameter("soft", soft); sky = ShaderMaterial.new(); var s2 := Shader.new(); s2.code = SKY; sky.shader = s2; sky.set_shader_parameter("soft", soft)
	for i in 5:
		var c := Hole.parse_course(FileAccess.get_file_as_string("res://data/courses/%s.txt" % IDS[i]), i); courses.append(c)
		for x: Hole in c.holes: var q: Array = info.holes[holes.size()]; pos.append(Vector2i(int(q[0]), int(q[1]))); holes.append(x)
	for p in info.props:
		var k := Vector2i(int(p[1]) >> 7, int(p[2]) >> 7)
		if not chunk.has(k): chunk[k] = []
		chunk[k].append(p)
var view := Rect2()
func look_at_rect(r: Rect2, clock: float) -> void:
	mat.set_shader_parameter("frame", float(int(clock * 6.0) % 4)); sky.set_shader_parameter("drift", Vector2(fmod(clock * 9.0, 78000.0), fmod(clock * 3.5, 78000.0)))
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
func woods(tx: int, ty: int) -> bool: return tx >= 0 and ty >= 0 and tx < w and ty < h and walk[ty * w + tx] == 5 and hole_at[ty * w + tx] == 0 ## trees or a hedge: people push through, carts don't
func over(tx: int, ty: int) -> int: var i := (ty * w + tx) * 4; return (raw[i + 2] | raw[i + 3] << 8) & 8191 if tx >= 0 and ty >= 0 and tx < w and ty < h else 0 ## the upper picture
## Can someone stand here? foot: they are walking, so trees are no trouble.
func stand(tx: int, ty: int, foot := false) -> bool:
	if tx < 0 or ty < 0 or tx >= w or ty >= h or taken.has(Vector2i(tx, ty)): return false
	var s := surface(tx, ty)
	if s >= 0:
		if s in [Hole.WALL, Hole.BLOCK, Hole.WATER, Hole.LAVA, Hole.PIT] or s >= Hole.SQ: return false
		var i := hole_ix(tx, ty); var c := Vector2((tx - pos[i].x) * T + 8, (ty - pos[i].y) * T + 8)
		for o in holes[i].objs:
			if o.kind == "big" and c.distance_to(o.a) < o.r + 4.0: return false
		return true
	var v := walk[ty * w + tx]; return v == 0 or v == 3 or v == 7 or v == 5 and foot
## One step from a tile. Returns [what, tiles moved]
func step(tx: int, ty: int, d: int, foot := false) -> Array:
	var x: int = tx + Hole.DX[d]; var y: int = ty + Hole.DY[d]
	if x < 0 or y < 0 or x >= w or y >= h: return [BLOCK, 0]
	if stand(x, y, foot): return [MAT if walk[y * w + x] == 7 and hole_ix(x, y) < 0 and y >= int(info.h0) else FREE, 1]
	if taken.has(Vector2i(x, y)): return [BLOCK, 0]
	var v := walk[y * w + x]; var s := surface(x, y)
	if s < 0:
		if v == 6 and d == 0: return [DOOR, 1]
		if v == 4 and d == 2 and stand(x, y + 1, foot): return [HOP, 2]
		return [BLOCK, 0]
	# low walls and little hazards: jump them
	if s == Hole.MILL or s == Hole.POST or s == Hole.BUMPER: return [BLOCK, 0]
	for k in range(2, 4):
		var X: int = tx + Hole.DX[d] * k; var Y: int = ty + Hole.DY[d] * k
		if stand(X, Y, foot): return [HOP, k]
		var q := surface(X, Y)
		if q == Hole.MILL or q == Hole.POST or q == Hole.BUMPER or (q < 0 and walk[clampi(Y * w + X, 0, w * h - 1)] != 0): return [BLOCK, 0]
	return [BLOCK, 0]
func door(tx: int, ty: int) -> bool: return tx >= 0 and ty >= 0 and tx < w and ty < h and walk[ty * w + tx] == 6 and hole_ix(tx, ty) < 0
## Is this patch of ground clear? c is its middle, b half its size.
func room_for(c: Vector2, b: Vector2, foot := false) -> bool:
	var x0 := floori((c.x - b.x) / T); var x1 := floori((c.x + b.x) / T); var y0 := floori((c.y - b.y) / T); var y1 := floori((c.y + b.y) / T)
	return stand(x0, y0, foot) and (x1 == x0 or stand(x1, y0, foot)) and (y1 == y0 or stand(x0, y1, foot) and (x1 == x0 or stand(x1, y1, foot)))
func clear_line(a: Vector2, b: Vector2, foot := false) -> bool: ## could someone walk straight from one corner to the other?
	var n := maxi(1, ceili(a.distance_to(b) / 7.0))
	for i in range(1, n + 1): if not room_for(a.lerp(b, float(i) / n) + Walker.MID, Walker.BOX, foot): return false
	return true
## Shortest walk from a corner to a tile, as straight lines and hops for Walker.route. Empty when there is none nearby.
func path(at: Vector2, b: Vector2i, reach := 34, foot := false) -> Array:
	var a := Walker.under(at)
	if foot and not woods(b.x, b.y) and not woods(a.x, a.y): ## round the trees if there is a way
		var clear := path(at, b, reach)
		if not clear.is_empty(): return clear
	var from := {a: Vector3i(0, 0, -1)}; var q: Array[Vector2i] = [a]; var i := 0; var out: Array = []
	while i < q.size() and i < 4200:
		var c := q[i]; i += 1
		if c == b: break
		for d in 4:
			var r := step(c.x, c.y, d, foot)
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
			for k in [24, 16, 11, 8, 6, 4, 3, 2, 1]: if i + k <= stop and clear_line(here, L[i + k][0], foot): j = i + k; break
		out.append(L[j]); here = L[j][0]; i = j + 1
	return out
## The closest standable tile to a pixel position, never among trees.
func near_tile(p: Vector2, avoid := Vector2i(-9, -9)) -> Vector2i:
	var c := Vector2i(int(p.x) / T, int(p.y) / T); var best := c; var bd := INF
	for y in range(-5, 6):
		for x in range(-5, 6):
			var t := c + Vector2i(x, y); var d := (Vector2(t) * T + Vector2(8, 8)).distance_to(p)
			if d < bd and t != avoid and stand(t.x, t.y): bd = d; best = t
	return best
