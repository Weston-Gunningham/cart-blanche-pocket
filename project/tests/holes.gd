extends SceneTree
## Plays every hole headless. godot --headless --path project -s tests/holes.gd -- [course] [hole] [tier] [tries]
const IDS := ["meadow", "snack", "cove", "dino", "galaxy"]
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var oc := a[0].to_int() if a.size() > 0 else -1; var oh := a[1].to_int() - 1 if a.size() > 1 else -1; var tier := a[2].to_int() if a.size() > 2 else 3; var tries := a[3].to_int() if a.size() > 3 else 3
	for ci in 5:
		if oc >= 0 and ci != oc: continue
		var C := Hole.parse_course(FileAccess.get_file_as_string("res://data/courses/%s.txt" % IDS[ci]), ci); var line := ""; print("%s: %d holes" % [C.name, C.holes.size()])
		for hh: Hole in C.holes:
			if oh >= 0 and hh.index != oh: continue
			var bad := check(hh); var nav := Nav.new(hh); var d := nav.dist(hh.tee.x, hh.tee.y)
			if d > 9000.0: bad += " NO ROUTE"
			var res := []; var t0 := Time.get_ticks_msec()
			for k in tries: res.append(play(hh, nav, tier, k * 77 + 5))
			print("  %2d %-22s %2dx%-2d d=%-5d %s  %dms %s" % [hh.index + 1, hh.name, hh.w, hh.h, d, res, (Time.get_ticks_msec() - t0) / tries, bad])
	quit()
static func play(hh: Hole, nav: Nav, tier: int, seed_: int) -> int:
	var r := RandomNumberGenerator.new(); r.seed = seed_; var b := Ball.new(); b.put(hh.tee.x, hh.tee.y); var n := 0; var t := r.randf() * 50.0
	while n < 10:
		var br := Brain.new(hh, nav, b, t, Brain.TIERS[tier], r); br.think(0)
		for w in 5:
			if not br.stuck(): break
			t += 0.6; br = Brain.new(hh, nav, b, t, Brain.TIERS[tier], r); br.think(0)
		var s := br.human(); b.shoot(s[0], s[1]); n += 1; var k := 0
		while b.st == Ball.ROLL or b.st == Ball.HELD: hh.step(b, t + k * Hole.DT); k += 1
		t += k * Hole.DT + 2.0
		if b.st == Ball.CUP: return n
		if b.st != Ball.REST: n += 1; b.put(b.lx, b.ly)
	return 10
static func check(hh: Hole) -> String:
	var e := ""
	if hh.tee == Vector2.ZERO: e += " no tee"
	if hh.cup == Vector2.ZERO: e += " no cup"
	for y in hh.h:
		for x in hh.w:
			var s := hh.g[y * hh.w + x]
			if s == Hole.VOID or s == Hole.WALL or s == Hole.WATER or s == Hole.PIT or s == Hole.LAVA or s >= Hole.SQ: continue
			for k in 4:
				if hh.at((x + Hole.DX[k]) * 16.0 + 8.0, (y + Hole.DY[k]) * 16.0 + 8.0) == Hole.VOID: e += " leak(%d,%d)" % [x, y]; break
	return e
