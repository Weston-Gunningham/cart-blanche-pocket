class_name Golfer extends RefCounted
## One player in a round: a person, a ball and a score. Computer players also decide things here.
var id := ""
var name := ""
var look := {}
var walker: Walker
var world: World
var ball: Ball = null
var hole := -1
var strokes := 0
var scores: Array = []
var fin := false
var tier := -1
var remote := false
var away := false
var tag := -1
var roll := 0.0
var t0 := 0.0
var k := 0
var lost := 0.0 ## seconds until a lost ball comes back
var final = null ## what the owner says about where the ball stopped
var brain: Brain
var plan: Array = []
var waits := 0
var walk_t := 0.0
var away_t := 0.0 ## how long the walk to the ball has taken
var rnd := RandomNumberGenerator.new()
var turbo := false
var swing_t := 0.0 ## holds the follow-through
func _init(w: World, i: String, n: String, l: Dictionary, wk: Walker) -> void: world = w; id = i; name = n; look = l; walker = wk; rnd.randomize()
func at() -> Vector2: return Vector2(world.pos[hole]) * 16.0 + Vector2(ball.x, ball.y)
func place(h: int, p: Vector2) -> void: hole = h; ball = Ball.new(); ball.put(p.x, p.y); strokes = 0; fin = false; lost = 0.0; final = null; brain = null; plan = []; waits = 0; k = 0
func drop() -> void: hole = -1; ball = null; brain = null; plan = []; walker.free_pos = null; walker.pose = -1
func shoot(ang: float, power: float, clock: float) -> void: ball.shoot(ang, power); t0 = clock; k = 0; strokes += 1; final = null; brain = null; plan = []; waits = 0
var moving: bool:
	get: return ball != null and (ball.st == Ball.ROLL or ball.st == Ball.HELD)
## Rolls the ball up to the shared clock. Returns "", rest, cup or lost.
func run(clock: float, seen: Array) -> String:
	if ball == null: return ""
	if moving:
		var hh := world.holes[hole]; hh.ev = seen; var n := 0
		while moving and (t0 + k * Hole.DT <= clock or turbo) and n < 900: roll += sqrt(ball.vx * ball.vx + ball.vy * ball.vy) * Hole.DT; hh.step(ball, t0 + k * Hole.DT); k += 1; n += 1
		hh.ev = null
		if moving: return ""
		if ball.st == Ball.CUP: return "cup"
		if ball.st == Ball.REST: return "rest"
		lost = 0.0 if turbo else 0.9; return "lost"
	return ""
func revive() -> void: ball.put(ball.lx, ball.ly); strokes += 1; lost = 0.0
func near(p: Vector2) -> bool: return walker.pos.distance_to(p + Vector2(0, 5)) < 21.0
func stance(ang: float, back := 0.0) -> void: ## stand at the ball, ready to hit along ang
	var u := Vector2(cos(ang), sin(ang)); var n := Vector2(u.y, -u.x)
	if n.y > 0.35 or (absf(n.y) <= 0.35 and n.x > 0.0): n = -n ## stand above or left of the ball so it stays in sight
	var b := at(); walker.free_pos = b + Vector2(n.x * 13.0, n.y * 9.0 + 6.0); walker.pose = 0; walker.pose_ang = ang; walker.back = back; walker.putt_at = b; walker.dir = (3 if n.x > 0.0 else 1) if absf(n.x) > 0.72 else 2
func unstance() -> void:
	if walker.free_pos == null: return
	_down(walker.putt_at + Vector2(0, 10))
func unstance_here() -> void: _down(walker.pos)
func _down(other: Vector2) -> void: ## stand right where the stance was, or as near as there is room
	var q := walker.pos - Vector2(8, 14); var d := walker.dir; walker.free_pos = null; walker.pose = -1; walker.back = 0.0
	if world.room_for(q + Walker.MID, Walker.BOX): walker.set_down(q); walker.route = []
	else: walker.put(world.near_tile(other), d)
## Computer players: get to the ball, think, swing. Returns [angle, power] on the frame of the shot.
func act(dt: float, clock: float, usec: int) -> Array:
	if walker.back < 0.0: walker.back = minf(0.0, walker.back + dt * 1.2)
	if fin and walker.free_pos != null and walker.back >= 0.0: unstance_here()
	if fin or ball == null or ball.st != Ball.REST or lost > 0.0: return []
	if walker.free_pos != null and brain == null and not near(at()): unstance_here()
	var p := at()
	if walker.free_pos == null and not near(p):
		away_t += dt; walker.surefoot = true
		if away_t > 7.0 and not walker.busy: away_t = 0.0; walker.zip(world.near_tile(p + Vector2(0, 8))); return []
		if walker.busy or not walker.route.is_empty(): return []
		walk_t -= dt
		if walk_t <= 0.0:
			walk_t = 0.4; var t := world.near_tile(p + Vector2(0, 8)); var far := (Vector2(t) - Vector2(walker.tile)).length()
			if turbo: walker.put(t)
			elif far > 26.0: walker.zip(t)
			else:
				walker.route = world.path(walker.at, t)
				if walker.route.is_empty() and t != walker.tile: walker.zip(t)
				elif t == walker.tile: stance(PI * -0.5)
		return []
	if walker.busy: return []
	away_t = 0.0; var tr: Dictionary = Brain.TIERS[tier]
	if brain == null:
		if turbo: brain = Brain.new(world.holes[hole], world.nav(hole), ball, clock, tr, rnd)
		else: brain = Brain.new(world.holes[hole], world.nav(hole), ball, clock + tr.think + rnd.randf() * 0.5 + 0.4, tr, rnd)
		plan = []; stance(brain.best_a)
	if not brain.done: brain.think(usec)
	if turbo and not brain.done: return []
	if turbo: return brain.human()
	if brain.done and plan.is_empty():
		if brain.stuck() and waits < 5: waits += 1; brain = null; return []
		plan = brain.human()
	var left := brain.t - clock; var a: float = brain.best_a
	stance(a if plan.is_empty() else plan[0], clampf(1.0 - left / 0.5, 0.0, 1.0) * (0.3 + brain.best_p * 0.7) if left < 0.5 else 0.0)
	if left > 0.0: return []
	var out := plan if not plan.is_empty() else brain.human(); return out
