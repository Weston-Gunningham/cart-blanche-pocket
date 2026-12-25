extends RefCounted
## A pretend person with a phone, for the tests: sees the ball late, runs to about the right place, swings at about the right time. One of these for every copy of the game.
var g ## the copy of main.gd whose screen this thumb is on
var r := RandomNumberGenerator.new()
func _init(game) -> void: g = game
func play(sport: String, s) -> void: call("_" + sport, s)
func thumb(v: Vector2) -> void: ## a thumb on the glass, pushed this way
	if v.length() < 0.08: g.ctl.fingers = {}
	else: g.ctl.fingers = {0: {"kind": "stick", "from": Vector2(100, 300), "now": Vector2(100, 300) + v.limit_length(1.0) * 26.0, "t": 1.0, "b": "", "far": true, "hist": [[0.0, Vector2.ZERO]]}}
# ---- how a person plays: sees the ball late, runs to about the right place, swings at about the right time
var seen := -1
var go := 0.0
var when := 0.0
var swung := false
var off := Vector2.ZERO
func _way(s) -> Vector2: ## up the screen, mostly to the open side
	var foe := Vector2.ZERO; for q in s.P: if q.team != s.me.team: foe = q.at * s.flip
	var open: float = -signf(foe.x) if r.randf() < 0.65 else (1.0 if r.randf() < 0.5 else -1.0); var k := r.randf(); return Vector2(open * r.randf_range(0.1, 0.6), -1.0).normalized() * r.randf_range(0.35, 0.95) if k > 0.12 else Vector2(open * 0.3, 0.7)
func _tennis(s) -> void:
	var me: Athlete = s.me; thumb(Vector2.ZERO)
	if s.P[s.server] == me and s.st == "serve":
		if s.now > s.st_t + 0.8: s.tap(Vector2.ZERO); when = s.now + s.S.toss[2] + r.randfn(0.0, 0.06)
	elif s.P[s.server] == me and s.st == "toss":
		if s.now >= when: s.flick(Vector2(r.randf_range(-0.12, 0.12) + (0.18 if me.at.x < 0.0 else -0.18), -1.0).normalized() * r.randf_range(0.3, 0.9))
	elif s.st == "rally":
		if s.pt * 1000 + s.n != seen: seen = s.pt * 1000 + s.n; go = s.now + (r.randf_range(0.22, 0.42) if r.randf() < 0.9 else 0.7); swung = false; off = Vector2(r.randfn(0.0, 7.0), r.randfn(0.0, 6.0)); when = INF
		var goal: Vector2 = (me.plan.at + off) if me.plan.has("mine") else s._home(me); if me.plan.has("mine") and when == INF: when = me.plan.t - 0.05 + r.randfn(0.0, 0.085)
		if s.now > go and me.at.distance_to(goal) > 5.0: thumb((goal - me.at) / 14.0 * s.flip)
		if s.now >= when and not swung: swung = true; if s.verdict[2] != "OUT" or r.randf() < 0.4: s.flick(_way(s))
func _pickle(s) -> void: _tennis(s)
func _volley(s) -> void:
	var me: Athlete = s.me; thumb(Vector2.ZERO)
	if s.P[s.server] == me and s.st == "serve":
		if s.now > s.st_t + 0.8: s.tap(Vector2.ZERO); when = s.now + s.S.toss[2] + r.randfn(0.0, 0.06)
	elif s.P[s.server] == me and s.st == "toss":
		if s.now >= when: s.flick(Vector2(r.randf_range(-0.2, 0.2), -1.0).normalized() * r.randf_range(0.3, 0.8))
	elif s.st == "rally":
		if s.pt * 1000 + s.n != seen: seen = s.pt * 1000 + s.n; go = s.now + r.randf_range(0.2, 0.4); swung = false; off = Vector2(r.randfn(0.0, 5.0), r.randfn(0.0, 5.0)); when = INF
		var goal: Vector2 = (me.plan.at + off) if me.plan.has("mine") else me.goal
		if me.plan.has("mine") and when == INF: when = me.plan.t + (0.0 if me.plan.has("jump") else -0.06) + r.randfn(0.0, 0.08)
		if s.now > go and me.at.distance_to(goal) > 5.0: thumb((goal - me.at) / 14.0 * s.flip)
		if s.now >= when and not swung: swung = true; s.flick(_way(s)) if me.plan.has("jump") else s.tap(Vector2.ZERO)
func _hoops(s) -> void: ## walks somewhere, pulls back and lets go when the marker looks right, a moment late
	var me: Athlete = s.me; thumb(Vector2.ZERO)
	if s.P[s.turn] != me: seen = -1; return
	if s.st == "walk" and s.setting:
		if seen != s.n: seen = s.n; off = s._keep(Vector2.from_angle(PI * 0.5 + r.randf_range(-1.2, 1.2)) * r.randf_range(45.0, 125.0)); go = float(r.randi_range(0, 9)); swung = false
		if me.at.distance_to(off) > 5.0: thumb((off - me.at) / 12.0)
		elif go < 3.0 and s.call != int(go) + 1 and not swung: swung = true; s.key("join")
		else: s.key("A"); if s.st == "walk": seen = -1
	elif s.st == "aim":
		if s.loaded <= 0.0: when = s.now + r.randf_range(0.7, 1.5); swung = false; off.x = s.mark() + r.randfn(0.0, 0.02 if s.call != 3 else 0.06); s.pull(Vector2(0, 5.0 + off.x * 100.0), Vector2.ZERO)
		elif not swung and s.now > when and (s.call == 3 or absf(s.shown() - s.mark()) < 0.02 or s.now > when + 2.0): swung = true; when = s.now + maxf(0.0, r.randfn(0.1, 0.06)) ## sees it, then the thumb comes up
		elif swung and s.now > when: s.let_go()
func _bowl(s) -> void: ## steps to one side and rolls at the gap beside the front pin, or at the nearest pin that is left, a dot or two off
	var L = s.lane[s.me.ix]
	if L.st != "aim": seen = -1; return
	if seen < 0:
		seen = 1; when = s.now + r.randf_range(0.8, 1.6); var up: Array = range(10).filter(func(q): return L.missing >> q & 1 == 0); var p := Rack.home(up[0]); for q in up: if Rack.home(q).y > p.y + 1.0: p = Rack.home(q)
		var to := p.x + (3.0 if up[0] == 0 else 0.0); L.x = clampf(10.0 if up[0] == 0 else -to * 0.5, -18.0, 18.0) + r.randfn(0.0, 0.8); go = tan((to - L.x) / (290.0 - p.y)) * 85.0 / 0.16 + r.randfn(0.0, 2.2); s.pull(Vector2(0, 60), Vector2.ZERO); s.pull(Vector2(-go, 60.0 + r.randf_range(0.0, 25.0)), Vector2.ZERO)
	elif s.now > when: s.let_go()
