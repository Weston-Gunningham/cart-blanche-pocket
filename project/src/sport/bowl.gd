class_name Bowl extends Sport
## Ten pins. Everyone bowls at the same time, each on their own lane; computer players wait for the people at every frame.
## Whoever bowls says how the ball left the hand and, in the end, which pins fell. Every phone rolls it again with rack.gd.
const MID := [96.0, 176.0, 32.0, 240.0] ## the middle of each player's lane
const TOP := 0.122 ## the most a ball can be turned, in radians
## The four rivals: how far off the line they are, how well they choose where to aim, and how often they bend it
const LV := [{"err": 0.062, "read": 0.2, "curve": 0.0}, {"err": 0.032, "read": 0.45, "curve": 0.0}, {"err": 0.018, "read": 0.7, "curve": 0.5}, {"err": 0.007, "read": 0.94, "curve": 0.9}]
class Lane:
	var rack := Rack.new()
	var st := "aim" ## aim, run, roll, sweep, done
	var t := 0.0
	var x := 0.0 ## where they stand, across
	var missing := 0
	var balls: Array = []
	var frame := 0
	var ball := 0
	var way: Array = [0.0, 0.0, 135.0, 0.0] ## this throw: across, turned, speed, curve
	var told := -1 ## the pins that fell, from the phone that bowled
	var fresh := true ## a new set of pins came down
	var crash := false ## has the ball met a pin yet?
	var cleared := 0 ## how far the machine is, for its sounds
	var wait := 0.0
var lane: Array[Lane] = []
var grip := "" ## what the thumb is doing: step or aim
var step_x := 0.0
var loaded := 0.0
var turned := 0.0
var load_t := 0.0
var charge := false
var curve := 0
static func spot(l: int, k: int) -> Vector2: return Vector2([32.0, 96.0, 176.0, 240.0][l], 0) + Rack.home(k) ## where a pin stands while nobody plays
func _init(game, k: int, court: int, who: Array[Athlete], op := {}) -> void:
	super(game, k, court, who, op); opt.n = 5 if int(op.get("n", 10)) < 8 else 10
	for a in P: lane.append(Lane.new()); a.at = Vector2(0, 324)
func scr(i: int, p: Vector2) -> Vector2: return o + Vector2(float(MID[i]) + p.x, p.y)
func lv(a: Athlete) -> Dictionary: return a.skill if not a.skill.is_empty() else LV[a.tier if a.tier >= 0 else 1]
func set_places() -> void: for i in P.size(): lane[i].t = now; lane[i].wait = now + 2.0
func begin() -> void:
	var t := float(opt.get("t", now)); shout("%d FRAMES" % opt.n, Color("ffd23f"), "Everyone bowls at once"); for L in lane: L.t = t; L.wait = t + rnd.randf_range(1.6, 2.6)
func _tick(dt: float) -> void:
	for i in P.size():
		var L := lane[i]; var a := P[i]
		match L.st:
			"aim": _aiming(i, L, a, dt)
			"run": if now >= L.t: L.rack.set_up(L.missing); L.rack.roll(L.way[0], L.way[1], L.way[2], L.way[3]); L.st = "roll"; L.crash = false; L.cleared = 0; var near := 1.0 if a == me else 0.3; knock("laid", 0.75 * near, 1.0, 4.0 if a == me else 0.0); beep("roll", near, float(L.way[2]) / 135.0)
			"roll": _rolling(i, L, a)
			"sweep":
				if L.cleared == 0 and now > L.t + 0.22: L.cleared = 1; beep("sweeper", 1.0 if a == me else 0.35)
				if L.cleared == 1 and L.fresh and now > L.t + 0.97: L.cleared = 2; knock("rack", 1.0 if a == me else 0.35)
				if now > L.t + (1.15 if L.fresh else 0.85): L.st = "aim" if L.frame < opt.n else "done"; L.t = now; L.wait = now + rnd.randf_range(0.6, 1.8)
		var goal := Vector2(L.x - 6.0, 324.0 if L.st == "aim" or L.st == "sweep" and now > L.t + 0.5 or L.st == "done" else 303.0); var was := a.at; a.at = a.at.move_toward(goal, dt * (58.0 if L.st == "run" else 46.0)); step(a, a.at - was, dt)
	_settle()
func _aiming(i: int, L: Lane, a: Athlete, dt: float) -> void:
	if not runs(a): return
	if bot(a):
		if now > L.wait and not lane.any(func(q): return q != L and q.st != "done" and not bot(P[lane.find(q)]) and q.frame < L.frame): _choose(i, L, a)
	elif online and now > L.t + 50.0: _throw(i, L.x, gauss(0.02), 130.0, 0.0) ## has the phone been put down?
	elif g.can:
		if not charge: L.x = clampf(L.x + g.ctl.stick.x * 34.0 * dt, -19.0, 19.0)
		elif g.ctl.is_held("A"): loaded = minf(1.0, loaded + dt * 0.7); turned = clampf(turned + g.ctl.stick.x * 0.07 * dt, -TOP, TOP)
		else: let_go()
# ---- throwing
func _throw(i: int, x: float, turn: float, speed: float, bend: float) -> void:
	var w := [snappedf(x, 0.01), snappedf(turn, 0.0001), snappedf(speed, 0.1), snappedf(bend, 0.1)]; _off_it_goes(i, w, now + 0.4); tell({"a": "b", "i": i, "u": lane[i].balls.size(), "x": w[0], "g": w[1], "s": w[2], "c": w[3], "t": now, "l": _stand(lane[i])})
func _off_it_goes(i: int, w: Array, t: float) -> void: var L := lane[i]; L.way = w; L.x = w[0]; L.st = "run"; L.t = t; L.told = -1; P[i].swing = t; if P[i] == me: grip = ""; loaded = 0.0; charge = false
func _rolling(i: int, L: Lane, a: Athlete) -> void:
	var r := L.rack; var mine := a == me; var m := 0
	while r.t < now - L.t and not r.over and m < 900: r.step(); m += 1
	for e in r.ev:
		if e[0] == "gutter": knock("gutter", 1.0 if mine else 0.3, 1.0, 6.0 if mine else 0.0, 0.3)
		elif not L.crash: ## the ball meets the pins: a crash if it is a good hit on many, a knock if there are only a few
			L.crash = true; L.wait = now + 0.05; var many: bool = bits(1023 ^ L.missing) > 3 and e[1] > 0.5; knock("crash" if many else "pin1", (0.48 + 0.34 * float(e[1]) if many else 0.95) * (1.0 if mine else 0.3), 1.0, 9.0 if mine else 0.0, 0.4 if many else 0.16)
		elif now > L.wait: L.wait = now + 0.045; knock("pin%d" % randi_range(1, 3), clampf(float(e[1]) * 1.2, 0.3, 1.0) * (0.8 if mine else 0.25), randf_range(0.94, 1.08))
	r.ev = []
	if not r.over: return
	if runs(a): var d := r.down(); tell({"a": "r", "i": i, "u": L.balls.size(), "d": d}); _count(i, d)
	elif L.told >= 0: _count(i, L.told)
static func bits(m: int) -> int:
	var c := 0
	for k in 10: c += m >> k & 1
	return c
func _count(i: int, d: int) -> void: ## the pins have fallen: write it down and see what comes next
	var L := lane[i]; var a := P[i]; var c := bits(d) - bits(L.missing); var last: bool = L.frame == opt.n - 1; var full := bits(d) == 10; var first := L.missing == 0; L.balls.append(c); tale.hits += 1
	for k in 10: if d >> k & 1 == 1 and L.rack.fell[k] < 0.0: L.rack.fell[k] = 9.0
	var say := ("STRIKE!" if first else "SPARE!") if full else ("GUTTER" if c == 0 and L.rack.in_gutter else ("SPLIT" if first and _split(d) else str(c)))
	L.missing = 0 if full else d; L.ball += 1
	if last:
		if L.ball == 3 or L.ball == 2 and not full and not (L.balls[-2] == 10): L.frame += 1
	elif full or L.ball == 2: L.frame += 1; L.ball = 0; L.missing = 0
	L.fresh = L.missing == 0; L.st = "sweep"; L.t = now; _cheer(a, say, i)
func _cheer(a: Athlete, say: String, i: int) -> void:
	var L := lane[i]; var top := say == "STRIKE!"; var good := top or say == "SPARE!"; var run := 0
	for q in range(L.balls.size() - 1, -1, -1):
		if L.balls[q] != 10: break
		run += 1
	if good: a.w.feel("\u2665" if top else "!", 1.4)
	if a != me: g.scene.word(scr(i, Vector2(0, 40)), say.capitalize() if say.length() > 2 else say, Color("ffd23f") if good else Color.WHITE); return
	if top: shout(["STRIKE!", "DOUBLE!", "TURKEY!"][mini(run, 3) - 1] if run > 0 else "STRIKE!", Color("ffd23f"), "%d in a row" % run if run > 3 else ""); beep("strike"); beep("cheer", 0.6); g.scene.puff(scr(i, Vector2(0, 44)), 16, [Color("ffd23f"), Color.WHITE, TINT[a.ix]], 70.0, 60.0, 2.0, 0.7)
	elif good: shout(say, Color("8fe0ff")); beep("great"); beep("cheer", 0.4)
	elif say == "GUTTER" or say == "SPLIT": shout(say, Color("cfe6ff"), "" if say == "GUTTER" else "Tricky one"); beep("aww", 0.35)
	else: g.scene.word(scr(i, Vector2(0, 40)), say, Color.WHITE)
static func _split(d: int) -> bool: ## the front pin is down and there is a hole between the others
	if d & 1 == 0 or bits(d) > 8: return false
	var up: Array = range(10).filter(func(k): return d >> k & 1 == 0); var seen: Array = [up[0]]; var more := true
	while more:
		more = false
		for k in up:
			if k in seen: continue
			if seen.any(func(q): return Rack.home(q).distance_to(Rack.home(k)) < 16.0): seen.append(k); more = true
	return seen.size() < up.size()
# ---- the score, as on a real card
static func card(b: Array, n: int) -> Array: ## a line per frame: [marks, total so far or -1]
	var out: Array = []; var i := 0; var sum := 0; var sure := true
	for f in n:
		if i >= b.size(): break
		var left := b.size() - i; var a: int = b[i]; var m := ""; var need := 0; var add := 0
		if f == n - 1:
			var second: int = b[i + 1] if left > 1 else -1; need = 3 if a == 10 or second >= 0 and a + second == 10 else 2; m = _mark(a)
			if second >= 0: m += _mark(second) if a == 10 else ("/" if a + second == 10 else _mark(second))
			if left > 2: m += "/" if a == 10 and second < 10 and second + int(b[i + 2]) == 10 else _mark(b[i + 2])
			for k in mini(left, need): add += int(b[i + k])
			sure = sure and left >= need; i += left
		elif a == 10: m = "X"; need = 3; for k in mini(left, 3): add += int(b[i + k])
		elif left > 1: m = _mark(a) + ("/" if a + int(b[i + 1]) == 10 else _mark(b[i + 1])); need = 3 if a + int(b[i + 1]) == 10 else 2; for k in mini(left, need): add += int(b[i + k])
		else: m = _mark(a); need = 2; add = a
		if f < n - 1: sure = sure and left >= need; i += 1 if a == 10 else mini(left, 2)
		sum += add; out.append([m, sum if sure else -1, sum])
	return out
static func _mark(c: int) -> String: return "X" if c == 10 else ("-" if c == 0 else str(c))
func total(i: int) -> int: var c := card(lane[i].balls, opt.n); return c[-1][2] if not c.is_empty() else 0
func _settle() -> void: if not over and lane.all(func(q): return q.st == "done"): _finish()
func _finish() -> void:
	over = true; end_t = now + 3.2; for a in P: tale["ten frames, " + a.name] = total(a.ix) * (2 if opt.n == 5 else 1)
	var L := result(); var a: Athlete = L[0]; var best := total(a.ix); var good := me == null or total(me.ix) == best
	if P.size() == 1: shout("%d POINTS" % best, Color("ffd23f"), "A new best!" if best > int(Save.sport(4).b) else "")
	else: shout("YOU WIN!" if a == me else ("A TIE!" if good and me else "%s wins" % a.name.trim_prefix("The ")), Color("ffd23f") if good else Color("cfe6ff"), "%d points" % best)
	beep("win" if good else "lose"); a.w.feel("\u2665", 2.5)
func result() -> Array: var L := P.duplicate(); L.sort_custom(func(a, b): return total(a.ix) > total(b.ix) or total(a.ix) == total(b.ix) and a == me); return L
func my_best() -> int: return total(me.ix) * (2 if opt.n == 5 else 1) ## a short game counts double, so the two compare
func verdict_text() -> String:
	var L := result(); var t := total(me.ix)
	if P.size() == 1: return "%d points. %s" % [t, "Wow!" if t > 24 * opt.n / 2 else ("Nice bowling." if t > 9 * opt.n else "The pins say thank you.")]
	return "You win with %d points." % t if L[0] == me else "%s wins with %d. You have %d." % [L[0].name, total(L[0].ix), t]
# ---- computer players
func _choose(i: int, L: Lane, a: Athlete) -> void:
	var k := lv(a); var up: Array = range(10).filter(func(q): return L.missing >> q & 1 == 0); var bend := 0.0; var to := 0.0; var y := 62.0; var speed := rnd.randf_range(125.0, 142.0); var x := 0.0
	if 0 in up: ## for the gap beside the front pin
		var s := 1.0 if a.ix % 2 == 0 else -1.0; x = s * 12.0; to = s * 3.0 * (1.0 if rnd.randf() < k.read else rnd.randf_range(-1.5, 2.5))
		if rnd.randf() < k.curve: bend = -s * 24.0; to = s * 3.4
	else: ## the pin nearest to us, a little towards its friends
		var p := Rack.home(up[0]); for q in up: if Rack.home(q).y > p.y + 1.0: p = Rack.home(q)
		var others := 0.0; for q in up: others += signf(Rack.home(q).x - p.x)
		to = p.x + (signf(others) * 3.6 if rnd.randf() < k.read else gauss(3.0)); y = p.y; x = clampf(-to * 0.6, -15.0, 15.0)
	var far := 290.0 - y; var drift := 0.5 * bend * pow(maxf(0.0, far - 105.0) / speed, 2.0); _throw(i, x, clampf(atan2(to - x - drift, far) + gauss(k.err), -TOP, TOP), speed, bend)
# ---- fingers and keys
func _mine() -> bool: return me != null and not robot and lane[me.ix].st == "aim" and not over
func need() -> Vector2: return Vector2(206, 356)
func look() -> Vector2: return o + Vector2(lerpf(C.w * 0.5, MID[me.ix] if me else C.w * 0.5, 0.35), 168.0)
func pulls() -> bool: return _mine()
func pull(p: Vector2, from: Vector2) -> void:
	if not _mine(): return
	var d := p - from; var L := lane[me.ix]
	if grip == "":
		if d.length() < 6.0: return
		grip = "step" if absf(d.x) > absf(d.y) * 1.15 else "aim"; step_x = L.x; load_t = now
	if grip == "step": L.x = clampf(step_x + d.x * 0.5, -19.0, 19.0); return
	var s := 1.0 if d.y > 0.0 else -1.0; loaded = clampf((absf(d.y) - 10.0) / 85.0, 0.0, 1.0); turned = clampf(-s * d.x / maxf(60.0, absf(d.y)) * 0.16, -TOP, TOP) ## pull back like a slingshot, or push forward: both work
func let_go() -> void:
	if grip == "aim" and loaded > 0.05 or charge: if _mine(): _throw(me.ix, lane[me.ix].x, aim() + gauss(0.0035), pace(), curve * 24.0)
	grip = ""; loaded = 0.0; charge = false
func aim() -> float: return turned + 0.0115 * sin((now - load_t) * 4.4)
func pace() -> float: return lerpf(95.0, 175.0, loaded)
func buttons() -> Dictionary: return {"act": ("" if g.ctl.thumbs else "X  ") + ["Curve: left", "Curve: none", "Curve: right"][curve + 1]} if _mine() and grip != "aim" and not charge else {}
func key(k: String) -> void:
	if not _mine(): return
	if k == "A" and g.ctl.is_held("A"): charge = true; loaded = 0.0; turned = 0.0; load_t = now
	elif k == "A" or k == "B" or k == "join": curve = {0: 1, 1: -1, -1: 0}[curve]; beep("sel")
# ---- from the other phones
func _heard(who: String, d: Dictionary) -> void:
	var a := by_id(who); var i := int(num(d, "i", 0, 3)); if a == null or i >= P.size() or not (P[i] == a or who == _chief() and (P[i].tier >= 0 or P[i].away)): return
	var L := lane[i]; var k := int(num(d, "u", 0, 99))
	match str(d.a):
		"b":
			if k < L.balls.size() or k == L.balls.size() and L.st in ["run", "roll"]: return ## we know
			if k > L.balls.size(): _put(L, d.get("l")) ## this phone slept for a while: take over how their lane stood
			if k == L.balls.size() and L.frame < opt.n: _off_it_goes(i, [num(d, "x", -20, 20), num(d, "g", -TOP, TOP), num(d, "s", 90, 180), num(d, "c", -40, 40)], clampf(num(d, "t", 0, 1e12), now - 1.0, now + 0.1) + 0.4)
		"r":
			var fell := int(num(d, "d", 0, 1023)) | L.missing
			if k == L.balls.size() and L.st in ["run", "roll"]: L.told = fell
			elif k == L.balls.size() and L.st == "aim" and not runs(P[i]): _count(i, fell) ## it was on its way when we came back
func _stand(L: Lane) -> Dictionary: return {"b": L.balls, "f": L.frame, "o": L.ball, "m": L.missing}
func _put(L: Lane, q) -> void:
	if not q is Dictionary or not q.get("b") is Array: return
	L.balls = q.b.slice(0, 21).filter(func(v): return v is float or v is int).map(func(v): return clampi(int(v), 0, 10)); L.frame = int(num(q, "f", 0, opt.n)); L.ball = int(num(q, "o", 0, 2)); L.missing = int(num(q, "m", 0, 1022)); L.st = "aim" if L.frame < opt.n else "done"; L.t = now; L.wait = now + 1.5; L.rack.set_up(L.missing); L.fresh = false
func _key() -> Array: return lane.map(func(L): return [L.balls.size(), L.missing, L.balls.reduce(func(s, b): return (s * 11 + b + 1) % 9973, 0)])
func _save() -> Dictionary: return {"l": lane.map(_stand)}
func _load(d: Dictionary) -> void:
	var a = d.get("l"); if not a is Array or a.size() != P.size() or not a.all(func(q): return q is Dictionary and q.get("b") is Array): return
	for i in P.size(): _put(lane[i], a[i])
# ---- the picture
func song() -> String: return "bowl"
func _show(_dt: float) -> void:
	for i in P.size(): _lane(i)
	for l in 4: ## lanes nobody is using
		if not range(P.size()).any(func(i): return MID[i] == [32.0, 96.0, 176.0, 240.0][l]): for k in 10: var q := o + spot(l, k); thing(q.y, g.scene.pin.bind(q, 0, 0.0)); g.scene.foot(g.scene.cast, q)
func _lane(i: int) -> void:
	var s = g.scene; var L := lane[i]; var a := P[i]; var r := L.rack; var w := a.w; var k := now - L.t; seat(a, scr(i, a.at), 0); w.frame = -1; w.mirror = false; w.rise = 0.0
	if L.st == "run" and k > -0.18 or L.st == "roll" and k < 0.35: w.frame = 13
	elif L.st == "sweep" and L.fresh and k > 0.05 and k < 0.9 and not L.balls.is_empty() and w.mood_t > 0.0: w.frame = 10; w.rise = absf(sin(k * 9.0)) * 5.0
	elif L.st == "done" and over and result()[0] == a: w.frame = 10
	## the pins
	var bar := 999.0; var drop := 0.0; var show_new := L.st == "aim" or L.st == "run" or L.st == "done"
	if L.st == "sweep": bar = 74.0 - (k - 0.25) / 0.4 * 66.0 if k > 0.25 else 74.0; show_new = k > 0.72; drop = 34.0 * pow(maxf(0.0, 1.0 - (k - 0.72) / 0.28), 2.0)
	if show_new:
		for q in 10: if L.missing >> q & 1 == 0: var p := scr(i, Rack.home(q)); var z := drop if L.fresh else 0.0; thing(p.y, s.pin.bind(p, 0, z)); s.foot(s.cast, p, z)
	else:
		for q in 10:
			if r.gone >> q & 1 == 1 or r.at[q].y < 2.0 or r.fell[q] >= 0.0 and r.at[q].y > bar: continue
			var p := scr(i, r.at[q]); var f := 0; var z := 0.0
			if r.fell[q] >= 0.0: var v := r.v[q] if r.v[q] != Vector2.ZERO else Vector2(1 if q % 2 == 0 else -1, -0.6); f = posmod(roundi(atan2(v.x, -v.y) / (PI / 4.0)), 8); f = 8 if f == 0 else f; z = 10.0 * maxf(0.0, sin(minf(1.0, r.fell[q] / 0.4) * PI))
			thing(p.y, s.pin.bind(p, f, z)); s.foot(s.cast, p, z)
	if L.st == "sweep" and k > 0.2 and k < 0.72: var p := scr(i, Vector2(0, maxf(8.0, bar))); thing(p.y + 3.0, _bar.bind(p))
	## the ball
	var skin := "b.bowl%d" % a.ix
	if L.st == "roll" and r.b.y > 4.0: var p := scr(i, r.b); ball(p.y + 1.0, skin, p, -2.0 if r.in_gutter else 0.0, r.rolled * 0.16, 6.2)
	elif L.st == "run": var p := scr(i, Vector2(L.x, a.at.y - 4.0)); ball(p.y + 2.0, skin, p, 5.0 + 5.0 * absf(k) / 0.4, 0.0, 6.2)
	elif L.st == "aim": var p := scr(i, Vector2(L.x, a.at.y - 1.0)); ball(p.y + 1.0, skin, p, 11.0, 0.0, 5.0)
	if a == me and _mine() and not robot: thing(o.y + 1.0, _line)
func _bar(p: Vector2) -> void: g.scene.draw_rect(Rect2(p.x - 30.0, floorf(p.y) - 9.0, 60, 9), Color("2a2f4a")); g.scene.draw_rect(Rect2(p.x - 30.0, floorf(p.y) - 9.0, 60, 2), Color("8f9ac0")); g.scene.draw_rect(Rect2(p.x - 30.0, floorf(p.y) - 3.0, 60, 1), Color("d9574a"))
func _line() -> void: ## where the ball will go, as far as you can judge
	var L := lane[me.ix]; var on := grip == "aim" or charge; var turn := aim() if on else 0.0; var p := Vector2(L.x, 290.0); var v := Vector2(sin(turn), -cos(turn)) * (pace() if on else 135.0); var run := 0.0; var next := 0.0; var far := 150.0 if on else 60.0
	while run < far: ## the same bend as in rack.gd
		if run >= next: g.scene.mark(3, scr(me.ix, p), Color(1, 1, 1, 0.95 if on else 0.7 - 0.45 * run / far)); next += 11.0
		if run > 105.0: v.x += curve * 24.0 * 0.02
		p += v * 0.02; run += v.length() * 0.02
	if on: g.scene.mark(2, scr(me.ix, p), Scene.WHERE[Scene.TAKE]); g.scene.say("mph", scr(me.ix, Vector2(0, 342)), "%d mph" % roundi(pace() / 8.4), Color("ffd23f"))
const SHOW := [Color("6f93ee"), Color("ee6a62"), Color("a884e6"), Color("56c890")] ## the colours of the four balls
func tint(a: Athlete) -> Color: return SHOW[a.ix]
func hud(u: UI) -> void:
	var a: Vector2 = g.picture.size; var n: int = opt.n; var side := _wide(); var row := 5 if side else n; var bw := 19.0 if n == 10 or side else 30.0; var w := bw * row + 8.0; var foes := P.filter(func(q): return q != me); var tall := 21.0 * (n / row) + 7.0 ## on its side: two short rows under the menu button, clear of the pins
	var r := Rect2(floorf((a.x - w) / 2.0), u.off.y + (33.0 if a.x < 260.0 else 4.0), w, (tall if me else 4.0) + 10.0 * foes.size() + (3.0 if foes.size() > 0 else 0.0)); if side: r.position = u.off + Vector2(4, 30)
	_plate(u, r); var y := r.position.y
	if me:
		var L := lane[me.ix]; var c := card(L.balls, n)
		for f in n:
			if f > 0 and f % row == 0: y += 21.0
			var x := r.position.x + 4.0 + f % row * bw; var now_on: bool = f == L.frame and L.st != "done"; u.rect(Rect2(x, y + 4.0, bw - 1.0, 20), Color(1, 1, 1, 0.3 if now_on else 0.14)); u.rect(Rect2(x, y + 4.0, bw - 1.0, 1), SHOW[me.ix] if now_on else Color(1, 1, 1, 0.22))
			if f >= c.size(): continue
			var m: String = c[f][0]; u.text(Vector2(x + floorf((bw - u.width(m)) / 2.0), y + 13.0), m, Color("ffd23f") if "X" in m or "/" in m else Color.WHITE); if c[f][1] >= 0: var t := str(c[f][1]); u.text(Vector2(x + floorf((bw - u.width(t)) / 2.0), y + 22.0), t, Color("cfd6e6"))
		y += 26.0
	for q in foes:
		y += 10.0; var L: Lane = lane[q.ix]; u.rect(Rect2(r.position.x + 5.0, y - 6.0, 5, 5), SHOW[q.ix]); u.text(Vector2(r.position.x + 13.0, y), u.fit(q.name, 80.0 if not side else 62.0), Color.WHITE); var t := str(total(q.ix)); u.text(Vector2(r.end.x - 6.0 - u.width(t), y), t, Color("ffd23f")); var fr := "done" if L.st == "done" else "frame %d" % (L.frame + 1); if not side: u.text(Vector2(r.end.x - 30.0 - u.width(fr), y), fr, Color("9aa3c0"))
	_word(u)
	if u.busy() or not _mine(): return
	var tip := ("Slide sideways to step, pull back to bowl" if g.ctl.thumbs else "Arrows to step, hold Space to bowl") if lane[me.ix].balls.size() < 3 and grip == "" and not charge else ""
	_hint(u, tip)
