class_name Hoops extends Sport
## HORSE: make a shot, and everyone else has to make the same one from the same spot. A miss costs a letter.
## Places are (across, towards us, height), measured from the floor under the middle of the ring.
## Only the length of a pull counts, the ball always flies at the hoop. The shooter's phone says whether it went in.
const G := 300.0
const RING := 8.6
const BALL := 4.6
const RIM := 44.0
const FACE := -9.5 ## the front of the backboard
const GIVE := 0.74 ## what the backboard gives back
const UP := 30.0 ## where the ball leaves the hands
const FAR := 194.0
const CALLS := ["Any way", "Off the board", "Nothing but net", "Eyes shut"]
const SHORT := ["any way", "off board", "only net", "eyes shut"]
## The four rivals: how far off their throws are, how far out they dare to go, and how often they call a trick
const LV := [{"err": 0.06, "near": 44.0, "far": 74.0, "trick": 0.08}, {"err": 0.03, "near": 48.0, "far": 100.0, "trick": 0.16}, {"err": 0.0155, "near": 58.0, "far": 130.0, "trick": 0.26}, {"err": 0.011, "near": 72.0, "far": 160.0, "trick": 0.36}]
var st := "wait" ## ready, walk, aim, fly, after
var st_t := 0.0
var turn := 0
var setter := 0
var setting := true ## a new shot, or a copy of the last one?
var queue: Array = [] ## who still has to copy it
var outs: Array = [] ## who has spelled the word, first one first
var spot := Vector2.ZERO ## where this shot is taken from
var used := Vector2(999, 999) ## the last spot somebody made one from
var call := 0
var heat := 0 ## shots in a row without a letter: hands start to shake
var n := 0 ## shots so far
var th := {} ## the throw in the air, see fling
var t0 := 0.0
var hit := false ## did it count?
var ev_i := 0
var loaded := 0.0 ## how far the pull is, 0 to 1
var load_t := -1.0 ## when it began
var charge := false ## holding the key down instead
var lo := 0.0 ## the green part of the meter: it really goes in from here
var hi := 0.0
var ends := 0 ## which ends of the green part have been found
var rest := Vector3(0, 60, BALL) ## where the ball was last
var toss_t := -9.0 ## when it was thrown to the next one
var turn_t := 0.0
var fast := false
var tell_t := 0.0
var later: Array = [] ## a friend's shot that came while we still watched the last one
func _init(game, k: int, court: int, who: Array[Athlete], op := {}) -> void: super(game, k, court, who, op); opt.n = clampi(int(op.get("n", 5)), 3, 5); setter = int(op.get("id", 0)) % P.size(); turn = setter
func word() -> String: return "PIG" if opt.n == 3 else "HORSE"
func scr(p: Vector2) -> Vector2: return o + Vector2(C.w * 0.5, C.ringy) + p
func lv(a: Athlete) -> Dictionary: return a.skill if not a.skill.is_empty() else LV[a.tier if a.tier >= 0 else 1]
func playing() -> Array: return P.filter(func(a): return a.pts < opt.n)
func feet(p: Vector2) -> int: return roundi(p.length() * 0.22)
func _bench(a: Athlete) -> Vector2: var x: float = [-78.0, 78.0, -30.0, 30.0][a.ix]; return Vector2(x, 186.0)
func set_places() -> void:
	for a in P: a.at = _bench(a); a.to = a.at; a.goal = a.at
	P[turn].at = Vector2(0, 96); P[turn].to = P[turn].at
func begin() -> void: st = "ready"; st_t = float(opt.get("t", now)); shout(word(), Color("ffd23f"), "You shoot first" if me and turn == me.ix else "%s shoots first" % P[turn].name)
func _to(s: String, t: float) -> void: st = s; st_t = t
func _tick(dt: float) -> void:
	var a := P[turn]; tell_t -= dt
	match st:
		"ready": if now > st_t + 1.3: _turn(st_t + 1.3)
		"walk": _walk(a)
		"aim": _aim(a, dt)
		"fly": _fly()
		"after": if now > st_t + (0.7 if fast else 1.5) and not over: _next()
	for q in P: _move(q, dt)
	if online and tell_t <= 0.0 and st == "walk" and setting and runs(a): tell_t = 0.09; tell({"a": "m", "n": n, "x": snappedf(a.at.x, 0.1), "y": snappedf(a.at.y, 0.1), "c": call})
	if st in ["walk", "aim"]: for d in later.duplicate(): if int(num(d, "n", 0, 1e6)) <= n: later.erase(d); _heard(str(d.f), d)
# ---- whose turn
func _turn(t: float) -> void:
	var a := P[turn]; _to("walk", t); turn_t = t; loaded = 0.0; load_t = -1.0; charge = false; toss_t = t; fast = false; a.plan = {}; a.goal = Vector2.INF
	if setting: call = 0; if bot(a) and runs(a): _idea(a)
	if not setting: a.goal = spot
func _next() -> void:
	var L := playing(); n += 1
	if not queue.is_empty(): setting = false; turn = queue[0]
	else:
		if setting or P[setter].pts >= opt.n: ## a miss, or the setter is out: the next one makes the shots
			for k in P.size(): setter = (setter + 1) % P.size(); if P[setter] in L: break
		setting = true; turn = setter
	_note(n, [P.map(func(a): return a.pts), turn, setting, setter]); _turn(now)
func _walk(a: Athlete) -> void:
	if not setting: if a.at.distance_to(spot) < 2.0: a.at = spot; _ready_to_aim()
	if not setting or not runs(a): return
	if bot(a):
		if not a.goal.is_finite(): _idea(a) ## they left while they were choosing: the computer chooses for them
		if a.at.distance_to(a.goal) < 2.0: _plant(a, a.plan.get("call", 0))
	elif online and now > turn_t + 30.0: _plant(a, 0)
func fair(p: Vector2) -> bool: return p.distance_to(used) > 18.0 and p.length() > 38.0 ## not again from there, and no dunks
func _plant(a: Athlete, c: int) -> void:
	if not fair(a.at): a.at = Vector2(0, 38.0 + 22.0 * rnd.randf()) if a.at.length() <= 38.0 else (a.at * 0.8 if a.at.length() > 90.0 else a.at * 1.3); a.at = _keep(a.at)
	spot = Vector2(snappedf(a.at.x, 0.01), snappedf(a.at.y, 0.01)); a.at = spot; call = c if c != 1 or can_bank(spot) else 0; tell({"a": "p", "n": n, "x": spot.x, "y": spot.y, "c": call}); _ready_to_aim()
func _ready_to_aim() -> void: var a := P[turn]; _to("aim", now); a.v = Vector2.ZERO; a.react = now + rnd.randf_range(0.9, 1.6); loaded = 0.0; load_t = -1.0; charge = false; lo = mark(); hi = lo; ends = 0
func _aim(a: Athlete, dt: float) -> void:
	if a == me and ends < 3: ## find out how much is really green, a little each frame
		for k in 3:
			if ends & 1 == 0:
				if lo > mark() - 0.14 and good(call, fling(spot, power(lo - 0.005))): lo -= 0.005
				else: ends |= 1
			if ends & 2 == 0:
				if hi < mark() + 0.14 and good(call, fling(spot, power(hi + 0.005))): hi += 0.005
				else: ends |= 2
	if a == me and charge:
		if g.ctl.is_held("A"): loaded = minf(1.0, loaded + dt * 0.55)
		else: let_go()
	if not runs(a): return
	if bot(a) and (now > a.react or fast and now > st_t + 0.25): _throw(a, mark() + _slip(a) / 0.6, gauss(lv(a).err * 0.3))
	elif not bot(a) and online and now > turn_t + 45.0: _throw(a, shown() if loaded > 0.1 else mark() - 0.2, 0.0)
func _slip(a: Athlete) -> float: return gauss(float(lv(a).err) * (1.0 + heat * 0.2) * (1.7 if call == 3 else 1.0) * (0.9 if setting else 1.0))
# ---- throwing
func mark() -> float: return 0.35 + 0.5 * spot.length() / FAR ## how far to pull from here
func shake() -> float: return (0.024 + 0.034 * spot.length() / FAR) * (1.0 + heat * 0.2)
func shown() -> float: return loaded + (shake() * sin((now - load_t) * 7.0) if load_t >= 0.0 else 0.0) ## where the marker is
static func _perfect(s: Vector2, c: int) -> Vector3: ## the throw in the middle of all those that go in
	var k := clampf((s.length() - 45.0) / 140.0, 0.0, 1.0); return _through(s, c) * (1.0 + [lerpf(0.02, 0.009, k), lerpf(0.028, 0.0075, k), lerpf(0.0125, 0.004, k), lerpf(0.02, 0.009, k)][c])
static func _through(s: Vector2, c: int) -> Vector3: ## right through the middle of the ring
	var t := sqrt((RIM - UP + 1.11 * s.length()) / 150.0) ## so that it comes down steeply enough
	if c != 1: return Vector3(-s.x / t, -s.y / t, (RIM - UP) / t + 150.0 * t)
	var y := s.y - FACE - BALL; if y < 16.0: return _through(s, 0)
	var k := (-FACE - BALL) / (GIVE * y); var all := t * (1.0 + k); return Vector3((s.x * k / (1.0 + k) - s.x) / t, -y / t, (RIM - UP + 150.0 * all * all) / all) ## off the board and back into the ring
func power(p: float) -> Vector3: return _perfect(spot, call) * (1.0 + (p - mark()) * 0.6)
func can_bank(s: Vector2) -> bool: return s.y > 26.0 and good(1, fling(s, _perfect(s, 1)))
static func good(c: int, d: Dictionary) -> bool: return d.made >= 0.0 and (c != 1 or d.bank) and (c != 2 or d.clean)
static func fling(s: Vector2, v: Vector3) -> Dictionary: ## the whole flight, in small steps, the same on every phone
	var p := Vector3(s.x, s.y, UP); var way := PackedVector3Array([p]); var ev: Array = []; var made := -1.0; var bank := false; var clean := true; var floor_n := 0; var dt := 1.0 / 240.0; var touch := -1.0; var end := 3.2
	for i in 768:
		var t := (i + 1) * dt; var was := p.z; v.z -= G * dt; p += v * dt
		if p.y < 4.0 and p.y > -20.0 and p.z > 30.0 and absf(p.x) < 30.0: ## near the board
			var q := Vector3(clampf(p.x, -21.0, 21.0), clampf(p.y, FACE - 2.0, FACE), clampf(p.z, 41.0, 71.0)); var d := p - q; var l := d.length()
			if l < BALL and l > 0.001:
				var u := d / l; var into := v.dot(u); p = q + u * BALL
				if into < 0.0: v -= u * into * (1.0 + GIVE); if made < 0.0: bank = true; if t - touch > 0.05: ev.append([t, "board", clampf(-into / 160.0, 0.2, 1.0)]); touch = t
		var h := Vector2(p.x, p.y).length()
		if made < 0.0 and h > 0.01 and absf(p.z - RIM) < 7.0: ## the ring
			var q := Vector3(p.x / h * RING, p.y / h * RING, RIM); var d := p - q; var l := d.length()
			if l < BALL + 0.6 and l > 0.001:
				var u := d / l; var into := v.dot(u); p = q + u * (BALL + 0.6)
				if into < 0.0: v -= u * into * 1.52; clean = false; if t - touch > 0.05: ev.append([t, "rim", clampf(-into / 150.0, 0.15, 1.0)]); touch = t
		if made < 0.0 and was >= RIM and p.z < RIM and h < RING: made = t; ev.append([t, "swish", 1.0]); v = Vector3(v.x * 0.15, v.y * 0.15 + 5.0, v.z * 0.45)
		if p.z < BALL: p.z = BALL; v = Vector3(v.x * 0.82, v.y * 0.82, absf(v.z) * 0.66); floor_n += 1; ev.append([t, "dribble", clampf(v.z / 110.0, 0.1, 1.0)]); if floor_n == 3: end = t
		if i % 4 == 3: way.append(p)
		if floor_n >= 3: break
	return {"way": way, "ev": ev, "made": made, "bank": bank, "clean": clean and not bank, "end": end}
func _throw(a: Athlete, p: float, turned: float) -> void:
	var v := power(p); var w := Vector2(v.x, v.y).rotated(turned); v = Vector3(snappedf(w.x, 0.01), snappedf(w.y, 0.01), snappedf(v.z, 0.01)); var d := fling(spot, v); var yes := good(call, d)
	tell({"a": "s", "n": n, "x": spot.x, "y": spot.y, "c": call, "v": [v.x, v.y, v.z], "t": now, "o": yes}); _send_off(a, d, yes, now)
func _send_off(a: Athlete, d: Dictionary, yes: bool, t: float) -> void: th = d; hit = yes; t0 = t; ev_i = 0; a.swing = t; loaded = 0.0; load_t = -1.0; charge = false; _to("fly", t); beep("toss", 0.5)
func ball_now() -> Vector3: var q: PackedVector3Array = th.way; var k := maxf(0.0, now - t0) * 60.0; var i := mini(int(k), q.size() - 1); return q[i].lerp(q[mini(i + 1, q.size() - 1)], minf(1.0, k - i))
func _fly() -> void:
	while ev_i < th.ev.size() and now >= t0 + th.ev[ev_i][0]:
		var e: Array = th.ev[ev_i]; ev_i += 1; knock(e[1], clampf(float(e[2]) * 1.3, 0.3, 1.0), 1.0, {"rim": 6.0, "board": 5.0, "swish": 8.0}.get(e[1], 0.0), 0.3 if e[1] == "swish" else 0.16)
		if e[1] == "swish": g.scene.net_shake = 0.5; g.scene.puff(scr(Vector2.ZERO) - Vector2(0, RIM - 6.0), 8, [Color("ffd23f"), Color.WHITE], 50.0, 30.0, 2.0, 0.5)
	if now > t0 + (th.made + 0.35 if th.made >= 0.0 else minf(th.end, _hopeless())): _landed()
func _hopeless() -> float: ## a miss is over once it hits the floor
	for e in th.ev: if e[1] == "dribble": return e[0] + 0.1
	return th.end
func _landed() -> void:
	var a := P[turn]; var mine := a == me; var what := "%s %s %s" % ["my" if mine else "their", "shot" if setting else "copy", "in" if hit else "miss"]; tale.rallies += 1; tale[what] = tale.get(what, 0) + 1; _to("after", now)
	if hit:
		heat += 1; var say := "SWISH!" if th.clean else ("OFF THE BOARD!" if th.bank else "IT DROPS!"); shout(say, Color("ffd23f"), "%d feet" % feet(spot)); beep("cheer", 0.5)
		if setting: queue = []; used = spot; for k in range(1, P.size()): var q: Athlete = P[(turn + k) % P.size()]; if q.pts < opt.n: queue.append(q.ix)
		a.w.feel("!" if mine else "\u2665", 1.0); if mine: tale.us = maxi(tale.us, feet(spot))
	elif setting: heat = heat / 2; var L := playing(); shout("NO GOOD" if th.made < 0.0 else "WRONG WAY", Color("cfe6ff"), "It has to go in %s" % CALLS[call].to_lower() if th.made >= 0.0 else ("Your turn to choose" if L.size() == 2 and me and not mine else "")); beep("aww", 0.4)
	else:
		heat = 0; a.pts += 1; var s := word(); shout(s.left(a.pts), Color("ff8a7a") if mine else Color("ffd23f"), "%s %s %s" % ["You get" if mine else a.name + " gets", "a" if s[a.pts - 1] in "PG" else "an", s[a.pts - 1]]); beep("aww" if mine or me == null else "cheer", 0.5); a.w.feel("...", 1.2)
		if a.pts >= opt.n: outs.append(a.ix)
	if not setting: queue.pop_front()
	rest = ball_now(); _settle()
func _settle() -> void: if playing().size() < 2: _won()
func _won() -> void:
	var a: Athlete = playing()[0]; over = true; end_t = now + 3.0; shout("YOU WIN!" if a == me else "%s wins" % a.name.trim_prefix("The "), Color("ffd23f") if a == me else Color("cfe6ff"), "Nobody else is left"); beep("win" if a == me or me == null else "lose"); a.w.feel("\u2665", 2.5)
func result() -> Array:
	var L := playing(); var R := outs.duplicate(); R.reverse(); for i in R: L.append(P[i])
	return L
func verdict_text() -> String:
	if result()[0] == me: return "You win! %s" % ("Not one letter against you." if me.pts == 0 else "They only got you to %s." % "-".join(word().left(me.pts).split("")))
	return "%s wins. You spelled %s." % [result()[0].name, word()]
func my_best() -> int: return tale.us ## the longest one you made, in feet
# ---- walking about
func _keep(p: Vector2) -> Vector2: p.x = clampf(p.x, -98.0, 98.0); p.y = clampf(p.y, -2.0 if absf(p.x) > 34.0 else 14.0, 168.0); return p
func _idea(a: Athlete) -> void: ## a computer player picks a spot and maybe a trick
	var L := lv(a); var p := Vector2.ZERO
	for k in 12:
		p = _keep(Vector2.from_angle(PI * 0.5 + rnd.randf_range(-1.25, 1.25)) * rnd.randf_range(L.near, L.far)); if fair(p): break
	var c := 0; if rnd.randf() < L.trick: c = rnd.randi_range(1, 3); if c == 1 and not can_bank(p): c = 2
	a.goal = p; a.plan = {"call": c}
func _move(a: Athlete, dt: float) -> void:
	var was := a.at; var on := a == P[turn] and st != "after" and st != "ready"; var w := Vector2.ZERO; var top := 96.0
	if not on:
		if a == P[turn] and st == "after" or st == "ready" and a == P[turn]: a.v = Vector2.ZERO; step(a, Vector2.ZERO, dt); return
		var b := _bench(a); var d := b - a.at; w = d.normalized() * minf(1.0, d.length() / 6.0) if d.length() > 2.0 else Vector2.ZERO
	elif st == "walk":
		if setting and not runs(a): a.at = a.at.lerp(a.to, 1.0 - exp(-dt * 12.0)); a.v = (a.at - was) / maxf(dt, 0.001); step(a, a.at - was, dt); return
		if setting and a.you and not robot: w = g.ctl.stick if g.can else Vector2.ZERO
		else: var d := a.goal - a.at; w = d.normalized() * minf(1.0, d.length() / 5.0) if d.length() > 1.0 else Vector2.ZERO; top = 170.0 if fast else 112.0
	a.v = a.v.move_toward(w * top, 900.0 * dt); a.at += a.v * dt; if on and setting: a.at = _keep(a.at)
	step(a, a.at - was, dt)
# ---- fingers and keys
func _mine() -> bool: return me != null and not robot and P[turn] == me
func need() -> Vector2: return Vector2(224, 292)
func look() -> Vector2: return o + Vector2(C.w * 0.5, 99.0)
func pulls() -> bool: return st == "aim" and _mine()
func pull(p: Vector2, from: Vector2) -> void:
	if not pulls(): return
	if load_t < 0.0: load_t = now
	loaded = clampf((p.distance_to(from) - 5.0) / 100.0, 0.0, 1.0)
func let_go() -> void:
	if not pulls(): return
	if loaded < 0.12: loaded = 0.0; load_t = -1.0; charge = false; return ## never mind
	_throw(me, shown(), 0.0)
func tap(_p: Vector2) -> void: if not _mine() and not online: fast = true ## hurry up
func buttons() -> Dictionary:
	if not _mine() or not setting: return {}
	if st == "walk": return {"act": "Shoot here", "join": "Call: " + SHORT[call]}
	return {"act": "Walk on", "join": "Call: " + SHORT[call]} if st == "aim" and loaded <= 0.0 and g.ctl.thumbs else {}
func key(k: String) -> void:
	if not _mine():
		if k == "A" and not online: fast = true
		return
	if k == "join" and setting and (st == "walk" or st == "aim" and loaded <= 0.0): ## the next trick
		call = (call + 1) % 4; if call == 1 and not can_bank(_keep(me.at)): call = 2; g.ui.toast = ["No angle off the board from here", 1.6, ""]
		beep("blip"); if st == "aim": tell({"a": "p", "n": n, "x": spot.x, "y": spot.y, "c": call}); _ready_to_aim()
	elif k == "A" and st == "walk" and setting:
		if not fair(me.at): g.ui.toast = ["Try a new spot" if me.at.length() > 38.0 else "Too close: no dunking", 1.6, ""]; beep("no"); return
		_plant(me, call); beep("sel")
	elif k == "A" and st == "aim":
		if g.ctl.is_held("A"): charge = true; load_t = now; loaded = 0.0
		elif setting: _to("walk", now); beep("back")
	elif st == "aim" and setting and not charge and k in ["up", "down", "left", "right"]: _to("walk", now)
# ---- from the other phones
func _heard(who: String, d: Dictionary) -> void:
	var a := by_id(who); var k := int(num(d, "n", 0, 1e6)); if a == null or k < n: return
	if k > n or st == "ready": ## they are a moment ahead of us: keep it until we get there
		if str(d.a) != "m" and later.size() < 40: d.f = who; later.append(d)
		return
	if not st in ["walk", "aim"]: return
	var b := P[turn]; if not (b == a or who == _chief() and (b.tier >= 0 or b.away)): return
	var p := _keep(Vector2(num(d, "x", -200, 200), num(d, "y", -200, 200))); var c := int(num(d, "c", 0, 3))
	match str(d.a):
		"m": if setting: b.to = p; call = c; if st == "aim": _to("walk", now)
		"p": if setting: b.to = p; b.at = p; spot = p; call = c; _ready_to_aim()
		"s":
			if setting: spot = Vector2(num(d, "x", -200, 200), num(d, "y", -200, 200)); call = c
			b.at = spot; b.to = spot; _send_off(b, fling(spot, vec(d, "v", 900.0)), d.get("o") == true, clampf(num(d, "t", 0, 1e12), now - 1.0, now + 0.1))
func _key() -> Array: return [n, turn, setting, P.map(func(a): return a.pts)]
func _save() -> Dictionary: return {"p": P.map(func(a): return a.pts), "o": outs, "s": setter, "t": turn, "g": setting, "q": queue, "x": spot.x, "y": spot.y, "c": call, "h": heat, "n": n + (1 if st == "after" else 0), "e": st == "after", "u": [used.x, used.y, 0]}
func _load(d: Dictionary) -> void:
	var nums := func(k: String, most: int) -> Array: var v = d.get(k); return v.slice(0, 4).filter(func(q): return q is float or q is int).map(func(q): return clampi(int(q), 0, most)) if v is Array else []
	var L: Array = nums.call("p", 5); if L.size() != P.size(): return
	for i in P.size(): P[i].pts = L[i]
	outs = nums.call("o", P.size() - 1); queue = nums.call("q", P.size() - 1); setter = clampi(int(num(d, "s", 0, 3)), 0, P.size() - 1); turn = clampi(int(num(d, "t", 0, 3)), 0, P.size() - 1); setting = d.get("g") == true; spot = Vector2(num(d, "x", -200, 200), num(d, "y", -200, 200)); call = int(num(d, "c", 0, 3)); heat = int(num(d, "h", 0, 999)); n = int(num(d, "n", 0, 1e6)); var u := vec(d, "u", 999.0); used = Vector2(u.x, u.y); later = []
	if d.get("e") == true: n -= 1; th = {"ev": [], "way": PackedVector3Array([rest]), "made": -1.0, "end": 0.0, "clean": false, "bank": false}; _to("after", now)
	else: _turn(now); if not setting: P[turn].at = spot
# ---- the picture
func song() -> String: return "street"
func tint(a: Athlete) -> Color: return TINT[a.ix]
func _high() -> float: return 0.8 ## clear of the hoop
func _show(_dt: float) -> void:
	var s = g.scene; var a := P[turn]; var b := Vector3.ZERO
	for q in P: _body(q)
	if st == "fly" or st == "after" and now < st_t + 0.9: b = ball_now()
	elif st == "after" or st == "ready" and now < st_t + 0.2: b = ball_now() if st == "after" else Vector3(a.at.x + 7.0, a.at.y + 1.0, 12.0)
	else:
		var side := 7.0 if a.w.dir != 3 else -7.0; var hold := Vector3(a.at.x + side, a.at.y + 1.0, 0.0); var beat := fmod(now, 0.42) / 0.42; hold.z = BALL + 11.0 * 4.0 * beat * (1.0 - beat)
		if st == "aim": hold = Vector3(a.at.x + (2.0 if a.w.dir != 3 else -2.0), a.at.y + (-2.0 if a.w.dir == 0 else 1.0), lerpf(14.0, UP - 2.0, clampf(shown() * 1.6 if a == me else (now - st_t) * 1.4, 0.0, 1.0)))
		elif beat < (now - was_t) / 0.42 and a.v.length() > 8.0: knock("dribble", 0.4)
		var k := (now - toss_t) / 0.55; b = hold if k >= 1.0 else rest.lerp(hold, k) + Vector3(0, 0, 60.0 * k * (1.0 - k)) ## thrown over from where it lay
	was_t = now; var q := scr(Vector2(b.x, b.y)); ball(q.y + (0.6 if st != "aim" or a.w.dir != 0 else -0.6), "b.basket", q, maxf(0.0, b.z - BALL), now * 5.0 if st == "fly" else b.x * 0.1, 5.6)
	if st == "fly": var left := t0 + sqrt((RIM - UP + 1.11 * spot.length()) / 150.0) - now; if left > 0.0: thing(o.y + C.ringy + 90.0, s.circle.bind(scr(Vector2.ZERO) - Vector2(0, RIM), 11.0 + left * 17.0, Color(Scene.WHERE[Scene.TAKE if a == me else Scene.THEIRS], clampf(1.15 - left * 0.55, 0.35, 1.0)))) ## closes on the ring as the ball gets there, whether it goes in or not
	if not setting and (st == "walk" or st == "aim"): s.rings.append([scr(spot), 9.0 + sin(now * 5.0), Color("ffd23f")])
	if setting and st == "walk" and used.x < 900.0 and a == me: s.rings.append([scr(used), 18.0, Color(1, 0.48, 0.36, 0.85)]); lands(scr(used), 0.0, Scene.OUT)
	if pulls(): thing(99999.0, _meter.bind(scr(a.at)))
var was_t := 0.0
func _meter(p: Vector2) -> void: ## how hard, right beside you: green goes in
	var s = g.scene; var x := 17.0 if p.x < o.x + 160.0 else -27.0; var q: Vector2 = s.snug(p + Vector2(x, -66)); var blind := call == 3
	s.draw_rect(Rect2(q - Vector2(2, 2), Vector2(14, 104)), Color(0.07, 0.08, 0.16, 0.85)); s.draw_rect(Rect2(q, Vector2(10, 100)), Color("39405f"))
	if blind:
		for i in 5: s.draw_rect(Rect2(q + Vector2(3, 10 + i * 19), Vector2(4, 4)), Color(1, 1, 1, 0.22))
	else: s.draw_rect(Rect2(q + Vector2(0, roundf(100.0 * (1.0 - hi))), Vector2(10, maxf(2.0, roundf(100.0 * (hi - lo))))), Color("5cc45a")); s.draw_rect(Rect2(q + Vector2(0, roundf(100.0 * (1.0 - mark()))), Vector2(10, 1)), Color("d8ffb0"))
	if loaded <= 0.0: return
	var y := roundf(100.0 * (1.0 - clampf(shown(), 0.0, 1.0))); if blind: return
	var on := shown() >= lo and shown() <= hi; s.draw_rect(Rect2(q + Vector2(-4, y - 2), Vector2(18, 5)), Color("1a1c2c")); s.draw_rect(Rect2(q + Vector2(-3, y - 1), Vector2(16, 3)), Color("d8ffb0") if on else Color.WHITE)
func _body(a: Athlete) -> void:
	var w := a.w; seat(a, scr(a.at)); w.frame = -1; w.mirror = false; w.rise = 0.0; var on := a == P[turn]; var v := a.v
	if v.length() > 14.0 and (st == "walk" or not on): w.dir = (1 if v.x > 0.0 else 3) if absf(v.x) > absf(v.y) else (2 if v.y > 0.0 else 0); return
	var to := -a.at if on or st == "fly" else P[turn].at - a.at; w.dir = (1 if to.x > 0.0 else 3) if absf(to.x) > absf(to.y) * 1.2 else (2 if to.y > 0.0 else 0)
	if not on: return
	var k := (now - a.swing) / 0.5
	if st == "aim" and (a == me and loaded > 0.25 or a != me and now > st_t + 0.45) or k >= 0.0 and k < 1.0: w.frame = 11 if w.dir % 2 == 1 else (10 if w.dir == 0 else 9)
	if k >= 0.0 and k < 1.0: w.rise = 26.0 * k * (1.0 - k)
func _tip() -> String:
	var keys: bool = not g.ctl.thumbs
	if not _mine(): return "Tap to hurry them along" if not online and n < 4 and st == "walk" else ""
	if st == "walk": return "Pick any spot you like" if setting else "Same spot, same shot"
	if st != "aim": return ""
	if loaded > 0.0: return "" if call != 3 else "Feel it..."
	return ("Hold Space, let go in the green" if keys else "Slide back, let go in the green") if n < 6 or not setting else ""
func hud(u: UI) -> void:
	var h := 6.0 + 11.0 * P.size() + (11.0 if st == "walk" or st == "aim" else 0.0); var r := _corner(u, 136.0, h); _plate(u, r); var s := word(); var y := r.position.y
	for a in P:
		y += 11.0; var gone: bool = a.pts >= opt.n; var c := Color(1, 1, 1, 0.4) if gone else (Color("fff2a8") if a == P[turn] else Color.WHITE); u.rect(Rect2(r.position.x + 5.0, y - 6.0, 5, 5), TINT[a.ix] if not gone else Color(TINT[a.ix], 0.4)); u.text(Vector2(r.position.x + 13.0, y), u.fit("You" if a == me else a.name, 66.0), c)
		for i in s.length(): var x := r.end.x - 6.0 - (s.length() - i) * 9.0; u.text(Vector2(x, y), s[i], (Color("ff8a7a") if i < a.pts else Color(1, 1, 1, 0.22)))
	if st == "walk" or st == "aim": y += 11.0; u.text(Vector2(r.position.x + 5.0, y), "%s%s" % ["Copy: " if not setting else "", CALLS[call]], Color("ffd23f")); var d := "%d ft" % feet(P[turn].at if setting and st == "walk" else spot); u.text(Vector2(r.end.x - 6.0 - u.width(d), y), d, Color("cfd6e6"))
	_word(u)
	if u.busy() or me == null or robot: return
	_hint(u, _tip())
