extends SceneTree
## Plays one sport with the pretend thumb while Godot's Movie Maker records it, and measures what a person on a phone has to be able to see and hear.
## Started by tests/film.mjs, which sets the size and the file: ... --write-movie <file.avi> --fixed-fps 30 --resolution 468x1013 -s res://tests/film.gd -- <golf|tennis|pickle|volley|hoops|bowl> <seconds> <file for the measurements>
var g
var hand
var out := {"sport": "", "px": 1, "balls": [], "names": [], "sounds": [], "music": [], "marks": []}
const FPS := 30.0 ## as in film.mjs
var frame := 0
var heard := {} ## when each sound last began, as sfx.gd knows it
var pic: Image
var due := false ## measure this frame once it is drawn
var mark: Array = [] ## the last landing mark: [where, seconds left, frame]
func _init() -> void: _run.call_deferred()
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var sport := a[0]; var secs := a[1].to_float(); Save.file = ""; Save.load_all(); Save.d = Save.fresh(); Save.d.name = "Robo"; seed(11); out.sport = sport
	g = (load("res://main.tscn") as PackedScene).instantiate(); root.add_child(g); g.mode = "walk"; g.locked = 0; g.me.put(Vector2i(236, 206), 2); g.cam = g.me.pos; g.region = 0; g.ctl.thumbs = true
	hand = load("res://tests/thumbs.gd").new(g); hand.r.seed = 4; RenderingServer.frame_post_draw.connect(_look)
	var kind := Sport.KIND.find(sport)
	if kind < 0: g.start_round(2, [1, 4, 8], [1, 2, 3]); g.auto = "on"
	else:
		for k in 5: Save.d.sport[str(k)] = {"p": 1, "w": 0, "m": 0, "b": 0} ## no first-time talk
		var seats: Array = [["", -1, 0, -1], ["", 2, 0, 5], ["", 2, 1, -1], ["", 1, 1, 9]] if kind < 3 else [["", -1, 0, -1], ["", 1, 1, -1], ["", 2, 2, -1], ["", 3, 3, -1]]
		g.games.together(kind, g.games.free_court(kind), seats, {"n": 5})
	var began := false
	while frame < secs * FPS:
		await process_frame; frame += 1; g.net.offset = frame / FPS - Time.get_ticks_usec() / 1e6 ## the film's clock, not the wall's
		if g.game and g.locked == 0:
			if not began: began = true; g.game.rnd.seed = 21; out.start = frame
			hand.play(sport, g.game)
		for n in g.sfx.last:
			if heard.get(n, -1) == g.sfx.last[n]: continue
			heard[n] = g.sfx.last[n]; out.sounds.append([frame, n])
			if g.game is Court and n == g.game.S.floor and not mark.is_empty() and g.game.f: ## it lands: was the mark in the right place, and did its ring close now?
				var q: Vector3 = g.game.f.first("floor")[2]; out.marks.append([frame, snappedf(g.game.scr(Vector2(q.x, q.y)).distance_to(mark[0]), 0.1), roundi(1000.0 * (float(mark[1]) - (frame - int(mark[2])) / FPS))]); mark = []
		if g.game is Court and "spots" in g.scene and not g.scene.spots.is_empty(): mark = [g.scene.spots[0][0], g.scene.spots[0][1], frame]
		out.music.append(snappedf(g.sfx.dip, 0.1) if "dip" in g.sfx else 0.0); due = frame % 3 == 0
	out.px = g.px; out.size = [root.size.x, root.size.y]; var f := FileAccess.open(a[2], FileAccess.WRITE); f.store_string(JSON.stringify(out)); f.close(); quit()
func _on_screen(p: Vector2) -> Vector2: return g.get_global_transform_with_canvas() * p * float(g.px) ## a place in the world, in dots of the film
func _look() -> void:
	if not due or g == null or g.scene == null: return
	due = false; pic = null; var k: float = g.px * g.zoom
	for e in g.scene.things:
		var c: Callable = e[1]
		if c.get_method() == "ball_at": var b := c.get_bound_arguments(); var r: float = g.scene.part[b[0]].size.y * 0.5; var u: float = g.scene.grown(b[0]) if g.scene.has_method("grown") else 1.0; _ball(b[0], Vector2(b[1]) - Vector2(0, r * u - 1.0 + float(b[2])), r - 1.6, k * u, b[2])
	for p in g.scene.golfers: if p.hole >= 0 and p.ball and p.ball.st in [Ball.ROLL, Ball.REST]: _ball("golf", p.at() - Vector2(0, 1.0 + p.ball.z), 4.4, k, p.ball.z)
	_names()
func _ball(n: String, at: Vector2, r: float, k: float, z: float) -> void: ## how far the ball stands out from the ground around it
	if pic == null: pic = root.get_texture().get_image()
	var c := _on_screen(at); if not Rect2(Vector2(30, 30), Vector2(pic.get_size()) - Vector2(60, 60)).has_point(c): return
	var body := Vector3.ZERO; var rim: Array = []; var ground := Vector3.ZERO; var nb := 0; var ng := 0; var R := (r + 4.0) * k
	for y in range(int(c.y - R), int(c.y + R) + 1):
		for x in range(int(c.x - R), int(c.x + R) + 1):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c) / k; var q := pic.get_pixel(clampi(x, 0, pic.get_width() - 1), clampi(y, 0, pic.get_height() - 1)).srgb_to_linear(); var v := Vector3(q.r, q.g, q.b)
			if d < r - 0.8: body += v; nb += 1
			elif d < r + 1.9: rim.append(_lum(v))
			elif d < r + 4.0: ground += v; ng += 1
	body /= maxf(1.0, nb); ground /= maxf(1.0, ng); rim.sort(); var G := _lum(ground); var B := _lum(body); var lo: float = rim[int(rim.size() * 0.12)]; var hi: float = rim[int(rim.size() * 0.88)]
	out.balls.append([frame, n, snappedf(z, 0.1), snappedf(_ratio(B, G), 0.01), snappedf(maxf(_ratio(lo, G), _ratio(hi, G)), 0.01), snappedf(_ratio(lo, hi), 0.01), snappedf(_lab(body).distance_to(_lab(ground)), 0.1), roundi(c.x), roundi(c.y)])
static func _lum(v: Vector3) -> float: return v.dot(Vector3(0.2126, 0.7152, 0.0722))
static func _ratio(a: float, b: float) -> float: return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)
static func _lab(v: Vector3) -> Vector3: ## colours the way eyes tell them apart
	var x := (v.x * 0.4124 + v.y * 0.3576 + v.z * 0.1805) / 0.9505; var y := _lum(v); var z := (v.x * 0.0193 + v.y * 0.1192 + v.z * 0.9505) / 1.089; var f := func(t: float) -> float: return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0
	return Vector3(116.0 * f.call(y) - 16.0, 500.0 * (f.call(x) - f.call(y)), 200.0 * (f.call(y) - f.call(z)))
func _names() -> void: ## names and words over people: how much of them is covered by others
	var L: Array = []; var s = g.scene
	if "tags" in s: for t in s.tags: L.append([t[0], t[1]])
	else:
		for w: Walker in s.actors: if w != g.me and w.name != "" and not w.hidden and s.view.has_point(w.pos): L.append([Rect2(w.pos.x - s.font.get_string_size(w.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x * 0.5, w.pos.y - 27.0 - w.lift() - w.rise - (12.0 if w.mood_t > 0.0 else 0.0) - 7.0, s.font.get_string_size(w.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x, 9), w.name])
		for t in s.texts: var wd: float = s.font.get_string_size(t[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x; L.append([Rect2(t[0] - wd * 0.5, t[1] - 7.0, wd, 9), t[3]])
	var hit := 0; var worst := 0.0
	for i in L.size(): for j in range(i + 1, L.size()): var a: Rect2 = L[i][0]; var b: Rect2 = L[j][0]; var q := a.intersection(b); if q.get_area() > 2.0: hit += 1; worst = maxf(worst, q.get_area() / minf(a.get_area(), b.get_area()))
	var cut := 0; for t in L: if not s.view.grow(1.0).encloses(t[0]): cut += 1
	var under := 0; if "clear" in s: for t in L: if s.clear.any(func(r): return r.intersection(t[0]).get_area() > 2.0): under += 1
	out.names.append([frame, L.size(), hit, snappedf(worst, 0.01), cut, under])
