extends SceneTree
## Shows how computer shots end on one hole. -- <course> <hole> <tier> <tries>
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var ci := a[0].to_int(); var C := Hole.parse_course(FileAccess.get_file_as_string("res://data/courses/%s.txt" % ["meadow", "snack", "cove", "dino", "galaxy"][ci]), ci); var hh: Hole = C.holes[a[1].to_int() - 1]; var nav := Nav.new(hh)
	for k in a[3].to_int():
		var r := RandomNumberGenerator.new(); r.seed = k * 91 + 3; var b := Ball.new(); b.put(hh.tee.x, hh.tee.y); var n := 0; var t := r.randf() * 50.0; var s := ""
		while n < 10:
			var br := Brain.new(hh, nav, b, t, Brain.TIERS[a[2].to_int()], r); br.think(0); var q := br.human(); hh.ev = []; b.shoot(q[0], q[1]); n += 1; var i := 0
			while b.st == Ball.ROLL or b.st == Ball.HELD: hh.step(b, t + i * Hole.DT); i += 1
			var w := " ".join(hh.ev.map(func(e): return e[0])); s += "\n    %d: %d deg p%.2f -> %s (%.1f,%.1f) left %d  [%s]" % [n, rad_to_deg(q[0]), q[1], ["rest", "roll", "held", "cup", "lost", "out"][b.st], b.x / 16, b.y / 16, nav.dist(b.x, b.y), w.left(90)]; t += i * Hole.DT + 2.0
			if b.st == Ball.CUP: break
			if b.st != Ball.REST: n += 1; b.put(b.lx, b.ly)
		print("try ", k, s)
	quit()
