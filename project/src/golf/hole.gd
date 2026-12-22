class_name Hole extends RefCounted
## A hole read from data/courses, plus the ball physics on it.
## The same hole, shot and clock must give the same roll on every device: no randomness and no real time in here.
const T := 16.0
const R := 5.0
const DT := 1.0 / 60.0
const MAX_RUN := 60 * 14
const VMAX := 400.0
const DX := [0, 1, 0, -1]
const DY := [-1, 0, 1, 0]
enum { VOID, FELT, WALL, BLOCK, SAND, ICE, WATER, LAVA, TAR, PIT, PLANK, SLOPE, BELT = 15, BOOST = 19, RAMP = 23, LEDGE = 27, JELLY = 31, SQ, SE, SZ, SC, POST, BUMPER, MILL }
const CODE := {" ": VOID, ".": FELT, "@": FELT, "*": FELT, "#": WALL, "k": BLOCK, "s": SAND, "i": ICE, "w": WATER, "l": LAVA, "t": TAR, "x": PIT, "p": PLANK,
	"^": 11, ">": 12, "v": 13, "<": 14, "1": 15, "2": 16, "3": 17, "4": 18, "5": 19, "6": 20, "7": 21, "8": 22, "u": 23, "g": 24, "d": 25, "f": 26,
	"=": 27, "]": 28, "_": 29, "[": 30, "y": JELLY, "q": SQ, "e": SE, "z": SZ, "c": SC, "o": POST, "b": BUMPER}
var name := ""
var course := 0
var index := 0
var w := 0
var h := 0
var rows: PackedStringArray = []
var g: PackedByteArray = []
var tall: PackedByteArray = [] ## 1 where a wall is the outer edge: no ball clears it
var tee := Vector2.ZERO
var cup := Vector2.ZERO
var objs: Array[HObj] = []
var forces: Array[HObj] = []
var solids: Array[HObj] = []
var takers: Array[HObj] = []
var grav := 620.0
var ev = null ## set to an Array to receive [what, x, y, strength]

static func power_speed(p: float) -> float: return 26.0 + (VMAX - 26.0) * clampf(p, 0.0, 1.0)
static func speed_power(v: float) -> float: return clampf((v - 26.0) / (VMAX - 26.0), 0.0, 1.0)

static func parse_course(text: String, ci: int) -> Dictionary:
	var out := {"name": "", "level": "", "blurb": "", "holes": []}; var cur: Hole = null; var lines: Array = []; var mode := 0
	for raw in text.split("\n"):
		var l := raw.rstrip("\r")
		if l.begins_with("! "):
			var p := l.substr(2).split("|"); out.name = p[0].strip_edges(); out.level = p[1].strip_edges(); out.blurb = p[2].strip_edges()
		elif l.begins_with("= ") and not l.begins_with("= ="):
			if cur: cur._finish(lines)
			cur = Hole.new(); cur.name = l.substr(2).strip_edges(); cur.course = ci; cur.index = out.holes.size(); cur.grav = 340.0 if ci == 4 else 620.0; out.holes.append(cur); lines = []; mode = 0
		elif l.begins_with("- "): lines.append(l.substr(2))
		elif cur and l != "": cur.rows.append(l)
	if cur: cur._finish(lines)
	return out

func _finish(lines: Array) -> void:
	h = rows.size()
	for r in rows: w = maxi(w, r.length())
	g.resize(w * h); var marks := {}
	for y in h:
		var r := rows[y]
		for x in r.length():
			var c := r[x]; var p := Vector2(x * T + 8.0, y * T + 8.0)
			if c >= "A" and c <= "Z":
				marks[c] = p; var left := r[x - 1] if x > 0 else "."; g[y * w + x] = CODE[left] if left in "123^>v<4" else FELT
			else: g[y * w + x] = CODE.get(c, FELT)
			if c == "@": tee = p
			if c == "*": cup = p
	for l: String in lines: _object(l, marks)
	tall.resize(w * h)
	for y in h:
		for x in w:
			if g[y * w + x] != WALL and not (g[y * w + x] >= SQ and g[y * w + x] <= SC): continue
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					if at((x + dx) * T + 8.0, (y + dy) * T + 8.0) == VOID: tall[y * w + x] = 1

func _mark(s: String, marks: Dictionary) -> Variant:
	if s == "*": return cup
	if marks.has(s): return marks[s]
	if "," in s and s.split(",").size() == 2 and s.split(",")[0].is_valid_int(): return Vector2(s.split(",")[0].to_int() * T + 8.0, s.split(",")[1].to_int() * T + 8.0)
	return null

func _object(l: String, marks: Dictionary) -> void:
	var o := HObj.new(); var p := l.split(" ", false); o.kind = p[0]; var ms: PackedVector2Array = []
	for i in range(1, p.size()):
		var m = _mark(p[i], marks)
		if m != null: ms.append(m); continue
		if p[i] == "loop": o.loop = true
		elif p[i] == "big": o.big = true
		elif "=" in p[i]:
			var k := p[i].get_slice("=", 0); var v := p[i].get_slice("=", 1)
			match k:
				"skin": o.skin = v
				"dir": o.dir = "urdl".find(v)
				"ax": o.ax = 1 if v == "y" else 0
				"to": o.b = _mark(v, marks); o.has_b = true
				"in": o.inn = v.to_float()
				"min": o.minv = v.to_float()
				"arms", "col": o.set(k, v.to_int())
				_: o.set(k, v.to_float())
	if ms.size() > 0: o.a = ms[0]
	if ms.size() > 1: o.b = ms[1]; o.has_b = true
	o.pts = ms; o.cum.append(0.0)
	for i in range(1, ms.size()): o.cum.append(o.cum[i - 1] + ms[i].distance_to(ms[i - 1]))
	if o.kind == "laser": o.kind = "gate"; o.skin = "laser"
	if o.has_b: o.rect = Rect2(minf(o.a.x, o.b.x) - 8.0, minf(o.a.y, o.b.y) - 8.0, absf(o.a.x - o.b.x) + 16.0, absf(o.a.y - o.b.y) + 16.0)
	if o.kind == "gate" and o.skin == "laser": o.rect = o.rect.grow_individual(0, -6, 0, -6)
	elif o.kind == "gate": o.rect = o.rect.grow_individual(0, -2, 0, -2)
	if o.kind == "mill":
		var mx := int(o.a.x / T); var my := int(o.a.y / T)
		for dx in [-2, -1, 1, 2]:
			if mx + dx >= 0 and mx + dx < w and g[my * w + mx + dx] != WALL: g[my * w + mx + dx] = MILL
		o.rect = Rect2(o.a.x - 8.0, o.a.y - 6.0, 16.0, 12.0)
	objs.append(o)
	match o.kind:
		"mag", "wind", "bowl", "crater", "swirl", "tilt": forces.append(o)
		"mill", "gate", "move", "swing", "spin", "big": solids.append(o)
		"pipe", "portal", "cannon", "gey", "loop": takers.append(o)

func at(px: float, py: float) -> int:
	var tx := int(floorf(px / T)); var ty := int(floorf(py / T))
	if tx < 0 or ty < 0 or tx >= w or ty >= h: return VOID
	return g[ty * w + tx]

func say(what: String, b: Ball, v := 1.0) -> void:
	if ev != null: ev.append([what, b.x, b.y, v])

## Advance one step. t is the shared clock.
func step(b: Ball, t: float) -> void:
	b.run += 1
	if b.st == Ball.HELD:
		b.hold -= DT
		var k := 1.0 - maxf(0.0, b.hold) / b.hold_t
		b.x = b.hx + (b.ex - b.hx) * k; b.y = b.hy + (b.ey - b.hy) * k; b.z = 4.0 * b.arc * k * (1.0 - k)
		if b.hold <= 0.0:
			b.x = b.ex; b.y = b.ey; b.vx = b.evx; b.vy = b.evy; b.z = 0.0; b.vz = 0.0; b.st = Ball.ROLL; b.imm = 24; say("out_" + b.how, b); b.how = ""
		return
	if b.st != Ball.ROLL: return
	var n := clampi(int(ceilf(sqrt(b.vx * b.vx + b.vy * b.vy) * DT / 3.0)), 1, 4); var dt := DT / n
	for i in n:
		_sub(b, t + i * dt, dt)
		if b.st != Ball.ROLL: return
	if b.boost > 0: b.boost -= 1
	if b.imm > 0: b.imm -= 1
	if b.vx * b.vx + b.vy * b.vy < 9.0 and b.z <= 0.0 and b.vz <= 0.0:
		b.still += 1
		if b.still > 9: _rest(b)
	else: b.still = 0
	if b.run > MAX_RUN and b.z <= 0.0: _rest(b)

func _rest(b: Ball) -> void:
	b.vx = 0.0; b.vy = 0.0; b.st = Ball.REST; b.z = 0.0

func _lose(b: Ball, why: String) -> void:
	say(why, b); b.how = why; b.st = Ball.OUT if why == "out" else Ball.SPLASH; b.vx = 0.0; b.vy = 0.0; b.vz = 0.0; b.z = 0.0

func _sub(b: Ball, t: float, dt: float) -> void:
	var s := at(b.x, b.y); var air := b.z > 0.0 or b.vz > 0.0
	# leaving a ramp or a ledge
	if not air:
		if b.ramp >= 0 and s != RAMP + b.ramp:
			var va: float = b.vx * DX[b.ramp] + b.vy * DY[b.ramp]
			if va > 45.0: b.vz = va * (0.52 if grav > 500.0 else 0.33); b.z = 0.01; air = true; say("jump", b, va / VMAX)
			b.ramp = -1
		if b.led >= 0 and s != LEDGE + b.led:
			var vl: float = b.vx * DX[b.led] + b.vy * DY[b.led]
			if vl > 0.0: b.z = 7.0; b.vz = 10.0; air = true; say("drop", b)
			b.led = -1
	if air:
		b.vz -= grav * dt; b.z += b.vz * dt
		var top := s == WALL or s == BLOCK or s == MILL or (s >= SQ and s <= SC and _in_slant(s, b))
		if top and b.vz < 0.0 and b.z < 9.0: b.z = 9.0; b.vz = 85.0; say("tock", b)
		elif b.z <= 0.0:
			b.z = 0.0
			if s == VOID: _lose(b, "out"); return
			if s == WATER or s == LAVA or s == PIT: _lose(b, ["splash", "burn", "", "fall"][s - WATER]); return
			if b.vz < -75.0: b.vz *= -0.36; b.z = 0.01; say("land", b, minf(1.0, -b.vz / 90.0))
			else: b.vz = 0.0
	else:
		var fa := 110.0; var dr := 0.35; var ax := 0.0; var ay := 0.0
		match s:
			VOID: _lose(b, "out"); return
			WATER: _lose(b, "splash"); return
			LAVA: _lose(b, "burn"); return
			PIT: _lose(b, "fall"); return
			SAND: fa = 330.0; dr = 1.6
			TAR: fa = 200.0; dr = 4.5
			ICE: fa = 14.0; dr = 0.05
			PLANK: fa = 95.0
			JELLY:
				if b.boost == 0:
					b.vz = 205.0 if grav > 500.0 else 165.0; b.boost = 20; b.z = 0.01; say("boing", b); var q := sqrt(b.vx * b.vx + b.vy * b.vy)
					if q > 1.0 and q < 105.0: b.vx *= 105.0 / q; b.vy *= 105.0 / q
			_:
				if s >= SLOPE and s < BELT: ax = 175.0 * DX[s - SLOPE]; ay = 175.0 * DY[s - SLOPE]
				elif s >= BELT and s < BOOST:
					var k := s - BELT; ax = clampf(95.0 * DX[k] - b.vx, -14.0, 14.0) * 30.0 if DX[k] != 0 else 0.0; ay = clampf(95.0 * DY[k] - b.vy, -14.0, 14.0) * 30.0 if DY[k] != 0 else 0.0
					if DX[k] != 0: ay = -b.vy * 1.2
					else: ax = -b.vx * 1.2
					fa = 0.0; dr = 0.0
				elif s >= BOOST and s < RAMP:
					if b.boost == 0: var k := s - BOOST; b.vx = b.vx * 0.35 + 385.0 * DX[k]; b.vy = b.vy * 0.35 + 385.0 * DY[k]; b.boost = 12; say("boost", b)
				elif s >= RAMP and s < LEDGE: b.ramp = s - RAMP; fa = 40.0; var q := -40.0 if b.vx * DX[b.ramp] + b.vy * DY[b.ramp] > 135.0 else -430.0; ax = q * DX[b.ramp]; ay = q * DY[b.ramp]
				elif s >= LEDGE and s < JELLY: b.led = s - LEDGE; ax = 260.0 * DX[b.led]; ay = 260.0 * DY[b.led]
		for o in forces:
			var dx := o.a.x - b.x; var dy := o.a.y - b.y
			match o.kind:
				"tilt":
					if o.rect.has_point(Vector2(b.x, b.y)):
						var q := o.f * sin(TAU * (t / o.per + o.ph))
						if o.ax == 0: ax += q
						else: ay += q
				"wind":
					if o.rect.has_point(Vector2(b.x, b.y)) and o.live(t): ax += o.f * DX[o.dir]; ay += o.f * DY[o.dir]
				_:
					var d := sqrt(dx * dx + dy * dy)
					if d < o.r and d > 1.0:
						dx /= d; dy /= d
						match o.kind:
							"mag": var q := o.f * (1.0 - d / o.r) + (o.f * 0.25); ax += dx * q; ay += dy * q
							"bowl": var q := o.f * minf(1.0, d / (o.r * 0.55)); ax += dx * q; ay += dy * q
							"crater":
								if d > o.r0: var q := o.f * sin(PI * (d - o.r0) / (o.r - o.r0)); ax -= dx * q; ay -= dy * q
								else: var q := o.f * 1.1 * sin(PI * minf(1.0, d / o.r0) * 0.8); ax += dx * q; ay += dy * q
							"swirl": var q := o.f * minf(1.0, 1.6 * (1.0 - d / o.r) + 0.3); ax += -dy * q + dx * o.inn; ay += dx * q + dy * o.inn
		var cx := cup.x - b.x; var cy := cup.y - b.y; var cd := sqrt(cx * cx + cy * cy); var v := sqrt(b.vx * b.vx + b.vy * b.vy)
		if cd < 12.0 and v < 130.0 and cd > 0.5: ax += cx / cd * 190.0; ay += cy / cd * 190.0
		if cd < 7.5:
			if v < 215.0: b.st = Ball.CUP; b.vx = 0.0; b.vy = 0.0; b.x = cup.x; b.y = cup.y; say("cup", b); return
			if b.lip == 0: b.lip = 20; b.vx *= 0.72; b.vy *= 0.72; b.vz = 45.0; b.z = 0.01; say("lip", b)
		if b.lip > 0: b.lip -= 1
		b.vx += ax * dt; b.vy += ay * dt; v = sqrt(b.vx * b.vx + b.vy * b.vy)
		if v > 0.0: var k := maxf(0.0, v - (fa + dr * v) * dt) / v; b.vx *= k; b.vy *= k
	b.x += b.vx * dt; b.y += b.vy * dt
	_tiles(b)
	for o in solids:
		match o.kind:
			"mill":
				if b.z < 40.0 and o.mill_shut(t): _box(b, o.rect, 0.7, "tock")
			"gate":
				if b.z < 14.0 and o.shut(t): _box(b, o.rect, 0.7, "zap" if o.skin == "laser" else "tock")
			"move", "swing":
				if b.z >= 12.0: continue
				var p := o.pos(t)
				if absf(p.x - b.x) > o.r + R + 2.0 or absf(p.y - b.y) > o.r + R + 2.0: continue
				var q := o.pos(t + 0.01); var mv := Vector2.ZERO
				if q.distance_squared_to(p) < 40.0: mv = (q - p) * 100.0
				_circle(b, p.x, p.y, o.r, 0.92, mv.x, mv.y, "bonk")
			"big":
				if b.z < 30.0: _circle(b, o.a.x, o.a.y, o.r, 0.8, 0.0, 0.0, "tock")
			"spin":
				if b.z < 12.0: _spin(b, o, t)
	if b.z <= 3.0 and b.imm == 0:
		for o in takers:
			if o.kind == "loop":
				var va: float = b.vx * DX[o.dir] + b.vy * DY[o.dir]
				if absf(b.x - o.a.x) < 26.0 and absf(b.y - o.a.y) < 7.0 and va > 0.0:
					if va >= o.minv: _carry(b, o.a.x + DX[o.dir] * 14.0, o.a.y + DY[o.dir] * 14.0, 0.62, 0.0, b.vx * 0.94, b.vy * 0.94, "loop"); b.hx = o.a.x; b.hy = o.a.y
					else: b.vx -= 1.75 * va * DX[o.dir]; b.vy -= 1.75 * va * DY[o.dir]; b.imm = 20; say("lip", b)
					return
				continue
			var dx := o.a.x - b.x; var dy := o.a.y - b.y; var rr := o.r if o.kind != "pipe" and o.kind != "portal" else (o.r if o.r > 8.5 else 9.5)
			if dx * dx + dy * dy > rr * rr: continue
			match o.kind:
				"pipe": var v := maxf(95.0, sqrt(b.vx * b.vx + b.vy * b.vy) * 0.7); _carry(b, o.b.x, o.b.y, clampf(o.a.distance_to(o.b) / 260.0, 0.35, 1.1), 0.0, DX[o.dir] * v, DY[o.dir] * v, "pipe")
				"portal": var v := maxf(110.0, sqrt(b.vx * b.vx + b.vy * b.vy) * 0.85); _carry(b, o.b.x, o.b.y, 0.22, 0.0, DX[o.dir] * v, DY[o.dir] * v, "portal")
				"cannon": var d := (o.b - o.a).normalized() * 55.0; _carry(b, o.b.x, o.b.y, 0.75 + o.a.distance_to(o.b) / 420.0, 46.0, d.x, d.y, "cannon")
				"gey":
					if not o.live(t): continue
					if o.has_b: var d := (o.b - o.a).normalized() * 45.0; _carry(b, o.b.x, o.b.y, 0.95, 52.0, d.x, d.y, "gey")
					else: b.vz = 190.0; b.z = 0.01; b.imm = 30; say("boing", b); var q := sqrt(dx * dx + dy * dy); if q > 1.0: b.vx = b.vx * 0.7 - dx / q * 55.0; b.vy = b.vy * 0.7 - dy / q * 55.0
			return

func _carry(b: Ball, x: float, y: float, secs: float, arc: float, vx: float, vy: float, how: String) -> void:
	b.st = Ball.HELD; b.hold = secs; b.hold_t = secs; b.arc = arc; b.hx = b.x; b.hy = b.y; b.ex = x; b.ey = y; b.evx = vx; b.evy = vy; b.how = how; say(how, b)

func _in_slant(s: int, b: Ball) -> bool:
	var lx := b.x - floorf(b.x / T) * T; var ly := b.y - floorf(b.y / T) * T
	match s:
		SQ: return lx + ly < T
		SE: return T - lx + ly < T
		SZ: return lx + T - ly < T
	return 2.0 * T - lx - ly < T

func _hit(b: Ball, nx: float, ny: float, e: float, what: String, wx := 0.0, wy := 0.0) -> void:
	var rx := b.vx - wx; var ry := b.vy - wy; var d := rx * nx + ry * ny
	if d < 0.0:
		b.vx -= (1.0 + e) * d * nx; b.vy -= (1.0 + e) * d * ny
		if d < -14.0: say(what, b, minf(1.0, -d / 260.0))

func _box(b: Ball, q: Rect2, e: float, what: String) -> void:
	var x0 := q.position.x; var y0 := q.position.y; var x1 := x0 + q.size.x; var y1 := y0 + q.size.y
	var px := clampf(b.x, x0, x1); var py := clampf(b.y, y0, y1); var dx := b.x - px; var dy := b.y - py; var d2 := dx * dx + dy * dy
	if d2 >= R * R: return
	if d2 > 0.0001: var d := sqrt(d2); dx /= d; dy /= d; b.x = px + dx * R; b.y = py + dy * R; _hit(b, dx, dy, e, what); return
	var l := b.x - x0; var r := x1 - b.x; var u := b.y - y0; var n := y1 - b.y; var m := minf(minf(l, r), minf(u, n))
	if m == u: b.y = y0 - R; _hit(b, 0.0, -1.0, e, what)
	elif m == n: b.y = y1 + R; _hit(b, 0.0, 1.0, e, what)
	elif m == l: b.x = x0 - R; _hit(b, -1.0, 0.0, e, what)
	else: b.x = x1 + R; _hit(b, 1.0, 0.0, e, what)

func _circle(b: Ball, cx: float, cy: float, r: float, e: float, wx: float, wy: float, what: String, kick := 0.0) -> void:
	var dx := b.x - cx; var dy := b.y - cy; var d2 := dx * dx + dy * dy; var m := r + R
	if d2 >= m * m: return
	var d := sqrt(d2)
	if d < 0.01: dx = 0.0; dy = 1.0; d = 1.0
	dx /= d; dy /= d; b.x = cx + dx * m; b.y = cy + dy * m; _hit(b, dx, dy, e, what, wx, wy)
	if kick > 0.0:
		var v := b.vx * dx + b.vy * dy
		if v < kick: b.vx += dx * (kick - v); b.vy += dy * (kick - v)

func _spin(b: Ball, o: HObj, t: float) -> void:
	var dx := b.x - o.a.x; var dy := b.y - o.a.y; var d := sqrt(dx * dx + dy * dy)
	if d > o.r + R + 4.0: return
	_circle(b, o.a.x, o.a.y, o.hub, 0.75, 0.0, 0.0, "tock"); var th := o.angle(t); var om := o.omega(t)
	for i in o.arms:
		var a := th + TAU * i / o.arms; var ux := cos(a); var uy := sin(a); var l := clampf(dx * ux + dy * uy, 0.0, o.r); var qx := dx - ux * l; var qy := dy - uy * l; var q := sqrt(qx * qx + qy * qy); var m := R + 3.0
		if q < m:
			if q < 0.01: qx = -uy; qy = ux; q = 1.0
			qx /= q; qy /= q; b.x = o.a.x + ux * l + qx * m; b.y = o.a.y + uy * l + qy * m; _hit(b, qx, qy, 0.7, "bonk", -om * uy * l, om * ux * l); dx = b.x - o.a.x; dy = b.y - o.a.y

func _tiles(b: Ball) -> void:
	var x0 := int(floorf((b.x - R) / T)); var x1 := int(floorf((b.x + R) / T)); var y0 := int(floorf((b.y - R) / T)); var y1 := int(floorf((b.y + R) / T))
	# straight-on tiles first, so a seam between two walls never catches the ball
	for pass_ in 2:
		for ty in range(y0, y1 + 1):
			for tx in range(x0, x1 + 1):
				if tx < 0 or ty < 0 or tx >= w or ty >= h: continue
				var s := g[ty * w + tx]
				if s == FELT or s == VOID: continue
				var px := tx * T; var py := ty * T; var mid := b.x >= px and b.x <= px + T or b.y >= py and b.y <= py + T
				if (pass_ == 0) != mid: continue
				match s:
					WALL, BLOCK, MILL:
						if b.z < (9.0 if s != MILL and tall[ty * w + tx] == 0 else 90.0): _box(b, Rect2(px, py, T, T), 0.78, "tock")
					POST:
						if b.z < 14.0: _circle(b, px + 8.0, py + 8.0, 6.0, 0.75, 0.0, 0.0, "tock")
					BUMPER:
						if b.z < 12.0: var v0 := b.vx * b.vx + b.vy * b.vy; _circle(b, px + 8.0, py + 8.0, 7.0, 0.9, 0.0, 0.0, "bump", 210.0 if v0 > 100.0 else 0.0)
					SQ, SE, SZ, SC:
						if b.z < 9.0 or tall[ty * w + tx] == 1:
							var nx := 0.70710678 * (1.0 if s == SQ or s == SZ else -1.0); var ny := 0.70710678 * (1.0 if s == SQ or s == SE else -1.0); var lx := b.x - px - 8.0; var ly := b.y - py - 8.0; var d := lx * nx + ly * ny; var al := absf(-lx * ny + ly * nx)
							if d < R and d > -12.0 and al < 11.4: b.x += nx * (R - d); b.y += ny * (R - d); _hit(b, nx, ny, 0.78, "tock")
					_:
						if s >= LEDGE and s < JELLY and b.z < 6.0:
							var k := s - LEDGE
							if k == 2 and b.y > py + T and b.vy < 0.0: b.y = py + T + R; _hit(b, 0.0, 1.0, 0.55, "tock")
							elif k == 0 and b.y < py and b.vy > 0.0: b.y = py - R; _hit(b, 0.0, -1.0, 0.55, "tock")
							elif k == 1 and b.x > px + T and b.vx < 0.0: b.x = px + T + R; _hit(b, 1.0, 0.0, 0.55, "tock")
							elif k == 3 and b.x < px and b.vx > 0.0: b.x = px - R; _hit(b, -1.0, 0.0, 0.55, "tock")
