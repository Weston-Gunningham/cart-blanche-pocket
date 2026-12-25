extends Node2D
## The running game: modes, camera, input, what happens when you walk into things. Mini golf is run from here; the other sports are in src/sport.
var world: World
var scene: Scene
var ui: UI
var ctl: Controls
var sfx: Sfx
var net := Net.new()
var me: Walker
var my: Golfer ## me as a player
var round: Round = null
var pars: Array = []
var mode := "title" ## title, walk, putt, watch, sport
var game: Sport = null ## the match you are in, at any sport but golf
var games: Games ## the way in and out of those
var zoom := 1.0 ## the world, next to the menus: smaller when a whole court has to fit on a wide screen
var cam := Vector2.ZERO
var picture := Rect2()
var clock := 0.0
var locked := 0 ## above zero while a scene plays out
var celebrating := false
var aim := 0.0
var power := 0.0
var meter := -1.0 ## seconds since the swing began; below 0 when idle
var held_for := 0.0
var dragging := false
var armed := true ## may take a stance; false right after stepping away
var rode := false
var lead := Vector2.ZERO ## the camera looks a little ahead of a fast cart
var seen_at := Vector2.ZERO
var px := 1 ## screen dots to one of ours
var in_taker := false
const NONE := Vector2i(-99, -99)
var region := -1
var npcs: Array = [] ## Walkers with .data
var gifts := {}
var signs := {}
var doors := {}
var home_tile := Vector2i.ZERO ## where you came in from
var room_name := ""
var peers := {} ## id -> {walker, name, look, queue, golfer}
var pos_t := 0.0
var save_t := 0.0
var peek := 0.0
var was_moving := false
var props_at := {}
var title_t := 0.0
var link_room := ""
var steps := 0
var calm := 0
var status := ""
var auto_ball := false
var shots_seen := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--auto="): Save.file = ""
	Save.load_all(); get_tree().auto_accept_quit = true
	world = World.new(); add_child(world); scene = Scene.new(); scene.setup(world); add_child(scene)
	var top := CanvasLayer.new(); add_child(top); ui = UI.new(); top.add_child(ui); ctl = Controls.new(); top.add_child(ctl); sfx = Sfx.new(); add_child(sfx); ui.sfx = sfx; ui.parts = scene.part; ui.ctl = ctl; ui.hud = hud
	ctl.key.connect(_key); ctl.tapped.connect(_tapped); ctl.pulled.connect(_pulled); ctl.let_go.connect(_let_go); ctl.flicked.connect(_flicked); ctl.slid.connect(ui.slide)
	for id in World.IDS: for v in FileAccess.get_file_as_string("res://data/par/%s.txt" % id).split(" ", false): pars.append(v.to_int())
	while pars.size() < 90: pars.append(2)
	me = Walker.new(Save.d.look, Save.d.name); me.on_sound = _me_sound; me.on_arrive = _arrived; me.on_fly = _flew; me.manual = true; my = Golfer.new(world, "me", Save.d.name, Save.d.look, me); scene.me = me
	games = Games.new(self); _people(); var at: Array = Save.d.at; var t := Vector2i(world.info.town[0], int(world.info.town[1]) + 5); if at.size() == 2 and world.stand(int(at[0]), int(at[1])) and int(at[1]) < int(world.info.h0): t = Vector2i(int(at[0]), int(at[1]))
	me.put(t, 2); me.riding = Save.d.ride and Save.d.name != ""; cam = me.pos; get_window().size_changed.connect(_fit, CONNECT_DEFERRED); _fit(); net.message.connect(_message); net.joined.connect(_came); net.left.connect(_left); net.opened.connect(_opened); net.failed.connect(_failed)
	if OS.has_feature("web"): link_room = str(JavaScriptBridge.eval("(new URLSearchParams(location.search).get('room')||'').toUpperCase().replace(/[^A-Z0-9]/g,'').slice(0,4)", true))
	for a in OS.get_cmdline_user_args(): if a.begins_with("--room="): link_room = a.get_slice("=", 1)
	for a in OS.get_cmdline_user_args(): if a.begins_with("--auto="): auto = a.get_slice("=", 1); speed = 1.0 if auto == "on" else 8.0; Engine.time_scale = speed; Save.d.name = "Robo" if auto == "on" else "AUTO"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--for="): get_tree().create_timer(a.get_slice("=", 1).to_float(), true, false, true).timeout.connect(get_tree().quit) ## a test copy that closes itself
	sfx.music("title"); scene.actors = [me]
	_dev()
func _me_sound(s: String) -> void: sfx.play(s)
func _fit() -> void: ## whole-number pixels, about 15 tiles across on a phone
	var w := get_window(); var s := Vector2(w.size); px = maxi(1, roundi(s.x / 226.0)) if s.y > s.x * 1.15 else clampi(roundi(s.y / 250.0), 1, maxi(1, int(s.x / 420.0))); var z := Vector2i(maxi(120, int(s.x / px)), maxi(120, int(s.y / px))); if w.content_scale_size != z: w.content_scale_size = z
	_lay.call_deferred()
func _lay() -> void: ## the picture fills the screen; menus and buttons keep clear of a notch or a home bar
	picture = Rect2(Vector2.ZERO, get_viewport_rect().size); var e := [0.0, 0.0, 0.0, 0.0]; zoom = 1.0
	if game: var z := game.need(); zoom = clampf(floorf(minf(picture.size.y / z.y, picture.size.x / z.x) * px + 0.02) / px, 1.0 / px, 1.0) ## whole dots again
	scale = Vector2(zoom, zoom); scene.px = px * zoom; scene.fat = maxf(1.0, roundf(0.85 / zoom * scene.px) / scene.px)
	if OS.has_feature("web"): var q := str(JavaScriptBridge.eval("window.edges?edges():''", true)).split(","); if q.size() == 4: for i in 4: e[i] = ceilf(q[i].to_float() / px)
	var r := Rect2(e[3], e[0], picture.size.x - e[1] - e[3], picture.size.y - e[0] - e[2]); ctl.set_size(picture.size, r); ui.whole = picture; ui.off = r.position; ui.area = Rect2(Vector2.ZERO, r.size); ui.row = 22.0 if ctl.thumbs or picture.size.y > picture.size.x else 15.0

func _people() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 41; var n := 0
	for q in world.info.npcs:
		var w := Walker.new(Look.random(r)); var d := {"k": q.k, "c": int(q.get("c", 0)), "h": int(q.get("h", 0)), "t": int(q.get("t", 0)), "s": int(q.get("s", 0)), "i": n, "x": int(q.x), "y": int(q.y), "d": int(q.d)}; d.who = "%s %s" % [Words.TITLES[n % 10], Words.NAMES[(n * 7) % 40]]
		if q.k == "duel": w.look.ball = [1, 4, 7, 9, 12, 17][n % 6]
		_sporty(w, d, q)
		w.put(Vector2i(d.x, d.y), d.d); w.data = d; npcs.append(w); world.taken[w.tile] = w; n += 1
	for k in world.info.rooms:
		for q in world.info.rooms[k].ppl:
			var w := Walker.new(Look.random(r)); var d := {"k": q.k, "c": int(q.get("c", 0)), "t": int(q.get("t", 0)), "n": int(q.get("n", 0)), "i": n, "s": 0, "x": int(q.x), "y": int(q.y), "d": int(q.d), "who": "%s %s" % ["Host" if q.k == "starter" else "Neighbour", Words.NAMES[(n * 7) % 40]]}
			if q.k == "rival": w.look = Look.clean(Look.RIVALS[d.t]); d.who = Brain.TIERS[d.t].name
			if q.k == "prof": w.look = Look.make(2, 5, 4, 2, 2, 3, 2); d.who = "Olive"
			if q.k == "shop": w.look = Look.make(1, 1, 3, 1, 1, 2, 1); d.who = "Shopkeeper"
			if q.k == "link": w.look = Look.make(3, 2, 1, 4, 2, 0, 4); d.who = "Link desk"
			_sporty(w, d, q)
			w.put(Vector2i(d.x, d.y), d.d); w.data = d; npcs.append(w); world.taken[w.tile] = w; n += 1
	if int(Save.d.v) < 2: ## the world was laid out afresh: keep how many were beaten, not which
		var L := npcs.filter(func(w): return w.data.k == "duel").map(func(w): return w.data.i); Save.d.beat = L.slice(0, mini(L.size(), Save.d.beat.size())); Save.d.v = 2; Save.d.at = []; Save.store()
	for i in world.info.gifts.size():
		var t := Vector2i(int(world.info.gifts[i][0]), int(world.info.gifts[i][1])); if not i in Save.d.gifts: gifts[t] = i; world.taken[t] = i
	for s in world.info.signs: signs[Vector2i(int(s[0]), int(s[1]))] = int(s[2])
	for d in world.info.doors: doors[Vector2i(int(d.x), int(d.y))] = d.to
	for p in world.info.props:
		var s: Array = world.info.parts[p[0]]; var fw := int(s[4]); var fh := int(s[5]); var x0 := roundi(p[1] / 16.0 - fw / 2.0); var y0 := roundi(p[2] / 16.0) - fh
		for y in fh: for x in fw: props_at[Vector2i(x0 + x, y0 + y)] = str(world.info.names[p[0]])

func _sporty(w: Walker, d: Dictionary, q: Dictionary) -> void: ## who stands by the courts
	d.g = int(q.get("g", 0))
	if q.k == "coach": w.look = [Look.make(1, 4, 3, 6, 4, 2, 1), Look.make(3, 5, 1, 9, 4, 1, 6), Look.make(2, 1, 2, 5, 2, 3, 3), Look.make(4, 1, 1, 8, 1, 1, 0), Look.make(0, 3, 4, 4, 1, 0, 0)][d.g]; d.who = "Coach " + ["Ada", "Dill", "Sandy", "Hoops", "Rollo"][d.g]
	if q.k == "ace": w.look = Look.clean(Look.RIVALS[d.t]); d.who = Brain.TIERS[d.t].name

# ---- every frame
func _process(dt: float) -> void:
	dt = minf(dt, 0.1); clock = Time.get_ticks_usec() / 1e6 * speed + net.offset; net.poll(dt); _steer(); me.update(dt, world); _after(dt)
	for w: Walker in npcs: if absf(w.tile.x - me.tile.x) < 26 and absf(w.tile.y - me.tile.y) < 26: _npc(w, dt)
	for id in peers: _peer(peers[id], dt)
	_seats()
	if round:
		for p in round.players: if p != my and not p.remote: p.walker.update(dt, world)
		round.update(dt)
	if game: game.update(dt)
	if auto != "": _auto(dt)
	_putt(dt); _hurt(); _camera(dt); _buttons()
	scene.clock = clock; scene.tick(dt); scene.aim = {"pos": my.at(), "ang": aim, "pow": power if meter >= 0.0 or dragging else 0.35} if mode == "putt" and my.ball and not my.moving else {}
	scene.room = _room() if room_name != "" else Rect2(); scene.yard = 0 if room_name == "bowl" else clampi(region, 0, 8); scene.shady = 0.45 if region == 5 or mode == "sport" else 1.0; scene.names_off = mode == "putt"; scene.ghost = me.pos if mode != "watch" else Vector2(-999, -999); scene.golfers = round.players if round else []; var seen := picture.size / zoom; scene.view = Rect2(cam - seen * 0.5, seen); world.look_at_rect(scene.view.grow(2.0), clock); position = ((picture.size * 0.5 - cam * zoom) * px).floor() / px
	var near: Array = [me] if mode != "title" and not me.seated else []
	for w: Walker in npcs: if scene.view.grow(40.0).has_point(w.pos): near.append(w)
	for id in peers: if not peers[id].walker.seated: near.append(peers[id].walker)
	if round: for p in round.players: if p.tier >= 0: near.append(p.walker)
	if game: for a in game.P: if not a.w in near: near.append(a.w)
	scene.actors = near; var gs: Array = []; for t in gifts: if scene.view.grow(20.0).has_point(Vector2(t) * 16.0): gs.append(t)
	scene.gifts = gs; scene.marks = [[my.at(), Color("ffd23f")]] if round and my.ball and my.ball.st == Ball.REST and mode == "walk" and not my.fin else []
	_room_for_names()
	save_t += dt; if save_t > 12.0 and mode != "title" and Save.d.name != "" and room_name == "": save_t = 0.0; Save.d.at = [me.tile.x, me.tile.y]; Save.d.ride = me.riding; Save.store()
var board := Rect2() ## where the golf score is
func _room_for_names() -> void: ## names keep out of the score, the buttons and the notch, and carry the colour from the score card
	var at := func(r: Rect2) -> Rect2: return Rect2((r.position - position) / zoom, r.size / zoom)
	scene.keep = at.call(Rect2(ui.off, ui.area.size)); scene.clear = []; scene.tints = {}
	for k in ctl.spots: scene.clear.append(at.call(ctl.spots[k]))
	if game: scene.clear.append(at.call(game.board)); for a in game.P: scene.tints[a.w] = game.tint(a)
	elif round and round.i >= 0 and round.state != "over": scene.clear.append(at.call(board)); if round.players.size() > 1: for p in round.players: scene.tints[p.walker] = Scene.COLS[p.tag % 4]
var can: bool: ## are you in control?
	get: return locked == 0 and not ui.busy() and mode != "title"
func _steer() -> void: ## the thumb, or the arrows, any direction
	me.wish = Vector2.ZERO; ctl.aiming = can and (mode == "putt" or mode == "sport" and game != null and game.pulls()); ctl.flicks = can and mode == "sport" and game != null and game.flicks(); ctl.panel = ui.busy() or mode == "title"
	if not can or mode == "putt" or mode == "sport" or me.flat > 0.0: return
	var v := ctl.stick
	if v == Vector2.ZERO or me.ride != "": return
	me.route = []; want_tile = NONE; want_ride = ""
	if mode == "watch": _to_walk()
	me.wish = v
func _after(dt: float) -> void: ## what came of this frame's walking
	if me.ride != "": _passenger(dt); return
	if mode == "sport": return ## the match moves everyone
	if me.p < 1.0: air = true
	elif air: air = false; told = false; tell_t = 0.0 ## friends need to know where you landed
	if me.knock == World.DOOR: enter(doors.get(me.tile + Vector2i(0, -1), doors.get(me.tile + Vector2i(-1, -1), doors.get(me.tile + Vector2i(1, -1), "")))); return
	if me.knock == World.BLOCK and me.bump_t <= 0.0 and me.push > 0.05 and me.push < 0.2: me.bump_t = 0.5; sfx.play("tick", 0.5, 0.5)
	if me.riding and me.push > 0.35 and clock - tree_t > 25.0: ## nosing into the trees
		var u := me.mid + Vector2.from_angle(me.head) * 14.0
		if world.woods(floori(u.x / 16.0), floori(u.y / 16.0)): tree_t = clock; ui.toast = ["Too tight for a cart", 2.4, "Hop out and push through on foot"]
	if me.rolling:
		tell_t -= dt; told = false
		if tell_t <= 0.0: tell_t = 0.1; _tell_step()
	elif not told: told = true; _tell_step()
	if me.free_pos != null or me.busy: return
	_takers()
	if want_ride != "":
		if can and want_ride == friend_near(): get_in(want_ride); return
		if me.route.is_empty(): want_ride = ""
	if want_tile != NONE and me.route.is_empty(): var t := want_tile; want_tile = NONE; if can: _use(t); return
	if mode == "walk" and can:
		if not _by_ball(): armed = true
		elif armed and round and me.flat <= 0.0: take_stance()
var tree_t := -99.0 ## when we last said that carts don't fit between trees
var tell_t := 0.0
var told := true
var air := false
# ---- riding along in a friend's cart
var want_ride := "" ## walking over to this friend's cart
var leaving := false ## out as soon as the wheels touch down
var still := 0.0 ## seconds the cart has stood
func _driver(w: Walker) -> Walker: ## whoever drives the cart they sit in, if that cart is there
	if w.ride == "": return null
	var d: Walker = me if w.ride == net.me else (peers[w.ride].walker if peers.has(w.ride) else null)
	return d if d != null and d != w and d.riding and d.ride == "" and d.free_pos == null else null
func _seats() -> void: ## everyone who rides along goes where their driver goes
	me.mates = []; me.seated = false
	if peers.is_empty(): return
	var all: Array = [me]
	for id in peers: var w: Walker = peers[id].walker; w.mates = []; w.seated = false; all.append(w)
	for w: Walker in all:
		var d := _driver(w)
		if d == null or w.hidden: continue
		var q := d.pos - Vector2(8, 14); w.at = q; w.to = q; w.tile = d.tile; w.face(d.head); w.seated = w.p >= 1.0; d.mates.append(w)
	for w: Walker in all: if w.mates.size() > 1: w.mates.sort_custom(func(a, b): return a.since < b.since)
func friend_near() -> String: ## a friend's cart close enough to climb into
	var best := ""; var bd := 46.0
	if me.ride != "" or me.free_pos != null or room_name != "": return best
	for id in peers:
		var w: Walker = peers[id].walker; var d := me.mid.distance_to(w.mid)
		if d < bd and w.riding and w.free_pos == null and w.spin <= 0.0 and not w.hidden: bd = d; best = id
	return best
func get_in(id: String) -> void:
	want_ride = ""; if me.busy or me.flat > 0.0 or not peers.has(id): return
	want_tile = NONE; leaving = false; still = 0.0; if me.riding: scene.puff(me.pos, 6, [Color.WHITE], 40.0, 20.0, 3.0, 0.4)
	me.climb(id, clock); me.feel("\u2665"); sfx.play("hop"); sfx.play("horn", 0.5); ui.toast = ["Riding with %s" % peers[id].name, 2.6, "The round button hops out" if ctl.thumbs else "X hops out"]; _tell_step()
func hop_out(quick := false) -> void: ## onto clear ground beside the cart
	var q := me.at; var u := Vector2.from_angle(me.head + PI / 2) * 15.0; var s = null; me.ride = ""; me.seated = false; leaving = false; me.set_down(q)
	for v: Vector2 in [u, -u, Vector2(0, 14), Vector2(0, -14), Vector2.ZERO]: if s == null and world.room_for(q + v + Walker.MID, Walker.BOX): s = q + v
	if s == null: s = Vector2(world.near_tile(q + Walker.MID)) * 16.0
	if quick: me.set_down(s)
	else: sfx.play("hop"); me.fly(s, 10.0, clampf(q.distance_to(s) / 135.0, 0.2, 0.5))
	_tell_step()
func _passenger(dt: float) -> void:
	var d := _driver(me)
	if d == null or leaving and not d.busy: hop_out(); return ## the driver got out, left, or you want to
	still = 0.0 if d.rolling or d.busy else still + dt; _look_around()
	if mode == "walk" and can:
		if not _by_ball(): armed = true
		elif armed and round and still > 0.35: take_stance() ## they dropped you off at your ball
func _takers() -> void: ## pipes, portals, cannons
	var hi := world.hole_ix(me.tile.x, me.tile.y); var c := me.mid - Vector2(world.pos[hi]) * 16.0 if hi >= 0 else Vector2.ZERO; var o = null
	if hi >= 0: for q in world.holes[hi].takers: if q.kind != "loop" and q.has_b and c.distance_to(q.a) < 11.0 and (q.kind != "gey" or q.live(clock)): o = q; break
	if o == null: in_taker = false; return
	if in_taker or locked > 0: return
	in_taker = true; var n := Vector2(world.near_tile(Vector2(world.pos[hi]) * 16.0 + o.b)) * 16.0
	if Walker.under(n) == me.tile: return
	me.route = []; want_tile = NONE; sfx.play(o.kind)
	if o.kind == "cannon" or o.kind == "gey": me.fly(n, 46.0, 1.0); scene.puff(me.pos, 12, [Color.WHITE, Color("d8dcea")], 50.0, 70.0, 3.0)
	else: me.gone = 0.42; me.fly(n, 0.0, 0.45)
func _arrived() -> void: ## onto a new tile
	steps += 1; var t := me.tile; var v := world.walk[t.y * world.w + t.x]; var hi := world.hole_ix(t.x, t.y)
	if v == 7 and hi < 0 and t.y >= int(world.info.h0) and locked == 0: leave_room(); return
	if room_name == "":
		_look_around()
		if v == 5 and hi < 0: sfx.play("rustle", 0.9, randf_range(0.65, 0.95)); scene.puff(me.pos - Vector2(0, 8), 4, [Color("3f7a3a"), Color("6aa04a"), Color("2f5a30")] if region != 5 else [Color("7a5ac8"), Color("57c8d8"), Color("4a3a8e")], 34.0, 60.0, 2.0, 0.6)
		if v == 3 and hi < 0:
			sfx.play("rustle", 1.0, randf_range(0.8, 1.2)); scene.puff(me.pos, 2, [Color("2f8a3f"), Color("5cc45a")], 26.0, 40.0, 2.0, 0.4); calm -= 1
			if can and calm <= 0 and round == null and not net.on and randf() < (0.055 if me.riding else 0.09): _wild(region); return
	if can and round == null and not net.on: _spotted()
func _look_around() -> void: ## is this another part of the park?
	var r := world.region(me.tile.x, me.tile.y)
	if r != region:
		region = r; if mode != "title": ui.toast = [Words.REGION[r], 2.4, ""]
	_tune()
func _by_ball() -> bool: return my.ball != null and my.ball.st == Ball.REST and not my.fin and my.lost <= 0.0 and my.near(my.at())

func take_stance() -> void:
	if me.ride != "": hop_out(true)
	me.route = []; rode = me.riding; if me.riding: me.riding = false; me.poof = 0.35; sfx.play("poof")
	want_ride = ""; me.wish = Vector2.ZERO; me.vel = Vector2.ZERO; me.rush = 0.0; mode = "putt"; meter = -1.0; power = 0.0; dragging = false; aim = my.world.nav(my.hole).lead(my.ball.x, my.ball.y); my.stance(aim); sfx.play("sel", 0.6); _tell_aim(true)
func _to_walk() -> void:
	mode = "walk"; my.unstance(); meter = -1.0; dragging = false; if rode: me.riding = true; me.poof = 0.35; rode = false
	_tell_step()
func _tune() -> void:
	var s := "title"
	if mode != "title": s = "indoor" if room_name != "" else ("duel" if round and round.kind == "duel" else ("match" if round and round.kind != "solo" and round.i >= 0 and world.region(me.tile.x, me.tile.y) != round.course + 1 else ["town", "meadow", "snack", "cove", "dino", "galaxy", "club", "beach", "street"][clampi(world.region(me.tile.x, me.tile.y), 0, 8)]))
	if room_name == "bowl": s = "bowl"
	if game: s = game.song()
	sfx.music(s)
func _hurt() -> void: ## big moving things on holes
	if me.flat > 0.0 or me.busy and me.hop > 0.0 or me.free_pos != null or me.ride != "": return
	var hi := world.hole_ix(me.tile.x, me.tile.y); if hi < 0: return
	var p := me.pos - Vector2(0, 6) - Vector2(world.pos[hi]) * 16.0
	for o in world.holes[hi].solids:
		if (o.kind == "move" or o.kind == "swing") and o.pos(clock).distance_to(p) < o.r + 4.0: me.flat = 0.9; me.route = []; want_tile = NONE; sfx.play("squash"); scene.puff(me.pos, 8, [Color.WHITE, Color("ffd23f")]); scene.word(me.pos - Vector2(0, 14), "SPLAT!"); return
func _camera(dt: float) -> void:
	var car := _driver(me) if me.ride != "" else me; if car == null: car = me
	var low := Vector2(0, picture.size.y * 0.05) if picture.size.y > picture.size.x else Vector2.ZERO; var want := me.pos - Vector2(0, 10) + low; var soft := 9.0
	if mode == "title":
		title_t += dt; var u := fmod(title_t, 9.0) / 9.0; var i := int(title_t / 9.0) % 8; seen_at = me.pos ## a tour: a court, a hole, a court...
		if i % 2 == 0: var c: Array = world.info.courts[[1, 8, 4, 11][i / 2]]; cam = Vector2(c[1], c[2]) + Vector2(60.0 + u * 110.0, 250.0 - u * 90.0) * (0.55 if int(c[0]) == 3 else 1.0)
		else: var h: int = [2, 21, 38, 54][i / 2]; var hh := world.holes[h]; cam = Vector2(world.pos[h]) * 16.0 + Vector2(hh.w * 8.0 - 60.0 + u * 120.0, hh.h * 8.0 + 30.0 - u * 60.0)
		return
	if mode == "sport" and game:
		want = game.look() - Vector2(0, 0.0 if zoom < 1.0 else 6.0); soft = 5.0; cam = want if cam.distance_to(want) > 500.0 else cam.lerp(want, 1.0 - exp(-dt * soft)); seen_at = me.pos
		if cam.distance_to(want) < 0.4: cam = want
		return
	if mode == "putt" and my.ball:
		var hh := world.holes[my.hole]; var b := my.at(); var cup := Vector2(world.pos[my.hole]) * 16.0 + hh.cup; var h := picture.size * 0.5 - Vector2(38, 60); peek = move_toward(peek, 1.0 if ctl.peeking and meter < 0.0 and not dragging else 0.0, dt * 3.0); var m := (b + cup) * 0.5; want = Vector2(clampf(m.x, b.x - h.x, b.x + h.x), clampf(m.y, b.y - h.y, b.y + h.y)) + low * 0.5; want = want.lerp(cup, peek); soft = 7.0
	elif mode == "watch" and my.ball: want = my.at() + low * 0.5; soft = 8.0
	elif car.spin > 0.0 and car.spin_up: want = cam
	elif room_name != "":
		var r := _room(); var free := (r.size - picture.size + Vector2(48, 48)).max(Vector2.ZERO) * 0.5; want = want.clamp(r.get_center() - free, r.get_center() + free); lead = Vector2.ZERO
	else: ## stay with the walker exactly, and let anything else catch up softly
		lead = lead.lerp(car.vel * 0.24 if car.riding else Vector2.ZERO, 1.0 - exp(-dt * 2.6)); want += lead; var d := me.pos - seen_at
		if d.length() < 40.0: cam += d
	seen_at = me.pos
	if cam.distance_to(want) > 700.0: cam = want
	else: cam = cam.lerp(want, 1.0 - exp(-dt * soft))
	if cam.distance_to(want) < 0.15: cam = want
func _room() -> Rect2: var r: Dictionary = world.info.rooms[room_name]; return Rect2(int(r.x) * 16, int(r.y) * 16, int(r.w) * 16, int(r.h) * 16)

# ---- hitting mode
func _putt(dt: float) -> void:
	if mode == "watch":
		if my.ball == null: _to_walk(); return
		if not my.moving and my.lost <= 0.0 and my.ball.st == Ball.REST and not my.fin:
			watch_t += dt
			if watch_t > 0.45: _to_walk(); armed = true; if _by_ball(): take_stance()
		else: watch_t = 0.0
		if me.back > 0.0: me.back = 0.0
		if me.back < 0.0: me.back = minf(0.0, me.back + dt * 1.2)
		return
	if mode != "putt": return
	if my.ball == null or my.fin or my.moving: return
	if can and not dragging and meter < 0.0:
		var d := ctl.dir; if d == 1 or d == 3: turn_v = minf(2.4, turn_v + dt * 2.6); aim += (turn_v if d == 1 else -turn_v) * dt
		else: turn_v = 0.22
	if meter >= 0.0:
		meter += dt; var m := pingpong(meter / 1.15, 1.0); power = 0.03 + 0.97 * pow(m, 1.35)
		if ctl.is_held("A"): held_for += dt
		elif held_for > 0.28: strike(); return
		else: held_for = -99.0
	my.stance(aim, power if meter >= 0.0 or dragging else 0.0); aim_t -= dt; if aim_t <= 0.0: aim_t = 0.2; _tell_aim(false)
var turn_v := 0.22
var watch_t := 0.0
var aim_t := 0.0
func strike() -> void:
	var p := clampf(power, 0.02, 1.0); meter = -1.0; dragging = false; my.shoot(aim, p, clock); me.back = -0.45; mode = "watch"; watch_t = 0.0; sfx.knock("putt", 0.5 + p * 0.5, 1.12 - p * 0.24, 3.0 + p * 4.0); scene.puff(my.at(), 3 + int(p * 6.0), [Color.WHITE, Color("cdeeb0")], 40.0 * p + 10.0, 50.0 * p + 10.0); shots_seen += 1
	net.send({"k": "h", "i": round.i, "n": my.strokes, "x": my.ball.x, "y": my.ball.y, "a": aim, "p": p, "t": clock})

func _pulled(p: Vector2, from: Vector2) -> void: ## back like a slingshot
	if mode == "sport" and game and can: game.pull(p, from); return
	if mode != "putt" or not can or meter >= 0.0 or my.moving: return
	var v := from - p; if v.length() > 7.0: dragging = true; aim = v.angle(); power = pow(clampf((v.length() - 7.0) / minf(110.0, picture.size.y * 0.36), 0.0, 1.0), 1.25)
	else: power = 0.0
func _flicked(v: Vector2) -> void: if mode == "sport" and game and can: game.flick(v)
func _let_go() -> void:
	if mode == "sport" and game and can: game.let_go(); return
	if mode == "putt" and can and dragging and power > 0.015: strike()
	dragging = false; power = 0.0
func _tapped(p: Vector2) -> void:
	if ui.busy(): ui.tap(p); return
	if mode == "title": start_game(); return
	if not can or mode == "putt": return
	if mode == "sport": if game: game.tap(p)
	if mode == "sport": return
	if mode == "watch":
		if not my.moving: _to_walk()
		return
	var q := cam + (p - picture.size * 0.5) / zoom; var t := _thing_at(q); me.wish = Vector2.ZERO
	if round and my.ball and my.ball.st == Ball.REST and not my.fin and q.distance_to(my.at()) < 14.0: to_ball(); return
	want_ride = ""
	if me.ride != "":
		if q.distance_to(me.pos - Vector2(0, 14)) < 24.0: honk()
		return
	for id in peers:
		var w: Walker = peers[id].walker
		if not w.riding or w.hidden or w.free_pos != null or room_name != "" or q.distance_to(w.pos - Vector2(0, 16)) > 20.0: continue
		if id == friend_near(): get_in(id)
		elif _go(world.near_tile(w.mid)): want_ride = id
		return
	if t == NONE and q.distance_to(me.pos - Vector2(0, 10)) < 15.0: act(); return ## poke yourself
	if t == NONE: t = Vector2i(floori(q.x / 16.0), floori(q.y / 16.0)); if world.stand(t.x, t.y, me.foot): _go(t); return
	if t == NONE or not (_thing(t) or doors.has(t) or props_at.has(t)): return
	if not doors.has(t) and me.mid.distance_to(Vector2(t) * 16.0 + Vector2(8, 10)) < 26.0: _use(t); return
	var L := [Vector2i(0, 1)] if doors.has(t) else [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 2)]; L = L.map(func(d): return t + d).filter(func(b): return world.stand(b.x, b.y, me.foot)); L.sort_custom(func(a, b): return Vector2(a - me.tile).length() < Vector2(b - me.tile).length())
	for b in L.slice(0, 3): if b == me.tile or _go(b): want_tile = t; return
func _go(t: Vector2i) -> bool:
	if t == me.tile: return true
	me.route = world.path(me.at, t, 34, me.foot); if me.route.is_empty(): sfx.play("no", 0.5); return false
	scene.puff(Vector2(t) * 16.0 + Vector2(8, 8), 4, [Color("ffd23f")], 20.0, 30.0); return true
func _thing(t: Vector2i) -> bool: var w = world.taken.get(t); return w is Walker and w.data.has("k") or gifts.has(t) or signs.has(t) or props_at.get(t, "") == "board"
func _thing_at(q: Vector2) -> Vector2i: ## what a thumb that lands here most likely meant
	var c := Vector2i(floori(q.x / 16.0), floori(q.y / 16.0)); var best := NONE; var bd := 17.0
	for y in range(-1, 3): for x in range(-1, 2):
		var t := c + Vector2i(x, y); if not _thing(t) and not doors.has(t): continue
		var d := q.distance_to(Vector2(t) * 16.0 + Vector2(8, 2 if world.taken.get(t) is Walker else 7)); if d < bd: bd = d; best = t
	return c if best == NONE and props_at.has(c) and not world.stand(c.x, c.y, me.foot) else best
var want_tile := NONE ## what to do on getting there
func _use(t: Vector2i) -> void: ## talk to it, read it, open it, go in
	if doors.has(t): me.dir = 0; enter(doors[t]); return
	me.face((Vector2(t) * 16.0 + Vector2(8, 10) - me.mid).angle()); var w = world.taken.get(t)
	if w is Walker and w.data.has("k"): talk(w)
	elif gifts.has(t): _open_gift(t)
	elif signs.has(t): _sign(signs[t])
	elif props_at.get(t, "") == "board": _records()
	else:
		var s: String = props_at.get(t, ""); if s == "" and room_name != "": s = _indoor(t)
		if s in Words.THINGS: sfx.play("sel"); ui.say(Words.THINGS[s])
func _key(k: String) -> void:
	if ui.busy(): ui.key(k); return
	if mode == "title":
		if k == "A" or k == "menu": start_game()
		return
	if locked > 0 or k.begins_with("~"): return
	if mode == "sport" and k != "menu":
		if game and can: game.key(k)
		return
	match k: ## A is the button that changes, B gets in and out
		"menu": open_menu()
		"map": open_map()
		"A":
			if mode == "putt":
				if my.moving or my.fin: return
				if meter < 0.0: meter = 0.0; held_for = 0.001; sfx.play("tick")
				else: strike()
			elif mode == "watch":
				if not my.moving: _to_walk()
			else: act()
		"B":
			if mode == "putt":
				if meter >= 0.0: meter = -1.0; power = 0.0; sfx.play("back")
				else: armed = false; _to_walk(); sfx.play("back")
			elif mode == "walk": ride()
		"join":
			if mode == "walk" and friend_near() != "": get_in(friend_near())
func ride() -> void:
	if me.ride != "":
		if not me.busy: leaving = true
		return
	if room_name != "" and not me.riding: sfx.play("no"); return
	if me.busy: return
	if not me.riding and not world.room_for(me.mid, Walker.BOX):
		if not world.stand(me.tile.x, me.tile.y): sfx.play("no"); ui.toast = ["No room for a cart in the trees", 2.0, ""]; return
		me.set_down(Vector2(me.tile) * 16.0) ## half in a hedge: step out of it first
	me.riding = not me.riding; me.rush = 0.0; me.vel = Vector2.ZERO; me.poof = 0.35; sfx.play("poof"); scene.puff(me.pos, 6, [Color.WHITE], 40.0, 20.0, 3.0, 0.4); _tell_step()
	if me.riding: sfx.play("horn", 0.6)
func reach() -> Vector2i: ## what is close enough to talk to, read or open
	var u := Vector2.from_angle(me.head); var best := NONE; var bs := 99.0; var must := 0.55 if round else -0.3
	for y in range(-2, 3): for x in range(-2, 3):
		var t := me.tile + Vector2i(x, y); if not _thing(t): continue
		var v := Vector2(t) * 16.0 + Vector2(8, 10) - me.mid; var d := v.length(); var k := v.normalized().dot(u); if k < must or d > (40.0 if room_name != "" and k > 0.85 else 25.0): continue ## across a counter
		if d - k * 9.0 < bs: bs = d - k * 9.0; best = t
	return best
func to_ball() -> void:
	if me.ride != "": hop_out(true)
	if _by_ball(): take_stance(); return
	armed = true; want_tile = NONE; var t := world.near_tile(my.at() + Vector2(0, 8)); var c := Vector2(t) * 16.0
	if t == me.tile: ## on the right square already, only at its far edge: step to the middle. No square is closer than this one
		if me.at.distance_to(c) > 1.0: me.route = [[c, 0.0]]
		elif my.ball.st == Ball.REST and not my.fin and my.lost <= 0.0: take_stance()
		return
	if me.pos.distance_to(my.at()) > 150.0 or not _go(t): me.zip(t); _tell_step()
func act() -> void: ## the button that changes with what is near
	if me.busy: return
	var t := reach() if me.ride == "" else NONE
	if t != NONE: me.route = []; _use(t); return
	if round == null and not me.riding and me.ride == "" and games.here() >= 0: games.step_on(games.here()); return
	if round and my.ball and not my.fin and my.ball.st == Ball.REST: to_ball(); return
	if round and my.fin and not round.turbo and round.state == "play" and round.kind != "online" and round.players.any(func(p): return not p.fin): round.turbo = true; return
	var q := me.mid + Vector2.from_angle(me.head) * 15.0; t = Vector2i(floori(q.x / 16.0), floori(q.y / 16.0)); if me.ride == "" and not world.stand(t.x, t.y) and (props_at.has(t) or room_name != ""): _use(t); return
	honk()
func honk() -> void: ## or wave, on foot
	var c := me.riding or me.ride != ""; var m := "\u2665" if c else "\u2605"; me.feel(m, 0.7); if c: sfx.play("horn")
	net.send({"k": "e", "e": m})
func _indoor(t: Vector2i) -> String:
	if t.x < 0 or t.y >= world.h or world.stand(t.x, t.y): return ""
	return ["in.shelf", "in.pc", "in.plant", "in.desk"][posmod(t.x * 3 + t.y, 4)]
func _buttons() -> void: ## only what makes sense right now
	ctl.look = me.look; ctl.riding = me.riding or me.ride != ""; var b := {}
	if mode == "title" or locked > 0 or ui.busy(): ctl.show_buttons(b); return
	if mode == "putt":
		if meter < 0.0: b.leave = "Leave"
	elif mode == "sport":
		b = game.buttons() if game else {}; b.menu = ""
	else:
		b.menu = ""; b.map = ""; if room_name == "" and mode == "walk": b.ride = ""
		var t := reach() if mode == "walk" and not me.busy and me.ride == "" else NONE; var w := ""; var f := friend_near() if mode == "walk" and not me.busy else ""
		if f != "": b.join = ("" if ctl.thumbs else "C  ") + "Ride with " + str(peers[f].name)
		if t != NONE: w = "Talk" if world.taken.get(t) is Walker else ("Open" if gifts.has(t) else "Read")
		elif mode == "walk" and round == null and not me.riding and me.ride == "" and not me.busy and games.here() >= 0: w = "Play " + Words.SPORT[games.kind_of(games.here())]
		elif mode == "walk" and round and my.ball and my.ball.st == Ball.REST and not my.fin: w = "To my ball"
		elif round and my.fin and round.state == "play" and round.kind != "online" and round.kind != "solo" and not round.turbo: w = "Skip ahead"
		if w != "": b.act = w if ctl.thumbs else "Z  " + w
	ctl.show_buttons(b)
# ---- round events
func hole_began() -> void:
	var hh: Hole = world.holes[round.hole]; ui.toast = ["%d  %s" % [hh.index + 1, hh.name], 3.2, "Par %d" % round.par]; armed = true; rode = false; celebrating = false
	if mode != "walk": mode = "walk"
	me.free_pos = null; me.pose = -1; _tune()
	if round.kind == "duel" or not round.turbo and me.ride == "" and me.tile.distance_to(world.near_tile(my.at())) > 40.0: me.zip(world.near_tile(my.at() + Vector2(0, 14)))
func heard(p: Golfer, seen: Array) -> void: ## bumps and splashes from a rolling ball
	if seen.is_empty(): return
	var o := Vector2(world.pos[p.hole]) * 16.0
	for e in seen:
		var q: Vector2 = o + Vector2(e[1], e[2]); var vis := scene.view.grow(20.0).has_point(q); if not vis: continue
		var v: float = e[3] * (1.0 if p == my else 0.45)
		match e[0]:
			"splash": scene.puff(q, 14, [Color.WHITE, Color("8fd8ff"), Color("4aa3e0")], 46.0, 110.0)
			"burn": scene.puff(q, 14, [Color("ffd23f"), Color("ff6a1f"), Color("565f78")], 34.0, 100.0)
			"fall": scene.puff(q, 6, [Color("9b5de5"), Color("57e6ff")], 20.0, 50.0)
			"bump": scene.hits[Vector2i(roundi((q.x - 8.0) / 16.0) * 16 + 8, roundi((q.y - 8.0) / 16.0) * 16 + 8)] = clock; scene.puff(q, 5, [Color("ffd23f"), Color.WHITE], 50.0, 40.0)
			"tock", "bonk": if v > 0.2: scene.puff(q, 2 + int(v * 3.0), [Color.WHITE], 30.0, 30.0)
			"land", "drop": scene.puff(q, 3, [Color("cdeeb0")], 24.0, 16.0)
			"boost", "jump", "loop", "cannon": scene.puff(q, 6, [Color("ffd23f"), Color.WHITE], 40.0, 40.0)
			"boing", "gey", "pipe", "portal", "out_portal": scene.puff(q, 6, [Color.WHITE, Color("ff7ae0")], 40.0, 50.0)
		if not e[0].begins_with("out_"): _sound_of(p, e[0], Vector2(e[1], e[2]), clampf(v, 0.15, 1.0))
func _sound_of(p: Golfer, what: String, at: Vector2, v: float) -> void: ## each park is built of something else, and so is what the ball lands on
	var hh := world.holes[p.hole]; var mine := p == my
	match what:
		"tock": sfx.knock("wall%d" % hh.course, clampf(v * 1.1, 0.15, 1.0), 1.0, 4.0 if mine and v > 0.6 else 0.0, 0.08)
		"land": var s := hh.at(at.x, at.y); sfx.knock("sand" if s == Hole.SAND else ("wall2" if s == Hole.PLANK else "turf"), v)
		"cup": sfx.knock("cupin", v, 1.0, 9.0 if mine else 0.0, 0.5); sfx.play(what, v)
		"lip": sfx.knock(what, v, 1.0, 5.0 if mine else 0.0)
		_:
			sfx.play(what, v); if mine and what in ["splash", "burn", "fall", "out", "cannon"]: sfx.duck(7.0, 0.3)
func rested(p: Golfer) -> void: if p == my: _send_rest("rest")
func lost_ball(p: Golfer) -> void:
	scene.word(p.at() - Vector2(0, 8), "+1", Color("ff8a7a")); p.walker.feel("!", 0.8)
	if p == my: Input.vibrate_handheld(60)
func revived(p: Golfer) -> void: if p == my: _send_rest("rest"); armed = true
func swung(p: Golfer) -> void:
	if scene.view.grow(20.0).has_point(p.at()) and not round.turbo: sfx.knock("putt", 0.35)
	p.walker.back = -0.4; p.swing_t = 0.5
func gave_up(p: Golfer) -> void:
	if p != my: return
	_send_rest("ten"); ui.toast = ["Ten is plenty!", 2.0, "On to the next hole"]
	if mode != "walk": _to_walk()
func cupped(p: Golfer) -> void:
	var s := Words.result(p.strokes, round.par); p.walker.feel("\u2665" if p.strokes <= round.par else "!", 1.4)
	if p != my:
		if scene.view.has_point(p.at()): scene.word(p.at() - Vector2(0, 20), "%s: %d" % [p.name, p.strokes])
		return
	_send_rest("cup"); Save.d.holes += 1; var h := round.hole; var hk := str(h); if not Save.d.low.has(hk) or p.strokes < int(Save.d.low[hk]): Save.d.low[hk] = p.strokes
	var pay := 12 if p.strokes == 1 else maxi(1, 5 - (p.strokes - round.par) * 2)
	if p.strokes == 1: Save.d.aces += 1
	Save.d.tickets += pay; Save.store(); Input.vibrate_handheld(40); banner = [s, clock, Color("ffd23f") if p.strokes == 1 else Color.WHITE, "+%d tickets" % pay]; sfx.play("ace" if p.strokes == 1 else ("get" if p.strokes <= round.par else "sel"))
	var q := my.at(); scene.puff(q, 40 if p.strokes == 1 else 16, [Color("e2443b"), Color("ffd23f"), Color("4aa3e0"), Color("5cc45a"), Color("ff8ac0")], 90.0, 150.0, 3.0, 1.3); celebrating = true; await get_tree().create_timer(1.5).timeout; celebrating = false
	if mode != "walk" and round and my.fin: _to_walk()
var banner: Array = []
func show_card(r: Round) -> void:
	locked += 1; if mode != "walk": _to_walk()
	if r.kind == "round" or r.kind == "online":
		var c := Panel_.Card.new(); c.pars = r.pars; c.names = r.order.map(func(h): return h + 1); c.title = world.courses[r.course].name; c.last = r.i == r.order.size() - 1; for p in r.players: c.rows.append([p.name.trim_prefix("The "), Scene.COLS[p.tag % 4].darkened(0.25), p.scores, r.total(p)])
		if r.kind == "online": c.wait = 8.0; c.least = 3.0
		if sfx.song != "card" and c.last: sfx.music("card")
		await ui.push(c)
	locked -= 1
	if round != r: return
	if r.i + 1 < r.order.size():
		if r.kind != "online": r.begin(r.i + 1)
		elif net.host: net.send({"k": "hole", "i": r.i + 1}); r.begin(r.i + 1)
		else: r.state = "hold"
	else: finish_round(r)
func finish_round(r: Round) -> void:
	round = null; locked += 1; for p in r.players: p.drop(); if p.tier >= 0 and p.walker.data.get("k", "") == "": p.walker.poof = 0.35
	mode = "walk"; me.free_pos = null; me.pose = -1; var mine := r.total(my); var others := r.players.filter(func(p): return p != my and not p.away); var best := 999
	for p in others: best = mini(best, r.total(p))
	if r.kind == "solo":
		var n: int = my.scores[0]; await ui.say("%s in %d. Par is %d.|%s" % [world.holes[r.course * 18 + r.order[0]].name, n, r.pars[0], "Your best here is %d." % int(Save.d.low.get(str(r.course * 18 + r.order[0]), n)) if n < 10 else "Read the sign to try it again!"])
	elif r.kind == "duel": await _duel_over(r, mine, best)
	else: await _round_over(r, mine, best, others)
	locked -= 1; _tune(); Save.store()
func _round_over(r: Round, mine: int, best: int, others: Array) -> void:
	var par: int = r.pars.reduce(func(a, b): return a + b, 0); var k := "%d-%d" % [r.course, r.order.size()]; var record: bool = not Save.d.best.has(k) or mine < int(Save.d.best[k]); if record: Save.d.best[k] = mine
	var rel := mine - par; var how := "level par" if rel == 0 else ("%d under par" % -rel if rel < 0 else "%d over par" % rel); var size: float = r.order.size() / 9.0
	if others.is_empty(): sfx.play("win"); await ui.say("Round finished in %d, %s.%s" % [mine, how, " A new personal best!" if record else ""]); await _pay(int(20 * size) + maxi(0, -rel) * 5)
	elif mine < best:
		sfx.play("win"); await ui.say("You win! %d shots, %s." % [mine, how]); Save.d.wins += 1; var top := 0; for p in others: top = maxi(top, p.tier)
		if r.kind == "online": await _pay(int(60 * size))
		else:
			await ui.say(Words.RIVAL_WIN[top], Brain.TIERS[top].name); await _pay(int([40, 80, 140, 220][top] * size))
			if r.order.size() >= 9 and int(Save.d.stars[r.course]) < top + 1:
				var first: bool = int(Save.d.stars[r.course]) == 0; Save.d.stars[r.course] = top + 1; sfx.play("badge"); await ui.say("%s %s badge%s" % ["You earned the" if first else "You polished your", world.courses[r.course].name, "!" if first else " to %d stars!" % (top + 1)])
				if Save.d.stars.all(func(s): return int(s) > 0) and Save.gain("balls", 23): sfx.play("get"); await ui.say("All five badges! A Rainbow ball rolls up to your feet and refuses to leave.")
	elif mine == best: sfx.play("get"); await ui.say("A tie at %d shots! Shake hands." % mine); await _pay(int(30 * size))
	else:
		sfx.play("lose"); var w: Golfer = null; for p in others: if r.total(p) == best: w = p
		await ui.say("%s wins with %d. You had %d." % [w.name, best, mine]); if w.tier >= 0: await ui.say(Words.RIVAL_LOSE[w.tier], w.name)
		await _pay(int(10 * size))
func _pay(n: int) -> void: Save.d.tickets += n; Save.store(); sfx.play("coin"); await ui.say("You got %d tickets. You have %d." % [n, int(Save.d.tickets)])
func _duel_over(r: Round, mine: int, best: int) -> void:
	var w: Walker = r.npc; var d: Dictionary = w.data; var hn: String = world.holes[r.course * 18 + r.order[0]].name
	if mine < best:
		sfx.play("win"); await ui.say(Words.WON[d.i % 4], d.who); var again: bool = d.i in Save.d.beat; if not again: Save.d.beat.append(d.i); Save.d.wins += 1
		await _pay(10 if again else 40 + d.t * 25)
		if not again and Save.d.beat.size() % 10 == 0: Save.d.tickets += 200; sfx.play("badge"); await ui.say("That makes %d golfers beaten! Sports World sends you 200 bonus tickets." % Save.d.beat.size())
	elif mine == best: await ui.say(Words.TIED[0], d.who); await _pay(10)
	else: sfx.play("lose"); await ui.say(Words.LOST[d.i % 3], d.who)
	w.tier_done = true; w.route = []; world.taken.erase(w.tile); w.put(Vector2i(d.x, d.y), d.d); world.taken[w.tile] = w

# ---- starting things
func start_round(c: int, od: Array, rivals: Array, kd := "round") -> void:
	stop_round(); games.stop(); my.name = Save.d.name; my.look = Save.d.look; var ps: Array[Golfer] = [my]; var n := 0; var h := world.holes[c * 18 + int(od[0])]; var tee := Vector2(world.pos[c * 18 + int(od[0])]) * 16.0 + h.tee
	for t in rivals: var w := Walker.new(Look.clean(Look.RIVALS[t]), Brain.TIERS[t].name); w.put(world.near_tile(tee + Vector2(-24 + n * 24, 34))); w.poof = 0.35; var p := Golfer.new(world, "cpu%d" % t, Brain.TIERS[t].name, w.look, w); p.tier = t; ps.append(p); n += 1
	round = Round.new(self, kd, c, od, ps); await _go_there(tee); round.begin(0)
func _go_there(tee: Vector2) -> void: ## a taxi to the first tee
	if room_name != "" or me.pos.distance_to(tee) > 200.0: locked += 1; sfx.play("whoosh"); await ui.wipe(false); room_name = ""; me.ride = ""; me.riding = false; me.put(world.near_tile(tee + Vector2(0, 30)), 0); cam = me.pos; region = world.region(me.tile.x, me.tile.y); _tune(); _tell_step(); await ui.wipe(true); locked -= 1
func stop_round() -> void:
	if round == null: return
	for p in round.players: p.drop()
	round = null; mode = "walk"; me.free_pos = null; me.pose = -1; _tune()
func pick_round(c := -1) -> void: ## the questions before a round
	if net.on and not net.host: await ui.say("Only the player who opened the room can start a round."); return
	if c < 0:
		var cs: Array = []; for i in 5: cs.append([world.courses[i].name, "\u2605".repeat(int(Save.d.stars[i]))])
		c = await ui.menu(cs, {"title": "WHICH COURSE?", "side": "mid", "note": func(i): return "%s. %s" % [world.courses[i].level, world.courses[i].blurb]}); if c < 0: return
	var L := [["Quick 3", _best(c, 3)], ["Front 9", _best(c, 9)], ["Back 9", ""], ["Full 18", _best(c, 18)]]; var l := await ui.menu(L, {"title": "HOW LONG?", "side": "mid"}); if l < 0: return
	var od: Array = range(18); if l == 1: od = range(9)
	elif l == 2: od = range(9, 18)
	elif l == 0: var a := randi() % 6; od = [a, a + 6, a + 12]
	if net.on: var ids: Array = net.ids.duplicate(); net.send({"k": "start", "c": c, "o": od, "ids": ids}); start_online(c, od, ids); return
	var R: Array = Brain.TIERS.map(func(t): return [t.name, t.tag]); R.append(["Three of them", "Party"]); R.append(["Just me", "Calm"])
	var v := await ui.menu(R, {"title": "AGAINST?", "side": "mid", "note": func(i): return Brain.TIERS[i].blurb if i < 4 else ("Dents, The Duchess and Cupzilla at once." if i == 4 else "You against par.")}); if v < 0: return
	start_round(c, od, [v] if v < 4 else ([1, 2, 3] if v == 4 else []))
func _best(c: int, n: int) -> String: var k := "%d-%d" % [c, n]; return "Best %d" % int(Save.d.best[k]) if Save.d.best.has(k) else ""

# ---- talking
func talk(w: Walker) -> void:
	locked += 1; var d: Dictionary = w.data; sfx.play("sel"); if d.k != "home" or true: w.dir = posmod(me.dir + 2, 4)
	match d.k:
		"talk", "town": var L: Array = Words.TALK[d.c + 1 if d.k == "talk" else 0]; await ui.say(L[(d.i + int(d.get("said", 0))) % L.size()], d.who); d.said = int(d.get("said", 0)) + 1
		"duel": await _dare(w, false)
		"home": await ui.say(Words.HOMES[d.n], d.who)
		"prof": await _olive(d)
		"shop": await _shop(d)
		"link": await ui.say("Link Club! Play with friends on other phones.|You can ride in each other's carts, too. Just walk up to one and hop in!", d.who); locked -= 1; await online_menu(); locked += 1
		"coach": locked -= 1; await games.coach(d); locked += 1
		"ace": locked -= 1; await games.ace(w); locked += 1
		"starter": await ui.say(Words.COURSE_WELCOME[d.c], d.who); var a := await ui.ask("Would you like to play a round?", ["PLAY", "NOT NOW"], d.who); if a == 0: locked -= 1; await pick_round(d.c); locked += 1
		"rival":
			await ui.say(Words.RIVAL_HI[d.t], d.who); if net.on: await ui.say("You are in a room with friends. Another time!", d.who); locked -= 1; return
			var a := await ui.ask("Play me here?", ["QUICK 3", "FRONT 9", "FULL 18", "NO"], d.who); if a >= 0 and a < 3: var s := randi() % 6; start_round(d.c, [[s, s + 6, s + 12], range(9), range(18)][a], [d.t])
	locked -= 1
func _olive(d: Dictionary) -> void:
	var a := await ui.ask("Hello %s! What would you like to know?" % Save.d.name, ["PUTTING", "THE CART", "THE PLACE", "BADGES", "BYE"], d.who)
	match a:
		0: await ui.say("Walk up to your ball and you take your stance.|Pull back anywhere on the screen, like a slingshot, and let go.|Hold a finger still to peek at the cup. Ten shots is the most a hole can cost you.", d.who)
		1: await ui.say("Tap the round button to hop in your cart, and again to hop out.|Slide your thumb the way you want to go. It speeds up as you drive. Drive up a ramp for a big jump!|A cart can't squeeze between trees. You can, so hop out and walk.", d.who)
		2: await ui.say("Five golf courses of eighteen holes. Tennis and pickleball up north, volleyball by the sea, basketball over west, and bowling here in town.|Read the sign by any tee to try that hole, or step onto a court to play there. Open the map for a free taxi.|Search the rough for wild balls, and look for parcels off the path. Some are hidden in the trees.", d.who)
		3: await ui.say("Beat a rival over nine holes or more to win that course's badge. Beat one at a sport for its medal.|Tougher rivals make it shinier: up to four stars each.", d.who)
func _shop(d: Dictionary) -> void:
	await ui.say("Pro Shop! Hats, paint and the finest golf balls.", d.who)
	while true:
		var stock: Array = []; for i in [3, 4, 5, 8, 7, 6]: stock.append(["hats", i, Look.HATN[i], [0, 0, 0, 120, 160, 200, 900, 480, 260][i]])
		for i in range(3, 8): stock.append(["paints", i, Look.PAINTN[i] + " paint", 90 + i * 15])
		stock.append(["balls", 3, "Eight Ball", 150]); stock = stock.filter(func(s): return not Save.has(s[0], s[1]))
		if stock.is_empty(): await ui.say("You bought everything! I might retire.", d.who); return
		var i := await ui.menu(stock.map(func(s): return [s[2], str(s[3]), int(Save.d.tickets) < s[3]]), {"title": "%d TICKETS" % int(Save.d.tickets), "side": "mid", "wide": 170.0}); if i < 0: await ui.say("Come back with more tickets!", d.who); return
		var s: Array = stock[i]; Save.d.tickets -= s[3]; Save.gain(s[0], s[1]); sfx.play("coin"); if s[0] != "balls": Save.d.look["hat" if s[0] == "hats" else "paint"] = s[1]
		else: Save.d.look.ball = s[1]
		_dress(); await ui.say("%s! It suits you." % s[2], d.who)
func _dress() -> void: me.look = Save.d.look; my.look = Save.d.look; me.name = Save.d.name; my.name = Save.d.name; Save.store(); _tell_me()
func _dare(w: Walker, came: bool) -> void:
	var d: Dictionary = w.data; var h: int = d.c * 18 + d.h; var hn: String = world.holes[h].name
	if net.on or round != null or game != null: await ui.say("Finish your game first, then come and see me!", d.who); return
	if d.i in Save.d.beat and not came: await ui.say(Words.AFTER[d.i % 2] % hn, d.who)
	var a := await ui.ask(Words.DARE[d.i % 6] % hn if not d.i in Save.d.beat else "One more go?", ["YES", "NO"], d.who); w.asked = true
	if a != 0: await ui.say("Suit yourself!", d.who); return
	sfx.music("duel"); ui.flash = 1.0; await get_tree().create_timer(0.12).timeout; ui.flash = 1.0; await ui.wipe(false); var ps: Array[Golfer] = [my]; world.taken.erase(w.tile); w.route = []; var tee := Vector2(world.pos[h]) * 16.0 + world.holes[h].tee
	me.riding = false; me.put(world.near_tile(tee + Vector2(-8, 30)), 0); w.put(world.near_tile(tee + Vector2(14, 34), me.tile), 0); cam = me.pos; var p := Golfer.new(world, "cpu", d.who.get_slice(" ", d.who.get_slice_count(" ") - 1), w.look, w); p.tier = d.t; ps.append(p); round = Round.new(self, "duel", d.c, [d.h], ps); round.npc = w; await ui.wipe(true); round.begin(0)
func _spotted() -> void: ## did a golfer see you walk past?
	for w: Walker in npcs:
		var d: Dictionary = w.data; if d.k != "duel" or w.asked or d.i in Save.d.beat or me.busy: continue
		var v := me.tile - w.tile; var u := Vector2i(Hole.DX[w.dir], Hole.DY[w.dir]); var n := v.x * u.x + v.y * u.y
		if n < 1 or n > mini(5, d.s + 1) or v != u * n: continue
		var clear := true; for i in range(1, n): if not world.stand(w.tile.x + u.x * i, w.tile.y + u.y * i): clear = false
		if not clear: continue
		locked += 1; me.route = []; me.vel = Vector2.ZERO; me.rush = 0.0; w.feel("!", 1.0); sfx.play("alert"); await get_tree().create_timer(0.8).timeout; world.taken.erase(w.tile)
		if n > 1: w.route = [[Vector2(w.tile + u * (n - 1)) * 16.0, 0.0]]
		while not w.route.is_empty(): await get_tree().process_frame
		world.taken[w.tile] = w; me.dir = posmod(w.dir + 2, 4); await _dare(w, true); locked -= 1; return
func _npc(w: Walker, dt: float) -> void:
	if round and round.npc == w: return
	w.update(dt, world); w.think -= dt
	if w.think <= 0.0 and not w.busy and not ui.busy(): w.think = randf_range(2.0, 6.0); if w.data.k == "town" or w.data.k == "talk": w.dir = randi() % 4
func _sign(h: int) -> void:
	locked += 1; sfx.play("sel"); var hh := world.holes[h]; var low := " Your best: %d." % int(Save.d.low[str(h)]) if Save.d.low.has(str(h)) else ""; await ui.say("Hole %d: %s. Par %d.%s" % [hh.index + 1, hh.name, pars[h], low])
	if net.on or (round and round.kind != "solo"): locked -= 1; return
	var a := await ui.ask("Drop a ball and try it?", ["YES", "NO"]); locks_off(); if a == 0: start_round(hh.course, [hh.index], [], "solo")
func locks_off() -> void: locked -= 1
func _open_gift(t: Vector2i) -> void:
	locked += 1; var i: int = gifts[t]; gifts.erase(t); world.taken.erase(t); Save.d.gifts.append(i); sfx.play("get"); scene.puff(Vector2(t) * 16.0 + Vector2(8, 8), 24, [Color("e2443b"), Color("ffd23f"), Color.WHITE], 70.0, 120.0, 3.0, 1.0); var n: int = [20, 30, 25, 50, 20, 35, 80][i % 7]; Save.d.tickets += n; Save.store(); await ui.say("You opened a parcel! %d tickets inside. That is %d of 100." % [n, Save.d.gifts.size()])
	if Save.d.gifts.size() in [10, 25, 50, 75, 100]: var b: int = {10: 100, 25: 250, 50: 500, 75: 750, 100: 2000}[Save.d.gifts.size()]; Save.d.tickets += b; sfx.play("badge"); await ui.say("Parcel hunter bonus! %d more tickets." % b)
	locks_off()
func _wild(r: int) -> void:
	locked += 1; me.route = []; calm = 14; Save.d.met += 1; var L: Array = Words.WILD[r]; var b: int = L[randi() % L.size()]; var fresh := L.filter(func(x): return not x in Save.d.balls); if not fresh.is_empty() and randf() < 0.6: b = fresh[randi() % fresh.size()]
	if randf() < 0.05: b = 21
	if randf() < 0.02: b = 22
	sfx.music("duel"); for i in 3: ui.flash = 0.9; sfx.play("alert", 0.5); await get_tree().create_timer(0.16).timeout
	await ui.wipe(false, Vector2(-1, -1), 0.35); var w := Panel_.Wild.new(); w.kind = b; w.region = maxi(1, r); w.back = Look.people(me.look); var rare := b >= 21 or b in [15, 19, 11, 8]; w.size = 0.15 if rare else 0.22; w.speed = 1.25 if rare else 0.95; ui.iris = -1.0; ui.flash = 1.0; var got = await ui.push(w); ui.flash = 1.0
	if got:
		if Save.gain("balls", b): await ui.say("%s was added to your ball bag. %d of 24." % [Look.BALLN[b], Save.d.balls.size()])
		else: Save.d.tickets += 15; Save.store(); await ui.say("You already have one, so you traded it for 15 tickets.")
	locked -= 1; _tune()
func _records() -> void:
	locked += 1; var s := "GOLF RECORDS"; for c in 5: s += "|%s: 9 holes %s, 18 holes %s." % [world.courses[c].name, _best(c, 9) if _best(c, 9) != "" else "not yet played", _best(c, 18) if _best(c, 18) != "" else "not yet played"]
	await ui.say(s); locks_off()

# ---- doors
func enter(n: String) -> void:
	if n == "" or locked > 0: return
	if round and round.kind != "solo": ui.toast = ["Finish your round first!", 1.6, ""]; return
	stop_round(); locked += 1; me.route = []; sfx.play("door"); home_tile = me.tile; await ui.wipe(false); var r: Dictionary = world.info.rooms[n]; room_name = n; me.riding = false; me.put(Vector2i(int(r.mat[0]), int(r.mat[1]) - 1), 0); cam = me.pos; _tune(); await ui.wipe(true); locked -= 1; _tell_step()
func leave_room() -> void: locked += 1; sfx.play("door"); await ui.wipe(false); room_name = ""; me.put(home_tile if home_tile != Vector2i.ZERO else Vector2i(int(world.info.town[0]), int(world.info.town[1]) + 5), 2); cam = me.pos; region = -1; _tune(); await ui.wipe(true); locked -= 1; _tell_step()

# ---- menus
func start_game() -> void:
	if locked > 0: return
	locked += 1; sfx.play("get"); await ui.wipe(false); mode = "walk"; cam = me.pos; region = world.region(me.tile.x, me.tile.y); _tune(); await ui.wipe(true)
	if Save.d.name == "": await _hello()
	locked -= 1; _dress()
	if link_room.length() == 4: var c := link_room; link_room = ""; await _join(c)
func _hello() -> void:
	await ui.say("Hello there! Welcome to Sports World.|My name is Olive. I keep the greens green and the nets up.|You look about the size of a golf ball. Good. So is everyone here!", "Olive")
	var n := ""; while n == "": n = await ui.letters("YOUR NAME?", 8)
	Save.d.name = n; await ui.say("%s! A name made for scoreboards. Now, how do you look today?" % n, "Olive"); Save.d.look = Look.clean(await ui.push(More.Mirror.new(Save.d.look))); _dress(); await ui.say("Splendid!|Slide your thumb anywhere to walk, any way you like. Tap people and things to use them.|The round button is your cart. The three lines at the top start a game: golf, tennis, pickleball, volleyball, HORSE or bowling.|The map next to them calls a taxi to any of it. Off you go, %s!" % n, "Olive")
func open_menu() -> void:
	locked += 1; sfx.play("sel"); var on := net.on; var in_r := round != null or game != null; var I := ["PLAY", "MAP", "BALLS", "CARD", "LOOKS", "ONLINE", "OPTIONS"]; if in_r: I[0] = "QUIT GAME"
	var n := ["Golf, tennis, pickleball, volleyball, HORSE or bowling.", "Look around and call a taxi.", "Your golf ball collection.", "Your player card, badges and medals.", "Change your clothes and cart.", "Room %s, %d here." % [net.room, net.ids.size()] if on else "Play with friends on other phones.", "Sound and saving."]; if in_r: n[0] = "Leave this game. The score is lost."
	var i := await ui.menu(I, {"title": "MENU", "side": "mid", "wide": 130.0, "note": func(x): return n[x]}); locked -= 1
	match i:
		0:
			if in_r:
				if await ui.ask("Quit this game?", ["NO", "YES"]) == 1: _quit_round()
			else: games.pick()
		1: open_map()
		2: await ui.push(More.Dex.new()); _dress()
		3: await ui.push(More.Me.new())
		4: Save.d.look = Look.clean(await ui.push(More.Mirror.new(Save.d.look))); _dress()
		5: online_menu()
		6: options()
func _quit_round() -> void: net.send({"k": "quit"}); stop_round(); games.stop()
func options() -> void:
	var at := 0; var full := "Hide the browser bars, or bring them back."
	if OS.has_feature("web") and str(JavaScriptBridge.eval("canfull()?1:0", true)) != "1": full = "On an iPhone: Share, then Add to Home Screen, and open it from there."
	while true:
		var i := await ui.menu([["Music", str(int(Save.d.music))], ["Sounds", str(int(Save.d.sound))], ["My name", Save.d.name], "Start over", "Fill the screen", "Done"], {"title": "OPTIONS", "side": "mid", "wide": 150.0, "at": at, "note": func(x): return ["Tap for louder. After 10 it goes back to 0.", "Tap for louder. After 10 it goes back to 0.", "Change your name.", "Erase everything on this phone.", full, ""][x]}); at = maxi(0, i)
		match i:
			0: Save.d.music = (int(Save.d.music) + 1) % 11
			1: Save.d.sound = (int(Save.d.sound) + 1) % 11; sfx.play("coin")
			2: var n := await ui.letters("YOUR NAME?", 8, Save.d.name); if n != "": Save.d.name = n; _dress()
			3: var a := await ui.ask("Erase your player, balls and badges for good?", ["KEEP", "ERASE"]); if a == 1: var id: String = Save.d.id; Save.d = Save.fresh(); Save.d.id = id; Save.store(); get_tree().reload_current_scene(); return
			4: if OS.has_feature("web"): JavaScriptBridge.eval("canfull()&&full(!isfull())", true)
			_: Save.store(); return
func open_map() -> void:
	locked += 1; sfx.play("sel"); var p := Panel_.Park.new(); var o := me.tile if room_name == "" else home_tile; var K := Panel_.Park.K; p.me = Vector2(o) * K; var stops: Array = [[Words.REGION[0], Vector2i(int(world.info.town[0]), int(world.info.town[1]) + 5), "Shop, Clubhouse and Link Club"]]
	for i in 5: stops.append([world.courses[i].name, Vector2i(int(world.info.huts[i][0]), int(world.info.huts[i][1])), "Golf. %s" % world.courses[i].level])
	for i in 4: stops.append([["Racket Gardens", "Sunny Sands", "Hoop Street", "Thunder Lanes"][i], Vector2i(int(world.info.hubs[i][0]), int(world.info.hubs[i][1])), ["Tennis and pickleball", "Beach volleyball", "Basketball: HORSE", "Bowling"][i]])
	for s in stops: p.spots.append([s[0], Vector2(s[1]) * K, s[2] + ". Tap again for a taxi"])
	if round and my.ball: p.dots.append([my.at() / 16.0 * K, Color("ffd23f")])
	for id in peers: p.dots.append([Vector2(peers[id].walker.tile) * K, Color("4aa3e0")])
	var i := int(await ui.push(p)); locked -= 1; if i < 0: return
	if round and round.kind != "solo" or game: ui.toast = ["No taxis during a game", 1.6, "Use the To my ball button" if round else ""]; return
	stop_round(); locked += 1; var t: Vector2i = stops[i][1]; sfx.play("whoosh"); await ui.wipe(false); room_name = ""; me.ride = ""; me.put(world.near_tile(Vector2(t) * 16.0 + Vector2(8, 8)), 2); cam = me.pos; region = -1; _tune(); await ui.wipe(true); sfx.play("horn", 0.6); locked -= 1; _tell_step()

# ---- online
func online_menu() -> void:
	if net.on:
		var names := ", ".join(net.ids.map(func(i): return "You" if i == net.me else str(peers[i].name) if peers.has(i) else "...")); var I := [["Start a game", "", not net.host], "Send the invite", "Leave the room", "Back"]; var i := await ui.menu(I, {"title": "ROOM %s" % net.room, "side": "mid", "note": func(_x): return "Here: %s" % names})
		match i:
			0: games.pick()
			1: _share()
			2: _hang_up()
		return
	var i := await ui.menu(["Open a room", "Join a room", "Back"], {"title": "LINK CLUB", "side": "mid", "note": func(x): return ["You get a four-letter code to give your friends.", "Type the code a friend gave you.", ""][x]})
	if i == 0:
		stop_round(); games.stop(); var c := ""
		for k in 4: c += "ABCDEFGHJKLMNPQRSTUVWXYZ"[randi() % 24]
		status = "make"; net.open(c, true, Save.d.id + str(randi() % 90 + 10)); await _wait_net()
		if net.on: await ui.say("Your room is %s. Up to four can play.|Tell your friends the code, or send them the invite from the ONLINE menu." % net.room); _share()
	elif i == 1:
		var c := await ui.letters("ROOM CODE?", 4, "", true)
		if c.length() == 4: await _join(c)
func _join(c: String) -> void: stop_round(); games.stop(); status = "join"; net.open(c, false, Save.d.id + str(randi() % 90 + 10)); await _wait_net(); if net.on: sfx.play("get"); ui.toast = ["Room %s" % c, 2.5, "Tap yourself to say hello!"]
var net_why := ""
func _wait_net() -> void:
	net_why = ""; locked += 1; var t := 0.0; ui.toast = ["Connecting...", 9.0, ""]
	while not net.on and net_why == "" and t < 9.0: t += get_process_delta_time(); await get_tree().process_frame
	ui.toast = []; locked -= 1; if net.on: return
	net.close(); await ui.say({"missing": "There is no room with that code. Check it with your friend.", "full": "That room is full. Four is the most.", "taken": "That code was just taken. Try again.", "busy": "The Link Club is packed. Try again in a minute."}.get(net_why, "Can't reach the Link Club right now. Check your connection."))
func _share() -> void:
	if not OS.has_feature("web"): return
	var how := str(JavaScriptBridge.eval("invite('%s')" % net.room, true))
	if how == "copied": ui.toast = ["Invite link copied", 2.5, "Paste it to a friend"]
	elif how == "": ui.toast = ["Room %s" % net.room, 4.0, "Tell your friend this code"]
func _hang_up() -> void:
	stop_round(); games.stop(); net.close()
	for id in peers.keys(): _left(id)
	ui.toast = ["You left the room", 2.0, ""]
func _opened() -> void: entered = Walker.now(); _tell_me(); _tell_step()
func _failed(why: String) -> void:
	net_why = why if why != "" else "off"
	for id in peers.keys(): _left(id)
	if round and round.kind == "online" or game and game.online: stop_round(); games.stop(); ui.toast = ["Connection lost", 3.0, "The game has ended"]
var entered := 0.0 ## when we came into the room
func _came(id: String) -> void: ## somebody new, or somebody whose line was gone: they may still be in a match that is over for us
	_joined(id)
	if Walker.now() - entered > 2.0 and not (game and game.online and game.by_id(id)): net.send({"k": "free"}, id)
func _joined(id: String) -> void:
	if not peers.has(id): var w := Walker.new(Look.make(), "..."); w.put(me.tile + Vector2i(0, 1)); w.hidden = true; w.surefoot = true; peers[id] = {"walker": w, "name": "..."}
	_tell_me(id); _tell_step(); if game and game.online: game.back(id)
	if round and round.kind == "online" and net.host and _golfer(id) == null: net.send({"k": "wait", "i": round.i + 1, "o": round.order.size()}, id)
	if round and round.kind == "online" and net.host: var p := _golfer(id); if p: p.away = false; net.send({"k": "start", "c": round.course, "o": round.order, "ids": round.players.map(func(q): return net.me if q == my else q.id), "i": round.i, "s": round.players.map(func(q): return q.scores), "lim": round.limit}, id)
func _left(id: String) -> void:
	if not peers.has(id): return
	var p := _golfer(id); if p: round.left_out(p)
	if game and game.online: game.gone(id)
	ui.toast = ["%s left" % peers[id].name, 2.0, ""]; peers.erase(id)
	if round and round.kind == "online" and net.host and round.state == "hold" and round.i >= 0 and round.i + 1 < round.order.size(): net.send({"k": "hole", "i": round.i + 1}); round.begin(round.i + 1) ## the leader left between holes: you lead now
func _golfer(id: String) -> Golfer:
	if round: for p in round.players: if p.id == id: return p
	return null
func start_online(c: int, od: Array, ids: Array, at := 0, scores: Array = []) -> void:
	stop_round(); games.stop(); ui.clear(); my.name = Save.d.name; my.look = Save.d.look; my.id = net.me; my.away = false; var ps: Array[Golfer] = []
	for i in ids:
		if i == net.me: ps.append(my); continue
		if not peers.has(i): _joined(i)
		var q: Dictionary = peers[i]; var p := Golfer.new(world, i, q.name, q.walker.look, q.walker); p.remote = true; p.away = not i in net.ids; ps.append(p)
	if not my in ps: return
	var r := Round.new(self, "online", c, od, ps); round = r; for n in mini(ps.size(), scores.size()): if scores[n] is Array: ps[n].scores = scores[n].slice(0, at).map(func(v): return int(v))
	var h := c * 18 + int(od[at]); r.state = "hold"; await _go_there(Vector2(world.pos[h]) * 16.0 + world.holes[h].tee); if round == r and r.i < 0: r.begin(at)
func _tell_me(to := "") -> void: net.send({"k": "me", "n": Save.d.name, "l": Save.d.look}, to)
func _tell_step() -> void: ## where I am and which way I face, about ten times a second while moving
	if not net.on: return
	var q := Vector2(me.spin_to) * 16.0 if me.spin > 0.0 and me.spin_up else (me.to if me.p < 1.0 else me.at); var m := {"k": "s", "u": snappedf(Walker.now(), 0.001), "x": snappedf(q.x, 0.1), "y": snappedf(q.y, 0.1), "d": snappedf(wrapf(me.head, -PI, PI), 0.01), "r": 1 if me.riding else 0, "z": 1 if me.spin > 0.0 else 0}
	if me.ride != "": m.c = me.ride; m.ct = me.since
	net.send(m)
func _flew(q: Vector2, h: float, secs: float) -> void: if net.on: net.send({"k": "j", "u": snappedf(Walker.now(), 0.001), "x": snappedf(q.x, 0.1), "y": snappedf(q.y, 0.1), "fx": snappedf(me.from.x, 0.1), "fy": snappedf(me.from.y, 0.1), "d": snappedf(wrapf(me.head, -PI, PI), 0.01), "h": h, "s": secs, "g": 1 if me.gone > 0.0 else 0})
func _tell_aim(_now: bool) -> void: if net.on: net.send({"k": "a", "a": snappedf(aim, 0.01), "p": snappedf(power, 0.01)})
func _send_rest(st: String) -> void: if round and round.kind == "online": net.send({"k": "r", "i": round.i, "n": my.strokes, "x": my.ball.x, "y": my.ball.y, "s": st})
static func num(d: Dictionary, k: String, lo: float, hi: float) -> float: var v = d.get(k, 0); return clampf(float(v), lo, hi) if (v is float or v is int) and is_finite(float(v)) else lo
func _message(f: String, d: Dictionary) -> void: ## everything here came from another phone: check it
	if not peers.has(f): return
	var q: Dictionary = peers[f]; var w: Walker = q.walker; var p := _golfer(f)
	if game and str(d.get("k", "")) in ["s", "j", "a"] and game.by_id(f): return ## the match says where they are
	match str(d.get("k", "")):
		"me":
			q.name = str(d.get("n", "?")).strip_edges().left(8); w.name = q.name; w.look = Look.clean(d.get("l")); w.hidden = false
			if p: p.name = q.name; p.look = w.look
			var ath: Athlete = game.by_id(f) if game else null; if ath: ath.name = q.name
			if not q.has("met"): q.met = true; sfx.play("get"); ui.toast = ["%s is here!" % q.name, 2.5, ""]
		"s":
			var c := str(d.get("c", "")).left(16)
			if c != "" and c != f and (c == net.me or peers.has(c)):
				if w.ride != c: _boarded(w, c, num(d, "ct", 0, 1e12))
				return
			var t := _spot(d, "x", "y"); var a := num(d, "d", -7, 7); var r := num(d, "r", 0, 1) > 0.5; if w.riding != r: w.riding = r; w.poof = 0.35
			if w.free_pos != null or w.ride != "": w.free_pos = null; w.pose = -1; w.ride = ""; w.set_down(t)
			var new := not q.has("been"); q.been = true ## until now they were drawn beside you, which is a guess
			if num(d, "z", 0, 1) > 0.5: w.zip(Walker.under(t))
			elif w.spin > 0.0: pass
			elif new or w.last().distance_to(t) > 90.0: w.set_down(t); w.face(a)
			else: w.heard(num(d, "u", 0, 1e12) if d.has("u") else Walker.now(), t, a)
		"j":
			var j := [_spot(d, "x", "y"), num(d, "h", 0, 60), num(d, "s", 0.1, 1.5), num(d, "g", 0, 1) > 0.5]; var out := w.ride != ""; w.ride = ""; w.spin = 0.0
			if d.has("fx") and d.has("u") and not out: w.heard(num(d, "u", 0, 1e12), _spot(d, "fx", "fy"), num(d, "d", -7, 7), j)
			else: w.track = []; w.fly(j[0], j[1], j[2]); w.gone = 0.42 if j[3] else 0.0
		"e": w.feel(str(d.get("e", "!")).left(1), 1.2); if scene.view.has_point(w.pos): sfx.play("horn" if w.riding or w.ride != "" else "blip", 0.6)
		"a": if p and p.ball and not p.moving: w.ride = ""; w.track = []; p.stance(num(d, "a", -20, 20), num(d, "p", 0, 1))
		"h":
			if p and round.state == "play" and int(num(d, "i", 0, 18)) == round.i:
				if p.ball == null: p.place(round.hole, Vector2.ZERO)
				p.ball.put(num(d, "x", 0, 999), num(d, "y", 0, 999)); p.lost = 0.0; var a := num(d, "a", -20, 20); p.stance(a); p.shoot(a, num(d, "p", 0, 1), clampf(num(d, "t", 0, 1e12), clock - 6.0, clock + 1.0)); p.strokes = int(num(d, "n", 1, 10)); swung(p)
		"r": if p and round.i == int(num(d, "i", 0, 18)): p.final = {"n": int(num(d, "n", 0, 10)), "x": num(d, "x", 0, 999), "y": num(d, "y", 0, 999), "s": str(d.get("s", "rest")), "t": clock}
		"start":
			if f == net.ids[0]:
				var c := int(num(d, "c", 0, 4)); var o = d.get("o"); var ids = d.get("ids"); if o is Array and ids is Array and o.size() in range(1, 19) and ids.size() <= 4: start_online(c, o.map(func(v): return clampi(int(v), 0, 17)), ids.map(func(v): return str(v)), clampi(int(num(d, "i", 0, 17)), 0, o.size() - 1), d.get("s", []) if d.get("s") is Array else [])
		"hole":
			if round and round.kind == "online" and f == net.ids[0]:
				var i := int(num(d, "i", 0, 17))
				if i > round.i and i < round.order.size(): ui.clear(); round.begin(i)
		"lim": if round and round.kind == "online" and int(num(d, "i", 0, 18)) == round.i: round.limit = clampf(num(d, "t", 0, 1e12), clock + 5.0, clock + 95.0)
		"quit":
			if p: round.left_out(p)
			if game and game.online: game.gone(f)
		"play":
			var old: bool = d.get("s") is Dictionary and not d.s.is_empty() ## a match that is already going on
			if games.mine(d) or f == net.ids[0] and not old: games.told(d, f)
			elif old and d.get("o") is Dictionary: net.send({"k": "free", "m": int(num(d.o, "id", 0, 1e6))}) ## busy with something else: the computer may have my place
		"g": if game and game.online and int(num(d, "m", 0, 1e6)) == int(game.opt.get("id", 0)): game.message(f, d)
		"free": if game and game.online and (not d.has("m") or int(num(d, "m", 0, 1e6)) == int(game.opt.get("id", 0))):
			if d.has("m") and d.get("s") is Dictionary: game.ending(f, d.s)
			else: game.gone(f)
		"busy": if game == null and round == null: ui.toast = ["They are playing %s" % Words.SPORT[int(num(d, "g", 0, 4))], 5.0, "You can join the next game"]
		"wait": if round == null: ui.toast = ["They are on hole %d of %d" % [int(num(d, "i", 1, 18)), int(num(d, "o", 1, 18))], 5.0, "You can join the next round"]
func _spot(d: Dictionary, x: String, y: String) -> Vector2: return Vector2(num(d, x, 0, world.w * 16 - 16), num(d, y, 0, world.h * 16 - 16))
func _boarded(w: Walker, c: String, t: float) -> void: ## a friend got into somebody's cart, maybe yours
	w.climb(c, t); w.free_pos = null; w.pose = -1; w.feel("\u2665"); if scene.view.has_point(w.pos): sfx.play("hop")
	if c == net.me and me.riding: ui.toast = ["%s hopped in!" % w.name, 2.0, ""]; sfx.play("get", 0.7)
func settle_remote(p: Golfer) -> void:
	if p.final == null or p.moving and clock - p.final.t < 1.6: return
	var f: Dictionary = p.final; p.final = null; p.ball.put(clampf(f.x, 0, 999), clampf(f.y, 0, 999)); p.strokes = maxi(1, f.n)
	if f.s == "cup": p.ball.st = Ball.CUP; round.finish(p, p.strokes); cupped(p)
	elif f.s == "ten": round.finish(p, 10)
func _peer(q: Dictionary, dt: float) -> void:
	var w: Walker = q.walker; w.update(dt, world); if w.back < 0.0: w.back = minf(0.0, w.back + dt * 1.2)
# ---- the picture on top
func hud(u: UI) -> void:
	var a := picture.size
	if mode == "title":
		var k := 5.0 if a.x > 200.0 else 4.0; var y := floorf(a.y * 0.26) + sin(u.t * 1.6) * 3.0; u.rect(Rect2(0, 0, a.x, a.y), Color(0.05, 0.06, 0.16, 0.28)); u.big(Vector2(a.x / 2.0, y), "SPORTS", k, Color("fff8e0"), Color("1c3a6a"), 4); u.big(Vector2(a.x / 2.0, y + k * 9.0), "WORLD", k, Color("ffd23f"), Color("1c3a6a"), 4)
		var L := ["b.tennis", "b.pickle", "b.volley", "b.basket", "b.bowl0"] ## a row of balls, taking turns to hop
		for i in 6: var r: Rect2 = scene.part[L[i - 1]] if i > 0 else Rect2(0, 0, 12, 12); var d := r.size.y; var q := Vector2(floorf(a.x / 2.0) + (i - 2.5) * 21.0, y + k * 9.0 + 26.0 - maxf(0.0, sin(u.t * 3.0 - i * 0.7)) * 9.0); u.draw_texture_rect_region(u.props if i > 0 else u.balls, Rect2((q - Vector2(d, d) * 0.5).round(), Vector2(d, d)), Rect2(r.position + Vector2(int(u.t * 6.0 + i) % 4 * d, 0), Vector2(d, d)))
		if fmod(u.t, 1.0) < 0.62: u.big(Vector2(a.x / 2.0, a.y * 0.76), "TAP TO START" if ctl.thumbs else "PRESS ENTER", 1.0, Color.WHITE)
		u.big(Vector2(a.x / 2.0, a.y - 10.0), "Six sports. One very small you.", 1.0, Color("cfe6ff")); return
	var o := ui.off; var z := o + ui.area.size ## inside the notch and the home bar
	if round and round.i >= 0 and round.state != "over":
		var hh := world.holes[round.hole]; var s := "%d/%d" % [round.i + 1, round.order.size()] if round.order.size() > 1 else "Hole %d" % (hh.index + 1); var ps := round.players; var w := 74.0; var solo := ps.size() == 1; var h := 25.0 if solo else 15.0 + ps.size() * 11.0; var r := Rect2(z.x - w - 4.0, o.y + 4.0, w, h); board = r; u.rect(r, Color(0.08, 0.09, 0.17, 0.78)); u.text(r.position + Vector2(5, 10), s, Color("ffd23f")); var pt := "Par %d" % round.par; u.text(Vector2(r.end.x - 5.0 - u.width(pt), 13), pt, Color("cfd6e6"))
		for i in ps.size():
			var p := ps[i]; var y := r.position.y + 21.0 + i * 11.0; if not solo: u.rect(Rect2(r.position.x + 5.0, y - 6.0, 5, 5), Scene.COLS[p.tag % 4])
			u.text(Vector2(r.position.x + (13.0 if not solo else 5.0), y), u.fit(p.name.trim_prefix("The ") if not solo else "Shots", 44.0), Color.WHITE if p == my else Color("cfd6e6")); var n := str(p.strokes) if not p.away else "-"; u.text(Vector2(r.end.x - 6.0 - u.width(n), y), n, Color("8ff0a0") if p.fin else Color.WHITE)
		if round.limit > 0.0 and not my.fin: var L := maxi(0, int(round.limit - clock)); u.big(Vector2(a.x / 2.0, o.y + 48.0), str(L), 2.0 if L < 11 else 1.0, Color("ff8a7a") if L < 21 else Color.WHITE)
		if my.ball and my.ball.st == Ball.REST and not my.fin and mode == "walk" and not u.busy(): # an arrow at the edge
			var q := my.at() - cam + a * 0.5
			if not Rect2(Vector2.ZERO, a).grow(-6.0).has_point(q): var c := a * 0.5; var v := (q - c).normalized(); var m := minf((c.x - 14.0) / maxf(0.01, absf(v.x)), (c.y - 16.0) / maxf(0.01, absf(v.y))); var e := c + v * (m + sin(u.t * 6.0) * 2.0); var n := Vector2(-v.y, v.x); u.draw_colored_polygon(PackedVector2Array([e + v * 9.0, e + n * 8.0 - v * 5.0, e - n * 8.0 - v * 5.0]), UI.INK); u.draw_colored_polygon(PackedVector2Array([e + v * 6.0, e + n * 5.0 - v * 3.0, e - n * 5.0 - v * 3.0]), Color("ffd23f"))
		if my.fin and round.state == "play" and not celebrating and not solo: u.outlined(Vector2(o.x + 8.0, z.y - 12.0), "Waiting for the others" + ".".repeat(int(u.t * 2.0) % 4))
	if mode == "sport" and game: game.hud(u)
	if mode == "putt" and not u.busy():
		var w := minf(150.0, a.x - 40.0); var r := Rect2(floorf((a.x - w) / 2.0), z.y - 20.0, w, 8); u.rect(r.grow(2), UI.INK); u.rect(r, Color("3a3d56")); var n := int(w / 4.0); for i in n: if float(i) / n < (power if meter >= 0.0 or dragging else 0.0): u.rect(Rect2(r.position + Vector2(i * 4, 0), Vector2(3, 8)), Color("5cc45a").lerp(Color("ffd23f"), minf(1.0, i * 2.0 / n)) if i * 2 < n else Color("ffd23f").lerp(Color("e2443b"), i * 2.0 / n - 1.0))
		for k in 3: u.rect(Rect2(r.position.x + w * (k + 1) / 4.0, r.position.y - 2.0, 1, 12), Color(1, 1, 1, 0.5))
		if shots_seen < 3 and meter < 0.0 and not dragging: u.outlined(Vector2(floorf((a.x - u.width("Pull back and let go")) / 2.0), z.y - 28.0), "Pull back and let go")
	if not banner.is_empty():
		var t := clock - float(banner[1])
		if t > 1.9 or t < 0.0: banner = []
		else:
			var k := 2.0 if t > 0.08 else 3.0
			if u.width(banner[0]) * 2.0 > a.x - 8.0: k = 1.0
			u.big(Vector2(a.x / 2.0, floorf(a.y * 0.3) - minf(t, 0.3) * 20.0), banner[0], k, banner[2] if int(t * 10.0) % 2 == 0 or t > 0.8 else Color("ff8a7a"), UI.INK, 2); u.big(Vector2(a.x / 2.0, floorf(a.y * 0.3) + 10.0), banner[3], 1.0, Color("cdeeb0"))

# ---- an autopilot for tests: --auto=course,first,last,rival[,rival] or "on" from the console
var auto := ""
var speed := 1.0
var auto_t := 0.0
var auto_b: Brain
var auto_n := 0
var auto_quiet := 0.0
func _auto(dt: float) -> void:
	auto_t -= dt; auto_quiet += dt
	if auto_t > 0.0: return
	auto_t = 0.3
	if auto_quiet > 90.0: auto_quiet = 0.0; print("SLOW mode ", mode, " locked ", locked, " ", round.players.map(func(p): return [p.name, p.strokes, p.fin, p.ball.st if p.ball else -1, p.lost, p.walker.tile, p.walker.route.size(), p.walker.busy, p.walker.free_pos, p.at() / 16.0 if p.ball else 0, p.brain != null and p.brain.done, p.waits]) if round else "")
	if mode == "title": start_game(); return
	if ui.busy():
		if ui.stack[-1] is Panel_.Card and not ui.stack[-1].told: ui.stack[-1].told = true; auto_quiet = 0.0; print("CARD ", ui.stack[-1].title, " ", ui.stack[-1].rows.map(func(r): return [r[0], r[2], r[3]]))
		ui.key("A"); return
	if locked > 0: return
	if round == null:
		if auto == "on": return
		if auto_n > 0: print("DONE ", auto, " tickets ", Save.d.tickets, " stars ", Save.d.stars, " mode ", mode); get_tree().quit(); return
		var a := auto.split(","); auto_n = 1; start_round(a[0].to_int(), range(a[1].to_int(), a[2].to_int() + 1), Array(a.slice(3)).map(func(s): return s.to_int())); return
	if my.ball == null or my.fin or my.moving or my.lost > 0.0: auto_b = null; return
	if mode == "watch": return
	if mode == "walk":
		if not me.busy and me.route.is_empty(): to_ball()
		return
	if auto_b == null: auto_b = Brain.new(world.holes[my.hole], world.nav(my.hole), my.ball, clock + 1.5 * speed, Brain.TIERS[2], my.rnd); auto_b.think(0); return
	if clock < auto_b.t: auto_t = 0.0; return
	var h := auto_b.human(); aim = h[0]; power = h[1]; auto_b = null; strike()

# ---- for testing on this computer only: window.pocket("me.tile")
var _js
func perf() -> String: return "%.2f %d %d" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, int(Performance.get_monitor(Performance.TIME_FPS)), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))]
func _dev() -> void:
	if not OS.has_feature("web") or not str(JavaScriptBridge.eval("location.hostname", true)) in ["localhost", "127.0.0.1"]: return
	_js = JavaScriptBridge.create_callback(func(a): var e := Expression.new(); var out := "parse: " + e.get_error_text() if e.parse(str(a[0]), ["S", "V"]) != OK else str(e.execute([Save.d, Vector2i.ZERO], self)); JavaScriptBridge.get_interface("window").pocket_out = out)
	JavaScriptBridge.get_interface("window").pocket_in = _js; JavaScriptBridge.eval("window.pocket=(s)=>{pocket_in(s);return pocket_out}", true)
