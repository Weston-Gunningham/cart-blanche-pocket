class_name Walker extends RefCounted
## Somebody in the park: walking, driving, hopping, flying. Goes any way at all; the tiles only decide what is solid.
const WALK := 76.0 ## pixels a second
const DRIVE := 200.0
const MID := Vector2(8, 10) ## from the corner of where someone stands to the middle of their feet
const BOX := Vector2(4.5, 3.5) ## half of the patch those feet need
const ANG := [-PI / 2, 0.0, PI / 2, PI]
var at := Vector2.ZERO ## the corner of where they stand: a tile's own corner when right in the middle of it
var tile := Vector2i.ZERO ## the tile under their feet
var wish := Vector2.ZERO ## where the thumb points and how hard, up to 1 long
var manual := false ## steered by wish
var vel := Vector2.ZERO
var rush := 0.0 ## cart speed
var head := PI / 2 ## the way they face, any angle
var dir := 2: ## the nearest of up, right, down, left: which picture to show
	set(v): dir = v; head = ANG[v]
var rolling := false ## feet or wheels are moving
var gait := 0.0 ## tiles walked, for the legs
var knock := -1 ## what the last step ran into, World.BLOCK or World.DOOR
var push := 0.0 ## seconds leaning on something
var from := Vector2.ZERO ## a jump or flight goes from here
var to := Vector2.ZERO
var p := 1.0 ## how far along it is; 1 when on the ground
var rate := 1.0
var hop := 0.0 ## how high it goes
var track: Array = [] ## where someone else's phone said they were: [its time, corner, way they face, a jump from there or null]
var lag := INF ## the least their time has been behind ours
var eased := INF ## the same, but it only ever changes a little at a time
const DELAY := 0.2 ## friends are shown this much late, so an uneven connection still looks even
var ride := "" ## in somebody else's cart: whose
var since := 0.0 ## and since when, by the room's clock
var seated := false ## and that cart is there, so they are drawn as part of it
var mates: Array = [] ## who sits in this one's cart, longest first
var riding := false
var spin := 0.0 ## seconds left spinning
var spin_to := Vector2i.ZERO
var spin_up := false
var flat := 0.0 ## seconds left squashed
var poof := 0.0
var mood := ""
var mood_t := 0.0
var idle := 0.0
var look := {}
var name := ""
var route: Array = [] ## places to go, in a straight line each: [corner, height of the jump there or 0]
var hidden := false
var frame := -1 ## during a match: the picture to show, see Look.people. -1 walks as usual
var mirror := false
var rise := 0.0 ## how high a jump in a match has taken them
var gear := "" ## a racket or paddle in the hand: r.tennis, r.paddle
var gear_ang := 0.0 ## where it points, clockwise from the right
var free_pos = null ## set while putting: stands beside the ball
var pose := -1
var swing := 0.0
var pose_ang := 0.0
var putt_at := Vector2.ZERO ## where the ball was
var back := 0.0 ## how far the club is drawn back
var on_sound := Callable()
var on_arrive := Callable() ## a new tile
var on_fly := Callable() ## a jump begins
var data := {} ## what a park golfer is about
var asked := false
var surefoot := false ## belts and pads don't move this one
var tier_done := false
var think := 1.0
var bump_t := 0.0
var gone := 0.0 ## seconds out of sight, inside a pipe
func _init(l := {}, n := "") -> void: look = l if not l.is_empty() else Look.make(); name = n
var foot: bool: ## walking, so trees and hedges don't stop them
	get: return not riding
static func under(q: Vector2) -> Vector2i: return Vector2i(floori((q.x + MID.x) / 16.0), floori((q.y + MID.y) / 16.0))
func set_down(q: Vector2) -> void: at = q; tile = under(q); from = q; to = q; p = 1.0; hop = 0.0; vel = Vector2.ZERO; rush = 0.0; push = 0.0; track = []
func put(t: Vector2i, d := -1) -> void: set_down(Vector2(t) * 16.0); route = []; if d >= 0: dir = d
var pos: Vector2: ## the point between the feet
	get: return free_pos if free_pos != null else (from.lerp(to, p) if p < 1.0 else at) + Vector2(8, 14)
var mid: Vector2: ## the middle of the feet, for reaching things
	get: return at + MID
var busy: bool:
	get: return p < 1.0 or spin > 0.0
func lift() -> float: return 4.0 * hop * p * (1.0 - p) if p < 1.0 else 0.0
func say(s: String) -> void: if on_sound.is_valid(): on_sound.call(s)
func feel(m: String, t := 0.9) -> void: mood = m; mood_t = t
func face(a: float) -> void: ## turn to any angle; the picture changes a little late so it doesn't flicker on diagonals
	var d := dir
	if absf(angle_difference(ANG[d], a)) > PI / 4 + 0.12: d = posmod(roundi(a / (PI / 2)) + 1, 4)
	dir = d; head = a
func fly(q: Vector2, h: float, secs: float) -> void:
	from = at; to = q; p = 0.0; hop = h; rate = 1.0 / maxf(0.05, secs)
	if on_fly.is_valid(): on_fly.call(q, h, secs)
func climb(who: String, t: float) -> void: ## into someone's cart, with a little hop
	ride = who; since = t; riding = false; route = []; track = []; vel = Vector2.ZERO; rush = 0.0; spin = 0.0; gone = 0.0; from = at; to = at; p = 0.0; hop = 12.0
func zip(t: Vector2i) -> void: ## spin up, land somewhere else
	track = []; spin = 0.9; spin_to = t; spin_up = true; route = []; vel = Vector2.ZERO; rush = 0.0; say("zip")
func update(dt: float, world: World) -> void:
	knock = -1; rolling = false
	if mood_t > 0.0: mood_t -= dt
	if flat > 0.0: flat -= dt; vel = Vector2.ZERO; rush = 0.0
	if poof > 0.0: poof -= dt
	if swing > 0.0: swing -= dt
	if bump_t > 0.0: bump_t -= dt
	if gone > 0.0: gone -= dt
	if ride != "": ## the driver decides where this one goes
		gait = 0.0; idle = 0.0
		if p < 1.0: p = minf(1.0, p + dt * 4.0)
		return
	if spin > 0.0:
		spin -= dt; dir = [2, 3, 0, 1][int(spin * 16.0) % 4]
		if spin_up and spin <= 0.45: spin_up = false; put(spin_to); say("land")
		if spin <= 0.0: dir = 2
		return
	if p < 1.0:
		p += dt * rate; idle = 0.0
		if p >= 1.0: p = 1.0; hop = 0.0; at = to; tile = under(at); _arrive(world, true)
		return
	if free_pos != null or flat > 0.0: return
	if not track.is_empty(): _trail(dt)
	elif not route.is_empty(): _follow(world, dt)
	elif manual: _steer(world, dt)
	if rolling: idle = 0.0
	else: idle += dt; gait = 0.0
func _moved(world: World) -> void:
	var t := under(at)
	if t != tile: tile = t; _arrive(world, false)
# ---- your own steering
func _steer(world: World, dt: float) -> void:
	var s := world.surface(tile.x, tile.y); var m := minf(1.0, wish.length()); var want := Vector2.ZERO
	if riding:
		if m > 0.0: ## the nose swings round, slower the faster you go
			var a := wish.angle(); face(rotate_toward(head, a, lerpf(15.0, 6.5, rush / DRIVE) * dt)); var off := absf(angle_difference(head, a)); var top := DRIVE * m * (1.0 - 0.6 * minf(1.0, off / 1.6))
			rush = maxf(rush, 70.0 * m); rush = move_toward(rush, top, (170.0 if top > rush else 520.0) * dt)
		else: rush = move_toward(rush, 0.0, 480.0 * dt)
		want = Vector2.from_angle(head) * rush
	elif m > 0.0: face(wish.angle()); want = wish.normalized() * WALK * lerpf(0.45, 1.0, m) * (0.78 if world.woods(tile.x, tile.y) else 1.0) ## pushing through leaves is slower
	vel = vel.move_toward(want, (190.0 if s == Hole.ICE else 1500.0) * dt)
	var d := vel * dt
	if s >= Hole.BELT and s < Hole.BOOST: d += Vector2(Hole.DX[s - Hole.BELT], Hole.DY[s - Hole.BELT]) * 60.0 * dt
	if d == Vector2.ZERO: push = 0.0; return
	var was := at; var hit := Vector2i.ZERO; var n := ceili(maxf(absf(d.x), absf(d.y)) / 3.0)
	for i in n: hit = _nudge(world, d / n)
	var went := at - was; gait += went.length() / 16.0; rolling = m > 0.0 or went.length() > 8.0 * dt
	if riding and hit != Vector2i.ZERO: rush = minf(rush, maxf(60.0, went.length() / dt)) ## scraping along slows you down
	var u := wish.normalized(); var k := -1
	if hit.x != 0 and absf(u.x) > 0.72 and signf(u.x) == hit.x: k = 1 if hit.x > 0 else 3
	elif hit.y != 0 and absf(u.y) > 0.72 and signf(u.y) == hit.y: k = 2 if hit.y > 0 else 0
	if k >= 0:
		push += dt; knock = World.BLOCK
		if k == 0: for x: float in [0.0, -6.0, 6.0]: if world.door(floori((mid.x + x) / 16.0), tile.y - 1): knock = World.DOOR; return
		if push > 0.09: _hop(world, k)
	else: push = 0.0
	_moved(world)
## Moves a little, one way at a time so you slide along things. Returns which ways were shut.
func _nudge(world: World, v: Vector2) -> Vector2i:
	var hit := Vector2i.ZERO; var stuck := not world.room_for(mid, BOX, foot) ## someone stepped onto your toes: let you out
	for ax in 2:
		var d := Vector2(v.x, 0) if ax == 0 else Vector2(0, v.y)
		if d == Vector2.ZERO: continue
		var q := mid + d
		if world.room_for(q, BOX, foot) or stuck and world.stand(floori(q.x / 16.0), floori(q.y / 16.0), foot): at += d; continue
		var side := Vector2(0, 1) if ax == 0 else Vector2(1, 0); var eased := false
		if absf(v[1 - ax]) < absf(v[ax]) * 0.8: ## nearly past a corner: slip round it
			for j in range(1, 8):
				for e: float in [1.0, -1.0]:
					if not eased and world.room_for(q + side * e * j, BOX, foot) and world.room_for(mid + side * e, BOX, foot): eased = true; at += side * e * minf(j, absf(v[ax]))
				if eased: break
		if not eased: hit[ax] = int(signf(v[ax]))
	return hit
func _hop(world: World, k: int) -> void: ## over a low wall or off a ledge
	var r := world.step(tile.x, tile.y, k, foot)
	if r[0] != World.HOP: return
	var u := Vector2(Hole.DX[k], Hole.DY[k]); var t := Vector2(tile + Vector2i(u) * int(r[1])) * 16.0; var q := t
	if k % 2 == 0: q.x = at.x
	else: q.y = at.y
	if not world.room_for(q + MID, BOX, foot): q = t
	push = 0.0; say("hop"); fly(q, 11.0, clampf(at.distance_to(q) / 135.0, 0.2, 0.42))
# ---- going somewhere without a thumb
func _follow(world: World, dt: float) -> void:
	rush = move_toward(maxf(rush, 70.0), DRIVE * 0.85, 170.0 * dt); var left := (rush if riding else WALK) * dt; rolling = true
	while left > 0.0 and not route.is_empty():
		var w: Array = route[0]; var v: Vector2 = w[0] - at
		if w[1] > 0.0: route.pop_front(); face(v.angle()); say("hop"); fly(w[0], w[1], clampf(v.length() / 135.0, 0.2, 0.5)); return
		var n := minf(left * (0.78 if foot and world.woods(tile.x, tile.y) else 1.0), v.length()); if v.length() > 0.5: face(v.angle())
		var was := at; at = at.move_toward(w[0], n); left -= maxf(n, 0.01); gait += n / 16.0
		if at.distance_to(w[0]) < 0.01: route.pop_front()
		var t := under(at)
		if t != tile and not world.stand(t.x, t.y, foot): at = was; route = []; return ## somebody is in the way now
		_moved(world); if p < 1.0: return
	if route.is_empty(): vel = Vector2.ZERO
static func now() -> float: return Time.get_ticks_usec() / 1e6
## Another phone says: at time u I was at q, facing a, and maybe jumping from there: [corner, height, seconds, out of sight].
func heard(u: float, q: Vector2, a: float, jump = null) -> void:
	var gap := now() - u
	if absf(gap - lag) > 1.0: lag = gap; track = []
	else: lag = minf(gap, lag + 0.0004) ## two clocks never run quite alike
	if track.is_empty() or u - track[-1][0] > 0.25: track = [[u - 0.1, at, head, null]] ## was standing still
	track.append([maxf(u, track[-1][0] + 0.001), q, a, jump])
	if track.size() > 60: track = track.slice(30)
func last() -> Vector2: ## the newest place we were told
	if track.is_empty(): return to if p < 1.0 else at
	return track[-1][3][0] if track[-1][3] != null else track[-1][1]
func _trail(dt: float) -> void: ## go where the other phone went, a moment later
	eased = lag if absf(eased - lag) > 0.5 else move_toward(eased, lag, dt * 0.08); var t := now() - eased - DELAY; var was := at; vel = Vector2.ZERO
	while track.size() > 1 and track[1][0] <= t:
		track.pop_front(); var j = track[0][3]
		if j != null: track[0][3] = null; set_at(track[0][1]); face(track[0][2]); track[0][1] = j[0]; from = at; to = j[0]; p = 0.0; hop = j[1]; rate = 1.0 / j[2]; if j[3]: gone = 0.42
		if j != null: return
	var a: Array = track[0]
	if track.size() > 1 and t > a[0]: var b: Array = track[1]; var k: float = (t - a[0]) / (b[0] - a[0]); at = a[1].lerp(b[1], k); face(lerp_angle(a[2], b[2], k)); vel = (b[1] - a[1]) / (b[0] - a[0])
	else: at = a[1]; face(a[2])
	rush = vel.length(); rolling = rush > 5.0; gait += at.distance_to(was) / 16.0; tile = under(at)
func set_at(q: Vector2) -> void: at = q; tile = under(q)
# ---- what the ground does to you
func _arrive(world: World, landed: bool) -> void:
	var s := world.surface(tile.x, tile.y)
	if s >= 0 and not surefoot:
		var u := Vector2.from_angle(head)
		if s == Hole.JELLY:
			for k: float in [4.0, 3.0, 2.0]: if world.room_for(mid + u * 16.0 * k, BOX): say("boing"); route = []; fly(at + u * 16.0 * k, 30.0, 0.55); break
		elif s >= Hole.BOOST and s < Hole.RAMP:
			var b := Vector2(Hole.DX[s - Hole.BOOST], Hole.DY[s - Hole.BOOST]); var n := 0
			while n < 16 and world.room_for(mid + b * 4.0 * (n + 1), BOX): n += 1
			if n > 2: dir = s - Hole.BOOST; say("boost"); route = []; fly(at + b * 4.0 * n, 0.0, n * 4.0 / 224.0)
		elif s >= Hole.RAMP and s < Hole.LEDGE and riding and not landed and absf(angle_difference(head, ANG[s - Hole.RAMP])) < 0.8:
			for k: float in [6.0, 5.0, 4.0, 3.0]: if world.room_for(mid + u * 16.0 * k, BOX): say("jump"); route = []; fly(at + u * 16.0 * k, 26.0, 0.6); break
	if on_arrive.is_valid(): on_arrive.call()
