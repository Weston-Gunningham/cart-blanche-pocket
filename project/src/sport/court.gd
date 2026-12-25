class_name Court extends Sport
## Tennis and pickleball, and what volleyball shares with them. Places are (across, along) from the middle of the net; team 0 plays at along > 0.
## Whoever hits the ball decides where it goes and tells the others. The phone in charge calls the points.
const SP := [
	{"run": 106.0, "slip": 0.8, "reach": 19.0, "high": 34.0, "comfy": 14.0, "r": 3.4, "up": 0.62, "on": 0.66, "ball": "b.tennis", "tail": Color(1, 1, 0.8), "gear": "r.tennis", "sound": "strings", "floor": "court", "tape": "tape", "toss": [20.0, 125.0, 0.42, 0.85]},
	{"run": 98.0, "slip": 0.38, "reach": 17.0, "high": 32.0, "comfy": 13.0, "r": 3.4, "up": 0.58, "on": 0.64, "ball": "b.pickle", "tail": Color(1, 1, 0.8), "gear": "r.paddle", "sound": "paddle", "floor": "plastic", "tape": "tape", "toss": [14.0, 70.0, 0.3, 0.5]},
	{"run": 116.0, "slip": 1.0, "reach": 15.0, "high": 30.0, "comfy": 16.0, "r": 5.6, "up": 0.36, "on": 0.4, "ball": "b.volley", "tail": Color(0.12, 0.28, 0.6), "gear": "", "sound": "pass", "floor": "sand", "tape": "mesh", "toss": [24.0, 130.0, 0.5, 0.85]}]
## The four rivals: feet, how long before they move, how far off they hit, how hard, how near the lines they dare to aim, how well they choose, and how often one goes badly wrong
const LV := [
	{"run": 0.5, "wait": 0.46, "err": 20.0, "lift": 10.0, "pace": 205.0, "edge": 0.45, "wit": 0.2, "serve": 0.1, "slip": 0.2},
	{"run": 0.7, "wait": 0.33, "err": 14.0, "lift": 7.0, "pace": 262.0, "edge": 0.66, "wit": 0.55, "serve": 0.35, "slip": 0.12},
	{"run": 0.86, "wait": 0.22, "err": 10.0, "lift": 5.5, "pace": 280.0, "edge": 0.7, "wit": 0.72, "serve": 0.6, "slip": 0.08},
	{"run": 0.89, "wait": 0.18, "err": 9.0, "lift": 4.6, "pace": 284.0, "edge": 0.72, "wit": 0.79, "serve": 0.7, "slip": 0.068}]
const SHARP := {"run": 0.92, "wait": 0.15, "err": 8.5, "lift": 4.0, "pace": 288.0, "edge": 0.74, "wit": 0.84, "serve": 0.8, "slip": 0.055} ## the strongest one at pickleball: on the small court the line above is too kind
const CALL := ["0", "15", "30", "40"]
var S := {} ## this sport's line of SP
var B := {} ## what Flight wants to know
var mid := Vector2.ZERO ## the middle of the net in the world
var flip := 1.0 ## -1 when you play at the far end: you see it all turned round
var st := "ready" ## ready, serve, toss, rally, dead
var st_t := 0.0
var pt := 0 ## which rally
var n := 0 ## hits so far in this rally
var shots := 0 ## hits in this rally
var long := 0 ## hits in the longest one
var f: Flight = null
var by := 0 ## the team that hit last
var last := -1 ## and who it was
var verdict: Array = [] ## [seconds, winning team, why] if nobody touches it again
var score := [0, 0]
var sets := [0, 0] ## games won, at tennis
var server := 0
var serves := [0, 0] ## whose turn within each team
var fault := 0
var deuces := 0
var ev_i := 0
var jog := Vector3.ZERO ## where the ball was drawn when a friend's hit came in, fading out
var roll := 0.0
var tell_t := 0.0
func _init(game, k: int, court: int, who: Array[Athlete], op := {}) -> void:
	super(game, k, court, who, op); S = SP[kind]; mid = o + Vector2(C.w, C.h) * 0.5; B = {"net": float(C.net), "low": float(C.get("low", -9.0)), "post": float(C.post), "r": S.r, "up": S.up, "on": S.on}
	if me and me.team == 1: flip = -1.0
	for a in P: a.w.gear = S.gear
func set_places() -> void:
	server = _first(0); _spots()
	for a in P: a.at = a.goal; a.to = a.at
	st = "wait"
func begin() -> void:
	st = "ready"; st_t = float(opt.get("t", now)); shout("BEST OF 5 GAMES" if kind == 0 else "FIRST TO 11", Color("ffd23f"), "You serve first" if me and server == me.ix else "%s serves first" % P[server].name)
static func sgn(team: int) -> float: return 1.0 if team == 0 else -1.0
func scr(p: Vector2) -> Vector2: return mid + p * flip
func mates(team: int) -> Array: return P.filter(func(a): return a.team == team)
func _first(team: int) -> int: var L := mates(team); return L[serves[team] % L.size()].ix
func lv(a: Athlete) -> Dictionary: return a.skill if not a.skill.is_empty() else (SHARP if kind == 1 and a.tier == 3 else LV[a.tier if a.tier >= 0 else 1])
func half() -> float: return float(C.hd if kind == 0 and P.size() > 2 else C.hw) ## the court is wider for four
# ---- the run of play
func _tick(dt: float) -> void:
	match st:
		"ready": if now > st_t + 1.1: _to("serve", st_t + 1.1)
		"serve": _serving()
		"toss": _tossing()
		"rally": _rally()
		"dead": if now > st_t + 1.7 and not over: _next()
	for a in P: _move(a, dt)
	if st == "rally": for a in P: if st == "rally" and runs(a): _hands(a)
	jog = jog.lerp(Vector3.ZERO, 1.0 - exp(-dt * 14.0)); tell_t -= dt
	if online and tell_t <= 0.0: tell_t = 0.07; _tell_places()
func _to(s: String, t: float) -> void:
	st = s; st_t = t
	if s == "serve": f = null; for a in P: a.at = a.goal if a.at.distance_to(a.goal) > 3.0 else a.at; a.v = Vector2.ZERO; a.react = t + rnd.randf_range(0.6, 1.0); a.armed = -9.0; a.plan = {}
func _next() -> void:
	pt += 1; n = 0; shots = 0; f = null; last = -1; _to("ready", st_t + 1.7); _spots(); _note(pt, [score, sets, server, fault, deuces])
func side_of(team: int) -> float: ## the half a serve comes from: 1 is that player's right
	var even: bool = (score[0] + score[1]) % 2 == 0 if kind == 0 else score[team] % 2 == 0
	return 1.0 if even else -1.0
func _spots() -> void: ## where everyone stands before the serve
	var T: int = P[server].team; var q := side_of(T); var two := P.size() > 2; var hw := half()
	for a in P:
		var s := sgn(a.team); var R := s * q ## across, on the side this rally starts from
		if a.ix == server: a.goal = Vector2(R * (22.0 if not two else 38.0), s * (C.hl + 8.0))
		elif a.team == T: a.goal = Vector2(-R * hw * 0.5, s * (C.hl * 0.42 if kind == 0 else C.hl + 6.0))
		elif not two or a.ix == _receiver(): a.goal = Vector2(R * C.hw * 0.62, s * (C.hl + (12.0 if kind == 0 else 10.0)))
		else: a.goal = Vector2(-R * hw * 0.5, s * (C.box if kind == 0 else C.box + 12.0))
func _receiver() -> int: var L := mates(1 - P[server].team); return L[(int(score[0]) + int(score[1])) % L.size()].ix
func _serving() -> void:
	var a := P[server]
	if not runs(a): return
	if bot(a) and now > a.react: _toss()
	elif now > st_t + 12.0: a.armed = -1.0; _toss() ## nobody there? Then it goes over by itself
func _toss() -> void: _to("toss", now); beep("toss", 0.5); tell({"a": "t", "p": pt, "t": now})
func _tossing() -> void:
	var a := P[server]; var t := now - st_t
	if not runs(a): return
	if (bot(a) or a.armed == -1.0) and t >= S.toss[2]: _serve(a, 1.0 if bot(a) else 0.5, Vector2.ZERO)
	elif t > S.toss[3]: _to("serve", now); a.react = now + 0.5; tell({"a": "c", "p": pt}) ## caught it again
func _hand(t: float) -> Vector3: ## the ball above the server
	var a := P[server]; return Vector3(a.at.x + 5.0 * flip, a.at.y - sgn(a.team) * 3.0, S.toss[0] + S.toss[1] * t - 150.0 * t * t)
func press(v: Vector2) -> void: ## your tap (zero) or flick
	if me == null or robot: return
	if P[server] == me:
		if st == "serve": _toss(); return
		if st == "toss":
			var t := now - st_t
			if t > 0.1: _serve(me, clampf(1.0 - absf(t - S.toss[2]) / 0.34, 0.0, 1.0), v)
			return
	if st == "rally": me.armed = now; me.flick = v
func _serve(a: Athlete, q: float, v: Vector2) -> void:
	var s := -sgn(a.team); var b := _hand(now - st_t); var u := -signf(a.at.x); var hw: float = C.hw; var L := lv(a); var hard: float = v.length() * q; var e := 3.0 + (1.0 - q) * 18.0 + hard * 3.0; var x := hw * 0.5; var secs := 0.0
	if bot(a): hard = L.serve * (0.45 if fault > 0 else 1.0); e = L.err * (0.45 if fault > 0 else 0.72); x = hw * rnd.randf_range(0.5 - 0.36 * L.edge, 0.5 + 0.36 * L.edge)
	elif v != Vector2.ZERO: var w := v * flip; var D: float = absf(b.y) + (C.box * 0.75 if kind == 0 else C.hl * 0.7); x = (b.x + w.x / maxf(0.25 * absf(w.x), absf(w.y)) * D) * u
	x = clampf(x, 8.0, hw - 6.0); var y: float = C.box * 0.72 if kind == 0 else C.hl * 0.76
	secs = lerpf(0.98, 0.5, hard) if kind == 0 else lerpf(1.28, 0.95, hard)
	strike(a, b, Vector2(u * x, s * y), secs, Vector3(gauss(e) / secs, gauss(e * 0.8) / secs, gauss(3.0 + (1.0 - q) * 10.0)), "serve")
# ---- hitting
func clear() -> float: return 3.0
func _over(b: Vector3, to: Vector2, secs: float) -> float: ## long enough in the air to get over the net
	for i in 44:
		var v := Flight.toward(b, to, secs, S.r); var t := -b.y / v.y if absf(v.y) > 0.5 else -1.0
		if t <= 0.0 or b.z + v.z * t - 150.0 * t * t > C.net + S.r + clear(): return secs
		secs *= 1.045
	return secs
func _taped(b: Vector3, to: Vector2, secs: float) -> float: ## how much less upward speed puts this shot into the net
	secs = _over(b, to, secs); var t := secs * -b.y / (to.y - b.y); var v := Flight.toward(b, to, secs, S.r); return -(b.z + v.z * t - 150.0 * t * t - C.net + S.r + rnd.randf_range(1.0, 9.0)) / maxf(t, 0.02)
func strike(a: Athlete, b: Vector3, to: Vector2, secs: float, wob: Vector3, how: String) -> void:
	if signf(b.y) != signf(to.y): secs = _over(b, to, secs)
	var v := Flight.toward(b, to, secs, S.r) + wob; _play(n + 1, a.ix, now, b, v, how); tell({"a": "h", "n": n, "i": a.ix, "p": pt, "t": now, "b": trim(b), "v": trim(v), "w": how, "x": snappedf(a.at.x, 0.1), "y": snappedf(a.at.y, 0.1)})
func _play(k: int, i: int, t: float, b: Vector3, v: Vector3, how: String) -> void:
	var seen := f.at(now - f.t0) + jog if f else b; var a := P[i]; n = k; last = i; by = a.team; a.how = how; f = Flight.new(t, b, v, B); ev_i = 0; _count(k, i, how); jog = seen - f.at(now - t) if now - t > 0.03 else Vector3.ZERO
	if st != "rally": st = "rally"; st_t = t
	verdict = _judge(how == "serve"); a.swing = t; tale.hits += 1
	var x := (b.x - a.at.x) * flip; a.side = 1.0 if (x >= -1.0) == _away(a) else -1.0
	_ring(a, b, v, how); for q in P: q.near = INF; q.plan = {}; q.armed = -9.0
	_plans()
func _count(_k: int, _i: int, how: String) -> void: shots = 1 if how == "serve" else shots + 1; long = maxi(long, shots)
func _ring(a: Athlete, b: Vector3, v: Vector3, how: String) -> void: ## the sound and the sparks of a hit
	var hard := clampf((Vector2(v.x, v.y).length() - 180.0) / 260.0, 0.0, 1.0); var big_one := how == "serve" or how == "great" or hard > 0.62; knock(S.sound, 0.6 + hard * 0.4, 0.94 + hard * 0.14, 4.0 + hard * 3.0 if big_one else 0.0)
	if how == "great": beep("great", 0.7); g.scene.puff(scr(Vector2(b.x, b.y)) - Vector2(0, b.z), 9, [Color("ffd23f"), Color.WHITE], 60.0, 50.0, 2.0, 0.4)
	elif hard > 0.4: g.scene.puff(scr(Vector2(b.x, b.y)) - Vector2(0, b.z), 4, [Color.WHITE], 40.0, 30.0, 2.0, 0.3)
	if a == me and how == "great": g.scene.word(a.w.pos - Vector2(0, 34), "PERFECT!", Color("ffd23f"))
func _in(q: Vector3) -> bool: return absf(q.x) <= half() + 2.0 and absf(q.y) <= C.hl + 2.0
func _in_box(q: Vector3) -> bool: ## where a serve may land
	var a := P[server]; var y := absf(q.y); return q.x * -signf(a.at.x) > -2.0 and absf(q.x) <= C.hw + 2.0 and (y <= C.box + 2.0 if kind == 0 else y >= C.box - 1.0 and y <= C.hl + 2.0)
func _judge(serve: bool) -> Array:
	var foe := 1 - by; var hit := -1.0
	for e in f.ev:
		if e[1] == "net": return [e[0] + 0.3, foe, "NET"]
		if e[1] != "floor": continue
		if hit >= 0.0: return [e[0], by, "ACE!" if serve else "WINNER"]
		if (e[2].y > 0.0) == (by == 0): return [e[0], foe, "NET"]
		if not (_in_box(e[2]) if serve else _in(e[2])): return [e[0], foe, "OUT"]
		hit = e[0]
	return [maxf(hit, 0.0) + 0.6, by if hit >= 0.0 else foe, "WINNER" if hit >= 0.0 else "OUT"]
func _rally() -> void:
	if f == null: return
	while ev_i < f.ev.size() and now >= f.t0 + f.ev[ev_i][0] + _doubt(f.ev[ev_i]): _heard_ball(f.ev[ev_i]); ev_i += 1
	if boss() and now > f.t0 + verdict[0] + (0.4 if online and _hope().any(func(a): return not runs(a)) else 0.0): var t: int = verdict[1]; var why: String = verdict[2]; tell({"a": "p", "p": pt, "w": t, "y": why, "t": now}); _point(t, why, now)
func _doubt(e: Array) -> float: ## a friend may have got to it just before it landed. Their phone knows, and word takes a moment: until then, no thud that ends the rally
	return 0.18 if online and e[1] == "floor" and st == "rally" and verdict[2] != "NET" and (kind == 2 or verdict[2] != "OUT") and absf(e[0] - float(verdict[0])) < 0.05 and _hope().any(func(a): return not runs(a)) else 0.0
func _hope() -> Array: return mates(1 - by) ## who could still get to the ball
func _heard_ball(e: Array) -> void:
	var q: Vector3 = e[2]; var p := scr(Vector2(q.x, q.y)); var v := f.speed(e[0] - 0.01).length()
	if e[1] == "floor": var ends: bool = verdict[2] in ["OUT", "WINNER", "ACE!"] and absf(e[0] - float(verdict[0])) < 0.05 or kind == 2; knock(S.floor, clampf(v / 330.0, 0.3, 1.0), 1.0, 6.0 if ends else 0.0, 0.2); g.scene.puff(p, 3, [Color(1, 1, 1, 0.7)], 22.0, 18.0, 2.0, 0.3)
	elif e[1] == "net": knock(S.tape, 0.9, 1.0 if kind != 1 else 1.12, 7.0, 0.22); shake_t = now
var shake_t := -9.0
# ---- points
func _point(t: int, why: String, when: float) -> void:
	while st == "rally" and f and ev_i < f.ev.size() and f.ev[ev_i][0] < verdict[0] + 0.05 and now > f.t0 + f.ev[ev_i][0] - 0.15: _heard_ball(f.ev[ev_i]); ev_i += 1 ## word of the point can be here before the thud that decided it
	var late := shots == 1 and why != "ACE!"; tale.rallies += 1; tale[why] = tale.get(why, 0) + 1
	if kind == 0 and late and fault == 0: fault = 1; shout("FAULT", Color("cfe6ff"), "Second serve"); _to("dead", when - 0.7); return
	if late: why = "DOUBLE FAULT" if kind == 0 else "FAULT"
	fault = 0; score[t] += 1; tale.us += 1 - t; var small := ""
	if kind == 0: small = _tennis(t)
	else:
		small = "%d - %d" % [score[me.team if me else 0], score[1 - (me.team if me else 0)]]
		if t != P[server].team: serves[t] += 1; server = _first(t); small += "  Side out"
		_settle()
	var good := me == null or me.team == t; if not over: shout(why, Color("ffd23f") if good else Color("cfe6ff"), small); beep("cheer" if good else "aww", 0.5)
	_to("dead", when)
func _tennis(t: int) -> String: ## 15, 30, 40, deuce
	var a: int = score[0]; var b: int = score[1]; var out := ""
	if score[t] >= 4 and score[t] - score[1 - t] >= 2 or score[t] >= 4 and deuces >= 3:
		sets[t] += 1; score = [0, 0]; deuces = 0; var T := 1 - P[server].team; serves[P[server].team] += 1; server = _first(T); out = "Game! %d - %d" % [sets[me.team if me else 0], sets[1 - (me.team if me else 0)]]
		_settle()
		return out
	if a >= 3 and b >= 3 and a == b: deuces += 1; return "Next point wins the game" if deuces >= 3 else "Deuce"
	if maxi(a, b) >= 4: return "Advantage %s" % _side_name(0 if a > b else 1)
	return _tally()
func _tally() -> String: var m := me.team if me else 0; return "%s - %s" % [CALL[mini(3, score[m])], CALL[mini(3, score[1 - m])]]
func _side_name(t: int) -> String:
	if me and me.team == t: return "you" if mates(t).size() == 1 else "your side"
	return mates(t)[0].name
func _settle() -> void:
	for t in 2: if not over and (sets[t] >= 3 if kind == 0 else score[t] >= 11 and score[t] - score[1 - t] >= 2 or score[t] >= 15): _won(t)
func _won(t: int) -> void:
	over = true; end_t = now + 2.6; var good := me == null or me.team == t; shout("YOU WIN!" if good else "%s wins" % mates(t)[0].name.trim_prefix("The "), Color("ffd23f") if good else Color("cfe6ff"), _final()); beep("win" if good else "lose")
	for a in P: if a.team == t: a.w.feel("\u2665", 2.5)
func _final() -> String: var s: Array = sets if kind == 0 else score; var m := me.team if me else 0; return "%d - %d" % [s[m], s[1 - m]]
func verdict_text() -> String: var good: bool = result()[0].team == me.team; return "%s %s." % ["You win," if good else "%s wins," % result()[0].name if P.size() == 2 else "The other side wins,", _final().replace(" - ", " to ")]
func my_best() -> int: return long
func result() -> Array: var s: Array = sets if kind == 0 else score; var L := P.duplicate(); L.sort_custom(func(a, b): return s[a.team] > s[b.team]); return L
# ---- running
func _toward(a: Athlete, p: Vector2) -> Vector2: var d := p - a.at; return Vector2.ZERO if p == Vector2.INF or d.length() < 1.5 else d.normalized() * minf(1.0, d.length() / 7.0)
func _move(a: Athlete, dt: float) -> void:
	var was := a.at; var top: float = S.run; var w := Vector2.ZERO
	if st == "ready": w = _toward(a, a.goal) * maxf(1.0, a.at.distance_to(a.goal) / 110.0)
	elif not runs(a): a.at = a.at.lerp(a.to, 1.0 - exp(-dt * 15.0)); a.v = (a.at - was) / maxf(dt, 0.001); step(a, a.at - was, dt); return
	elif a.ix == server and (st == "serve" or st == "toss"): ## only along the back line
		if st == "serve" and a.you and not robot: w.x = g.ctl.stick.x * flip * 0.7 if g.can else 0.0
		w.y = 0.0
	elif a.you and not robot:
		var s: Vector2 = g.ctl.stick * flip if g.can else Vector2.ZERO
		if s.length() > 0.08: a.hand = now; w = s * 1.12 ## a little quicker than any rival
		elif now - a.hand > 0.3 and st == "rally" and now > a.react: w = _toward(a, a.goal) * (0.62 if a.plan.has("mine") else 0.45) ## nobody is steering: jog to the ball
	elif st == "rally" and now > a.react: w = _toward(a, a.goal) * lv(a).run * a.pace
	a.v = a.v.move_toward(w * top, 1100.0 * dt); a.at += a.v * dt; var s2 := sgn(a.team); var x: float = C.w * 0.5 - 9.0
	if a.ix == server and st == "serve": a.at.x = _pen(a)
	a.at.x = clampf(a.at.x, -x, x); a.at.y = clampf(a.at.y * s2, float(_front()), C.h * 0.5 - 8.0) * s2; step(a, a.at - was, dt)
func _pen(a: Athlete) -> float: var R := sgn(a.team) * side_of(a.team); return clampf(a.at.x * R, 7.0, half() - 4.0) * R ## serve from your own half of the line
func _front() -> float: return 9.0
func _home(a: Athlete) -> Vector2: ## where to wait for the next ball
	var s := sgn(a.team); var L := mates(a.team); var k := L.find(a); var u := 0.0
	if L.size() > 1: u = half() * 0.5 * (1.0 if (k == 0) == (L[0].at.x >= L[1].at.x) else -1.0)
	elif f and by == a.team: var e := f.first("floor"); if not e.is_empty(): u = e[2].x * -0.14
	return Vector2(u, s * (C.hl + 8.0 if kind == 0 else (C.box + 11.0 if shots >= (2 if by == a.team and shots % 2 == 0 else 3) else C.hl + 6.0)))
func bounced(t: float) -> bool: var e := f.first("floor"); return not e.is_empty() and t >= f.t0 + e[0]
func _legal(a: Athlete, t: float) -> bool: ## may they hit it now, by the rules?
	return bounced(t) or shots > (1 if kind == 0 else 2) and (kind == 0 or absf(a.at.y) > C.box + 3.0)
func _can(a: Athlete, more := 0.0) -> bool:
	if a.team == by or f == null or now > f.t0 + verdict[0]: return false
	var b := f.at(now - f.t0); return (b.y > 0.0) == (a.team == 0) and b.z < S.high and Vector2(b.x, b.y).distance_to(a.at) < S.reach + more and _legal(a, now)
## When and where could they get to this ball? Empty when they can't.
func _meet(a: Athlete, from_t: float, speed: float) -> Dictionary:
	var best := {}; var bs := INF; var back: float = C.h * 0.5 - 8.0 + S.reach * 0.5; var t := maxf(now, from_t); var end: float = f.t0 + verdict[0] - 0.015; var here := a.at
	while t < end:
		var b := f.at(t - f.t0); var p := Vector2(b.x, b.y)
		if (b.y > 0.0) == (a.team == 0) and absf(b.y) < back and b.z < S.high - 2.0 and (bounced(t) or shots > (1 if kind == 0 else 2) and (kind == 0 or absf(b.y) > C.box + 9.0)):
			var late := maxf(0.0, p.distance_to(here) - S.reach * 0.5) / speed - (t - maxf(now, from_t)); var c: float = absf(b.z - S.comfy) * 0.022 + (t - now) * 0.35 + maxf(0.0, late + 0.06) * 7.0
			if c < bs: bs = c; best = {"t": t, "b": b, "late": late, "cost": c}
		t += 0.028
	if not best.is_empty(): var q := Vector2(best.b.x, best.b.y); var u := signf(here.x - q.x) if absf(here.x - q.x) > 1.0 else 1.0; best.at = q + Vector2(u * 8.0, sgn(a.team) * 3.0)
	return best
func _plans() -> void: ## the ball is on its way: who goes?
	var L := mates(1 - by); var pick: Athlete = null; var low := INF
	for a in L:
		a.react = f.t0 + (lv(a).wait * rnd.randf_range(0.7, 1.35) if a.tier >= 0 else 0.35); a.pace = 1.0; a.plan = _meet(a, a.react, S.run * (lv(a).run if a.tier >= 0 else 1.0))
		if a.plan.is_empty(): continue
		var c: float = a.plan.cost + maxf(0.0, a.plan.late) * 5.0 - (0.35 if a.tier < 0 and a.plan.late < 0.0 else 0.0) ## leave it to a person who can get there
		if c < low: low = c; pick = a
	var wide: bool = verdict[2] == "OUT"
	for a in P:
		if a == pick:
			if wide and bot(a) and rnd.randf() < 0.35 + 0.6 * lv(a).wit: a.plan = {}; a.goal = a.at; continue ## let it go
			a.plan.mine = true; a.goal = a.plan.at
		else: a.plan = {}; a.goal = _home(a)
		if a.team == by: a.react = f.t0 + 0.25; a.pace = 0.8
	if pick == null and not wide: for a in L: var e := f.first("floor"); if not e.is_empty() and L.size() == 1: a.goal = Vector2(e[2].x, a.at.y) ## run anyway
func _hands(a: Athlete) -> void: ## is it time to swing?
	var ok := _can(a, 2.0 if bot(a) else 0.0)
	if not ok: a.near = INF; return
	var b := f.at(now - f.t0); var d := Vector2(b.x, b.y).distance_to(a.at); var nearer := d < a.near - 0.02; a.near = d
	if bot(a):
		if not a.plan.is_empty() and (now >= a.plan.t - 0.012 or not nearer and d > S.reach * 0.7): _cpu(a, b, d)
		return
	var fresh := now - a.armed < 0.42
	if fresh and (d < S.reach * 0.72 or not nearer): _yours(a, b, clampf(1.12 - (now - a.armed) / 0.27 - maxf(0.0, d - S.reach * 0.6) / 30.0, 0.0, 1.0))
	elif not fresh and (not nearer and d > S.reach * 0.62 or bounced(now) and b.z < S.r + 1.6 and f.speed(now - f.t0).z < 0.0) and verdict[2] != "OUT": a.flick = Vector2.ZERO; _yours(a, b, 0.0)
func _yours(a: Athlete, b: Vector3, q: float) -> void: ## your shot: the ball goes the way you flicked
	var s := -sgn(a.team); var w := a.flick * flip; var hw := half(); var hard := a.flick.length(); var to := Vector2.ZERO; var secs := 1.0; var deep: float = C.hl
	if hard < 0.02: ## a gentle one, leaning the way you lean: better when you tapped in time than when you did nothing
		var lean: float = g.ctl.stick.x * flip if g.can else 0.0; to = Vector2(clampf(b.x * 0.35 + lean * hw * 0.6, -hw * 0.75, hw * 0.75), s * deep * lerpf(0.56, 0.76, q)); secs = Vector2(b.x, b.y).distance_to(to) / lerpf(170.0, 250.0, q)
	elif w.y * s < -0.35 * absf(w.x): ## pulled down: a soft one, just over the net
		to = Vector2(clampf(b.x * 0.7 + w.x / hard * 55.0, -hw + 10.0, hw - 10.0), s * (deep * 0.24 if kind == 0 else C.box * 0.62)); secs = 1.02 if kind == 0 else 0.86
	else:
		var y := lerpf(0.66, 0.88, hard) * deep; var k := w.x / maxf(absf(w.y), absf(w.x) * 0.4); if absf(w.x) > absf(w.y) * 1.4: y = deep * 0.45
		to = Vector2(clampf(b.x + k * (absf(b.y) + y), -hw + 9.0 - hard * 3.0, hw - 9.0 + hard * 3.0), s * y); secs = Vector2(b.x, b.y).distance_to(to) / (lerpf(235.0, 325.0 + 165.0 * hard, q) * (1.18 if b.z > 24.0 else 1.0) * (1.0 if kind == 0 else 0.86))
	var e := 1.5 + (1.0 - q) * 17.0 + maxf(0.0, hard - 0.7) * 6.0; var wob := Vector3(gauss(e) / secs, gauss(e) / secs, gauss(1.5 + (1.0 - q) * 6.0))
	if hard > 0.02 and rnd.randf() < (0.55 - q) * 0.5: wob.z = -rnd.randf_range(30.0, 80.0) ## badly mistimed: often into the net
	strike(a, b, to, secs, wob, "great" if q > 0.82 and hard > 0.02 else "")
	if a == me and hard > 0.02 and q < 0.3: g.scene.word(a.w.pos - Vector2(0, 34), "Too early", Color("cfe6ff"))
func _cpu(a: Athlete, b: Vector3, d: float) -> void: ## a computer player's shot
	var L := lv(a); var s := -sgn(a.team); var hw := half(); var foes := mates(1 - a.team); var best := Vector2.ZERO; var bs := -INF; var v := f.speed(now - f.t0); var deep: float = C.hl
	var close := foes.all(func(p): return absf(p.at.y) < C.box + 30.0); var soft: float = C.box * 0.6 if kind == 1 else deep * 0.27
	for i in 5: for y: float in [0.84 * deep, 0.62 * deep, soft]:
		var to := Vector2((i - 2) * 0.5 * hw * L.edge, s * y); var gap := INF
		for p in foes: gap = minf(gap, to.distance_to(p.at + p.v * 0.25))
		var c: float = gap * L.wit + rnd.randf() * 90.0 * (1.15 - L.wit)
		if y == soft: c += 26.0 * L.wit if kind == 1 and close else (-60.0 if kind == 0 and absf(b.y) > deep * 0.75 else -34.0)
		if c > bs: bs = c; best = to
	var hurry := clampf(d / S.reach * 0.45 + (v.length() - 240.0) / 420.0 + a.v.length() / (S.run * L.run) * 0.35, 0.0, 1.4); var pace: float = L.pace * (1.0 if kind == 0 else 1.02) * (1.25 if b.z > 24.0 else 1.0) * (1.0 - 0.18 * hurry); var secs := Vector2(b.x, b.y).distance_to(best) / pace
	if absf(best.y) == soft: secs = maxf(secs, 0.95 if kind == 0 else 0.8)
	var e: float = L.err * (0.62 + hurry * 0.75); var wob := Vector3(gauss(e) / secs, gauss(e) / secs, gauss(L.lift * (0.5 + hurry * 0.5)))
	if rnd.randf() < L.slip * S.slip * (0.6 + hurry) * (1.0 + shots * 0.09): wob = Vector3(gauss(e * 2.0) / secs, s * rnd.randf_range(35.0, 90.0) / secs, 0.0) if rnd.randf() < 0.5 else Vector3(gauss(e) / secs, 0.0, -rnd.randf_range(40.0, 90.0)) ## long, or into the net
	strike(a, b, best, secs, wob, "")
# ---- from the other phones
func _tell_places() -> void:
	var L: Array = []; for a in P: if runs(a): L.append([a.ix, snappedf(a.at.x, 0.1), snappedf(a.at.y, 0.1)])
	if not L.is_empty(): tell({"a": "m", "l": L})
func _heard(who: String, d: Dictionary) -> void:
	var a := by_id(who); if a == null: return
	var may := func(i: int) -> bool: return i >= 0 and i < P.size() and (P[i] == a or who == _chief() and (P[i].tier >= 0 or P[i].away)) ## only their own player, or the computer's when they are in charge
	match str(d.a):
		"m":
			var L = d.get("l"); if not L is Array: return
			for q in L.slice(0, 4): if q is Array and q.size() == 3 and (q[0] is float or q[0] is int) and may.call(int(q[0])): var p := vec({"p": [q[1], q[2], 0]}, "p", 400.0); P[int(q[0])].to = Vector2(p.x, p.y)
		"t": if _catch_up(d) and may.call(server) and st != "rally": _to("toss", clampf(num(d, "t", 0, 1e12), now - 1.0, now + 0.1))
		"c": if int(num(d, "p", 0, 9999)) == pt and may.call(server) and st == "toss": _to("serve", now)
		"h":
			var k := int(num(d, "n", 0, 1e6)); var i := int(num(d, "i", 0, 3)); var t := clampf(num(d, "t", 0, 1e12), now - 2.0, now + 0.2)
			if not may.call(i) or not _catch_up(d) or st == "dead" or k < n or k == n and (f == null or t >= f.t0): return
			P[i].to = Vector2(num(d, "x", -400, 400), num(d, "y", -400, 400)); _play(k, i, t, vec(d, "b", 420.0), vec(d, "v", 900.0), str(d.get("w", "")).left(6))
		"p": if who == _chief() and _catch_up(d) and st != "dead": _point(int(num(d, "w", 0, 1)), str(d.get("y", "")).left(12), clampf(num(d, "t", 0, 1e12), now - 2.0, now))
func _catch_up(d: Dictionary) -> bool: ## is this about the rally we are in? A message can come just before our own clock gets there
	var k := int(num(d, "p", 0, 9999))
	if k == pt + 1 and st == "dead": _next()
	if k == pt and st == "ready": _to("serve", now)
	return k == pt
func _key() -> Array: return [pt, n, score, sets]
func _save() -> Dictionary: return {"s": score, "g": sets, "v": server, "o": serves, "f": fault, "d": deuces, "p": pt, "n": n, "t": st_t, "e": st == "dead"}
func _load(d: Dictionary) -> void: ## back after losing the line
	for k in ["s", "g", "o"]:
		var a = d.get(k); if not a is Array or a.size() != 2: return
		var q := [int(num({"x": a[0]}, "x", 0, 99)), int(num({"x": a[1]}, "x", 0, 99))]
		if k == "s": score = q
		elif k == "g": sets = q
		else: serves = q
	server = clampi(int(num(d, "v", 0, 3)), 0, P.size() - 1); fault = int(num(d, "f", 0, 1)); deuces = int(num(d, "d", 0, 99)); pt = int(num(d, "p", 0, 9999)); n = int(num(d, "n", 0, 1e6)); f = null; _spots(); _to("dead" if num(d, "e", 0, 1) > 0.5 or d.get("e") == true else "ready", now)
# ---- fingers and keys
func need() -> Vector2: return Vector2(200, C.hl * 2.0 + 38.0)
func look() -> Vector2: ## when the phone lies on its side the court only just fits: lean to the end where things happen
	var h: float = g.picture.size.y / g.zoom * 0.5; var top: float = h - C.hl - 38.0; var low: float = C.hl + 18.0 - h
	if low <= top: return mid + Vector2(0, clampf(0.0, low, top))
	var far: bool = f.at(now - f.t0).y * flip < 0.0 if st == "rally" and f else P[server].team != (me.team if me else 0)
	return mid + Vector2(0, top if far else low)
func flicks() -> bool: return true
func tap(_p: Vector2) -> void: press(Vector2.ZERO)
func flick(v: Vector2) -> void: press(v)
func key(k: String) -> void:
	if k != "A": return
	var s: Vector2 = g.ctl.stick; press(Vector2.ZERO if st == "serve" else (Vector2(s.x * 0.6, -0.75) if s.y < 0.4 else Vector2(s.x * 0.5, 0.6))) ## the arrows aim, down is soft
func song() -> String: return "rally"
# ---- the picture
func _away(a: Athlete) -> bool: return (a.team == 0) == (flip > 0.0) ## do we see their back?
func _show(_dt: float) -> void:
	for a in P: _body(a)
	if me and not robot: g.scene.rings.append([me.w.pos - Vector2(0, 1), 10.0, Color(1, 1, 1, 0.55)])
	if st == "dead" and now > st_t + 1.1 or f == null and st != "serve" and st != "toss": return
	var b := _hand(maxf(0.0, now - st_t) if st == "toss" else 0.0) if f == null else f.at(now - f.t0) + jog; var p := scr(Vector2(b.x, b.y)); var v := f.speed(now - f.t0) if f else Vector3.ZERO; roll += v.length() * 0.0016 + 0.02
	if f and Vector2(v.x, v.y).length() > 250.0: for i in 3: var q := f.at(maxf(0.0, now - f.t0 - (i + 1) * 0.017)); thing(p.y - 1.0, g.scene.disc.bind(scr(Vector2(q.x, q.y)) - Vector2(0, q.z + S.r), S.r * (0.85 - i * 0.2), Color(S.tail, 0.42 - i * 0.11)))
	ball(p.y + 0.6, S.ball, p, maxf(0.0, b.z - S.r), roll, S.r + 1.2)
	_mark()
func _mark() -> void: ## where the ball will come down: rings that close on your side, a small sight on theirs
	if f == null or st != "rally" or me == null: return
	var e := f.first("floor"); if e.is_empty(): return
	var left: float = f.t0 + e[0] - now; var ours: bool = (e[2].y > 0.0) == (me.team == 0); if left <= 0.0 or ours == (by == me.team): return
	lands(scr(Vector2(e[2].x, e[2].y)), left, Scene.HINT if not ours else (Scene.OUT if verdict[2] == "OUT" else (Scene.TAKE if mates(me.team).size() == 1 or me.plan.has("mine") else Scene.THEIRS)))
func _body(a: Athlete) -> void:
	var up := _away(a); var w := a.w; seat(a, scr(a.at)); var v := a.v * flip; var k := (now - a.swing) / 0.27; var on := k >= 0.0 and k < 1.0; var sp := v.length(); w.frame = -1; w.mirror = false
	if sp > 45.0 and absf(v.x) > absf(v.y) * 1.3 and not on: w.dir = 1 if v.x > 0.0 else 3
	else: w.dir = 0 if up else 2
	var ang := -0.95; var ready := a == P[server] and st == "toss"; w.mirror = on and a.side < 0.0
	if on: w.frame = 13 if up else 12; ang = lerpf(-1.5, 0.4, k) if a.how == "serve" else lerpf(0.2, -2.5, 1.0 - pow(1.0 - k, 2.2))
	elif ready: w.frame = 13 if up else 12; ang = 0.9
	elif f and st == "rally" and by != a.team and (now - a.armed < 0.42 or not a.plan.is_empty() and a.plan.t - now < 0.3): ang = 0.75 ## racket back
	if w.dir % 2 == 1: w.gear_ang = -0.5 if w.dir == 1 else PI + 0.5; return
	if not up: ang += PI
	w.gear_ang = PI - ang if w.mirror else ang
func _tip() -> String:
	if P[server] == me and st in ["serve", "toss"]: return "Tap to toss the ball" if st == "serve" else "Flick at the top!"
	return "Flick as it reaches you" if pt < 3 and st == "rally" and by != me.team else ""
func hud(u: UI) -> void:
	var r := _corner(u, 136.0, 27.0); _plate(u, r); var m := me.team if me else 0
	for i in 2:
		var t := m if i == 1 else 1 - m; var y := r.position.y + 11.0 + i * 11.0; var L := mates(t); var nm: String = " + ".join(L.map(func(q): return "You" if q == me else q.name.trim_prefix("The "))); u.rect(Rect2(r.position.x + 5.0, y - 6.0, 5, 5), TINT[t])
		var pts: String = str(score[t]) if kind != 0 else ("AD" if score[t] > 3 and score[t] > score[1 - t] else CALL[mini(3, score[t])]); u.text(Vector2(r.position.x + 13.0, y), u.fit(nm, 72.0 if kind == 0 else 88.0), Color.WHITE if t == m else Color("cfd6e6")); u.text(Vector2(r.end.x - 6.0 - u.width(pts), y), pts, Color("ffd23f"))
		if kind == 0: u.text(Vector2(r.end.x - 38.0, y), str(sets[t]), Color.WHITE)
		if P[server].team == t: u.rect(Rect2(r.end.x - (50.0 if kind == 0 else 28.0), y - 5.0, 3, 3), Color("d8f048"))
	_word(u)
	if u.busy() or me == null or robot: return
	_hint(u, _tip())
