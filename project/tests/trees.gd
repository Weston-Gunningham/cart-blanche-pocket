extends SceneTree
## Trees and hedges all over the map: on foot you push straight through, in a cart you stay out.
## godot --headless --path project -s res://tests/trees.gd -- [how many belts]
var g
var bad := 0
func ok(what: bool, s: String) -> void: if not what: bad += 1; print("  WRONG  ", s)
func _init() -> void: _run.call_deferred()
func _run() -> void:
	var many := 60; for x in OS.get_cmdline_user_args(): many = x.to_int()
	Save.file = ""; Save.load_all(); Save.d = Save.fresh(); Save.d.name = "Test"; Save.d.sound = 0; Save.d.music = 0; g = (load("res://main.tscn") as PackedScene).instantiate(); root.add_child(g); await process_frame; g.mode = "walk"; g.region = 0; Engine.time_scale = 5.0
	var w: World = g.world; var r := RandomNumberGenerator.new(); r.seed = 3; var belts: Array = []; var tries := 0; var t0 := Time.get_ticks_msec()
	while belts.size() < many and tries < 200000:
		tries += 1; var c := Vector2i(r.randi_range(6, w.w - 7), r.randi_range(6, 393)); var s := Vector2i(1, 0) if r.randf() < 0.5 else Vector2i(0, 1)
		if not w.woods(c.x, c.y): continue
		var a := c; while w.woods(a.x, a.y): a -= s
		var b := c; while w.woods(b.x, b.y): b += s
		if w.walk[a.y * w.w + a.x] != 0 or w.walk[b.y * w.w + b.x] != 0 or w.hole_ix(a.x, a.y) >= 0 or w.hole_ix(b.x, b.y) >= 0 or not w.stand(a.x, a.y) or not w.stand(b.x, b.y) or not w.stand((b + s).x, (b + s).y): continue
		if (b - a).x + (b - a).y > 16 or belts.any(func(q): return q[0] == a and q[2] == s): continue
		belts.append([a, b, s])
	ok(belts.size() == many, "only %d belts found" % belts.size()); var wide := 0
	for q in belts:
		var a: Vector2i = q[0]; var b: Vector2i = q[1]; var s: Vector2i = q[2]; var back := r.randf() < 0.5; if back: var c := a; a = b; b = c; s = -s
		var k: String = "right" if s.x > 0 else ("left" if s.x < 0 else ("down" if s.y > 0 else "up")); wide = maxi(wide, absi((b - a).x + (b - a).y) - 1)
		g.me.riding = false; g.me.put(a, 0); g.stop_all_talk() if g.has_method("stop_all_talk") else null; g.ctl.held = {k: true}; var t: float = g.clock * 0.0; var there := false
		while t < 9.0 and not there: await process_frame; t += g.get_process_delta_time(); there = ((g.me.tile - b) * s).x + ((g.me.tile - b) * s).y >= 0
		ok(there, "on foot from %s to %s: stuck at %s, %s, busy %s, mode %s" % [a, b, g.me.tile, g.me.at, g.ui.busy(), g.mode]); g.ctl.held = {}
		if g.ui.busy(): g.ui.clear()
		g.me.put(a, 0); g.me.riding = true; g.me.vel = Vector2.ZERO; g.me.rush = 0.0; g.ctl.held = {k: true}; t = 0.0; var into := false
		while t < 1.6: await process_frame; t += g.get_process_delta_time(); into = into or w.woods(g.me.tile.x, g.me.tile.y) or not w.room_for(g.me.mid, Walker.BOX) and t > 0.3
		ok(not into, "a cart got into the trees at %s, going %s from %s" % [g.me.tile, k, a]); g.ctl.held = {}
		if g.ui.busy(): g.ui.clear()
	print("TREES ", many, " belts, up to ", wide, " tiles deep: ", "all right" if bad == 0 else "%d wrong" % bad, ", ", (Time.get_ticks_msec() - t0) / 1000, " s"); quit(1 if bad else 0)
