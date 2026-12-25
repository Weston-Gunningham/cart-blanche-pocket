extends SceneTree
## One phone of two or three: a whole copy of the game with its own clock, in a room on the real server. Plays the end of a match in each sport asked for and prints the result.
## Started by tests/pair.mjs, which compares what the copies say: ... -s res://tests/pair.gd -- <room> <place, 0 opens the room> <how many phones> <sport> [sport ...]
var g
var hand
var heard: Array = [] ## the knocks everybody must hear, by this computer's clock, which all copies share
var marks: Array = [] ## and where each ball was going to land
var key := ""
func _hear(n: String) -> void:
	var s = g.game; if s == null or not n in SHARED: return
	if s.kind < 3 and n == s.S.floor and (s.st != "rally" or s.f.ev[s.ev_i][0] > s.verdict[0] + 0.05): return ## it rolls on after the point
	heard.append("%s@%.3f" % [n, Time.get_unix_time_from_system() - 1.7e9])
func _look(s) -> void:
	if s.kind > 2 or s.f == null or s.st != "rally" or "%d.%d" % [s.pt, s.n] == key: return
	var e: Array = s.f.first("floor"); if e.is_empty(): return
	key = "%d.%d" % [s.pt, s.n]; marks.append("%s@%.2f@%.2f@%s" % [key, e[2].x, e[2].y, "out" if s.verdict[2] == "OUT" else "in"])
const SHARED := ["strings", "court", "tape", "paddle", "plastic", "pass", "set", "spike", "block", "sand", "mesh", "rim", "board", "swish", "laid", "gutter", "crash"]
func _init() -> void: _run.call_deferred()
func calm() -> bool: return g.mode == "walk" and g.locked == 0 and g.game == null and not g.ui.busy()
func card(s) -> String: return str(range(s.P.size()).map(func(i): return s.lane[i].balls)) if s.kind == 4 else (str(s.P.map(func(a): return a.pts)) if s.kind == 3 else "%s %s" % [s.sets, s.score])
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var ix := a[1].to_int(); var k := a[2].to_int(); Save.file = ""; Save.load_all(); Save.d = Save.fresh(); Save.d.name = "Phone%d" % ix; Save.d.sound = 0; Save.d.music = 0
	g = (load("res://main.tscn") as PackedScene).instantiate(); root.add_child(g); g.sfx.knocked.connect(_hear); g.mode = "walk"; g.me.put(Vector2i(236 + ix * 3, 206), 2); g.cam = g.me.pos; g.region = 0; hand = load("res://tests/thumbs.gd").new(g); hand.r.seed = 7 + ix
	g.net.open(a[0], ix == 0, "phone%daaaa" % ix); var t0 := Walker.now(); while g.net.ids.size() < k and Walker.now() - t0 < 60.0: await process_frame
	print("ROOM %d of %d" % [g.net.ids.size(), k]); if g.net.ids.size() < k: quit(1); return
	await create_timer(4.0).timeout
	for sport in a.slice(3): await _play(Sport.KIND.find(sport), k)
	await create_timer(3.0).timeout; quit()
func _play(kind: int, k: int) -> void:
	var t0 := Walker.now(); while not calm() and Walker.now() - t0 < 30.0: await create_timer(0.3).timeout; if g.ui.busy(): g.ui.key("A")
	if g.net.host:
		await create_timer(4.0).timeout; var seats: Array = g.net.ids.map(func(i): return [i, -1, 0, -1])
		if kind >= 3:
			for i in k: seats[i][2] = i
		elif k == 2:
			seats[1][2] = 1
			if kind == 2: seats = [seats[0], ["", 1, 0, 5], seats[1], ["", 1, 1, 9]]
		else:
			seats[2][2] = 1; if k == 3: seats.append(["", 1, 1, 9])
			if k == 4: seats[3][2] = 1
		g.games.together(kind, g.games.free_court(kind), seats, {"n": 5 if kind == 4 else 3})
	t0 = Walker.now(); while (g.game == null or g.locked > 0) and Walker.now() - t0 < 40.0: await process_frame
	var s = g.game; if s == null: print("END %s never began" % Sport.KIND[kind]); return
	if kind == 0: s.sets = [2, 2]
	elif kind < 3: s.score = [9, 8]
	elif kind == 3: for q in s.P: q.pts = 2 ## the next miss decides
	t0 = Walker.now(); var out := ""; heard = []; marks = []; key = ""; var frames := 0
	while Walker.now() - t0 < 170.0 and out == "":
		await process_frame; frames += 1; if g.game == s: _look(s)
		if s.over: out = "%s, first is %s" % [card(s), "place %d" % s.result()[0].ix if kind == 3 else ("team %d" % s.result()[0].team if kind < 3 else "any")]
		elif g.game == s: hand.play(Sport.KIND[kind], s)
		else: break
	print("KNOCKS %s %s" % [Sport.KIND[kind], " ".join(heard)]); print("MARKS %s %s" % [Sport.KIND[kind], " ".join(marks)]); print("SPEED %s %d" % [Sport.KIND[kind], roundi(frames / maxf(0.1, Walker.now() - t0))])
	print("END %s %s" % [Sport.KIND[kind], out if out != "" else "never got to the end: %s %s" % [card(s), s.get("st")]]); print("INFO %s: %d s, asked for the score %d times, away: %s, clock %.3f off by %.3f" % [Sport.KIND[kind], roundi(Walker.now() - t0), s.tale.asks, s.P.map(func(q): return int(q.away)), g.clock, g.net.offset])
