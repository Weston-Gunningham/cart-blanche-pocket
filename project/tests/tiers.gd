extends SceneTree
## How many shots each rival level needs, with all the thinking time they want. godot --headless --path project -s tests/tiers.gd -- <course 0-4> [tries]
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var ci := a[0].to_int(); var tries := a[1].to_int() if a.size() > 1 else 3; var id: String = ["meadow", "snack", "cove", "dino", "galaxy"][ci]; var C := Hole.parse_course(FileAccess.get_file_as_string("res://data/courses/%s.txt" % id), ci); var sum := [0, 0, 0, 0]; var aces := [0, 0, 0, 0]; var worst := [0, 0, 0, 0]
	for hh: Hole in C.holes:
		var nav := Nav.new(hh)
		for t in 4: for k in tries: var n: int = T.play(hh, nav, t, k * 77 + 5 + t * 1000); sum[t] += n; aces[t] += 1 if n == 1 else 0; worst[t] = maxi(worst[t], n)
	print("TIERS %s %s aces %s worst %s" % [id, sum.map(func(s): return snappedf(float(s) / tries, 0.1)), aces, worst]); quit()
const T := preload("res://tests/holes.gd")
