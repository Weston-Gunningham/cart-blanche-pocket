class_name Brain extends RefCounted
## Picks shots for computer players. It only tries shots with the same physics you play with,
## then adds a human-sized miss, so a weak rival loses for believable reasons.
const TIERS := [
	{"id": "wobbles", "name": "Wobbles", "tag": "Rookie", "blurb": "Steers with hope.", "ang": 9.0, "pow": 0.26, "looks": 9, "refine": 0, "think": 1.2},
	{"id": "dents", "name": "Dents", "tag": "Casual", "blurb": "Has hit every windmill at least once.", "ang": 3.6, "pow": 0.13, "looks": 22, "refine": 6, "think": 1.2},
	{"id": "duchess", "name": "The Duchess", "tag": "Pro", "blurb": "Reads slopes. Judges your shoes.", "ang": 1.5, "pow": 0.06, "looks": 48, "refine": 18, "think": 1.5},
	{"id": "cupzilla", "name": "Cupzilla", "tag": "Legend", "blurb": "Plays three bounces ahead.", "ang": 0.5, "pow": 0.022, "looks": 90, "refine": 30, "think": 1.9, "sure": 4, "most": 170},
]
var hole: Hole
var nav: Nav
var ball: Ball
var t := 0.0
var tier: Dictionary
var rnd: RandomNumberGenerator
var best_s := INF
var best_a := 0.0
var best_p := 0.4
var done := false
var _list: Array = []
var _i := 0
var _b: Ball
var _a := 0.0
var _p := 0.0
var _here := 0.0
var _n := 0
var _sims := 0
var _chk := -1 ## which slightly-off copy of a sinking shot is being tried, or -1
var _cand := [0.0, 0.0]
var _sum := 0.0

func _init(hh: Hole, nn: Nav, b: Ball, clock: float, tr: Dictionary, r: RandomNumberGenerator) -> void:
	hole = hh; nav = nn; ball = b; t = clock; tier = tr; rnd = r; _here = nav.dist(b.x, b.y); var to := (hh.cup - Vector2(b.x, b.y)).angle(); var straight := hh.cup.distance_to(Vector2(b.x, b.y)); var dirs: Array = []
	for i in 24:
		var a := TAU * i / 24.0; var s := 0.0
		for d: float in [18.0, 36.0]:
			var v := nav.dist(b.x + cos(a) * d, b.y + sin(a) * d); s += 160.0 if v > 9000.0 else v - _here
		dirs.append([s, a])
	dirs.sort_custom(func(p, q): return p[0] < q[0]); var main: float = dirs[0][1]; best_a = main; best_p = pow_for(minf(_here, 180.0))
	if _here < straight * 1.3 + 16.0:
		for k in [1.0, 1.12, 0.93, 1.3]: _list.append([to, pow_for(straight * k)])
	for p in [0.95, 0.72, 0.5, 0.34]: _list.append([main, p])
	while _list.size() < tier.looks:
		var k := rnd.randf(); var a: float = main + (rnd.randf() - 0.5) * 0.9 if k < 0.6 else (to + (rnd.randf() - 0.5) * 0.5 if k < 0.8 else dirs[rnd.randi() % 6][1] + (rnd.randf() - 0.5) * 0.3); _list.append([a, 0.12 + 0.88 * rnd.randf()])
	_next()

static func pow_for(d: float) -> float: ## power that rolls about d pixels on flat felt
	return Hole.speed_power(sqrt(2.0 * 118.0 * maxf(4.0, d)) * (1.0 + d * 0.0011))

func _next() -> void:
	_chk = -1
	if _i >= _list.size() + tier.refine or best_s < -900.0 or _sims > tier.get("most", 999): done = true; return
	if _i < _list.size(): _a = _list[_i][0]; _p = _list[_i][1]
	else: var w := 1.0 - float(_i - _list.size()) / float(tier.refine); _a = best_a + (rnd.randf() - 0.5) * 0.22 * w; _p = clampf(best_p + (rnd.randf() - 0.5) * 0.2 * w, 0.03, 1.0)
	_i += 1; _roll()
func _roll() -> void: _b = ball.copy(); _b.shoot(_a, _p); _n = 0; _sims += 1
func _nudge() -> void: _a = _cand[0] + [1.0, -1.0, 0.0, 0.0][_chk] * deg_to_rad(tier.ang) * 1.3; _p = clampf(_cand[1] * (1.0 + [0.0, 0.0, 1.0, -1.0][_chk] * tier.pow * 1.3), 0.02, 1.0); _roll()

## Work for a while. Returns true when finished.
func think(usec: int) -> bool:
	var ev = hole.ev; hole.ev = null; var t0 := Time.get_ticks_usec()
	while not done:
		for k in 24:
			hole.step(_b, t + _n * Hole.DT); _n += 1
			if _b.st != Ball.ROLL and _b.st != Ball.HELD:
				var s := -1000.0 if _b.st == Ball.CUP else (_here + 160.0 if _b.st != Ball.REST else nav.dist(_b.x, _b.y)); s += _p * 6.0
				if _chk < 0 and s < -900.0 and tier.get("sure", 0) > 0: _cand = [_a, _p]; _sum = s; _chk = 0; _nudge(); break ## it drops: would it still drop a little off line?
				if _chk >= 0:
					_sum += s; _chk += 1
					if _chk < tier.sure: _nudge(); break
					_a = _cand[0]; _p = _cand[1]; s = _sum / (tier.sure + 1)
				if s < best_s: best_s = s; best_a = _a; best_p = _p
				_next(); break
		if usec > 0 and Time.get_ticks_usec() - t0 > usec: break
	hole.ev = ev; return done

## Nothing helps right now, so a gate is probably shut: better to wait and look again.
func stuck() -> bool: return best_s > _here - 12.0

func human() -> Array: ## [angle, power] with this player's usual error
	return [best_a + _g() * deg_to_rad(tier.ang), clampf(best_p * (1.0 + _g() * tier.pow), 0.02, 1.0)]

func _g() -> float: return rnd.randfn(0.0, 1.0)
