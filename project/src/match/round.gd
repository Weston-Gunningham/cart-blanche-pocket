class_name Round extends RefCounted
## A game over some holes: who is playing, whose ball is where, when the next hole starts.
var g ## the running game (main.gd)
var kind := "round" ## round, duel, solo, online
var course := 0
var order: Array = []
var players: Array[Golfer] = []
var i := -1
var state := "" ## play, wait, card, over
var limit := 0.0 ## clock time when the hole ends for everyone; 0 when there is none
var card_at := 0.0
var npc = null
var pars: Array = []
var me: Golfer
var turbo := false
var shown := false
func _init(game, kd: String, c: int, od: Array, ps: Array[Golfer]) -> void:
	g = game; kind = kd; course = c; order = od; players = ps; me = players[0]
	for p in players: if p.id == "me" or p.id == g.net.me and g.net.on: me = p
	for n in players.size(): players[n].tag = n; players[n].scores = []
	pars = order.map(func(h): return g.pars[course * 18 + h])
var hole: int:
	get: return course * 18 + int(order[i]) if i >= 0 and i < order.size() else -1
var par: int:
	get: return pars[i] if i >= 0 and i < pars.size() else 2
func begin(n: int) -> void:
	i = n; state = "play"; limit = 0.0; turbo = false; shown = false; var hh: Hole = g.world.holes[hole]
	for q in players.size():
		var p := players[q]; p.turbo = false; var x := (q - (players.size() - 1) * 0.5) * 11.0; var s := hh.at(hh.tee.x + x + signf(x) * 5.0, hh.tee.y)
		while p.scores.size() < i: p.scores.append(10)
		if p.away: p.fin = true; continue
		p.unstance(); p.place(hole, hh.tee + Vector2(x if s == Hole.FELT else 0.0, 0.0))
	g.hole_began()
func left_out(p: Golfer) -> void: ## someone went home
	p.away = true; p.fin = true; if p.ball: p.drop()
	if players.all(func(q): return q == me or q.away): limit = 0.0 ## nobody is waiting for you now
func total(p: Golfer) -> int: return p.scores.reduce(func(a, b): return a + int(b), 0)
func versus(p: Golfer) -> int: ## over or under par so far
	var s := 0
	for n in p.scores.size(): s += int(p.scores[n]) - int(pars[n])
	return s
func finish(p: Golfer, n: int) -> void:
	if p.fin: return
	p.fin = true; p.strokes = n
	while p.scores.size() < i: p.scores.append(10)
	if p.scores.size() == i: p.scores.append(n)
	else: p.scores[i] = n
	if kind == "online" and limit == 0.0 and g.net.host and players.any(func(q): return not q.fin): limit = g.clock + 90.0; g.net.send({"k": "lim", "i": i, "t": limit})
func update(dt: float) -> void:
	if state == "play":
		var budget := int((11000 if turbo else 4000) * g.speed); var busy := 0
		for p in players: if p.tier >= 0 and not p.fin and p.brain and not p.brain.done: busy += 1
		for p in players:
			if p.ball == null: continue
			var seen: Array = []; p.turbo = turbo and p.tier >= 0; var r := p.run(g.clock, seen); g.heard(p, seen)
			if p.remote: g.settle_remote(p); continue
			match r:
				"cup": finish(p, p.strokes); g.cupped(p)
				"rest": g.rested(p)
				"lost": g.lost_ball(p)
			if p.lost > 0.0 or (p.ball.st == Ball.SPLASH or p.ball.st == Ball.OUT) and not p.fin:
				p.lost -= dt
				if p.lost <= 0.0: p.revive(); g.revived(p)
			if not p.fin and p.strokes >= 10 and not p.moving and p.ball.st == Ball.REST: finish(p, 10); g.gave_up(p)
			if p.tier >= 0 and not p.fin:
				var s := p.act(dt, g.clock, budget / maxi(1, busy))
				if not s.is_empty(): p.shoot(s[0], s[1], g.clock if p.turbo or p.brain == null else maxf(p.brain.t, g.clock - 0.1)); g.swung(p)
			elif limit > 0.0 and g.clock > limit and not p.fin: finish(p, 10); g.gave_up(p)
		if limit > 0.0 and g.clock > limit + 6.0: ## a phone that went quiet
			for p in players: if not p.fin: finish(p, 10)
		if players.all(func(q): return q.fin): state = "wait"; card_at = g.clock + (0.5 if turbo else 1.5)
	elif state == "wait" and g.clock >= card_at and not g.celebrating: state = "card"; g.show_card(self)
