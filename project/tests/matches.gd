extends SceneTree
## Two to four copies of the game in one, joined by a pretend uneven connection, playing a whole match against each other. The score must be the same everywhere, also when somebody's phone drops out for a while.
## All but bowling begin well into the match, to be done in a minute.
## godot --headless --path project -s res://tests/matches.gd -- <tennis|pickle|volley|hoops|bowl> [2, 3 or 4 phones] [drop: the last one loses the line and comes back | host: the first one does | gone: the last one never comes back | junk: the last one also sends nonsense, for 20 seconds | sleep: the last one stands still for 25 seconds, like an app in the background, and the computer takes over | nap: only for 6 seconds | long: the last one loses the line for 20 seconds and plays on alone meanwhile | stall: nothing gets through for 16 seconds, though nobody has left | apart: the last one's idea of the match is spoilt | late: the last one loses the line and is back only when the others are done | busy: the others are in a menu, in the shop, bowling alone or in the first one's cart when it starts | away: the last one comes back, but is out playing golf] [real: through the real server instead, three times as fast as life. Needs npm start]
const FAST := 5.0 ## times real speed
class Wire extends Net:
	var all: Array = [] ## every Wire
	var box: Array = [] ## what is on its way here
	var full := {} ## when the last message from each sender gets here
	var slow := 0.0 ## until when nothing gets through, either way
	func send(d: Dictionary, to := "") -> void:
		if not on: return
		for o: Wire in all: if o != self and o.on and (to == "" or to == o.me): o.full[me] = maxf(o.full.get(me, 0.0), maxf(Walker.now(), maxf(slow, o.slow)) + (0.04 + randf() * 0.1) / FAST); o.box.append([o.full[me], me, JSON.stringify(d)])
	func poll(_dt: float) -> void:
		var t := Walker.now(); var due := box.filter(func(b): return b[0] <= t); if due.is_empty(): return
		box = box.filter(func(b): return b[0] > t); for b in due: if on: message.emit(b[1], JSON.parse_string(b[2]))
	func drop() -> void:
		on = false; box = []; for o: Wire in all: if o != self and o.on: o.ids.erase(me); o.left.emit(me)
	func again() -> void: ## the way server.mjs and net.gd do it: whoever comes back is the last in the room
		var old := ids; on = true; ids = []; for o: Wire in all: if o != self and o.on: ids = o.ids.duplicate()
		ids.append(me); for o: Wire in all: if o != self and o.on: o.ids.append(me); o.joined.emit(me)
		for i in old: if not i in ids: left.emit(i)
		opened.emit(); for i in ids: if i != me and not i in old: joined.emit(i)
var G: Array = [] ## the copies
var W: Array = [] ## their wires
var hand: Array = [] ## their thumbs
var last: Array = [null, null, null, null] ## the match each copy was in
var bad := 0
var n := 0
var fast := FAST
const SHARED := ["strings", "court", "tape", "paddle", "plastic", "pass", "set", "spike", "block", "sand", "mesh", "rim", "board", "swish", "laid", "gutter", "crash"] ## what everybody in a match must hear
var heard: Array = [[], [], [], []] ## on each copy: [sound, when]
var marks: Array = [{}, {}, {}, {}] ## on each copy: point and hit -> [where the ball will land, is it going out, how far the mark on the screen is from there]
var real := false
func ok(what: bool, s: String) -> void: n += 1; if not what: bad += 1; print("  WRONG  ", s)
func _init() -> void: _run.call_deferred()
func copies(k: int) -> void:
	Save.file = ""; Save.load_all(); Save.d = Save.fresh(); Save.d.name = "Test"; Save.d.sound = 0; Save.d.music = 0; Engine.time_scale = fast; var ids: Array = []; var code := "T" + "%03d" % (Time.get_ticks_usec() % 1000)
	for i in k: ids.append("abcd"[i] + "aaaaaa")
	if real:
		for i in k:
			var g = (load("res://main.tscn") as PackedScene).instantiate(); var w := Net.new(); W.append(w); g.net = w; g.speed = fast; root.add_child(g); G.append(g)
			g.mode = "walk"; g.me.put(Vector2i(236 + i * 3, 206), 2); g.cam = g.me.pos; g.region = 0; var h = load("res://tests/thumbs.gd").new(g); h.r.seed = 40 + i; hand.append(h)
			w.open(code, i == 0, ids[i]); var t0 := Walker.now(); while not w.on and Walker.now() - t0 < 5.0: await process_frame
			ok(w.on, "copy %d is in the room" % i)
		await create_timer(9.0).timeout; ok(W.all(func(w): return w.ids.size() == k), "everyone is in the room: %s" % [W.map(func(w): return w.ids)]); return
	for i in k:
		var g = (load("res://main.tscn") as PackedScene).instantiate(); var w := Wire.new(); w.me = ids[i]; w.ids = ids.duplicate(); w.on = true; w.room = "TEST"; w.all = W; w.offset = [0.0, 0.03, -0.02, 0.015][i]; W.append(w); g.net = w; g.speed = FAST; root.add_child(g); G.append(g)
		g.mode = "walk"; g.me.put(Vector2i(236 + i * 3, 206), 2); g.cam = g.me.pos; g.region = 0; var h = load("res://tests/thumbs.gd").new(g); h.r.seed = 40 + i; hand.append(h)
	for g in G: for id in ids: if id != g.net.me: g._joined(id)
	await create_timer(1.0).timeout
func seats(kind: int, k: int) -> Array: ## as games.gd deals them
	var L: Array = W.map(func(w): return [w.me, -1, 0, -1])
	if kind >= 3: for i in k: L[i][2] = i
	elif k == 2:
		L[1][2] = 1
		if kind == 2: L = [L[0], ["", 1, 0, 5], L[1], ["", 1, 1, 9]]
	else:
		L[2][2] = 1
		if k == 4: L[3][2] = 1
		else: L.append(["", 1, 1, 9])
	return L
func card(s) -> String: ## the score, as this copy has it
	if s.kind == 3: return str(s.P.map(func(a): return a.pts))
	if s.kind == 4: return str(range(s.P.size()).map(func(i): return s.lane[i].balls))
	return "%s %s" % [s.sets, s.score]
func inside(a: Array, b: Array) -> bool: ## is every score of a also in b, in the same order?
	var j := 0; for x in a:
		while j < b.size() and b[j] != x: j += 1
		if j == b.size(): return false
	return true
func _spoil(s) -> void: ## as if messages had been lost
	if s.kind < 3: s.n += 4; s.score = [maxi(0, s.score[0] - 1), s.score[1]]
	elif s.kind == 3: s.n += 2
	else: s.lane[0].balls = []; s.lane[0].frame = 0; s.lane[0].ball = 0; s.lane[0].missing = 0
func _hear(what: String, i: int) -> void:
	var s = G[i].game; var t := Walker.now() * fast; if not what in SHARED or s == null: return
	if s.kind < 3 and what == s.S.floor and (s.st != "rally" or s.f.ev[s.ev_i][0] > s.verdict[0] + 0.05): return ## it rolls on after the point
	heard[i].append([what, t])
func _look(i: int, s) -> void: ## where this copy says that the ball comes down
	var g = G[i]; if s.kind > 2 or s.f == null or s.st != "rally" or g.scene.spots.is_empty(): return
	var key := "%d %d" % [s.pt, s.n]; if marks[i].has(key): return
	var q: Vector3 = s.f.first("floor")[2] if not s.f.first("floor").is_empty() else Vector3.INF; if q == Vector3.INF: return
	marks[i][key] = [Vector2(q.x, q.y), s.verdict[2] == "OUT", 0.0 if s.kind == 2 and g.scene.spots[0][2] == g.scene.TAKE else g.scene.spots[0][0].distance_to(s.scr(Vector2(q.x, q.y)))] ## in volleyball yours is where you can reach it, not where it lands
func _same_ears(k: int) -> String: ## did everybody hear the same knocks, and how long after each other?
	var late: Array = []; var lost := 0; var total: int = heard[0].size()
	for i in range(1, k):
		var rest: Array = heard[i].duplicate()
		for e in heard[0]:
			var best := -1; for j in rest.size(): if rest[j][0] == e[0] and absf(rest[j][1] - e[1]) < 0.6 and (best < 0 or absf(rest[j][1] - e[1]) < absf(rest[best][1] - e[1])): best = j
			if best < 0: lost += 1; continue
			late.append(absf(rest[best][1] - e[1])); rest.remove_at(best)
		lost += rest.size()
	late.sort(); ok(total > 5 and lost <= maxi(2, total * (k - 1) / 20), "everyone hears the same knocks: %d of %d only on one phone" % [lost, total * (k - 1)]); ok(late.is_empty() or late[late.size() / 2] < 0.16, "at the same moment")
	var both := 0; var off := 0.0; var screen := 0.0; var other := 0; for i in range(1, k): for key in marks[i]:
		screen = maxf(screen, marks[i][key][2]); if not marks[0].has(key): continue
		both += 1; off = maxf(off, marks[0][key][0].distance_to(marks[i][key][0])); if marks[0][key][1] != marks[i][key][1]: other += 1
	ok(off < 1.5 and screen < 1.0 and other == 0, "the landing marks agree: %.1f px apart, %.1f from the spot, %d times in on one phone and out on the other" % [off, screen, other])
	return "%d knocks heard, %d on one phone only, %d ms apart as a rule and %d at most%s" % [total, lost, roundi(1000 * late[late.size() / 2]), roundi(1000 * late[-1]), ", %d landing marks at most %.2f px apart" % [both, off] if both else ""] if late.size() else "nothing heard"
func junk() -> Dictionary: ## a message with anything at all in it
	var all := [null, true, "x", "", "99", -1, 0, 1, 2, 3.5, -7, 1e300, 100000, [], [1, 2], [1, 2, 3], [[0, 1, 2]], [[1, "a", null]], ["a", null, {}], {}, {"x": 1}, {"l": [{"b": [1, "x"]}, {"b": []}]}, {"s": [1, 2], "g": ["x"], "o": 4}]
	var d := {"k": ["g", "g", "g", "g", "play", "busy", "s", "me", "h", "j", "start"].pick_random(), "a": ["m", "t", "c", "h", "p", "s", "b", "r", null, 4, []].pick_random()}
	if randf() < 0.8 and G[0].game: d.m = G[0].game.opt.get("id", 0)
	for key in ["n", "i", "p", "t", "b", "v", "w", "x", "y", "c", "o", "l", "g", "ct", "s", "d", "u", "f", "e", "ids"]: if randf() < 0.7: d[key] = all.pick_random()
	return d
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var sport := a[0]; var kind := Sport.KIND.find(sport); var k := 2; var way := ""; var began := Time.get_ticks_msec()
	for x in a.slice(1): if x in ["2", "3", "4"]: k = x.to_int()
	for x in a.slice(1): if x in ["drop", "host", "gone", "junk", "sleep", "nap", "long", "stall", "apart", "late", "busy", "away"]: way = x
	real = "real" in a; if real: fast = 3.0 ## the server takes 90 messages a second from one phone
	seed(9); await copies(k)
	if way == "busy":
		if k == 2: G[0].me.riding = true; G[0]._tell_step(); await create_timer(1.5).timeout; G[1].get_in(W[0].me); await create_timer(3.0).timeout; ok(G[1].me.ride == W[0].me, "copy 1 rides along: %s" % G[1].me.ride)
		else: G[1].open_menu(); G[2].enter("shop")
		if k > 3: G[3].games.start(4, 14, [["", -1, 0, -1]], {"n": 5})
		await create_timer(6.0).timeout; if k > 3: ok(G[1].ui.busy() and G[2].room_name == "shop" and G[3].mode == "sport", "they are busy: %s, %s, %s" % [G[1].ui.busy(), G[2].room_name, G[3].mode])
		way = ""
	G[0].games.together(kind, G[0].games.free_court(kind), seats(kind, k), {"n": 5 if kind == 4 else 3})
	var t0 := Walker.now(); while Walker.now() - t0 < 15.0 and not G.all(func(g): return g.game != null and g.game.online and g.locked == 0): await process_frame
	ok(G.all(func(g): return g.game != null and g.game.online and g.mode == "sport" and g.locked == 0 and not g.ui.busy() and g.me.ride == "" and g.room_name == ("bowl" if kind == 4 else "")), "everyone is on the court: %s" % [G.map(func(g): return g.mode)]); if bad: quit(1); return
	var H: Array = G.map(func(_g): return []); var was: Array = G.map(func(_g): return null); var jump: Array = G.map(func(_g): return 0.0); var hops := 0; var off := 0.0; var worst := 0.0; var count := 0; var who := 0 if way == "host" else k - 1; var left := -1.0; var back := -1.0; var ends: Array = G.map(func(_g): return ""); var final: Array = G.map(func(_g): return ""); var frames := 0; var long := 0.0; var prev := Walker.now()
	for i in k: G[i].sfx.knocked.connect(_hear.bind(i))
	for g in G: ## well under way, so that the end is in sight
		if kind == 0: g.game.sets = [2, 1]
		if kind == 1 or kind == 2: g.game.score = [5, 4]
		if kind == 3 and k > 2: for q in g.game.P: q.pts = 1
	print("on the court after ", roundi((Time.get_ticks_msec() - began) / 1000.0), " s"); t0 = Walker.now(); while Walker.now() - t0 < 300.0:
		await process_frame; var t := Walker.now(); frames += 1; long = maxf(long, t - prev); prev = t
		if way == "junk":
			if randf() < 0.3: W[who].send(junk())
			if t - t0 > 20.0: break
		elif way != "" and left < 0.0 and (t - t0) * fast > 25.0 and (kind != 3 or way != "gone" or G[who].game.turn == who and G[who].game.setting and G[who].game.st == "walk"): ## at HORSE somebody leaves while they are choosing their spot
			left = t
			if way in ["sleep", "nap"]: G[who].set_process(false)
			elif way == "apart": _spoil(G[who].game)
			elif way == "stall": W[who].slow = t + 16.0 / fast; back = W[who].slow
			elif real: W[who].ws.close()
			else: W[who].drop()
		if way in ["sleep", "nap"] and left > 0.0 and back < 0.0 and (t - left) * fast > (25.0 if way == "sleep" else 6.0): back = t; var out: Array = range(k).filter(func(i): return i != who and G[i].game and G[i].game.by_id(W[who].me).away); G[who].set_process(true); ok(out.size() == (k - 1 if way == "sleep" else 0) or G[0 if who else 1].game == null or G[0 if who else 1].game.over, "the computer took over for the one who slept, on %d phones" % out.size())
		if way == "late" and left > 0.0 and back < 0.0 and range(k).all(func(i): return i == who or G[i].mode == "walk"): back = t; W[who].again()
		if way == "away" and left > 0.0 and back < 0.0 and (t - left) * fast > 7.0: back = t; G[who].games.stop(); G[who].start_round(0, [0, 1, 2], []); W[who].again()
		if way in ["drop", "host", "long"] and left > 0.0 and back < 0.0 and (t - left) * fast > (20.0 if way == "long" else 7.0):
			if not real: W[who].again()
			if W[who].on: back = t
		for i in k:
			var g = G[i]; var s = g.game
			if s == null and last[i] != null and last[i].over and ends[i] == "": s = last[i] ## it was all over within one frame, after a sleep
			if s == null: continue
			last[i] = s; _look(i, s)
			if W[i].on and not s.over and G[i].is_processing(): hand[i].play(sport, s)
			var c := card(s); if W[i].on and (H[i].is_empty() or H[i][-1] != c): H[i].append(c)
			if s.over: ends[i] = c; final[i] = "" if kind == 4 else (str(s.result()[0].ix) if kind == 3 else str(s.result()[0].team)) ## bowling can end in a tie, and then every phone names its own player first
			if kind < 3: ## the ball must not leap about
				if s.f and s.st == "rally":
					var b: Vector3 = s.f.at(s.now - s.f.t0) + s.jog
					if was[i] != null and s.now - was[i][1] < 0.12: var d: float = b.distance_to(was[i][0]) - maxf(s.f.speed(maxf(0.0, s.now - s.f.t0)).length(), 420.0) * (s.now - was[i][1]) - 2.0; if d > jump[i]: jump[i] = d
					was[i] = [b, s.now]
				else: was[i] = null
			for j in k: ## and people must be where they say they are
				if j != i and W[i].on and W[j].on and G[j].game and (left < 0.0 or back > 0.0 and (t - back) * fast > 3.0): var m: Athlete = G[j].game.by_id(W[i].me); if m and s.me: var d := m.at.distance_to(s.me.at); off += d; count += 1; worst = maxf(worst, d); if d > 40.0: hops += 1
		if range(k).all(func(i): return ends[i] != "" or not W[i].on or way == "away" and i == who) and (way != "late" or back > 0.0): break
		if "look" in a and frames % 400 == 0: print(roundi((t - t0) * fast), " s ", G.map(func(g): return [card(g.game), g.game.get("st"), g.game.now] if g.game else g.mode), " ", G.map(func(g): return [g.game.get("pt"), g.game.get("n"), g.game.get("server"), g.game._chief(), g.game.P.map(func(a): return int(a.away)), g.net.ids] if g.game else null))
	if way == "junk": print("MATCH ", a, ": still standing. ", G.map(func(g): return [g.mode, card(g.game) if g.game else "no match"]), " after ", frames, " frames"); quit(); return
	var secs := (Walker.now() - t0) * fast; var on: Array = range(k).filter(func(i): return W[i].on)
	if way == "away": on.erase(who); ok(G[who].round != null and G[who].game == null, "copy %d is still at golf: %s" % [who, G[who].mode])
	for i in on: ok(ends[i] != "", "copy %d never got to the end: %s, %s" % [i, H[i].slice(-2), G[i].game.get("st") if G[i].game else "no match"])
	t0 = Walker.now(); while Walker.now() - t0 < 2.0 and on.any(func(i): return G[i].peers.values().any(func(q): return q.name != "Test")): await process_frame ## somebody may have come back this very moment
	for i in on: for q in G[i].peers.values(): ok(q.name == "Test", "a friend's name is known: %s" % q.name)
	if way == "late": on = [who] ## it had its own end
	var asks: Array = last.map(func(s): return s.tale.asks if s else 0); ok(asks.max() <= (0 if way == "" else 2), "nobody has to ask for the score again and again: %s" % [asks])
	if way == "apart" and kind < 4: ok(asks[who] > 0, "the one who was wrong asked") ## a bowling lane puts itself right with the next ball
	for i in on: ok(final[i] == final[on[0]] and (ends[i] == ends[on[0]]), "the same end everywhere: %s and %s" % [ends[i], ends[on[0]]])
	if kind < 4 and not way in ["stall", "long", "apart"]: for i in on: ok(inside(H[i], H[on[0]]) or inside(H[on[0]], H[i]), "the same score all the way, copy %d:\n%s\n%s" % [i, H[i], H[on[0]]])
	if way == "" and kind < 4: for i in on: ok(H[i].size() == H[on[0]].size(), "no score missed: %d and %d" % [H[i].size(), H[on[0]].size()])
	# and out again: read the message, get the tickets, walk away
	t0 = Walker.now(); while Walker.now() - t0 < 6.0 and not on.all(func(i): return G[i].mode == "walk" and G[i].locked == 0 and not G[i].ui.busy()): await create_timer(0.4).timeout; for i in on: if G[i].ui.busy(): G[i].ui.key("A")
	for i in on: ok(G[i].mode == "walk" and G[i].locked == 0 and G[i].game == null and G[i].me.free_pos == null, "copy %d walks on: %s, locked %d, busy %s" % [i, G[i].mode, G[i].locked, G[i].ui.busy()])
	if way == "": print("HEARD ", _same_ears(k) if frames * 1000.0 / (Time.get_ticks_msec() - began) > 60.0 else "not judged, the computer is too busy: %d frames/s" % roundi(frames * 1000.0 / (Time.get_ticks_msec() - began)))
	print("MATCH ", a, ": ", bad if bad else "all right", " wrong of " if bad else ", ", n, " checks. ", ends[on[0]], " in ", roundi(secs), " s. Ball leaps ", jump.map(func(x): return roundi(x)), " px, friends drawn ", snappedf(off / maxf(1.0, count), 0.1), " px off, at most ", roundi(worst), " (", hops, " of ", count, " over 40). ", roundi(frames * 1000.0 / (Time.get_ticks_msec() - began)), " frames/s, longest ", roundi(long * 1000.0), " ms"); quit(1 if bad else 0)
