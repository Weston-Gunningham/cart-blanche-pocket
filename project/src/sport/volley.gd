class_name Volley extends Court
## Beach volleyball, two against two: pass, set, spike, block. What it shares with tennis is in court.gd.
const AIR := 0.56 ## seconds a jump lasts
const HOPS := 21.0 ## and how high it goes
const TOP := 53.0 ## how high a spike meets the ball
var touch := 0 ## contacts so far by the side that has to play it
var side := 0 ## which side that is
var notes: Array = [] ## the contacts of this rally: [number, who, kind, did it cross the net]
func clear() -> float: return 2.0
func high(a: Athlete) -> float: var k := (now - a.jump) / AIR; return 4.0 * HOPS * k * (1.0 - k) if k > 0.0 and k < 1.0 else 0.0 ## how far off the sand
func mate(a: Athlete) -> Athlete: var L := mates(a.team); return L[1 - L.find(a)]
func _spots() -> void:
	var T: int = P[server].team
	for a in P:
		var s := sgn(a.team)
		if a.ix == server: a.goal = Vector2(s * 34.0, s * (C.hl + 8.0))
		elif a.team == T: a.goal = Vector2(-s * 26.0, s * 42.0)
		else: a.goal = Vector2(s * (42.0 if mates(a.team)[0] == a else -42.0), s * 104.0)
func _pen(a: Athlete) -> float: return clampf(a.at.x, 6.0 - C.hw, C.hw - 6.0) ## serve from anywhere along the back
func _serve(a: Athlete, q: float, v: Vector2) -> void:
	var s := -sgn(a.team); var b := _hand(now - st_t); var L := lv(a); var hard: float = v.length() * q; var e := 4.0 + (1.0 - q) * 20.0 + hard * 5.0; var x := 0.0; var y: float = C.hl * 0.7
	if bot(a): hard = L.serve; e = L.err * 0.9; x = rnd.randf_range(-0.8, 0.8) * C.hw * L.edge; y = C.hl * rnd.randf_range(0.55, 0.8)
	elif v != Vector2.ZERO: var w := v * flip; x = clampf(b.x + w.x / maxf(0.25 * absf(w.x), absf(w.y)) * C.hl * 1.7, 12.0 - C.hw, C.hw - 12.0); y = C.hl * lerpf(0.6, 0.84, hard)
	var secs := lerpf(1.65, 1.15, hard); var to := Vector2(x, s * y); var wob := Vector3(gauss(e) / secs, gauss(e) / secs, gauss(3.0 + (1.0 - q) * 12.0))
	if bot(a) and rnd.randf() < L.slip * 0.45: wob = Vector3(0, 0, _taped(b, to, secs)) if rnd.randf() < 0.6 else Vector3(0, s * 60.0 / secs, 0) ## even the best miss one
	strike(a, b, to, secs, wob, "serve")
# ---- whose ball
func _crosses() -> bool: return f != null and not f.first("over").is_empty()
func _count(k: int, i: int, how: String) -> void: ## counted afresh each time, so a correction from another phone is no trouble
	notes = [] if how == "serve" else notes.filter(func(e): return e[0] < k)
	notes.append([k, i, how, _crosses()]); shots = notes.size(); long = maxi(long, shots); var T := -1; touch = 0
	for e in notes:
		var t: int = P[e[1]].team
		if t != T: T = t; touch = 0
		if e[2] != "block" and e[2] != "serve": touch += 1
		side = 1 - t if e[3] else t
		if e[3]: T = -1; touch = 0
func _hope() -> Array: return mates(side) ## it can be your own partner
func _judge(serve: bool) -> Array:
	var foe := 1 - by
	for e in f.ev:
		if e[1] == "net": return [e[0] + 0.4, foe, "NET"]
		if e[1] != "floor": continue
		if (e[2].y > 0.0) == (by == 0): return [e[0], foe, "BLOCKED!" if notes.size() > 1 and P[last].how == "block" else "DROPPED"]
		if not _in(e[2]): return [e[0], foe, "OUT"]
		return [e[0], by, "ACE!" if serve else {"spike": "SPIKE!", "great": "SPIKE!", "block": "BLOCKED!", "tip": "TIP!"}.get(P[last].how, "POINT")]
	return [2.0, foe, "OUT"]
func _falls(z: float) -> float: ## when the ball comes down through this height, or -1
	var l: Array = f.legs[0]; var v: Vector3 = l[2]; var k: float = v.z * v.z + 2.0 * f.G * (l[1].z - z); return f.t0 + (v.z + sqrt(k)) / f.G if k > 0.0 and v.z > 0.0 else -1.0
func _reachable(a: Athlete, from_t: float, speed: float, c: int) -> Dictionary: ## when and where could they play it as contact number c?
	var best := {}; var bs := INF; var s := sgn(a.team); var t0 := maxf(now, from_t); var e := f.first("floor"); var end: float = f.t0 + (e[0] if not e.is_empty() else 2.0) - 0.02
	if c == 3:
		var t := _falls(TOP); var b := f.at(t - f.t0) if t > 0.0 else Vector3.ZERO
		if t > now + 0.2 and absf(b.y) < 66.0 and (b.y > 0.0) == (a.team == 0):
			var q := Vector2(b.x, b.y + s * 6.0); var late := maxf(0.0, a.at.distance_to(q) - 9.0) / speed - (t - 0.27 - t0)
			if late < 0.06: return {"t": t, "b": b, "late": late, "cost": 0.1, "at": q, "jump": true}
	var comfy: float = [14.0, 27.0, 24.0][c - 1]; var t := t0
	while t < end:
		var b := f.at(t - f.t0); var p := Vector2(b.x, b.y)
		if (b.y > 0.0) == (a.team == 0) and b.z < comfy + 7.0 and f.speed(t - f.t0).z < 30.0:
			var late := maxf(0.0, p.distance_to(a.at) - S.reach * 0.5) / speed - (t - t0); var k: float = absf(b.z - comfy) * 0.02 + (t - now) * 0.2 + maxf(0.0, late + 0.05) * 7.0
			if k < bs: bs = k; best = {"t": t, "b": b, "late": late, "cost": k, "at": p + Vector2(0, s * 4.0)}
		t += 0.028
	return best
func _plans() -> void:
	var c := touch + 1; var pick: Athlete = null; var low := INF
	for a in P: a.plan = {}; a.pace = 1.0; a.react = f.t0 + (lv(a).wait * rnd.randf_range(0.7, 1.3) if bot(a) else 0.3)
	if c < 4: for a in mates(side):
		if a.ix == last and a.how != "block": continue ## nobody twice in a row
		var hum := not bot(a); a.plan = _reachable(a, f.t0 + (0.25 if hum else lv(a).wait), S.run * (1.0 if hum else lv(a).run), c); if a.plan.is_empty(): continue
		var k: float = a.plan.cost + maxf(0.0, a.plan.late) * 5.0 - (0.3 if hum and a.plan.late < 0.0 else 0.0); if k < low: low = k; pick = a
	if pick and verdict[2] == "OUT" and touch == 0 and bot(pick) and rnd.randf() < 0.3 + 0.6 * lv(pick).wit: pick = null ## let it go
	for a in P:
		if a == pick: a.plan.mine = true; a.goal = a.plan.at
		else: a.plan = {}; a.goal = _home(a)
	if pick and pick.plan.has("jump"): ## the other side gets ready to block
		var w := _blocker(1 - side); if bot(w) and rnd.randf() < 0.15 + 0.45 * lv(w).wit: w.plan = {"block": pick.plan.t - 0.2 + gauss(0.16 - 0.1 * lv(w).wit)}; w.goal = Vector2(pick.plan.b.x + gauss(4.0 + lv(w).err * 0.5), sgn(w.team) * 10.0)
func _blocker(team: int) -> Athlete: var L := mates(team); return L[0] if absf(L[0].at.y) < absf(L[1].at.y) else L[1]
func _home(a: Athlete) -> Vector2:
	var s := sgn(a.team); var e := f.first("floor") if f else []; var x: float = clampf(e[2].x, -70.0, 70.0) if not e.is_empty() else 0.0
	if side == a.team: ## my partner has this one
		return Vector2(x * 0.35, s * 38.0) if touch == 0 else (Vector2(clampf(a.at.x, -56.0, 56.0), s * 56.0) if touch == 1 else Vector2(x * 0.5, s * 72.0))
	if touch > 0: return Vector2(x * 0.8, s * 14.0) if _blocker(a.team) == a else Vector2(-x * 0.35, s * 106.0)
	return Vector2((1.0 if (mates(a.team)[0] == a) == (a.at.x >= mate(a).at.x) else -1.0) * 38.0, s * 86.0) if absf(a.at.x - mate(a).at.x) > 12.0 else Vector2(s * (38.0 if mates(a.team)[0] == a else -38.0), s * 86.0)
# ---- touching it
func press(v: Vector2) -> void:
	if me and not robot and st == "rally" and side != me.team and absf(me.at.y) < 34.0 and now - me.jump > AIR + 0.15: me.jump = now; beep("hop", 0.5); return ## up for a block
	super(v)
func _hands(a: Athlete) -> void:
	if f == null: return
	if side != a.team: ## defending
		if a.plan.has("block") and now >= a.plan.block and a.jump < f.t0 - AIR: a.jump = now
		return
	if a.ix == last and a.how != "block" or now > f.t0 + verdict[0] or touch > 2 or verdict[2] == "OUT" and touch == 0 and not a.plan.has("mine"): return
	var b := f.at(now - f.t0); if (b.y > 0.0) != (a.team == 0): return
	var c := touch + 1; var d := Vector2(b.x, b.y).distance_to(a.at); var fresh := now - a.armed < 0.36
	if a.plan.has("jump"):
		if a.jump < a.plan.t - AIR and now >= a.plan.t - 0.27 and now < a.plan.t and a.at.distance_to(a.plan.at) < 25.0: a.jump = now; if a == me: beep("hop", 0.4)
		if now - a.jump < AIR:
			if d > 18.0 or b.z > TOP + 4.0 or b.z < 34.0: return
			if bot(a): if now >= a.plan.t - 0.012: _contact(a, b, 1.0, Vector2.ZERO)
			if bot(a): return
			if fresh: _contact(a, b, clampf(1.15 - absf(a.armed - a.plan.t) / 0.22, 0.0, 1.0), a.flick)
			elif b.z < 43.0: _contact(a, b, 0.2, Vector2.ZERO)
			return
	if b.z > [21.0, 34.0, 31.0][c - 1] or f.speed(now - f.t0).z > 30.0: return
	if bot(a):
		if a.plan.has("mine") and d < S.reach + (9.0 if c == 1 else 3.0) and (now >= a.plan.t - 0.012 or b.z < 9.0): _contact(a, b, 1.0, Vector2.ZERO)
	elif d < S.reach + (11.0 if fresh else 1.0) and (fresh or b.z < 13.0) and (verdict[2] != "OUT" or touch > 0 or fresh): _contact(a, b, clampf(1.12 - (now - a.armed) / 0.3 - maxf(0.0, d - S.reach) / 12.0, 0.0, 1.0) if fresh else 0.3, a.flick if fresh else Vector2.ZERO)
func _contact(a: Athlete, b: Vector3, q: float, v: Vector2) -> void:
	var s := sgn(a.team); var c := touch + 1; var L := lv(a); var cpu := bot(a); var w := v * flip; var hard := v.length(); var d := Vector2(b.x, b.y).distance_to(a.at); var fast := f.speed(now - f.t0).length(); var hw: float = C.hw; var hl: float = C.hl
	var e: float = L.err * (0.45 + d / S.reach * 0.4) if cpu else lerpf(19.0, 3.0, q); if c == 1: e += maxf(0.0, fast - 240.0) * (0.05 if cpu else 0.035)
	var slip: bool = cpu and rnd.randf() < L.slip * (0.35 + fast / 700.0) * (1.0 + shots * 0.04); if slip: e = e * 2.6 + 14.0
	var fwd := hard > 0.02 and w.y * s < -0.3 * absf(w.x)
	if c < 3 and not (c == 2 and fwd) and not (c == 2 and cpu and rnd.randf() < 0.09 * L.wit): ## up for the partner
		var m := mate(a); var to := Vector2(clampf(b.x * 0.4 + m.at.x * 0.2, -46.0, 46.0), s * 38.0) if c == 1 else Vector2(clampf(m.at.x * 0.85, -62.0, 62.0), s * 21.0); var secs := 1.44 if c == 1 else 1.42
		strike(a, b, to, secs, Vector3(gauss(e) / secs, gauss(e * 0.8) / secs, gauss(e * 0.6)), "pass" if c == 1 else "set"); if a == me and q > 0.8: g.scene.word(a.w.pos - Vector2(0, 34), "Nice pass!" if c == 1 else "Nice set!", Color("ffd23f"))
		return
	var up := high(a) > 7.0 and b.z > 36.0; var to := Vector2(b.x * 0.4, -s * hl * 0.72); var secs := 1.08 if up else 1.5; var how := "roll"; var foes := mates(1 - a.team)
	if cpu and up: ## where is nobody?
		var bs := -INF
		for i in 5: for y: float in [0.3, 0.48, 0.68, 0.85]:
			var p := Vector2((i - 2) * 0.5 * (hw - 6.0) * L.edge, -s * hl * y); var gap := INF
			for m in foes: gap = minf(gap, p.distance_to(m.at + m.v * 0.2) + (absf(b.x + (p.x - b.x) * 0.2 - m.at.x) - 20.0 if absf(m.at.y) < 24.0 and high(m) > 2.0 else 0.0))
			var k: float = gap * L.wit * 0.8 + rnd.randf() * 80.0 * (1.15 - L.wit * 0.8) - (22.0 if y < 0.4 else 0.0); if k > bs: bs = k; to = p
		if absf(to.y) < hl * 0.4: how = "tip"; secs = 0.86; e *= 0.7
		else: how = "spike"; secs = Vector2(b.x, b.y).distance_to(to) / (L.pace * lerpf(1.02, 0.96, L.wit)); e *= 0.9
	elif cpu: to = Vector2(rnd.randf_range(-0.7, 0.7) * hw * L.edge, -s * hl * rnd.randf_range(0.6, 0.8))
	elif hard > 0.02 and not fwd and up: how = "tip"; to = Vector2(clampf(b.x + w.x / hard * 50.0, 12.0 - hw, hw - 12.0), -s * hl * 0.3); secs = 0.84
	elif hard > 0.02:
		var y := hl * lerpf(0.5, 0.86, hard); to = Vector2(clampf(b.x + w.x / maxf(absf(w.y), absf(w.x) * 0.4) * (absf(b.y) + y), 9.0 - hw, hw - 9.0), -s * y)
		if up: how = "great" if q > 0.8 else "spike"; secs = Vector2(b.x, b.y).distance_to(to) / lerpf(215.0, 300.0 + 120.0 * hard, q)
		else: secs = 1.35
	elif not cpu: to.x = clampf(b.x * 0.4 + (g.ctl.stick.x * flip * 40.0 if g.can else 0.0), -60.0, 60.0)
	if slip and up: strike(a, b, to, secs, Vector3(0, 0, _taped(b, to, secs)) if rnd.randf() < 0.55 else Vector3(gauss(e) / secs, -s * (hl + 14.0 + rnd.randf() * 30.0 - absf(to.y)) / secs, 0.0), how); return
	strike(a, b, to, secs, Vector3(gauss(e) / secs, gauss(e) / secs, gauss(e * 0.35)), how)
var f_was := 0.0 ## how fast the ball came in
var air := {} ## who is off the ground
func _play(k: int, i: int, t: float, b: Vector3, v: Vector3, how: String) -> void: f_was = f.speed(t - f.t0).length() if f else 0.0; super(k, i, t, b, v, how)
func _heard_ball(e: Array) -> void:
	super(e)
	if e[1] != "over" or not P[last].how in ["spike", "great", "roll", "tip"]: return
	var q: Vector3 = e[2]
	for a in P: ## hands over the net?
		if a.team == by or not runs(a) or absf(a.at.y) > 24.0 or absf(a.at.x - q.x) > 13.0 or high(a) < 8.0 or q.z > 34.0 + high(a): continue
		var s := sgn(a.team); var k := rnd.randf(); a.w.feel("!", 0.6); b_cause(a, q, s, k); return
func b_cause(a: Athlete, q: Vector3, s: float, k: float) -> void: ## mostly straight back down, sometimes up on our side, sometimes off the hands and away
	if k < 0.5: strike(a, Vector3(q.x, -s * 1.5, q.z), Vector2(clampf(q.x + gauss(20.0), 8.0 - C.hw, C.hw - 8.0), -s * rnd.randf_range(26.0, 76.0)), rnd.randf_range(0.36, 0.6), Vector3.ZERO, "block")
	elif k < 0.82: strike(a, Vector3(q.x, s * 1.5, q.z), Vector2(q.x + gauss(20.0), s * rnd.randf_range(40.0, 90.0)), 1.25, Vector3.ZERO, "block")
	else: strike(a, Vector3(q.x, s * 1.5, q.z), Vector2((C.hw + 22.0) * (1.0 if q.x > 0.0 else -1.0), s * 60.0), 0.8, Vector3.ZERO, "block")
# ---- the picture
func _ring(a: Athlete, b: Vector3, v: Vector3, how: String) -> void:
	var smash := how == "spike" or how == "great"; var dug := clampf((f_was - 200.0) / 200.0, 0.0, 1.0)
	match how:
		"spike", "great": knock("spike", 0.82, 1.0, 8.0, 0.2)
		"block": knock("block", 1.0, 1.0, 8.0, 0.2)
		"serve": knock("spike", 0.6, 1.12, 5.0)
		"set", "tip": knock("set", 0.9)
		_: knock("pass", 0.7 + dug * 0.3, 1.0 - dug * 0.08, 5.0 if dug > 0.5 else 0.0) ## a spike dug out of the sand
	var p := scr(Vector2(b.x, b.y)) - Vector2(0, b.z)
	if smash or how == "block": g.scene.puff(p, 8 if how == "great" else 5, [Color("ffd23f"), Color.WHITE], 60.0, 40.0, 2.0, 0.35)
	if a == me and how == "great": beep("great", 0.7); g.scene.word(a.w.pos - Vector2(0, 40 + high(a)), "PERFECT!", Color("ffd23f"))
	if a == me and how == "block": g.scene.word(a.w.pos - Vector2(0, 46), "BLOCK!", Color("ffd23f"))
	if v == Vector3.INF: return
func _mark() -> void:
	if f == null or st != "rally" or me == null: return
	var ours := side == me.team; var mine := ours and me.plan.has("mine"); var e := f.first("floor"); if e.is_empty() or not ours and by != me.team: return
	var t: float = me.plan.t if mine else f.t0 + e[0]; var q: Vector2 = Vector2(me.plan.b.x, me.plan.b.y) if mine else Vector2(e[2].x, e[2].y)
	if t > now: lands(scr(q), t - now, Scene.HINT if not ours else (Scene.TAKE if mine else (Scene.OUT if verdict[2] == "OUT" and touch == 0 else Scene.THEIRS)))
func _body(a: Athlete) -> void:
	var up := _away(a); var w := a.w; var z := high(a); seat(a, scr(a.at)); w.rise = z
	if air.get(a.ix, false) and z <= 0.0: knock("scuff", 1.0 if a == me else 0.5); g.scene.puff(w.free_pos, 4, [Color("f0dcae"), Color("cdae74")], 26.0, 16.0, 2.0, 0.3) ## down on the sand again
	air[a.ix] = z > 0.0
	if a == me and a.v.length() > 60.0 and z <= 0.0 and int(w.gait * 0.5) != stride: stride = int(w.gait * 0.5); knock("scuff", 0.45, 1.1)
	var v := a.v * flip; var k := (now - a.swing) / 0.3; w.frame = -1; w.mirror = false
	if v.length() > 45.0 and absf(v.x) > absf(v.y) * 1.3 and z <= 0.0: w.dir = 1 if v.x > 0.0 else 3
	else: w.dir = 0 if up else 2
	var b := f.at(now - f.t0) if f else Vector3.ZERO; var soon: bool = a.plan.has("mine") and touch > 0 and a.plan.t - now < 0.3 and st == "rally"
	if z > 2.0 or soon or k >= 0.0 and k < 1.0 and a.how != "pass" or a == P[server] and (st == "toss" or st == "serve") and b != Vector3.INF: w.frame = 11 if w.dir % 2 == 1 else (10 if up else 9)
var stride := 0
func _tip() -> String:
	if P[server] == me and st in ["serve", "toss"]: return "Tap to toss the ball" if st == "serve" else "Flick at the top!"
	if pt > 3 or st != "rally" or side != me.team or not me.plan.has("mine"): return ""
	return "Flick at the top of your jump!" if me.plan.has("jump") else ("Run to the yellow ring and tap" if touch == 0 else "Get under it and tap")
func song() -> String: return "beach"
