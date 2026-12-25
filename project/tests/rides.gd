extends SceneTree
## Four copies of the game in one, joined by a pretend uneven connection, getting in and out of each other's carts.
## godot --headless --path project -s res://tests/rides.gd -- [seats | trouble | golf]
class Wire extends Net:
	var all: Array = [] ## every Wire, oldest first
	var box: Array = [] ## what is on its way here
	var shaky := 0.08
	var full := 0.0
	func send(d: Dictionary, to := "") -> void:
		if not on: return
		for o: Wire in all: if o != self and o.on and (to == "" or to == o.me): o.full = maxf(o.full, Walker.now() + 0.03 + randf() * shaky); o.box.append([o.full, me, JSON.stringify(d)])
	func poll(_dt: float) -> void:
		while on and not box.is_empty() and box[0][0] <= Walker.now():
			var b: Array = box.pop_front(); var d: Dictionary = JSON.parse_string(b[2]); if d.k == "me": d.n = b[1].to_upper()
			message.emit(b[1], d)
	func quit() -> void: ## this phone is gone
		on = false; for o: Wire in all: if o != self and o.on: o.ids.erase(me); o.left.emit(me)
var G: Array = [] ## the copies
var bad := 0
var n := 0
func ok(what: bool, s: String) -> void: n += 1; if not what: bad += 1; print("  WRONG  ", s)
func wait(s: float) -> void: await create_timer(s).timeout
func _init() -> void: _run.call_deferred()
func copies(k: int) -> void: ## k fresh players, standing in a row on open ground
	for g in G: g.queue_free()
	G = []; await wait(0.05); Save.file = ""; Save.load_all(); Save.d = Save.fresh(); var wires: Array = []; var ids: Array = []
	for i in k: ids.append("abcd"[i] + "aaaaaa")
	for i in k:
		var g = (load("res://main.tscn") as PackedScene).instantiate(); var w := Wire.new(); w.me = ids[i]; w.ids = ids.duplicate(); w.on = true; w.room = "TEST"; w.all = wires; wires.append(w); g.net = w; root.add_child(g); G.append(g); if open == Vector2i.ZERO: open = _field(g.world)
		g.mode = "walk"; g.me.put(open + Vector2i(i * 3, 0), 2); g.cam = g.me.pos; g.region = 0
	for g in G: for id in ids: if id != g.net.me: g._joined(id)
	await wait(0.4)
var open := Vector2i.ZERO ## the left end of a clear field, found on the map
func _clear(w: World, x: int, y: int) -> bool: return w.walk[y * w.w + x] == 0 and w.stand(x, y) and w.hole_ix(x, y) < 0 and not w.info.courts.any(func(c): return Rect2(c[1], c[2], 272, 464).grow(16).has_point(Vector2(x, y) * 16.0))
func _field(w: World) -> Vector2i:
	for y in range(200, 390, 3): for x in range(60, 420, 3):
		var fine := true; for j in range(-3, 6): for i in range(-2, 17): if fine and not _clear(w, x + i, y + j): fine = false
		if fine and not w.info.npcs.any(func(q): return absf(float(q.x) - x - 7) < 14.0 and absf(float(q.y) - y) < 9.0): return Vector2i(x, y)
	ok(false, "no open field"); return Vector2i(240, 206)
func him(g, i: int) -> Walker: return g.me if g == G[i] else g.peers[G[i].net.me].walker ## player i, as copy g sees them
func board(i: int, d: int) -> void: G[i].me.put(Walker.under(G[d].me.at) + Vector2i(1, 0)); G[i]._tell_step(); await wait(0.45); ok(G[i].friend_near() == G[d].net.me, "%d is close to %d's cart" % [i, d]); G[i]._key("join"); await wait(0.6)
func seats(d: int, who: Array, s: String) -> void: ## every copy agrees who sits where
	for g in G: if g.net.on: ok(him(g, d).mates == who.map(func(i): return him(g, i)) and who.all(func(i): return him(g, i).seated), "%s, as player %d sees it: %s" % [s, G.find(g), him(g, d).mates.map(func(m): return m.name)])
func afoot(i: int, s: String) -> void: ## out, on ground they can stand on, in the same place everywhere
	var p: Vector2 = G[i].me.at; ok(G[i].me.ride == "" and not G[i].me.riding and G[i].world.room_for(p + Walker.MID, Walker.BOX), s + ": on foot, on clear ground")
	for g in G: if g.net.on: ok(him(g, i).ride == "" and not him(g, i).seated and him(g, i).at.distance_to(p) < 1.5, "%s, as player %d sees it: %s and %s" % [s, G.find(g), him(g, i).at, p])
func drive(i: int, k: Array, s: float) -> void:
	for x in k: G[i].ctl.held[x] = true
	await wait(s); G[i].ctl.held = {}
func still(i: int) -> void: ## until player i has stood for half a second. Counts only time the game really ran: a busy computer can swallow a whole second
	var q := Vector2.INF; var t := 0.0; var t0 := Walker.now()
	while t < 0.5 and Walker.now() - t0 < 10.0:
		await process_frame; t = t + minf(root.get_process_delta_time(), 0.1) if G[i].me.pos == q else 0.0; q = G[i].me.pos
	ok(t >= 0.5, "%d comes to a stop" % i)
func uneven(way: Array, c: int, from: float, to: float) -> Array: ## speed, and how far column c ever strays from a perfectly even ride
	var e: Array = way.filter(func(r): return r[0] >= from and r[0] <= to); var mx := 0.0; var my := 0.0; var top := 0.0; var low := 0.0; var worst := 0.0
	for r in e: mx += r[0] / e.size(); my += r[c] / e.size()
	for r in e: top += (r[0] - mx) * (r[c] - my); low += (r[0] - mx) * (r[0] - mx)
	for r in e: worst = maxf(worst, absf(r[c] - my - top / low * (r[0] - mx)))
	return [top / low, worst]
func lane(w: World) -> Vector2i: ## the left end of a long clear strip to drive along
	for y in range(20, 390, 2): for x in range(20, 430, 5):
		var k := 0; while k < 34 and _clear(w, x + k, y) and _clear(w, x + k, y + 1): k += 1
		if k == 34: return Vector2i(x, y)
	ok(false, "no clear lane"); return open
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var t0 := Time.get_ticks_msec()
	if a.is_empty() or "seats" in a: await _seats()
	if a.is_empty() or "trouble" in a: await _trouble()
	if a.is_empty() or "golf" in a: await _golf()
	print("RIDES ", a, ": ", n - bad, " of ", n, " right, in ", (Time.get_ticks_msec() - t0) / 1000, " s"); quit(1 if bad else 0)
func _seats() -> void:
	await copies(4); G[0].ride(); await wait(0.4); ok(G[1].friend_near() == "", "three tiles away is too far to climb in")
	await board(1, 0); seats(0, [1], "one passenger")
	# the ride itself: B's picture must glide although the connection is uneven. On a busy computer A's own cart wobbles, so B is held against that
	var a := [0.0, 0.0]; var b := [0.0, 0.0]; var slow := 1.0
	for go in 8:
		G[0].me.put(lane(G[0].world)); G[0]._tell_step(); await wait(0.5); G[0].ctl.held = {"right": true}; var t := Walker.now(); var last := t; var way: Array = []; slow = 0.0
		while Walker.now() - t < 2.25: await process_frame; slow = maxf(slow, Walker.now() - last); last = Walker.now(); way.append([last - t, G[0].me.pos.x, G[1].me.pos.x])
		G[0].ctl.held = {}; await still(0); a = uneven(way, 1, 1.05, 2.0); b = uneven(way, 2, 1.3, 2.25) ## both at full speed by then
		if slow < 0.05: break
		print("  the computer stalled for ", roundi(slow * 1000.0), " ms, once more")
	print("  passenger at %d a second, strays %.1f from a perfectly even ride. The driver strays %.1f" % [b[0], b[1], a[1]]); ok(slow < 0.05, "a ride without stalls to judge by"); ok(b[0] > 150.0, "the cart carries B along"); ok(b[1] < a[1] + 3.0, "B glides")
	for g in G: ok(him(g, 1).pos.distance_to(G[0].me.pos) < 1.5, "B stops where A stops: %s and %s" % [him(g, 1).pos, G[0].me.pos])
	await board(2, 0); seats(0, [1, 2], "two passengers"); await board(3, 0); seats(0, [1, 2, 3], "a full cart")
	await drive(0, ["left", "down"], 0.6); await still(0); for g in G: for i in [1, 2, 3]: ok(him(g, i).pos.distance_to(G[0].me.pos) < 1.5, "all of them come along")
	G[1]._key("B"); await wait(0.9); afoot(1, "B hops out"); seats(0, [2, 3], "the others stay and move up")
	await board(1, 0); seats(0, [2, 3, 1], "B gets the last seat")
	G[0]._key("B"); await wait(1.0); for i in [1, 2, 3]: afoot(i, "A gets out, so does %d" % i)
	seats(0, [], "an empty cart")
func _trouble() -> void:
	await copies(4); G[0].ride(); G[1].ride(); await wait(0.4)
	G[1].me.put(open + Vector2i(1, 0)); G[1]._tell_step(); await wait(0.5); G[0].get_in(G[1].net.me); G[1].get_in(G[0].net.me); await wait(1.2); afoot(0, "both climb in at once"); afoot(1, "both climb in at once")
	G[0].ride(); await wait(0.3); await board(1, 0); G[1].want_ride = ""; ok(G[1].me.riding == false, "own cart put away")
	# a jump with someone aboard, and getting out in the air
	var from: Vector2 = G[0].me.at; G[0].me.fly(from + Vector2(48, 0), 26.0, 0.8); await wait(0.45); ok(him(G[1], 0).busy and G[1].me.pos.distance_to(him(G[1], 0).pos) < 4.0, "B flies too"); G[1]._key("B"); await wait(0.1); ok(G[1].me.ride != "", "nobody gets out in the air"); await wait(1.4); afoot(1, "B gets out after landing"); ok(G[1].me.at.distance_to(from) > 25.0, "at the far end of the jump")
	# places the driver can go that are far away
	await board(1, 0); G[0].me.put(Vector2i(int(G[0].world.info.huts[1][0]), int(G[0].world.info.huts[1][1])), 2); G[0]._tell_step(); await wait(0.5); seats(0, [1], "a taxi takes both"); ok(G[1].me.pos.distance_to(G[0].me.pos) < 2.0 and G[1].region == 2, "B is there as well, in part %d" % G[1].region)
	G[0].me.zip(open); G[0]._tell_step(); await wait(1.6); seats(0, [1], "a zip takes both"); ok(G[1].me.pos.distance_to(G[0].me.pos) < 2.0, "B zipped along")
	G[0].enter("shop"); await wait(1.6); ok(G[0].room_name == "shop" and G[0].me.ride == "", "A is in the shop"); afoot(1, "A goes indoors, B is left at the door"); G[0].leave_room(); await wait(1.2)
	# someone turns up while they are riding
	G[0].me.put(open); G[0].ride(); G[0]._tell_step(); await wait(0.4); await board(1, 0); var late = G[3]; late._left(G[0].net.me); late._left(G[1].net.me); for i in [0, 1]: late._joined(G[i].net.me); G[i]._joined(late.net.me)
	await wait(0.5); seats(0, [1], "a latecomer sees them both")
	# nonsense from another phone
	for d in [{"k": "s", "c": "caaaaaa"}, {"k": "s", "c": "nobody", "ct": "x"}, {"k": "s", "c": 7, "ct": [], "x": 1e99, "u": -5}, {"k": "s", "u": 1e300, "x": 2700, "y": 2600}, {"k": "s", "u": 0, "x": 2700, "y": 2600}, {"k": "j", "u": 1e12, "fx": "a", "s": 0, "h": 1e9}, {"k": "j", "fx": 1}]: G[2].net.send(d)
	await wait(0.5); G[2]._tell_step(); await wait(2.0); G[2].me.put(open + Vector2i(4, 2)); G[2]._tell_step(); await wait(0.6); afoot(2, "sense again after nonsense")
	await board(2, 0); G[0].net.quit(); await wait(0.9); afoot(1, "A's phone dies"); afoot(2, "A's phone dies"); G[1]._hang_up(); await wait(0.2); ok(G[1].me.ride == "" and G[1].peers.is_empty(), "leaving the room")
func _golf() -> void:
	await copies(3); G[0].ride(); await wait(0.3); await board(1, 0); var ids := [G[0].net.me, G[1].net.me]; for g in G: g.start_online(0, [2, 4], ids)
	await wait(3.2); for i in [0, 1]: ok(G[i].round != null and G[i].mode == "putt" and G[i].me.ride == "" and G[i].me.free_pos != null, "player %d stands at the ball: %s" % [i, G[i].mode])
	# both putt a little; A drives over and picks B up, then drops B at B's ball
	for i in [0, 1]: G[i].aim = -PI / 2; G[i].power = 0.28 + i * 0.12; G[i].strike()
	await wait(4.5); for i in [0, 1]: if G[i].mode == "putt": G[i]._key("B")
	await wait(0.4); if not G[0].me.riding: G[0].ride()
	await wait(0.4); ok(G[1].my.ball != null and not G[1].my.fin, "B still has a putt to make"); var b: Vector2 = G[1].my.at(); G[1].armed = false; G[0].me.put(G[0].world.near_tile(b + Vector2(0, 70))); G[0].armed = false; G[0]._tell_step(); await wait(0.3); await board(1, 0); seats(0, [1], "picked up mid-hole"); ok(G[1].mode == "walk", "B rides, not putting")
	var asks: Dictionary = {}; G[1]._buttons(); asks = G[1].ctl.words; ok(asks.has("act") and "my ball" in asks.act and asks.has("ride"), "the buttons offer the ball and the way out: %s" % asks)
	for i in 3: await wait(0.1); ok(G[1].mode == "walk", "no stance while far from the ball")
	G[0].armed = false; G[0].me.put(G[0].world.near_tile(b + Vector2(0, 8))); G[0]._tell_step(); await wait(1.4); ok(G[1].mode == "putt" and G[1].me.ride == "", "the cart stops at B's ball, so B gets out and lines up: %s" % G[1].mode)
	for g in G: ok(him(g, 1).free_pos != null or g == G[2], "everyone sees B at the ball")
	# and the other way: A lines up, so the cart is gone and B is on foot
	G[1]._key("B"); await wait(0.3); G[1].armed = false; var q: Vector2 = G[0].my.at(); if G[0].my.fin: print("  A was done already"); return
	if not G[0].me.riding: G[0].ride()
	G[0].armed = false; G[0].me.put(G[0].world.near_tile(q + Vector2(0, 70))); G[0]._tell_step(); await wait(0.4); await board(1, 0); G[0].to_ball(); await wait(1.8); ok(G[0].mode == "putt", "A lines up: %s" % G[0].mode); ok(G[1].me.ride == "", "B got out")
	G[1].to_ball(); await wait(1.6); ok(G[1].mode == "putt", "B goes to the ball with the button: %s" % G[1].mode)
