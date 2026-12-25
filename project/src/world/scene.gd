class_name Scene extends Node2D
## Draws everything that stands up: scenery, people, carts, balls and the moving parts of holes, back to front.
const INK := Color("1a1c2c")
const COLS := [Color("e2443b"), Color("4aa3e0"), Color("5cc45a"), Color("ffd23f")]
const PORTAL := [Color("57e6ff"), Color("ff7ae0"), Color("ffd23f"), Color("b14cff")]
var world: World
var props: Texture2D = load("res://art/props.png")
var tiles: Texture2D = load("res://art/tiles.png")
var balls: Texture2D = load("res://art/balls.png")
var flats: Texture2D = load("res://art/courts.png")
var sky := Node2D.new() ## cloud shadows, over everything
var shady := 1.0 ## how strong they are
var busy_court := -1 ## the court a match is on: the match draws its own balls and pins
var things: Array = [] ## what a match adds: [depth, callable]
var rings: Array = [] ## and circles on the ground: [middle, size, colour]
var part := {}
var clock := 0.0
var view := Rect2()
var actors: Array = [] ## Walkers to draw
var golfers: Array = [] ## match players: {walker, ball, hole, look}
var me: Walker
var fx: Array = [] ## particles: [x, y, z, vx, vy, vz, life, color, size]
var texts: Array = [] ## floating words: [x, y, life, text, color]
var gifts: Array = [] ## unopened parcels in view
var aim := {} ## while putting
var marks: Array = [] ## arrows over things: [pos, color]
var hits := {} ## bumpers that were just hit
var names_off := false
var room := Rect2() ## the room you are in, if any
var ghost := Vector2(-999, -999) ## things covering this point turn see-through
var L: Array = []
var font: Font
var px := 1.0 ## screen dots to one of ours; moving things sit on those, so they glide
func snug(p: Vector2) -> Vector2: return (p * px).floor() / px
func setup(w: World) -> void:
	world = w; font = load("res://art/font.fnt"); sky.material = w.sky; add_child(sky); sky.draw.connect(func(): sky.draw_rect(view.grow(4.0), Color.WHITE))
	for i in w.info.names.size(): var p: Array = w.info.parts[i]; part[w.info.names[i]] = Rect2(p[0], p[1], p[2], p[3])
func tick(dt: float) -> void:
	net_shake = maxf(0.0, net_shake - dt * 0.55)
	var i := fx.size() - 1
	while i >= 0:
		var f: Array = fx[i]; f[6] -= dt
		if f[6] <= 0.0: fx.remove_at(i)
		else:
			f[0] += f[3] * dt; f[1] += f[4] * dt; f[2] += f[5] * dt; f[5] -= 260.0 * dt
			if f[2] < 0.0: f[2] = 0.0; f[5] = 0.0; f[3] *= 0.8; f[4] *= 0.8
		i -= 1
	i = texts.size() - 1
	while i >= 0:
		texts[i][2] -= dt; texts[i][1] -= dt * 14.0
		if texts[i][2] <= 0.0: texts.remove_at(i)
		i -= 1
	queue_redraw()
func puff(p: Vector2, n: int, c: Array, v := 40.0, up := 60.0, size := 2.0, life := 0.6) -> void:
	for i in n: var a := randf() * TAU; fx.append([p.x, p.y, 2.0, cos(a) * v * randf(), sin(a) * v * randf() * 0.7, up * (0.4 + randf()), life * (0.6 + randf() * 0.7), c[i % c.size()], size])
	if fx.size() > 260: fx = fx.slice(fx.size() - 260)
func word(p: Vector2, s: String, c := Color.WHITE) -> void: texts.append([p.x, p.y, 1.2, s, c])
func spr(n: String, base: Vector2, m := Color.WHITE, dy := 0.0) -> void: ## stands on its bottom middle
	var r: Rect2 = part[n]; draw_texture_rect_region(props, Rect2(floorf(base.x - r.size.x / 2.0), floorf(base.y - r.size.y + 2.0 + dy), r.size.x, r.size.y), r, m)
func mid(n: String, c: Vector2, m := Color.WHITE) -> void: var r: Rect2 = part[n]; draw_texture_rect_region(props, Rect2((c - r.size / 2.0).floor(), r.size), r, m)
func tile(i: int, at: Vector2) -> void: draw_texture_rect_region(tiles, Rect2(at, Vector2(16, 16)), Rect2((i % 32) * 16, i / 32 * 16, 16, 16))
# ---- circles are small stamps, made once and kept: fresh curves every frame are slow on phones
static var stamps := {}
static func _stamp(w: int, h: int) -> Texture2D: ## a filled oval
	var k := w * 1000 + h
	if stamps.has(k): return stamps[k]
	var im := Image.create_empty(w * 2 + 1, h * 2 + 1, false, Image.FORMAT_LA8)
	for y in range(-h, h + 1): var x := int(round(w * sqrt(maxf(0.0, 1.0 - pow(y / (h + 0.35), 2.0))))); im.fill_rect(Rect2i(w - x, y + h, x * 2 + 1, 1), Color.WHITE)
	stamps[k] = ImageTexture.create_from_image(im); return stamps[k]
static func _hoop(r: int, w: int, span: int) -> Texture2D: ## part of a ring, starting at the right and going clockwise; span is in 48ths
	var k := -(r * 100000 + w * 1000 + span)
	if stamps.has(k): return stamps[k]
	var c := r + w; var im := Image.create_empty(c * 2 + 1, c * 2 + 1, false, Image.FORMAT_LA8); var n := maxi(8, int(TAU * span / 48.0 * (r + w) * 1.6))
	for i in n: var u := Vector2.from_angle(TAU * span / 48.0 * i / n); for j in w * 2 - 1: var p := u * (r - (w - 1) * 0.5 + j * 0.5); im.set_pixel(c + roundi(p.x), c + roundi(p.y), Color.WHITE)
	stamps[k] = ImageTexture.create_from_image(im); return stamps[k]
func disc(p: Vector2, r: float, c: Color) -> void: var n := clampi(roundi(r), 1, 200); draw_texture(_stamp(n, n), (p - Vector2(n, n)).floor(), c)
func hoop(p: Vector2, r: float, from: float, to: float, c: Color, w := 1.0) -> void:
	var n := clampi(roundi(r), 1, 200); var iw := maxi(1, int(w)); var span := clampi(roundi((to - from) / TAU * 48.0), 1, 48); var q := float(n + iw)
	if span == 48: draw_texture(_hoop(n, iw, 48), (p - Vector2(q, q)).floor(), c)
	else: draw_set_transform(p.floor() + Vector2(0.5, 0.5), snappedf(from, PI / 16.0)); draw_texture(_hoop(n, iw, span), Vector2(-q - 0.5, -q - 0.5), c); draw_set_transform(Vector2.ZERO)
func shade(p: Vector2, w: float, h: float, a := 0.3) -> void: var x := maxi(1, roundi(w)); var y := maxi(1, roundi(h)); draw_texture(_stamp(x, y), snug(p - Vector2(x, y)), Color(0.06, 0.06, 0.18, a))
var worn := {} ## walker -> [when, picture]
func _worn(w: Walker) -> Texture2D:
	var e: Array = worn.get(w, [])
	if e.is_empty() or absf(clock - e[0]) > 0.5: e = [clock, Look.people(w.look)]; worn[w] = e; if worn.size() > 60: worn.clear()
	return e[1]
func _draw() -> void:
	if world == null: return
	L = []; var v := view.grow(8.0); sky.queue_redraw(); world.sky.set_shader_parameter("dark", 0.0 if room.size.x > 0.0 else 0.17 * shady)
	for i in world.info.courts.size(): _court(i, v)
	for e in things: L.append([e[0], 4, e[1]])
	for e in rings: hoop(e[0], e[1], 0, TAU, e[2], 1.0)
	# scenery
	for cy in range(int(v.position.y) >> 7, (int(v.end.y + 96.0) >> 7) + 1):
		for cx in range(int(v.position.x - 60.0) >> 7, (int(v.end.x + 60.0) >> 7) + 1):
			for p in world.chunk.get(Vector2i(cx, cy), []):
				var s: Array = world.info.parts[p[0]]
				if p[1] + s[2] * 0.5 > v.position.x and p[1] - s[2] * 0.5 < v.end.x and p[2] > v.position.y and p[2] - s[3] < v.end.y: L.append([p[2] - 3.0, 0, p])
	for i in world.holes.size():
		var hh := world.holes[i]; var o := Vector2(world.pos[i]) * 16.0
		if v.intersects(Rect2(o, Vector2(hh.w, hh.h) * 16.0).grow(40.0)): _hole(i, hh, o)
	for g in gifts: L.append([g.y * 16.0 + 15.0, 5, g])
	for w: Walker in actors:
		if not w.hidden and w.gone <= 0.0 and v.grow(30.0).has_point(w.pos): L.append([w.pos.y + (0.5 if w == me else 0.0), 1, w])
	for g in golfers:
		if g.hole < 0 or g.ball == null: continue
		var q: Vector2 = g.at()
		if v.grow(30.0).has_point(q): L.append([q.y + 4.0 + (30.0 if g.ball.z > 9.0 else 0.0), 2, g])
	for f in fx: L.append([f[1] + 2.0, 3, f])
	L.sort_custom(func(a, b): return a[0] < b[0])
	for e in L:
		match e[1]:
			0: _prop(e[2])
			1: _walker(e[2])
			2: _ball(e[2])
			3: var f: Array = e[2]; draw_rect(Rect2(floorf(f[0]), floorf(f[1] - f[2]), f[8], f[8]), f[7])
			4: e[2].call()
			5: tile(int(world.info.tiles.gift), Vector2(e[2]) * 16.0 - Vector2(0, 2.0 * absf(sin(clock * 3.0 + e[2].x)) if int(clock + e[2].x) % 4 == 0 else 0.0))
	if not aim.is_empty(): _aim()
	for m in marks:
		var y: float = m[0].y - 6.0 - absf(sin(clock * 5.0)) * 4.0; draw_colored_polygon(PackedVector2Array([m[0] + Vector2(-6, y - m[0].y - 8), m[0] + Vector2(6, y - m[0].y - 8), m[0] + Vector2(0, y - m[0].y)]), INK); draw_colored_polygon(PackedVector2Array([m[0] + Vector2(-4, y - m[0].y - 7), m[0] + Vector2(4, y - m[0].y - 7), m[0] + Vector2(0, y - m[0].y - 2)]), m[1])
	if room.size.x > 0.0: _yard(v)
	for t in texts: label(Vector2(t[0], t[1]), t[3], t[4])
var yard := 0 ## whose grass is outside
func _yard(v: Rect2) -> void: ## indoors you see the house cut open, standing in its garden
	var g: Array = world.info.tiles.yard[yard]; var a := Vector2i((v.position / 16.0).floor()) - Vector2i(2, 1); var b := Vector2i((v.end / 16.0).ceil()) + Vector2i(2, 4); var r := Rect2i(room.position / 16.0, room.size / 16.0); var door := r.position.x + r.size.x / 2
	for y in range(a.y, b.y):
		for x in range(a.x, b.x):
			if r.has_point(Vector2i(x, y)): continue
			tile(int(g[1]) if x == door and y >= r.end.y else int(g[0]) + (x & 3) + (y & 3) * 4, Vector2(x, y) * 16.0)
	var o := room; var wall := Color("f4ead8"); var way := Rect2(door * 16.0, o.end.y - 1.0, 16, 7) ## walls, open at the mat
	draw_rect(Rect2(o.position, Vector2(o.size.x, 12)), wall); draw_rect(Rect2(o.position, Vector2(o.size.x, 2)), Color("d8c8a4"))
	draw_rect(Rect2(o.position.x - 3.0, o.end.y + 5.0, o.size.x + 12.0, 4), Color(0.06, 0.06, 0.18, 0.28)); draw_rect(Rect2(o.end.x + 5.0, o.position.y + 6.0, 4, o.size.y - 1.0), Color(0.06, 0.06, 0.18, 0.28))
	for q in [Rect2(o.position.x - 5.0, o.position.y - 5.0, o.size.x + 10.0, 5), Rect2(o.position.x - 5.0, o.position.y, 5, o.size.y), Rect2(o.end.x, o.position.y, 5, o.size.y), Rect2(o.position.x - 5.0, o.end.y, way.position.x - o.position.x + 5.0, 5), Rect2(way.end.x, o.end.y, o.end.x + 5.0 - way.end.x, 5)]: draw_rect(q, INK); draw_rect(q.grow(-1.0), wall)
	var kinds: Array = world.info.trees[yard]; var keep := room.grow(9.0); var lane := Rect2(door * 16.0 - 12.0, room.end.y, 40, 900)
	for y in range(a.y, b.y + 1):
		if posmod(y, 2) == 1: continue
		for x in range(a.x, b.x):
			var h := absi(x * 6271 + y * 26699 + x * y * 17) % 100; var edge := absf(x + 0.5 - room.get_center().x / 16.0) > r.size.x * 0.5 + 0.5; if posmod(x + y / 2, 2) == 1 or h > (38 if edge or absi(y - r.get_center().y) > r.size.y / 2 + 6 else 24): continue
			var n: String = kinds[h % kinds.size()]; var t: Rect2 = part[n]; var p := Vector2(x * 16.0 + 8.0 + h % 7 - 3.0, y * 16.0 + 14.0); var q := Rect2(p.x - t.size.x / 2.0, p.y - t.size.y, t.size.x, t.size.y); if q.intersects(keep) or q.intersects(lane): continue
			prop_at(n, p)
func prop_at(n: String, p: Vector2) -> void: var r: Rect2 = part[n]; draw_texture_rect_region(props, Rect2((p - Vector2(r.size.x / 2.0, r.size.y - 2.0)).floor(), r.size), r)
func label(p: Vector2, s: String, c := Color.WHITE) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x; var q := snug(Vector2(p.x - floorf(w / 2.0), p.y))
	for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1)]: draw_string(font, q + d, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, INK)
	draw_string(font, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c)
const KIND := ["tennis", "pickle", "volley", "hoops", "bowl"]
func _court(i: int, v: Rect2) -> void: ## a playing surface with its net, hoop or pins
	var c: Array = world.info.courts[i]; var o := Vector2(c[1], c[2]); var n: String = KIND[int(c[0])]; var r: Array = world.info.courtart[n]; var z := Vector2(r[2], r[3])
	if not v.intersects(Rect2(o, z).grow(60.0)): return
	draw_texture_rect_region(flats, Rect2(o, z), Rect2(Vector2(r[0], r[1]), z)); var x := o.x + z.x * 0.5
	match n:
		"tennis", "pickle", "volley": var y := o.y + z.y * 0.5; L.append([y, 4, flat_top.bind("net." + n, Vector2(x, y + 4.0))])
		"hoops":
			var y: float = o.y + world.info.court.hoops.ringy; L.append([y - 18.0, 4, flat_top.bind("hoop.back", Vector2(x, y - 17.0))]); L.append([y - 4.0, 4, _ring.bind("hoop.far", Vector2(x, y))]); L.append([y + 5.0, 4, _ring.bind("hoop.near", Vector2(x, y))])
			if i != busy_court: L.append([y + 60.0, 4, ball_at.bind("b.basket", Vector2(x + 44.0, y + 60.0), 0.0, 0.0)])
		"bowl":
			if i == busy_court: return
			for l in 4: for k in 10: var q := o + Bowl.spot(l, k); L.append([q.y, 4, pin.bind(q, 0, 0.0)])
func flat_top(n: String, base: Vector2) -> void: var r: Rect2 = part[n]; draw_texture_rect_region(props, Rect2(floorf(base.x - r.size.x * 0.5), floorf(base.y - r.size.y), r.size.x, r.size.y), r) ## base: the middle of its lowest row
var net_shake := 0.0 ## the ring's net after a ball drops through
func _ring(n: String, p: Vector2) -> void: var r: Rect2 = part[n]; var s := sin(net_shake * 40.0) * net_shake * 3.0 if n == "hoop.near" else 0.0; draw_texture_rect_region(props, Rect2(floorf(p.x - 14.0), floorf(p.y - float(world.info.court.hoops.rim) - 6.0), 28, 24.0 + s), r)
func pin(p: Vector2, f: int, z: float) -> void: var r: Rect2 = part["pins"]; draw_texture_rect_region(props, Rect2(snug(p - Vector2(12, 21 if f == 0 else 13) - Vector2(0, z)), Vector2(24, 24)), Rect2(r.position + Vector2(f % 8 * 24, 0), Vector2(24, 24)))
func ball_at(n: String, p: Vector2, z: float, roll: float, dark := 0.32) -> void: ## a match ball: p on the ground, z above it
	var r: Rect2 = part[n]; var d := r.size.y; if dark > 0.0: shade(p, d * 0.42 * (1.0 - minf(0.4, z / 260.0)), d * 0.22, dark * (1.0 - minf(0.6, z / 200.0)))
	draw_texture_rect_region(props, Rect2(snug(p - Vector2(d * 0.5, d - 1.0 + z)), Vector2(d, d)), Rect2(r.position + Vector2(posmod(int(roll), 4) * d, 0), Vector2(d, d)))
func racket(w: Walker, up: float) -> void:
	var d := 0 if w.dir == 2 else (1 if w.dir == 0 else 2); var high := w.frame == 12 or w.frame == 13; var h: Vector2 = [Vector2(-6, -10), Vector2(6, -10), Vector2(4 if w.dir == 1 else -4, -9)][d]
	if high: h = Vector2(-7 if d == 0 else 7, -17)
	if w.mirror and d < 2: h.x = -h.x
	var f := posmod(roundi(w.gear_ang / (PI / 8.0)), 16); var r: Rect2 = part[w.gear]; draw_texture_rect_region(props, Rect2(snug(w.pos + h - Vector2(22, 22.0 + up)), Vector2(44, 44)), Rect2(r.position + Vector2(f % 8, f / 8) * 44.0, Vector2(44, 44)))
func _prop(p: Array) -> void:
	var s: Array = world.info.parts[p[0]]; var r := Rect2(p[1] - int(s[2] / 2.0), p[2] - s[3] + 2.0, s[2], s[3]); var a := 1.0
	if s[3] > 26 and p[2] > ghost.y + 2.0 and r.grow(-3.0).intersects(Rect2(ghost - Vector2(5, 20), Vector2(10, 18))): a = 0.4
	draw_texture_rect_region(props, r, Rect2(s[0], s[1], s[2], s[3]), Color(1, 1, 1, a))
# ---- people
func _walker(w: Walker) -> void:
	var p := snug(w.pos); var up := w.lift(); var spin_y := 0.0; var air := w.p < 1.0 and w.hop > 0.0
	if w.spin > 0.0: spin_y = (0.9 - w.spin) * 420.0 if w.spin_up else w.spin * 420.0
	if w.spin > 0.0 and spin_y > 170.0: return
	if w.poof > 0.0: _poof(p, w.poof)
	up = snappedf(up + spin_y + w.rise, 1.0 / px)
	var crew: Array = [w]; var top := 27.0
	if w.riding and w.free_pos == null:
		for m: Walker in w.mates: if m.seated: crew.append(m)
		var n2 := mini(crew.size() - 1, 1); var z := Vector2(Look.CELL[n2]); var b := Vector2(Look.BASE[n2]); top = [0.0, 50.0, 54.0, 74.0, 76.0][mini(crew.size(), 4)]; shade(p + Vector2(0, -3), 14.0 + n2 * 2.0, 6.0 + n2); var f := int(clock * (6.0 + w.rush * 0.05)) % 2 if w.rolling or w.p < 1.0 else 0; draw_texture_rect_region(Look.cart(w.look, Look.side(w.head), crew[1].look if n2 > 0 else {}), Rect2(p - b - Vector2(0, 3.0 + up), z), Rect2(Vector2(f * z.x, 0), z))
		if crew.size() > 2: _roof(crew.slice(2), p - Vector2(0, 40.0 + up + f), Look.side(w.head) * PI / 8)
	else:
		shade(p + Vector2(0, -1), 6.0, 2.6); var t := _worn(w); var d := 0 if w.dir == 2 else (1 if w.dir == 0 else 2); var k := fmod(w.gait, 1.0); var f := d * 2 + (1 if air or w.rolling and k > 0.2 and k < 0.75 else 0)
		if w.pose >= 0: f = 6 + d
		if w.frame >= 0: f = w.frame
		var r := Rect2(p.x - 8.0, p.y - 23.0 - up, 16, 24); var flip := w.dir == 1 or (d < 2 and w.rolling and int(w.gait) % 2 == 1)
		if w.frame >= 9 and w.frame != 11: flip = w.mirror
		if w.flat > 0.0: r = Rect2(p.x - 13.0, p.y - 7.0, 26, 8); flip = false; f = 0
		if flip: r = Rect2(r.position, Vector2(-r.size.x, r.size.y))
		if w.gear != "" and d == 1: racket(w, up)
		draw_texture_rect_region(t, r, Rect2(f * 16, 0, 16, 24))
		if w.gear != "" and d != 1: racket(w, up)
		if w.pose >= 0: _club(w)
		elif up < 1.0: ## tall grass hides the feet
			var ty := floori((p.y - 2.0) / 16.0); var x0 := floori((p.x - 5.0) / 16.0); var x1 := floori((p.x + 5.0) / 16.0)
			for tx in range(x0, x1 + 1):
				var u := world.walk[clampi(ty * world.w + tx, 0, world.walk.size() - 1)]; var g := world.region(tx, ty)
				if u != 3 and u != 5 or world.hole_ix(tx, ty) >= 0: continue
				if u == 3: tile(int(world.info.tiles.rough[g]), Vector2(tx, ty) * 16.0)
				elif world.over(tx, ty) == int(world.info.tiles.hedge[g][0]): tile(int(world.info.tiles.hedge[g][1]), Vector2(tx, ty) * 16.0) ## up to the waist in leaves
	var moods := crew.filter(func(m): return m.mood_t > 0.0); var n := ", ".join(crew.filter(func(m): return m != me and m.name != "").map(func(m): return m.name))
	for i in moods.size(): _mood(p + Vector2((i - (moods.size() - 1) * 0.5) * 15.0, -top - up), moods[i].mood, moods[i].mood_t)
	if n != "" and w.spin <= 0.0 and not (names_off and w.pose >= 0): label(p - Vector2(0, top + up + (12.0 if not moods.is_empty() else 0.0)), n)
func _roof(who: Array, o: Vector2, a: float) -> void: ## when the seats are full, sit on top
	var c := cos(a); var s := sin(a); var d := 2 if absf(s) < 0.5 else (0 if s > 0.0 else 1); var L2: Array = []
	for i in who.size(): var q: Vector2 = Vector2(-3, 0) if who.size() == 1 else [Vector2(1, -6), Vector2(-7, 6)][i % 2]; L2.append([(q.x * s + q.y * c) * 0.45, q.x * c - q.y * s, who[i]])
	L2.sort_custom(func(x, y): return x[0] < y[0])
	for e in L2: var r := Rect2(roundf(o.x + e[1]) - 8.0, o.y + roundf(e[0]) - 21.0, -16 if d == 2 and c > 0.0 else 16, 21); draw_texture_rect_region(_worn(e[2]), r, Rect2(d * 32, 0, 16, 21))
func _poof(p: Vector2, t: float) -> void:
	var k := 1.0 - t / 0.35
	for i in 6: var a := TAU * i / 6.0 + 0.4; var q := p + Vector2(cos(a) * 14.0 * k, sin(a) * 8.0 * k - 8.0); disc(q, 6.0 * (1.0 - k) + 1.0, INK); disc(q, 5.0 * (1.0 - k) + 0.5, Color.WHITE)
func _mood(p: Vector2, m: String, t: float) -> void:
	var q := p + Vector2(-6, -10.0 + (2.0 if fmod(t, 0.3) < 0.15 else 0.0) if m == "!" else -10.0); draw_rect(Rect2(q, Vector2(13, 12)), INK); draw_rect(Rect2(q + Vector2(1, 1), Vector2(11, 10)), Color("fffdf0")); draw_rect(Rect2(q + Vector2(5, 12), Vector2(3, 2)), INK); draw_rect(Rect2(q + Vector2(6, 11), Vector2(1, 2)), Color("fffdf0"))
	var c: Color = {"!": Color("e2443b"), "\u2665": Color("e8508a"), "?": Color("2a6aa8"), "\u2605": Color("d99a1c")}.get(m, INK); draw_string(font, q + Vector2(floorf((13.0 - font.get_string_size(m, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x) / 2.0) + 1.0, 9), m, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c)
func _club(w: Walker) -> void:
	var u := Vector2.from_angle(w.pose_ang); var k := w.back; var to := (w.putt_at - w.pos).normalized(); var hand := w.pos + Vector2(0, -9) + Vector2(to.x * 5.0, to.y * 2.0); var head := w.putt_at + Vector2(0, 2) - u * (7.0 + k * 17.0 if k >= 0.0 else k * 26.0) - Vector2(0, absf(k) * 9.0); draw_line(hand, head, INK, 3.0); draw_line(hand, head, Color("e8ecf6"), 1.0); var n := Vector2(-u.y, u.x) * 3.0; draw_line(head - n, head + n, INK, 5.0); draw_line(head - n * 0.8, head + n * 0.8, Color("a8adc0"), 3.0)
# ---- balls
func _ball(g) -> void:
	var b: Ball = g.ball; var p: Vector2 = g.at()
	if b.st == Ball.CUP or b.st == Ball.SPLASH or b.st == Ball.OUT: return
	if b.st == Ball.HELD and (b.how == "pipe" or b.how == "portal"): return
	var z := b.z; var q := p
	if b.st == Ball.HELD and b.how == "loop": var k := 1.0 - b.hold / b.hold_t; q = Vector2(world.pos[g.hole]) * 16.0 + Vector2(b.hx, b.hy) + Vector2(sin(k * TAU) * 14.0, 0); z = 24.0 - cos(k * TAU) * 22.0
	shade(p + Vector2(0, 3), 5.0, 2.6, 0.35); var f := int(g.roll / 5.0) % 4; draw_texture_rect_region(balls, Rect2(snug(q - Vector2(6.0, 7.0 + z)), Vector2(12, 12)), Rect2(f * 12, int(g.look.ball) * 12, 12, 12))
	if g.tag >= 0 and b.st == Ball.REST: hoop(p + Vector2(0, 1), 8.0 + sin(clock * 4.0) * 0.8, 0, TAU, COLS[g.tag % 4], 1.0)
func _aim() -> void:
	var b: Vector2 = aim.pos; var u := Vector2(cos(aim.ang), sin(aim.ang)); var n := 4 + int(aim.pow * 7.0); var o := fmod(clock * 14.0, 8.0)
	for i in n: var q := b + u * (11.0 + i * 8.0 + o); var s := 2.0 if i < n - 1 else 3.0; draw_rect(Rect2((q - Vector2(s, s) / 2.0 - Vector2.ONE).floor(), Vector2(s + 2, s + 2)), Color(INK, 0.8)); draw_rect(Rect2((q - Vector2(s, s) / 2.0).floor(), Vector2(s, s)), Color.WHITE.lerp(Color("ff5040"), aim.pow))
	var tip := b + u * (13.0 + n * 8.0 + o); var w := Vector2(-u.y, u.x); draw_colored_polygon(PackedVector2Array([tip + u * 6.0, tip + w * 5.0 - u * 2.0, tip - w * 5.0 - u * 2.0]), INK); draw_colored_polygon(PackedVector2Array([tip + u * 4.0, tip + w * 3.0 - u * 1.0, tip - w * 3.0 - u * 1.0]), Color.WHITE.lerp(Color("ff5040"), aim.pow))
# ---- hole gimmicks
func _hole(i: int, hh: Hole, o: Vector2) -> void:
	var c := hh.course; var t := clock; var th: String = World.IDS[c]
	for ob in hh.objs:
		var a := o + ob.a
		match ob.kind:
			"bowl", "crater", "swirl": _rings(ob, a, t)
			"mag":
				for k in 3: var r := ob.r * fposmod((k + (t if ob.f < 0.0 else -t) * 0.6) / 3.0, 1.0); hoop(a, r, 0, TAU, Color(PORTAL[1] if ob.f < 0.0 else PORTAL[3], 0.5 * (1.0 - r / ob.r)), 1.0)
				if ob.skin == "hole":
					for k in 5: hoop(a, 12.0 - k * 2.0, -t * (3.0 + k) + k, -t * (3.0 + k) + k + 4.4, PORTAL[3].lerp(PORTAL[1], k / 5.0), 2.0)
					disc(a, 5.0, Color("0a0618"))
				else: L.append([a.y + 14.0, 4, spr.bind(ob.skin, a + Vector2(0, 14))])
			"wind":
				var r := ob.rect; var live := ob.live(t); var d := Vector2(Hole.DX[ob.dir], Hole.DY[ob.dir])
				for k in 9: var h := fposmod(k * 0.37 + t * (1.5 if live else 0.12), 1.0); var q := o + r.position + Vector2(h * r.size.x if d.x > 0 else (1.0 - h) * r.size.x, fposmod(k * 0.618, 1.0) * r.size.y); draw_line(q, q - d * (11.0 if live else 4.0), Color(1, 1, 1, (0.75 if live else 0.3) * sin(h * PI)), 1.0)
			"tilt":
				var q := sin(TAU * (t / ob.per + ob.ph)); var r := Rect2(o + ob.rect.position, ob.rect.size); var n := 4
				for k in n: var f := (k + 0.5) / n; var side := (f - 0.5) * 2.0 * q; draw_rect(Rect2(r.position + Vector2(r.size.x * k / n, 0), Vector2(r.size.x / n, r.size.y)) if ob.ax == 0 else Rect2(r.position + Vector2(0, r.size.y * k / n), Vector2(r.size.x, r.size.y / n)), Color(0.05, 0.03, 0.15, 0.34 * side) if side > 0.0 else Color(1, 1, 1, -0.22 * side))
				if absf(q) > 0.25: var ctr := r.get_center(); var u := Vector2(signf(q), 0) if ob.ax == 0 else Vector2(0, signf(q)); var w := Vector2(-u.y, u.x); draw_colored_polygon(PackedVector2Array([ctr + u * 7.0, ctr + w * 5.0 - u * 2.0, ctr - w * 5.0 - u * 2.0]), Color(1, 1, 1, 0.7 * absf(q)))
			"pipe":
				mid("p." + ob.skin, a); mid("p." + ob.skin, o + ob.b)
				if ob.skin == "whirl": for k in 3: hoop(a, 5.0 + k * 3.0, t * 5.0 + k, t * 5.0 + k + 2.4, Color.WHITE, 1.0)
			"portal": _portal(a, PORTAL[ob.col], t); _portal(o + ob.b, PORTAL[ob.col], -t)
			"cannon": _target(o + ob.b, t); L.append([a.y + 8.0, 4, spr.bind("cannon", a + Vector2(0, 11))])
			"gey": _gey(ob, a, o, t)
			"loop":
				var n: String = {"": "loop", "neck": "neck", "neon": "neon"}[ob.skin]; L.append([a.y - 6.0, 4, spr.bind(n + ".back", a + Vector2(0, 8))]); L.append([a.y + 12.0, 4, spr.bind(n + ".front", a + Vector2(0, 8))])
			"mill": L.append([a.y + 8.0, 4, _mill.bind(ob, a, t)])
			"gate": _gate(ob, o, t)
			"move":
				var p := o + ob.pos(t); var r: Rect2 = part["m." + ob.skin]; var ahead := ob.pos(t + 0.05).x < ob.pos(t).x; L.append([p.y + 8.0, 4, func(): var q := Rect2((p - Vector2(12, 15)).floor(), Vector2(24, 24)); draw_texture_rect_region(props, q if ahead or ob.skin != "trike" else Rect2(q.position, Vector2(-24, 24)), Rect2(r.position + Vector2(int(t * 6.0) % 2 * 24, 0), Vector2(24, 24)))])
			"swing":
				var p := o + ob.pos(t); var top := o + (ob.a + ob.b) * 0.5 - Vector2(0, 62); L.append([p.y + 26.0, 4, func(): draw_line(top, p - Vector2(0, 10), INK, 3.0); draw_line(top, p - Vector2(0, 10), Color("c8a878"), 1.0); var r: Rect2 = part["m.anchor"]; shade(p + Vector2(0, 5), 8.0, 3.0); draw_texture_rect_region(props, Rect2((p - Vector2(12, 14)).floor(), Vector2(24, 24)), Rect2(r.position, Vector2(24, 24)))])
			"spin": L.append([a.y + 2.0, 4, _spin.bind(ob, a, t)])
			"big": var n: String = {"donut": "bigdonut", "saturn": "saturn", "planet": "smallplanet"}[ob.skin]; L.append([a.y + ob.r * 0.7, 4, spr.bind(n, a + Vector2(0, ob.r))])
	for y in hh.h:
		var row := hh.rows[y]
		for k in ["o", "b"]:
			var x := row.find(k)
			while x >= 0:
				var p := o + Vector2(x * 16 + 8, y * 16 + 8)
				if k == "o": L.append([p.y + 4.0, 4, spr.bind("o.egg" if hh.name == "Egg Nest" else "o." + th, p + Vector2(0, 6))])
				else: var hot: bool = t - float(hits.get(Vector2i(p), -9.0)) < 0.18; L.append([p.y + 4.0, 4, spr.bind("bump2" if hot else "bump", p + Vector2(0, 8))])
				x = row.find(k, x + 1)
	var f := o + hh.cup; L.append([f.y + 1.0, 4, _flag.bind(f, Color(["e2443b", "ffd23f", "4aa3e0", "ff8a3d", "57ffb0"][c]), hh.index + 1, t)])
func _flag(p: Vector2, c: Color, n: int, t: float) -> void:
	var lift := 0.0
	for g in golfers: if g.hole >= 0 and g.ball and g.at().distance_to(p) < 26.0: lift = 10.0
	p.y -= lift; draw_line(p + Vector2(0, 1), p - Vector2(0, 42), INK, 3.0); draw_line(p, p - Vector2(0, 41), Color("f8f8f0"), 1.0); var a := PackedVector2Array(); var b := PackedVector2Array()
	for i in 7: var y := sin(t * 5.0 - i * 0.9) * minf(1.6, i * 0.5); a.append(p + Vector2(1 + i * 3, -42.0 + y)); b.append(p + Vector2(1 + i * 3, -29.0 + y))
	for i in 6: draw_rect(Rect2(a[i] + Vector2(0, -1), Vector2(4, 15)), INK)
	for i in 6: draw_rect(Rect2(a[i], Vector2(3, 13)), c)
	var s := str(n); draw_string(font, a[0] + Vector2(9.0 - font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x / 2.0, 10).round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, INK if c.get_luminance() > 0.45 else Color.WHITE)
func _rings(ob: HObj, a: Vector2, t: float) -> void:
	var dark := Color(0.05, 0.04, 0.2, 0.12)
	match ob.kind:
		"bowl":
			for k in 4: disc(a, ob.r * (1.0 - k * 0.22), dark)
			hoop(a, ob.r, 0, TAU, Color(1, 1, 1, 0.25), 1.0)
			if ob.skin == "foot":
				for k in 3: disc(a + Vector2((k - 1) * 12.0, -ob.r * 0.8), 6.0, dark)
		"crater":
			var hot := ob.skin == "volcano"
			for k in 4: disc(a, ob.r * (1.0 - k * 0.17), Color(1, 0.55 if hot else 1.0, 0.3 if hot else 0.8, 0.13))
			disc(a, ob.r0, Color(0.05, 0.04, 0.2, 0.3)); disc(a, ob.r0 * 0.6, dark); hoop(a, ob.r0, 0, TAU, Color(1, 1, 0.8, 0.5), 1.0)
		"swirl":
			for k in 5: var r := ob.r * (0.3 + k * 0.17); var s := t * 2.2 + k * 1.1; hoop(a, r, s, s + 1.7, Color(1, 1, 1, 0.4), 1.0); hoop(a, r, s + PI, s + PI + 1.7, Color(1, 1, 1, 0.4), 1.0)
			if ob.inn > 0.0: for k in 3: disc(a, ob.r * (1.0 - k * 0.3), dark)
func _portal(p: Vector2, c: Color, t: float) -> void:
	shade(p, 11.0, 9.0, 0.6); disc(p, 8.0, Color("120a28"))
	for k in 4: var s := t * (4.0 + k) + k * 1.7; hoop(p, 9.0 - k * 2.0, s, s + 3.6, c.lerp(Color.WHITE, k * 0.2), 2.0)
func _target(p: Vector2, t: float) -> void:
	for k in 2: hoop(p, 6.0 + k * 5.0 + sin(t * 4.0) * 1.0, 0, TAU, Color(1, 1, 1, 0.55 - k * 0.2), 1.0)
	draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Color("e2443b"))
func _gey(ob: HObj, a: Vector2, o: Vector2, t: float) -> void:
	var live := ob.live(t); var k := HObj.frac(t / ob.per + ob.ph)
	if ob.has_b: _target(o + ob.b, t)
	if ob.skin == "ufo":
		if live: draw_colored_polygon(PackedVector2Array([a + Vector2(-9, -44), a + Vector2(9, -44), a + Vector2(ob.r, 4), a + Vector2(-ob.r, 4)]), Color(0.5, 1, 0.8, 0.35 + 0.15 * sin(t * 20.0)))
		shade(a, ob.r, 9.0, 0.3 if live else 0.15); hoop(a, ob.r, 0, TAU, Color(0.5, 1, 0.8, 0.5), 1.0); L.append([a.y + 60.0, 4, mid.bind("saucer", a + Vector2(sin(t * 2.0) * 2.0, -58.0 + sin(t * 3.0) * 2.0))]); return
	mid("vent" if ob.skin == "steam" else "popper", a)
	if live:
		var s := minf(1.0, k * ob.per / 0.15) * minf(1.0, (ob.on - k) * ob.per / 0.2); var n := "jet" if ob.skin == "steam" else "popcorn"; var r: Rect2 = part[n]; var hh := r.size.y * s; L.append([a.y + 8.0, 4, func(): draw_texture_rect_region(props, Rect2(floorf(a.x - r.size.x / 2.0) + (int(t * 20.0) % 2), a.y - hh + 2.0, r.size.x, hh), r)])
	elif k > 1.0 - 0.45 / ob.per: disc(a + Vector2(sin(t * 50.0) * 2.0, -4), 3.0, Color(1, 1, 1, 0.7))
func _gate(ob: HObj, o: Vector2, t: float) -> void:
	var r := Rect2(o + ob.rect.position, ob.rect.size); var up := ob.lift(t)
	if ob.skin == "laser":
		var y := r.get_center().y; for x in [r.position.x - 1.0, r.end.x - 5.0]: L.append([y + 5.0, 4, func(): draw_rect(Rect2(x, y - 12, 6, 17), INK); draw_rect(Rect2(x + 1, y - 11, 4, 15), Color("565f78")); draw_rect(Rect2(x + 2, y - 9, 2, 3), Color("ff5fd0") if up < 0.9 else Color("57ffb0"))])
		if up < 0.05: L.append([y + 3.0, 4, func(): draw_rect(Rect2(r.position.x + 5, y - 4, r.size.x - 10, 6), Color(1, 0.3, 0.8, 0.35)); draw_rect(Rect2(r.position.x + 5, y - 2 + int(t * 30.0) % 2, r.size.x - 10, 2), Color.WHITE)])
		elif up < 0.9 or HObj.frac(t / ob.per + ob.ph) > ob.open - 0.3 / ob.per: draw_rect(Rect2(r.position.x + 5, y - 1, r.size.x - 10, 1), Color(1, 0.3, 0.8, 0.5))
		return
	var s: Rect2 = part["g." + ob.skin]; var rows := maxi(1, int(r.size.y / 15.0)); var h := s.size.y; var dy := -20.0 * up
	draw_rect(Rect2(r.position + Vector2(1, 0), r.size - Vector2(2, 0)), Color(0.05, 0.04, 0.2, 0.42 - 0.2 * up))
	L.append([r.end.y - 1.0 + up * 6.0, 4, func():
		for q in rows:
			var y := floorf(r.end.y - (rows - 1 - q) * 14.0 - h + 1.0 + dy); var x := r.position.x; var a := Color(1, 1, 1, 0.8 if up > 0.5 else 1.0)
			if r.size.x < 34.0: draw_texture_rect_region(props, Rect2(x, y, r.size.x / 2.0, h), Rect2(s.position, Vector2(r.size.x / 2.0, h)), a); draw_texture_rect_region(props, Rect2(x + r.size.x / 2.0, y, r.size.x / 2.0, h), Rect2(s.position + Vector2(48.0 - r.size.x / 2.0, 0), Vector2(r.size.x / 2.0, h)), a); continue
			draw_texture_rect_region(props, Rect2(x, y, 16, h), Rect2(s.position, Vector2(16, h)), a); draw_texture_rect_region(props, Rect2(r.end.x - 16, y, 16, h), Rect2(s.position + Vector2(32, 0), Vector2(16, h)), a); var m := r.size.x - 32.0; var k := 0.0
			while k < m: var w := minf(16.0, m - k); draw_texture_rect_region(props, Rect2(x + 16 + k, y, w, h), Rect2(s.position + Vector2(16, 0), Vector2(w, h)), a); k += 16.0])
func _mill(ob: HObj, a: Vector2, t: float) -> void:
	var base := a + Vector2(0, 7); var k := HObj.frac(t / ob.per + ob.ph); var al := 1.0
	if Rect2(base + Vector2(-34, -66), Vector2(68, 58)).has_point(ghost): al = 0.4
	for g in golfers: if g.hole >= 0 and g.ball and g.ball.st == Ball.ROLL and Rect2(base + Vector2(-32, -62), Vector2(64, 50)).has_point(g.at()): al = 0.4
	spr("mill", base, Color(1, 1, 1, al)); mid("sail%d" % (int(k * 4.0 + 0.5) % 4), base + Vector2(0, -44), Color(1, 1, 1, maxf(al, 0.55)))
func _spin(ob: HObj, a: Vector2, t: float) -> void:
	var th := ob.angle(t); var c: Array = {"vane": ["8a5a2b", "e0ab6a"], "cutter": ["7d859c", "eef0f8"], "wheel": ["8a5a2b", "d9a05b"], "tail": ["3a6f26", "8fd05a"], "laserbar": ["d83fc0", "ffd0f4"]}.get(ob.skin, ["7d859c", "eef0f8"]); var dark := Color(c[0]); var lite := Color(c[1])
	if ob.skin == "wheel": hoop(a, ob.r - 3.0, 0, TAU, INK, 7.0); hoop(a, ob.r - 3.0, 0, TAU, Color("c98a4a"), 5.0)
	for i in ob.arms:
		var u := Vector2.from_angle(th + TAU * i / ob.arms); var e := a + u * ob.r; draw_line(a + Vector2(0, 4), e + Vector2(0, 4), Color(0.05, 0.04, 0.2, 0.3), 6.0)
		if ob.skin == "tail":
			for k in 9: var f := k / 8.0; disc(a + u * ob.r * f, 7.0 - f * 4.0, INK)
			for k in 9: var f := k / 8.0; disc(a + u * ob.r * f, 6.0 - f * 4.0, lite if k % 2 == 0 else Color("5a9c3a"))
			continue
		draw_line(a, e, INK, 7.0); draw_line(a, e, dark, 5.0); draw_line(a, e, lite, 2.0); disc(e, 4.0, INK); disc(e, 3.0, lite)
	disc(a, ob.hub + 1.0, INK); disc(a, ob.hub, dark); disc(a - Vector2(1, 1), ob.hub * 0.6, lite)
