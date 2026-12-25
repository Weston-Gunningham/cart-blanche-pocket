class_name Games extends RefCounted
## The way in and out of the other sports: menus, coaches, who plays whom, starting together online, and what you win.
## A seat is [phone or "", level or -1 for a person, team, 0 to 39 for somebody from town or -1 for the rival of that level].
var g ## main.gd
var hid: Array = [] ## rivals who stand by the courts, out of sight while they play you
func _init(game) -> void: g = game
func kind_of(ix: int) -> int: return int(g.world.info.courts[ix][0])
func area(ix: int) -> Rect2: ## where standing means you want to play
	var c: Array = g.world.info.courts[ix]; var C: Dictionary = g.world.info.court[Sport.KIND[int(c[0])]]; var o := Vector2(c[1], c[2])
	return Rect2(o.x, o.y + C.foul - 4.0, C.w, 56) if int(c[0]) == 4 else Rect2(o, Vector2(C.w, C.h)).grow(-6.0)
func here() -> int: ## the court under your feet, or -1
	if g.room_name != "" and g.room_name != "bowl": return -1
	for i in g.world.info.courts.size(): if area(i).has_point(g.me.mid): return i
	return -1
func free_court(k: int) -> int: ## the nearest one of its kind
	var best := -1; var bd := INF; var at: Vector2 = g.me.mid if g.room_name == "" else Vector2(g.home_tile) * 16.0
	for i in g.world.info.courts.size():
		if kind_of(i) != k: continue
		var d := area(i).get_center().distance_to(at); if d < bd: bd = d; best = i
	return best
# ---- asking
func _medal(k: int) -> String: return "\u2605".repeat(int(Save.sport(k).m))
func pick() -> void:
	if g.net.on and not g.net.host: await g.ui.say("Only the player who opened the room can start a game."); return
	var L: Array = [["Mini golf", "90 holes"]]; for k in 5: L.append([Words.SPORT[k], _medal(k)])
	var n := ["Five courses, from gentle hills to outer space.", "Racket Gardens. First to three games.", "Racket Gardens. Small court, slow ball, quick hands.", "Sunny Sands. Two against two on the beach.", "Hoop Street. Make a shot and dare them to copy it.", "Thunder Lanes. Ten pins, five or ten frames."]
	var i: int = await g.ui.menu(L, {"title": "WHAT SHALL WE PLAY?", "side": "mid", "wide": 150.0, "note": func(x): return n[x]})
	if i == 0: await g.pick_round()
	elif i > 0: await set_up(i - 1)
func step_on(ix: int) -> void: await set_up(kind_of(ix), ix)
func coach(d: Dictionary) -> void:
	var k: int = d.g
	while true:
		var a: int = await g.ui.ask("Welcome to %s! Fancy some %s?" % [Words.VENUE[k], Words.SPORT[k] if k == 3 else Words.SPORT[k].to_lower()], ["PLAY", "HOW TO PLAY", "NOT NOW"], d.who)
		if a == 0: await set_up(k); return
		if a != 1: return
		await g.ui.say("|".join(Words.HOW[k]), d.who)
func ace(w: Walker) -> void:
	var d: Dictionary = w.data; var k: int = d.g; await g.ui.say(Words.ACE_HI[d.t] % Words.SPORT[k], d.who)
	if g.net.on: await g.ui.say("You are in a room with friends. Another time!", d.who); return
	if await g.ui.ask("Play against %s?" % d.who, ["YES", "NO"], d.who) == 0: await set_up(k, free_court(k), d.t)
func _against(k: int, more: Array = []) -> int: ## which rival? -1 for never mind
	var R: Array = Brain.TIERS.map(func(t): return [t.name, t.tag]); var won := int(Save.sport(k).m)
	for i in 4: if i < won: R[i][1] = "\u2605 " + R[i][1]
	return await g.ui.menu(R + more, {"title": "AGAINST?", "side": "mid", "note": func(i): return Words.ACE_NOTE[i] if i < 4 else ("Dents, The Duchess and Cupzilla at once." if i == 4 else "You against your own best.")})
func set_up(k: int, ix := -1, rival := -1) -> void: ## the questions before a match
	var on: bool = g.net.on
	if on and not g.net.host: await g.ui.say("Only the player who opened the room can start a game."); return
	if ix < 0: ix = free_court(k)
	var o := {}; var ids: Array = g.net.ids.duplicate() if on else [""]; var n := ids.size(); var seats: Array = []; var r := randi() % 34
	if k >= 3: ## everyone for themself
		var L: Array = [["PIG", "3 letters"], ["HORSE", "5 letters"]] if k == 3 else [["Short game", "5 frames"], ["Full game", "10 frames"]]
		var l: int = await g.ui.menu(L, {"title": "HOW LONG?", "side": "mid"})
		if l < 0: return
		o.n = [[3, 5], [5, 10]][k - 3][l]
		for i in n: seats.append([ids[i], -1, i, -1])
		if n == 1:
			if rival < 0: rival = await _against(k, [["Three of them", "Party"]] + ([["Just me", "Calm"]] if k == 4 else []))
			if rival < 0: return
			for t in ([rival] if rival < 4 else ([1, 2, 3] if rival == 4 else [])): seats.append(["", t, seats.size(), -1])
	else:
		var two := k == 2; var vs := n > 1 ## against each other
		if n == 1 and k < 2:
			var l: int = await g.ui.menu([["One against one", "Singles"], ["Two against two", "Doubles"]], {"title": "HOW MANY?", "side": "mid"})
			if l < 0: return
			two = l == 1
		elif n == 2:
			var L: Array = [["Against each other", "1 on 1" if k < 2 else "2 on 2"], ["On one team", "2 on 2"]] + ([["Against, with partners", "2 on 2"]] if k < 2 else [])
			var l: int = await g.ui.menu(L, {"title": "YOU AND YOUR FRIEND?", "side": "mid"})
			if l < 0: return
			two = l > 0 or k == 2; vs = l != 1
		elif n > 2: two = true; ids.shuffle()
		if rival < 0 and n < 4 and (two or n == 1): rival = await _against(k)
		if rival < 0 and n < 4 and (two or n == 1): return
		if n == 1: seats = [["", -1, 0, -1], ["", rival, 1, -1]] if not two else [["", -1, 0, -1], ["", maxi(1, rival), 0, r], ["", rival, 1, -1], ["", maxi(0, rival - 1), 1, r + 3]] ## your partner is never the weakest sort
		elif not vs: seats = [[ids[0], -1, 0, -1], [ids[1], -1, 0, -1], ["", rival, 1, -1], ["", maxi(0, rival - 1), 1, r + 3]]
		elif not two: seats = [[ids[0], -1, 0, -1], [ids[1], -1, 1, -1]]
		else:
			seats = [[ids[0], -1, 0, -1], [ids[1], -1, 1, -1]]
			if n > 2: seats = [[ids[0], -1, 0, -1], [ids[1], -1, 0, -1], [ids[2], -1, 1, -1]]
			if n > 3: seats.append([ids[3], -1, 1, -1])
			if n == 2: seats.insert(1, ["", rival, 0, r])
			if n < 4: seats.append(["", rival, 1, r + 3])
	if not on and int(Save.sport(k).p) == 0: await g.ui.say("|".join(Words.HOW[k]), "Coach " + ["Ada", "Dill", "Sandy", "Hoops", "Rollo"][k])
	together(k, ix, seats, o)
# ---- starting
func together(k: int, ix: int, seats: Array, o: Dictionary) -> void: ## tell the friends in the room, then begin here
	if g.net.on: o.t = g.clock + 2.6; o.id = randi() % 1000000; g.net.send({"k": "play", "g": k, "ct": ix, "w": seats, "o": o}); o.online = true
	start(k, ix, seats, o)
func start(k: int, ix: int, seats: Array, o := {}, state := {}) -> void:
	g.stop_round(); stop(); if g.net.on: g.ui.clear()
	g.locked += 1; g.sfx.play("whoosh"); await g.ui.wipe(false); var who: Array[Athlete] = []
	for s in seats: who.append(_sit(s))
	var c: Array = g.world.info.courts[ix]; var spot := area(ix).get_center(); g.room_name = "bowl" if k == 4 else ""
	if k == 4 and g.home_tile.y < 180: g.home_tile = Vector2i(int(g.world.info.hubs[3][0]), int(g.world.info.hubs[3][1]))
	g.want_ride = ""; g.want_tile = Vector2i(-99, -99); g.me.ride = ""; g.me.riding = false; g.me.route = []; g.me.wish = Vector2.ZERO; g.me.put(g.world.near_tile(spot), 0); g.rode = false
	var s: Sport = [Court, Court, Volley, Hoops, Bowl][k].new(g, k, ix, who, o); g.game = s; g.mode = "sport"; g.scene.busy_court = ix; g.region = g.world.region(int(c[1]) >> 4, int(c[2]) >> 4) if k < 4 else g.region
	for w in g.npcs:
		if w.data.k == "ace" and w.data.g == k and seats.any(func(q): return int(q[1]) == w.data.t and int(q[3]) < 0): w.hidden = true; hid.append(w)
	g._lay(); s.set_places(); s.update(0.0); g.cam = s.look(); g._tune(); await g.ui.wipe(true); g.locked -= 1
	if g.game != s: return
	if state.is_empty(): s.begin(); g.sfx.play("whistle" if k == 2 or k == 3 else "go", 0.7)
	else: s.take(state)
func _sit(s: Array) -> Athlete: ## who is this?
	var id := str(s[0]); var t := int(s[1]); var a: Athlete
	if t < 0 and (id == "" or id == g.net.me): a = Athlete.new(g.me, Save.d.name, -1, int(s[2]), id); a.you = true
	elif t < 0:
		if not g.peers.has(id): g._joined(id)
		var w: Walker = g.peers[id].walker; w.ride = ""; w.riding = false; w.track = []; w.spin = 0.0; w.p = 1.0; a = Athlete.new(w, g.peers[id].name, -1, int(s[2]), id); a.away = not id in g.net.ids
	else:
		var n := int(s[3]); var r := RandomNumberGenerator.new(); r.seed = 900 + n; var nm: String = Brain.TIERS[t].name if n < 0 else Words.NAMES[n % 40]
		a = Athlete.new(Walker.new(Look.clean(Look.RIVALS[t]) if n < 0 else Look.random(r), nm), nm, t, int(s[2])); a.who = n
	return a
func seats_of(s: Sport) -> Array: return s.P.map(func(a): return [g.net.me if a.you else a.id, a.tier, a.team, a.who])
func invite(s: Sport, to: String, asked := false) -> void: ## a friend's phone is back: put them where they were
	var o := s.opt.duplicate(); o.erase("online"); var d := {"k": "play", "g": s.kind, "ct": s.ix, "w": seats_of(s), "o": o, "s": s._save()}; if not asked: d.c = s.weight(to)
	g.net.send(d, to)
func mine(d: Dictionary) -> bool: ## the way back into the match you dropped out of; the one who tells you is not always the first in the room
	var o = d.get("o"); var s = d.get("s"); return o is Dictionary and s is Dictionary and not s.is_empty() and (g.game == null and g.round == null or g.game != null and g.game.online and int(g.game.opt.get("id", -1)) == int(Sport.num(o, "id", 0, 1e6)))
func told(d: Dictionary, f := "") -> void: ## the leader starts a match: anything at all may be in here
	var k := int(Sport.num(d, "g", 0, 4)); var ix := int(Sport.num(d, "ct", 0, g.world.info.courts.size() - 1)); var w = d.get("w"); var o = d.get("o"); var st = d.get("s", {})
	if kind_of(ix) != k or not w is Array or w.size() < 1 or w.size() > 4 or not o is Dictionary or not st is Dictionary: return
	var seats: Array = []
	for q in w:
		if not q is Array or q.size() != 4 or not q.slice(1).all(func(v): return v is float or v is int): return
		var id := str(q[0]).left(16); if int(q[1]) < 0 and id != g.net.me and not id in g.net.ids and not g.peers.has(id) and st.is_empty(): return
		seats.append([id, clampi(int(q[1]), -1, 3), clampi(int(q[2]), 0, 3), clampi(int(q[3]), -1, 39)])
	if not seats.any(func(q): return q[0] == g.net.me) or k < 3 and (seats.size() % 2 == 1 or seats.any(func(q): return q[2] > 1)) or k == 2 and seats.size() != 4: return
	var p := {"online": true, "t": Sport.num(o, "t", 0, 1e12), "id": int(Sport.num(o, "id", 0, 1e6)), "n": int(Sport.num(o, "n", 3, 10))}
	if not st.is_empty() and g.game and g.game.online and int(g.game.opt.get("id", -1)) == p.id:
		g.game.merge(f, st, d.get("c")); return
	start(k, ix, seats, p, st)
# ---- stopping
func stop() -> void: ## no result: someone quit, or something else begins
	var s: Sport = g.game
	if s == null: return
	s.leave(); g.game = null; g.mode = "walk"
	for w in hid: w.hidden = false
	hid = []; var at: Vector2 = s.me.w.pos if s.me else area(s.ix).get_center(); g.me.free_pos = null; g.me.put(g.world.near_tile(area(s.ix).get_center() if s.kind == 4 else at), 2); g._lay(); g.cam = g.me.pos; g._tune(); g._tell_step()
	for id in g.peers:
		if s.by_id(id): var w: Walker = g.peers[id].walker; w.set_down(Vector2(g.world.near_tile(w.pos)) * 16.0)
func done(s: Sport) -> void: ## the last ball has been played
	if s.online: g.net.send({"k": "free", "m": s.opt.get("id", 0), "s": s._save()})
	var L := s.result(); var a := s.me; var k := s.kind; var foes := s.P.filter(func(q): return q.team != a.team); var top := -1; var star: Athlete = null
	for q in foes: top = maxi(top, q.tier)
	for q in foes: if q.tier == top and q.who < 0: star = q
	var won: bool = not foes.is_empty() and L[0].team == a.team
	var note := s.verdict_text(); var best := s.my_best(); stop(); g.locked += 1; var d := Save.sport(k); d.p += 1; var record: bool = best > int(d.b); d.b = maxi(best, d.b)
	if won: d.w += 1; Save.d.wins += 1
	var up := won and not s.online and top + 1 > int(d.m)
	if up: d.m = top + 1
	Save.d.sport[str(k)] = d; Save.store(); await g.ui.say(note)
	if star and not s.online: await g.ui.say((Words.ACE_WIN if won else Words.ACE_LOSE)[top], star.name)
	if foes.is_empty(): await g._pay(20 + (15 if record else 0))
	elif won: await g._pay(60 if s.online else [40, 80, 140, 220][maxi(0, top)])
	else: await g._pay(12)
	if up:
		g.sfx.play("badge"); await g.ui.say("%s medal%s" % [Words.SPORT[k], "! You beat %s." % Brain.TIERS[top].name if top == 0 else " with %d stars! You beat %s." % [top + 1, Brain.TIERS[top].name]])
		if range(5).all(func(q): return int(Save.sport(q).m) > 0) and Save.gain("hats", 6): g._dress(); g.sfx.play("get"); await g.ui.say("A medal in all five sports! The Crown is yours. Put it on in LOOKS.")
	g.locked -= 1; g._tune()
