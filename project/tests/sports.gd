extends SceneTree
## Whole matches, much faster than real time, between a pretend person with a phone and the rivals. Shows how hard each level is, and that no match gets stuck.
## godot --headless --path project -s res://tests/sports.gd -- <tennis|pickle|volley|hoops|bowl> <levels, like 0123> [points, for the net sports, or matches] [2 for doubles] [idle: nobody touches the screen]
var g
var hand ## the pretend thumb
var bad := 0
func _init() -> void: _run.call_deferred()
func ok(what: bool, s: String) -> void: if not what: bad += 1; print("  WRONG  ", s)
func sit(tier: int, team: int, you := false) -> Athlete:
	var a := Athlete.new(g.me if you else Walker.new(Look.clean(Look.RIVALS[maxi(0, tier)]), Brain.TIERS[tier].name), "You" if you else Brain.TIERS[tier].name, -1 if you else tier, team); a.you = you; return a
func _run() -> void:
	var a := OS.get_cmdline_user_args(); Save.file = ""; Save.load_all(); Save.d = Save.fresh(); Save.d.name = "Test"; Save.d.sound = 0; Save.d.music = 0
	g = (load("res://main.tscn") as PackedScene).instantiate(); root.add_child(g); await process_frame; g.set_process(false); g.mode = "sport"; g.locked = 0
	for c in a[1]: await _level(a[0], c.to_int(), a[2].to_int() if a.size() > 2 else 4, a.size() > 3 and a[3] == "2")
	quit(1 if bad else 0)
func _level(sport: String, lv: int, games: int, two: bool) -> void:
	var kind := Sport.KIND.find(sport); hand = load("res://tests/thumbs.gd").new(g); hand.r.seed = 5 + lv; seed(77 + lv); var ix := 0; while g.games.kind_of(ix) != kind: ix += 1
	var wins := 0; var time := 0.0; var t0 := Time.get_ticks_msec(); var sum := {}; var worst := 0.0; var best := 0.0
	var m := -1; var done := 0; var full := 0
	while done < games:
		m += 1
		var who: Array[Athlete] = [sit(-1, 0, true)]
		if kind < 3 and (two or kind == 2): who.append(sit(maxi(1, lv), 0)); who.append(sit(lv, 1)); who.append(sit(maxi(0, lv - 1), 1))
		else: who.append(sit(lv, 1))
		var s: Sport = [Court, Court, Volley, Hoops, Bowl][kind].new(g, kind, ix, who, {"n": 5}); s.rnd.seed = m * 100 + lv; s.unseen = true; g.game = s; s.set_places(); s.begin(); var t := 0.0; hand.seen = -1
		while not s.over and t < 1500.0 and (kind > 2 or done + s.tale.rallies < games):
			s.update(1.0 / 60.0); t += 1.0 / 60.0; _play(sport, s)
			if int(t * 60.0) % 4000 == 0: await process_frame
		done += 1 if kind > 2 else int(s.tale.rallies); ok(t < 1500.0, "match %d never ended: %s" % [m, s.get("st")])
		if s.over: full += 1; time += t; if s.result()[0].team == 0: wins += 1
		for k in s.tale: sum[k] = sum.get(k, 0) + s.tale[k]
		best += s.my_best(); s.leave(); g.game = null
	print("%s%s level %d: %d of %d matches won, %.1f min each, %s%s, %d ms" % [sport, " doubles" if two else "", lv, wins, full, time / maxf(1.0, full) / 60.0, "%d%% of points, %.1f hits a rally, " % [roundi(100.0 * sum.us / maxf(1.0, sum.rallies)), sum.hits / maxf(1.0, sum.rallies)] if kind < 3 else "score %.1f, " % (best / maxf(1.0, full)), sum, Time.get_ticks_msec() - t0])
func _play(sport: String, s) -> void: if not "idle" in OS.get_cmdline_user_args(): hand.play(sport, s)
