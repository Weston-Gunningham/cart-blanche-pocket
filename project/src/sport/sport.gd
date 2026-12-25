class_name Sport extends RefCounted
## What the sports share: who plays, which court, the clock, words across the screen, and the talk between phones.
const KIND := ["tennis", "pickle", "volley", "hoops", "bowl"]
const TINT := [Color("e2443b"), Color("4aa3e0"), Color("5cc45a"), Color("ffd23f")]
var g ## main.gd
var kind := 0
var ix := 0 ## which court of the world
var o := Vector2.ZERO ## its corner
var C := {} ## its measurements, from tools/courts.mjs
var P: Array[Athlete] = []
var me: Athlete = null ## nobody in a test
var online := false
var now := 0.0 ## stops while a menu is open, except online
var over := false
var opt := {}
var rnd := RandomNumberGenerator.new()
var big: Array = [] ## a word across the screen: [text, when, colour, small text]
var end_t := 0.0 ## when the last word has been read
var robot := false ## the computer plays for you too, for tests
var unseen := false ## nothing is drawn, for tests
var tale := {"us": 0, "rallies": 0, "hits": 0, "asks": 0} ## what happened, for tests
func _init(game, k: int, court: int, who: Array[Athlete], op := {}) -> void:
	g = game; kind = k; ix = court; opt = op; P = who; online = op.get("online", false); var c: Array = g.world.info.courts[ix]; o = Vector2(c[1], c[2]); C = g.world.info.court[KIND[k]]; rnd.randomize()
	for i in P.size(): P[i].ix = i; if P[i].you: me = P[i]
	if online: now = g.clock; seen = now; for a in P: a.heard = maxf(now, float(op.get("t", 0.0))) + 6.0 ## time to get here
func set_places() -> void: pass ## before the curtain goes up
func begin() -> void: pass ## everyone is there: start
func update(dt: float) -> void:
	for a in P: if a.w != g.me and a.tier >= 0: a.w.update(dt, g.world) ## moods wear off
	now = g.clock if online else (now if g.ui.busy() else now + dt)
	if not g.ui.busy() or online: _tick(dt)
	if online: _pulse()
	if unseen: return
	_wipe(); _show(dt)
	if over and now > end_t and g.game == self: g.games.done(self)
func _tick(_dt: float) -> void: pass
func _show(_dt: float) -> void: pass
# ---- what main asks
func need() -> Vector2: return Vector2(200, 390) ## how much world has to be in the picture
func look() -> Vector2: return o ## where the camera points
func pulls() -> bool: return false ## slides pull back, like in golf
func flicks() -> bool: return false ## swipes are swings
func buttons() -> Dictionary: return {}
func tap(_p: Vector2) -> void: pass
func flick(_v: Vector2) -> void: pass
func pull(_p: Vector2, _from: Vector2) -> void: pass
func let_go() -> void: pass
func key(_k: String) -> void: pass
func hud(_u: UI) -> void: pass
func song() -> String: return "match"
func result() -> Array: return [] ## the players, best first
func verdict_text() -> String: return "Good game!" ## what to say afterwards
func my_best() -> int: return 0 ## a score worth remembering
# ---- between phones
func _chief() -> String: ## the phone in charge of points and computer players
	for i in g.net.ids: for a in P: if a.id == i and not a.away: return i
	return g.net.me
func boss() -> bool: return not online or _chief() == g.net.me
func runs(a: Athlete) -> bool: return a.you or (a.tier >= 0 or a.away) and boss() ## does this phone move them?
func bot(a: Athlete) -> bool: return a.tier >= 0 or a.away or robot
func tell(d: Dictionary, to := "") -> void: if online: d.k = "g"; d.m = opt.get("id", 0); g.net.send(d, to) ## k and m are taken: what kind of message, and which match
func message(f: String, d: Dictionary) -> void: ## anything at all may be in here
	now = maxf(now, g.clock); var a := by_id(f); if a: a.heard = now; if a.away and f in g.net.ids and not over: back(f) ## they are here after all
	match str(d.get("a", "")):
		"z":
			if over or f != _chief() or now < beat_in + 2.0 or a and now < a.stale: return ## several at once after a pause count as one
			beat_in = now; var was := beat; beat = [str(d.get("z", "")).left(200), str(_key())]; var stuck: bool = beat[1] == was[1] and beat[0] != beat[1] and was[0] != was[1] ## we have stood still since the last time, and they were somewhere else both times
			var p := int(num(d, "p", -1, 1e6)); var wrong: bool = began.has(p) and began[p] != str(d.get("s", "")).left(200) ## the same rally, but not the same score
			if stuck or wrong: beat = ["", ""]; tale.asks += 1; tell({"a": "?"}, f)
		"?": if a and boss() and not over and now > asked + 1.0: asked = now; g.games.invite(self, f, true)
		"ok": if a: a.stale = -99.0 ## they have our score now, and all they say from here on belongs to it
		"": pass
		_: if a and now >= a.stale: _heard(f, d)
var beat := ["", ""] ## how far the phone in charge was the last time it said so, and how far we were then
var beat_t := 0.0
var beat_in := -9.0
var asked := -9.0
func _key() -> Array: return [] ## how far we are, in a few numbers
var began := {} ## the score when each rally or shot began, the last few
var began_n := -1
func _note(p: int, s: Array) -> void: began_n = p; began[p] = str(s); if began.size() > 12: began.erase(began.keys()[0])
var seen := 0.0
func _pulse() -> void: ## so that nobody is left waiting for something that never comes
	if over: return
	if now > seen + 1.5: for a in P: a.heard = maxf(a.heard, now) ## it was this phone that slept
	if not g.net.on or now > seen + 8.0: cut_t = now
	seen = now
	if now > beat_t: beat_t = now + 3.0; tell({"a": "z", "z": str(_key()), "p": began_n, "s": began.get(began_n, "")})
	for a in P: if a.id != "" and not a.you and not a.away and now > a.heard + QUIET: gone(a.id) ## an app in the background keeps its line, but plays no more
const QUIET := 12.0
var cut_t := -99.0 ## when our own line was last gone, or this phone asleep
func weight(f: String) -> int: ## two phones that lost each other have played on apart. How much does our side count? Nothing if it was our fault, otherwise the people who stayed together. This must not change while the two of them make up their minds
	return 0 if now < cut_t + 8.0 else 1 + P.filter(func(a): return a.id != "" and a.id != f and not a.you and not a.away and now > a.since + 8.0).size()
func merge(f: String, st: Dictionary, c) -> void: ## a friend says how the match stands
	if over: return
	if c != null: ## we did not ask: only if their side counts for more. If they are equal, whoever has been in the room longer is right
		var us := weight(f); var they := int(num({"x": c}, "x", 0, 4))
		if they < us or they == us and g.net.ids.find(f) > g.net.ids.find(g.net.me):
			if now > asked + 1.0: asked = now; g.games.invite(self, f)
			return
	take(st)
func take(st: Dictionary) -> void:
	began = {}; began_n = -1; _load(st); _settle(); beat = ["", ""]; tell({"a": "ok"}); for a in P: a.stale = -99.0
func ending(f: String, st: Dictionary) -> void: ## it is over for them. If it is not for us, we have missed something
	if over or by_id(f) == null: return
	take(st); if not over: gone(f)
func _settle() -> void: pass ## end it now if the score says so
func _heard(_f: String, _d: Dictionary) -> void: pass
func _save() -> Dictionary: return {} ## the score, for someone who comes back
func _load(_d: Dictionary) -> void: pass
func by_id(i: String) -> Athlete:
	for a in P: if a.id == i: return a
	return null
func gone(i: String) -> void: var a := by_id(i); if a and not a.away and not over: a.away = true; g.ui.toast = ["%s had to go" % a.name, 2.6, "The computer plays on for them"]
func back(i: String) -> void: ## a friend's phone is here again: whoever is in charge tells them how things stand
	var a := by_id(i); var mine := boss()
	if a == null:
		if mine: g.net.send({"k": "busy", "g": kind}, i)
		return
	if a.away: a.since = now; g.ui.toast = ["%s is back" % a.name, 2.0, ""]
	a.away = false; a.heard = now + 4.0; a.stale = now + 3.0; if mine: g.games.invite(self, i)
static func num(d: Dictionary, k: String, lo: float, hi: float) -> float: var v = d.get(k, 0); return clampf(float(v), lo, hi) if (v is float or v is int) and is_finite(float(v)) else lo
static func vec(d: Dictionary, k: String, most: float) -> Vector3: ## three numbers, none of them silly
	var a = d.get(k); var out := Vector3.ZERO
	if a is Array and a.size() == 3: for i in 3: if (a[i] is float or a[i] is int) and is_finite(float(a[i])): out[i] = clampf(float(a[i]), -most, most)
	return out
static func trim(v: Vector3) -> Array: return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]
# ---- small helps
func gauss(s: float) -> float: return rnd.randfn(0.0, s)
func shout(s: String, c := Color.WHITE, small := "") -> void: big = [s, now, c, small]
func beep(n: String, vol := 1.0, pitch := 1.0) -> void: g.sfx.play(n, vol, pitch)
func knock(n: String, vol := 1.0, pitch := 1.0, db := 0.0, secs := 0.14) -> void: g.sfx.knock(n, vol, pitch, db, secs) ## a ball hits something. db: how far the music steps back, for the hits that matter
func seat(a: Athlete, p: Vector2, dir := -1) -> void: ## put their body somewhere in the world
	a.w.free_pos = p; a.w.pose = -1; a.w.mood_t = maxf(0.0, a.w.mood_t); if dir >= 0 and a.w.dir != dir: a.w.dir = dir
func step(a: Athlete, moved: Vector2, dt: float) -> void: a.w.rolling = moved.length() > 6.0 * dt; a.w.gait += moved.length() / 16.0 ## legs
func thing(y: float, c: Callable) -> void: g.scene.things.append([y, c])
func _wipe() -> void: for L in [g.scene.things, g.scene.rings, g.scene.cast, g.scene.spots]: L.clear()
func ball(y: float, n: String, p: Vector2, z: float, roll: float, wide: float) -> void: thing(y, g.scene.ball_at.bind(n, p, z, roll)); g.scene.under(g.scene.cast, p, wide * g.scene.grown(n), maxf(0.0, z)) ## a ball and its shadow
func lands(p: Vector2, left: float, what: int) -> void: g.scene.spots.append([p, left, what]) ## where one comes down, and in how many seconds
func tint(a: Athlete) -> Color: return TINT[a.team] ## their colour on the score card, and beside their name
var board := Rect2() ## where the score is, so that names keep out of it
func leave() -> void: ## everyone is themself again
	_wipe(); g.scene.busy_court = -1
	for a in P: a.w.free_pos = null; a.w.frame = -1; a.w.rise = 0.0; a.w.gear = ""; a.w.mirror = false; a.w.pose = -1; a.w.rolling = false
func _corner(u: UI, w: float, h: float) -> Rect2: var a: Vector2 = g.picture.size; return Rect2(floorf((a.x - w) / 2.0) if a.x < a.y * 1.1 else u.off.x + 36.0, u.off.y + 4.0, w, h) ## where the score goes: out of the way when the phone lies on its side
func _wide() -> bool: return g.picture.size.x >= g.picture.size.y * 1.1 ## the phone lies on its side, or it is a computer
func _hint(u: UI, s: String) -> void: ## what to do now: along the bottom, or in the corner next to the court
	if s == "": return
	var y: float = u.off.y + u.area.size.y - 14.0
	if not _wide(): u.outlined(Vector2(floorf((g.picture.size.x - u.width(s)) / 2.0), y), s); return
	var L := s.split(", "); for i in L.size(): u.outlined(Vector2(u.off.x + 8.0, y - 11.0 * (L.size() - 1 - i)), L[i] + ("," if i + 1 < L.size() else ""))
func _plate(u: UI, r: Rect2) -> void: board = r; u.rect(r, Color(0.08, 0.09, 0.17, 0.78)); u.rect(Rect2(r.position, Vector2(r.size.x, 1)), Color(1, 1, 1, 0.14))
func _high() -> float: return 0.36 ## how far down the picture the big words are
func _word(u: UI) -> void: ## the word across the screen
	if big.is_empty(): return
	var t := now - float(big[1]); if t > 1.7 or t < 0.0: return
	var a: Vector2 = g.picture.size; var k := 3.0 if u.width(big[0]) * 3.0 < a.x - 10.0 else (2.0 if u.width(big[0]) * 2.0 < a.x - 8.0 else 1.0); var y := floorf(a.y * _high()) - minf(t, 0.2) * 40.0
	u.big(Vector2(a.x / 2.0, y), big[0], k + (1.0 if t < 0.06 else 0.0), big[2], UI.INK, 2)
	if big[3] != "": u.big(Vector2(a.x / 2.0, y + 13.0), big[3], 1.0, Color("fff8e0"))
