extends SceneTree
## Works out par for every hole of one course by playing it. godot --headless --path project -s tests/bake.gd -- <course 0-4>
func _init() -> void:
	var ci := OS.get_cmdline_user_args()[0].to_int(); var id: String = ["meadow", "snack", "cove", "dino", "galaxy"][ci]; var C := Hole.parse_course(FileAccess.get_file_as_string("res://data/courses/%s.txt" % id), ci); var out: PackedStringArray = []; var T = load("res://tests/holes.gd")
	for hh: Hole in C.holes:
		var bad: String = T.check(hh); var nav := Nav.new(hh); var s := 0.0; var all := []
		if nav.dist(hh.tee.x, hh.tee.y) > 9000.0: bad += " NO ROUTE"
		for k in 7: var n: int = T.play(hh, nav, 2, k * 91 + 3); s += n; all.append(n)
		all.sort(); var par := clampi(roundi((s / 7.0 + all[3]) / 2.0), 2, 6); out.append(str(par)); print("%s %2d %-22s par %d %s%s" % [id, hh.index + 1, hh.name, par, all, bad])
	DirAccess.make_dir_recursive_absolute("res://data/par"); var f := FileAccess.open("res://data/par/%s.txt" % id, FileAccess.WRITE); f.store_string(" ".join(out)); f.close(); quit()
