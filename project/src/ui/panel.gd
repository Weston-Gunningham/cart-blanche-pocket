class_name Panel_ extends RefCounted
## One thing on top of the picture that takes the buttons until it is done.
signal done(v)
var ui: UI
var over := false
var hits: Array = [] ## [Rect2, value] for fingers
func finish(v = null) -> void:
	if over: return
	over = true; ui.drop(self); done.emit(v)
func tick(_dt: float) -> void: pass
func draw() -> void: pass
func key(_k: String) -> void: pass
func tap(p: Vector2) -> void:
	if shut.size.x > 0.0 and shut.grow(6.0).has_point(p): close(); return
	for h in hits: if h[0].has_point(p): pick(h[1]); return
	miss()
var shut := Rect2() ## the close button, if there is one
func cross(r: Rect2) -> void: ## in the corner of a window
	shut = Rect2(r.end.x - 14.0, r.position.y - 4.0, 19, 19); ui.rect(shut, UI.INK); ui.rect(shut.grow(-1), Color("e2443b")); var c := shut.position + Vector2(9, 9)
	for i in range(-4, 5): ui.rect(Rect2(c.x + i, c.y + i, 2, 1), Color.WHITE); ui.rect(Rect2(c.x + i, c.y - i, 2, 1), Color.WHITE)
func close() -> void: key("B")
func slide(_dy: float) -> void: pass
func pick(_v) -> void: pass
func miss() -> void: pass

class Talk extends Panel_: ## typewriter text, then a small arrow
	var who := ""
	var pages: Array = []
	var i := 0
	var n := 0.0
	var hold := false ## stays open under a choice
	func _init(s: String, w := "") -> void: who = w; pages = [s]
	func start() -> void:
		var out: Array = []
		for part in pages[0].split("|"): var l := Array(ui.wrap(part, ui.box().size.x - 22.0)); for k in range(0, l.size(), 2): out.append(l.slice(k, k + 2))
		pages = out
	func length() -> int: return pages[i].reduce(func(a, l): return a + l.length(), 0)
	func tick(dt: float) -> void:
		var m := length(); if n >= m: return
		var a := int(n); n = minf(m, n + dt * (90.0 if ui.ctl.is_held("A") or ui.ctl.is_held("B") else 42.0))
		if int(n) / 3 != a / 3: ui.sfx.play("blip")
	func draw() -> void:
		var r := ui.box(); ui.frame(r)
		if who != "": var w := ui.width(who) + 12.0; ui.frame(Rect2(r.position + Vector2(4, -13), Vector2(w, 16))); ui.text(r.position + Vector2(10, -2), who, Color("a3262e"))
		var left := int(n); var y := r.position.y + 17.0
		for l: String in pages[i]: ui.text(Vector2(r.position.x + 11.0, y), l.left(maxi(0, left)), UI.INK, Color("c8ccd8")); left -= l.length(); y += 14.0
		if n >= length() and not hold and fmod(ui.t, 0.7) < 0.45: ui.text(r.end + Vector2(-16, -7), "\u25bc", Color("e2443b"))
	func key(k: String) -> void:
		if k != "A" and k != "B": return
		if n < length(): n = length(); return
		if i + 1 < pages.size(): i += 1; n = 0.0; ui.sfx.play("move"); return
		if hold: return
		ui.sfx.play("move"); finish(true)
	func miss() -> void: key("A")

class Menu extends Panel_: ## a list with an arrow. Items are strings or [text, right-hand text, greyed]
	var title := ""
	var items: Array = []
	var at := 0
	var top := 0
	var side := "right" ## right, left, mid, low
	var can_back := true
	var wide := 0.0
	var note: Callable ## text under the list for the chosen line
	var art: Callable ## draws beside the list
	var under: Talk
	func _init(its: Array, o := {}) -> void: items = its; for k in o: set(k, o[k])
	func rows() -> int: return mini(items.size(), maxi(3, int((ui.area.size.y - (70.0 if note.is_valid() or under else 14.0) - (16.0 if title != "" else 0.0)) / ui.row)))
	func label(i: int) -> String: return items[i][0] if items[i] is Array else items[i]
	func rect() -> Rect2:
		var w := maxf(wide, ui.width(title) + 20.0)
		for i in items.size(): w = maxf(w, 30.0 + ui.width(label(i)) + (ui.width(items[i][1]) + 10.0 if items[i] is Array and items[i].size() > 1 and items[i][1] != "" else 0.0))
		w = minf(w, ui.area.size.x - 6.0); var h := rows() * ui.row + 12.0 + (16.0 if title != "" else 0.0); var a := ui.area
		match side:
			"left": return Rect2(3, 3, w, h)
			"mid": return Rect2(floorf((a.size.x - w) / 2.0), maxf(3.0, floorf((a.size.y - h - (50.0 if note.is_valid() else 0.0)) / 2.0)), w, h)
			"low": return Rect2(a.size.x - w - 4.0, ui.box().position.y - h - 2.0, w, h)
		return Rect2(a.size.x - w - 3.0, 3, w, h)
	func draw() -> void:
		var r := rect(); var H := ui.row; var b0 := floorf(H / 2.0 + 3.5); ui.frame(r); hits = []; var y := r.position.y + 6.0
		if title != "": ui.text(Vector2(r.position.x + 9.0, y + 10.0), title, Color("a3262e")); y += 16.0
		var m := rows(); top = clampi(top, maxi(0, at - m + 1), mini(at, maxi(0, items.size() - m)))
		for i in range(top, mini(items.size(), top + m)):
			var grey: bool = items[i] is Array and items[i].size() > 2 and items[i][2]; hits.append([Rect2(r.position.x, y, r.size.x, H), i])
			if H > 16.0 and i > top: ui.rect(Rect2(r.position.x + 8.0, y, r.size.x - 16.0, 1), Color("e6e2cc"))
			if i == at: ui.text(Vector2(r.position.x + 8.0 + (1.0 if fmod(ui.t, 0.8) < 0.4 else 0.0), y + b0), "\u25b6", Color("e2443b"))
			ui.text(Vector2(r.position.x + 17.0, y + b0), label(i), Color("9aa0b4") if grey else UI.INK)
			if items[i] is Array and items[i].size() > 1: ui.text(Vector2(r.end.x - 9.0 - ui.width(items[i][1]), y + b0), items[i][1], Color("2a6aa8"))
			y += H
		if top > 0: ui.text(Vector2(r.end.x - 26.0, r.position.y + 10.0), "\u2191", Color("9aa0b4"))
		if top + m < items.size() and fmod(ui.t, 0.7) < 0.45: ui.text(Vector2(r.end.x - 14.0, r.end.y - 2.0), "\u25bc", Color("e2443b"))
		if can_back and side != "low": cross(r)
		if art.is_valid(): art.call(at, r)
		if note.is_valid():
			var b := ui.box(); ui.frame(b); var ls := ui.wrap(note.call(at), b.size.x - 20.0)
			for k in mini(3, ls.size()): ui.text(b.position + Vector2(10, 15 + k * 12), ls[k], UI.INK)
	func key(k: String) -> void:
		k = k.trim_prefix("~")
		match k:
			"up": at = posmod(at - 1, items.size()); ui.sfx.play("move")
			"down": at = posmod(at + 1, items.size()); ui.sfx.play("move")
			"A": pick(at)
			"B", "menu": if can_back: ui.sfx.play("back"); finish(-1)
	func pick(i) -> void:
		at = i
		if items[i] is Array and items[i].size() > 2 and items[i][2]: ui.sfx.play("no"); return
		ui.sfx.play("sel"); finish(i)
	func miss() -> void: if can_back and side != "low": ui.sfx.play("back"); finish(-1)
	var drag := 0.0
	func slide(dy: float) -> void: ## a long list follows the finger
		var m := rows(); if items.size() <= m: return
		drag += dy; var n := int(drag / ui.row); drag -= n * ui.row; top = clampi(top - n, 0, items.size() - m); at = clampi(at, top, top + m - 1)

class Letters extends Panel_: ## spelling grid
	var title := ""
	var most := 8
	var word := ""
	var rows: Array = ["ABCDEFGHI", "JKLMNOPQR", "STUVWXYZ0", "abcdefghi", "jklmnopqr", "stuvwxyz ", "123456789"]
	var x := 0
	var y := 0
	var can_back := false
	func _init(t: String, m: int, w := "", code := false) -> void:
		title = t; most = m; word = w; can_back = code or w != ""
		if code: rows = ["ABCDEFG", "HJKLMNP", "QRSTUVW", "XYZ"]
	func draw() -> void:
		var a := ui.area; var w0 := minf(a.size.x - 8.0, 300.0); var h0 := minf(a.size.y - 8.0, 62.0 + (rows.size() + 1) * maxf(22.0, ui.row + 5.0)); var r := Rect2(floorf((a.size.x - w0) / 2.0), floorf((a.size.y - h0) / 2.0), w0, h0); ui.frame(r); hits = []; if can_back: cross(r)
		ui.text(r.position + Vector2(10, 16), title, Color("a3262e")); var cx := floorf(a.size.x / 2.0)
		for i in most: var q := Vector2(cx - most * 7.0 + i * 14.0, r.position.y + 40.0); ui.rect(Rect2(q, Vector2(11, 1)), UI.INK if i != word.length() or fmod(ui.t, 0.6) < 0.35 else Color("e2443b")); if i < word.length(): ui.text(q + Vector2(3, -3), word[i])
		var ch := minf(27.0, (r.size.y - 54.0) / (rows.size() + 1)); var cw := floorf((r.size.x - 16.0) / rows[0].length())
		for j in rows.size() + 1:
			var L: Array = Array(rows[j].split("")) if j < rows.size() else ["DEL", "DONE"]
			for i in L.size():
				var w := cw if j < rows.size() else floorf((r.size.x - 16.0) / 2.0); var c := Rect2(r.position.x + 8.0 + i * w, r.position.y + 50.0 + j * ch, w, ch); hits.append([c, [i, j]])
				if i == x and j == y: ui.rect(c.grow(-1), Color("ffd23f"))
				var s: String = L[i] if L[i] != " " else "_"; ui.text(Vector2(c.position.x + floorf((w - ui.width(s)) / 2.0), c.position.y + ch / 2.0 + 4.0), s, UI.INK if j < rows.size() else Color("2a6aa8"))
	func cols(j: int) -> int: return rows[j].length() if j < rows.size() else 2
	func key(k: String) -> void:
		k = k.trim_prefix("~")
		if k in ["up", "down", "left", "right"]:
			var f := float(x) / maxf(1.0, cols(y) - 1.0)
			if k == "up" or k == "down":
				var was := cols(y); y = posmod(y + (1 if k == "down" else -1), rows.size() + 1)
				if cols(y) != was: x = roundi(f * (cols(y) - 1))
			else: x = posmod(x + (1 if k == "right" else -1), cols(y))
			ui.sfx.play("move")
		elif k == "A": pick([x, y])
		elif k == "B":
			if word == "": ui.sfx.play("back"); finish("")
			else: word = word.left(-1); ui.sfx.play("back")
		elif k == "menu": _end()
	func pick(v) -> void:
		x = v[0]; y = v[1]
		if y == rows.size():
			if x == 0: word = word.left(-1); ui.sfx.play("back")
			else: _end()
		elif word.length() < most:
			word += rows[y][x]; ui.sfx.play("sel")
			if word.length() == most: y = rows.size(); x = 1
	func close() -> void: ui.sfx.play("back"); finish("")
	func _end() -> void:
		var s := word.strip_edges()
		if s == "": ui.sfx.play("no"); return
		ui.sfx.play("sel"); finish(s)

class Park extends Panel_: ## the map, and taxi stops
	const K := 0.4 ## dots on the map to a tile
	var spots: Array = [] ## [name, map position, note]
	var at := 0
	var me := Vector2.ZERO
	var dots: Array = [] ## [pos, colour]
	var tex: Texture2D = load("res://art/map.png")
	func draw() -> void:
		var a := ui.area; var z := tex.get_size(); var s := minf(1.0, minf((a.size.x - 10.0) / z.x, (a.size.y - 66.0) / z.y)); if s >= 1.0: s = floorf(s)
		var r := Rect2(floorf((a.size.x - z.x * s) / 2.0), 6.0 + maxf(0.0, floorf((a.size.y - 66.0 - z.y * s) / 2.0)), z.x * s, z.y * s); ui.frame(r.grow(4)); ui.draw_texture_rect(tex, r, false); hits = []; var o := r.position
		for d in dots: ui.rect(Rect2(o + d[0] * s - Vector2(2, 2), Vector2(4, 4)), UI.INK); ui.rect(Rect2(o + d[0] * s - Vector2(1, 1), Vector2(2, 2)), d[1])
		for i in spots.size():
			var p: Vector2 = o + spots[i][1] * s; ui.rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), UI.INK); ui.rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color("ffd23f") if i == at else Color.WHITE); hits.append([Rect2(p - Vector2(14, 14), Vector2(28, 28)), i])
			if i == at and fmod(ui.t, 0.5) < 0.32: ui.rect(Rect2(p - Vector2(7, 7), Vector2(14, 14)), Color("e2443b"), false)
		var q := o + me * s; if fmod(ui.t, 0.6) < 0.4: ui.rect(Rect2(q - Vector2(3, 3), Vector2(6, 6)), UI.INK); ui.rect(Rect2(q - Vector2(2, 2), Vector2(4, 4)), Color("e2443b"))
		cross(r.grow(4)); var b := ui.box(); ui.frame(b); ui.text(b.position + Vector2(10, 16), spots[at][0], Color("a3262e")); var ls := ui.wrap(spots[at][2], b.size.x - 20.0)
		for k in mini(2, ls.size()): ui.text(b.position + Vector2(10, 29 + k * 11), ls[k])
	func key(k: String) -> void:
		k = k.trim_prefix("~"); var v: Vector2 = {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}.get(k, Vector2.ZERO)
		if v != Vector2.ZERO:
			var best := -1; var bd := INF
			for i in spots.size(): var d: Vector2 = spots[i][1] - spots[at][1]; var f := d.dot(v); if i != at and f > 4.0: var c := f + absf(d.dot(Vector2(-v.y, v.x))) * 1.6; if c < bd: bd = c; best = i
			if best >= 0: at = best; ui.sfx.play("move")
		elif k == "A": ui.sfx.play("sel"); finish(at)
		elif k != "": ui.sfx.play("back"); finish(-1)
	func tap(p: Vector2) -> void: ## stops can sit close together: the nearest one wins
		if shut.size.x > 0.0 and shut.grow(6.0).has_point(p): close(); return
		var best := -1; var bd := 18.0
		for h in hits: var d: float = h[0].get_center().distance_to(p); if d < bd: bd = d; best = h[1]
		if best >= 0: pick(best)
	func pick(i) -> void:
		if i == at: key("A")
		else: at = i; ui.sfx.play("move")

class Card extends Panel_: ## the scorecard
	var rows: Array = [] ## [name, colour, [scores], total]
	var pars: Array = []
	var names: Array = []
	var title := ""
	var last := false
	var wait := 0.0
	var least := 0.0 ## online: seconds it stays up, so a quick leader can't skip it for everyone
	var told := false ## for the autopilot
	func tick(dt: float) -> void:
		least -= dt
		if wait > 0.0:
			wait -= dt
			if wait <= 0.0: finish(true)
	func draw() -> void:
		var a := ui.area; var n := pars.size(); var h := 34.0 + n_rows() * (14.0 + (rows.size() + 1) * 13.0); var w := a.size.x - 8.0; if w > 300.0: w = 300.0
		var r := Rect2(floorf((a.size.x - w) / 2.0), maxf(3.0, floorf((a.size.y - h) / 2.0)), w, h); ui.frame(r); ui.text(r.position + Vector2(10, 16), title, Color("a3262e")); var y := r.position.y + 24.0; var c0 := 62.0; var cw := floorf((w - c0 - 34.0) / 9.0)
		for part in n_rows():
			ui.rect(Rect2(r.position.x + 5.0, y, w - 10.0, 12), Color("3fa34d")); ui.text(Vector2(r.position.x + 9.0, y + 9.0), "HOLE", Color.WHITE)
			for k in 9: var i := part * 9 + k; if i < n: var s := str(names[i]); ui.text(Vector2(r.position.x + c0 + k * cw + floorf((cw - ui.width(s)) / 2.0), y + 9.0), s, Color.WHITE)
			if part == n_rows() - 1: ui.text(Vector2(r.end.x - 30.0, y + 9.0), "TOT", Color.WHITE)
			y += 14.0
			for q in rows.size() + 1:
				var par := q == 0; var L: Array = pars if par else rows[q - 1][2]; ui.text(Vector2(r.position.x + 9.0, y + 9.0), "Par" if par else ui.fit(rows[q - 1][0], c0 - 10.0), Color("7d859c") if par else rows[q - 1][1])
				for k in 9:
					var i := part * 9 + k; if i >= n or i >= L.size() or L[i] == null or int(L[i]) <= 0: continue
					var v := int(L[i]); var s := str(v); var p := Vector2(r.position.x + c0 + k * cw + floorf((cw - ui.width(s)) / 2.0), y + 9.0)
					if not par and v < int(pars[i]): ui.rect(Rect2(p + Vector2(-3, -9), Vector2(11, 11)), Color("ffd23f") if v == 1 else Color("b8ecb0"))
					ui.text(p, s, Color("7d859c") if par else (Color("c2551a") if v > int(pars[i]) else UI.INK))
				if part == n_rows() - 1: var s := str(pars.reduce(func(x, z): return x + z, 0)) if par else str(rows[q - 1][3]); ui.text(Vector2(r.end.x - 28.0, y + 9.0), s, Color("7d859c") if par else UI.INK)
				y += 13.0
		if least <= 0.0 and fmod(ui.t, 0.7) < 0.45: ui.text(r.end + Vector2(-15, -4), "\u25bc", Color("e2443b"))
	func n_rows() -> int: return int(ceilf(pars.size() / 9.0))
	func key(k: String) -> void:
		if least <= 0.0 and k in ["A", "B", "menu"]: ui.sfx.play("move"); finish(true)
	func miss() -> void: key("A")

class Wild extends Panel_: ## a ball jumps out of the rough: stop the meter in the green to catch it
	var kind := 0
	var stage := 0.0
	var m := 0.0
	var dir := 1.0
	var tries := 3
	var zone := 0.5
	var size := 0.2
	var speed := 1.0
	var msg := ""
	var phase := "in" ## in, aim, fly, caught, fled
	var back: Texture2D
	var region := 1
	const SKY := ["9ccfe8", "9ccfe8", "f4cfdc", "a4dcea", "f0c08c", "2c1f5e", "a8d4e0", "9fdcec", "b8c4d0"]
	const LAND := ["7fb45a", "7fb45a", "f0dcb8", "e8d294", "cfa066", "4a3a8e", "74ac5c", "ecd79c", "86a86a"]
	const TREE := ["meadow.tree", "meadow.tree", "snack.tree", "cove.tree", "dino.tree", "galaxy.tree", "club.tree", "beach.tree", "street.tree"]
	func start() -> void: msg = "A wild %s rolled out of the rough!" % Look.BALLN[kind]; _aim()
	func _aim() -> void: zone = randf_range(0.3, 0.86); m = 0.0; dir = 1.0
	func tick(dt: float) -> void:
		stage += dt
		if phase == "in" and stage > 1.5: phase = "aim"; stage = 0.0; msg = "Tap in the green to catch it!"
		elif phase == "aim": m += dir * dt * speed; if m > 1.0: m = 1.0; dir = -1.0
		if phase == "aim" and m < 0.0: m = 0.0; dir = 1.0
		elif phase == "fly" and stage > 0.62:
			stage = 0.0
			if absf(m - zone) < size * 0.5: phase = "caught"; msg = "Got it! %s is yours." % Look.BALLN[kind]; ui.sfx.play("get")
			else:
				tries -= 1; ui.sfx.play("wall0")
				if tries <= 0: phase = "fled"; msg = "It rolled away into the rough..."; ui.sfx.play("fall")
				else: phase = "aim"; msg = ["Last try!", "So close! Try again."][tries - 1] if tries < 3 else ""; _aim(); speed *= 1.08
	func draw() -> void:
		var a := ui.area; var w := a.size.x; var h := ui.box().position.y - 2.0; var hy := floorf(h * 0.42); var o := ui.off.x; var W := ui.whole.size.x; ui.rect(Rect2(-o, -ui.off.y, W, hy + ui.off.y), Color(SKY[region])); ui.rect(Rect2(-o, hy, W, ui.whole.size.y - hy), Color(LAND[region]))
		for i in 6: ui.rect(Rect2(-o, hy + 4 + i * i * 4, W, 1 + i), Color(LAND[region]).darkened(0.06))
		var slide := maxf(0.0, 1.0 - stage / 0.6) if phase == "in" else 0.0; var c := Vector2(floorf(w * 0.7 + slide * w * 0.5), hy + 14.0); var me := Vector2(floorf(w * 0.26 - slide * w * 0.5), h - 34.0)
		var nt := maxi(5, int(W / 52.0)); for i in nt: ui.prop(TREE[region], Vector2(floorf(W * (0.06 + i * 0.94 / (nt - 1))) - o, hy + 3.0 + (i % 2) * 3.0), 1.0)
		ui.oval(c + Vector2(0, 14), 44, 12, Color(LAND[region]).darkened(0.22)); ui.oval(me, 46, 12, Color(LAND[region]).darkened(0.22))
		var hop := absf(sin(ui.t * 5.0)) * (10.0 if phase != "caught" else 0.0); var s := 4.0; var f := int(ui.t * 6.0) % 4
		if phase == "fled": c.x += stage * 220.0; hop = absf(sin(stage * 14.0)) * 20.0
		var tex: Texture2D = ui.balls
		if phase != "caught": ui.oval(c + Vector2(0, 14), 18.0 - hop * 0.5, 5, Color(0, 0, 0, 0.3)); ui.draw_texture_rect_region(tex, Rect2(c.x - 24.0, c.y - 30.0 - hop, 12 * s, 12 * s), Rect2(0 if phase != "fled" else f * 12, kind * 12, 12, 12)); _eyes(c + Vector2(0, -8.0 - hop), false)
		else:
			for i in 10: var q := TAU * i / 10.0 + ui.t; ui.text(c + Vector2(cos(q), sin(q) * 0.6) * (16.0 + 14.0 * minf(1.0, stage * 2.0)), "\u2605", Color("ffd23f"))
			ui.draw_texture_rect_region(tex, Rect2(c.x - 24.0, c.y - 34.0, 48, 48), Rect2(f * 12, kind * 12, 12, 12)); _eyes(c + Vector2(0, -12), true)
		ui.draw_texture_rect_region(back, Rect2(me.x - 32.0, me.y - 72.0, 64, 74), Rect2((7 if phase == "fly" else 2) * 16, 0, 16, 18.5))
		if phase == "fly": var k := stage / 0.62; var g := absf(m - zone) < size * 0.5; var e := c + (Vector2(0, -4) if g else Vector2(-34.0 if m < zone else 40.0, 8)); var p := me + Vector2(16, -40); p = p.lerp(e, k) - Vector2(0, sin(k * PI) * 50.0); ui.oval(p, 5, 5, UI.INK); ui.oval(p, 4, 4, Color.WHITE)
		var bx := Rect2(8, 8, minf(130.0, w * 0.56), 26); ui.frame(bx); ui.text(bx.position + Vector2(8, 11), Look.BALLN[kind]); for i in tries: ui.text(bx.position + Vector2(8 + i * 10, 22), "\u25cf", Color("e2443b"))
		if phase == "aim" or phase == "fly":
			var r := Rect2(12, h - 22.0, w - 24.0, 14); ui.rect(r.grow(2), UI.INK); ui.rect(r, Color("fffdf0")); ui.rect(Rect2(r.position.x + r.size.x * (zone - size / 2.0), r.position.y, r.size.x * size, 14), Color("5cc45a")); ui.rect(Rect2(r.position.x + r.size.x * (zone - size / 6.0), r.position.y, r.size.x * size / 3.0, 14), Color("2f8a3f")); ui.rect(Rect2(r.position.x + r.size.x * m - 2.0, r.position.y - 4.0, 5, 22), UI.INK); ui.rect(Rect2(r.position.x + r.size.x * m - 1.0, r.position.y - 3.0, 3, 20), Color("e2443b"))
		var b := ui.box(); ui.frame(b); var ls := ui.wrap(msg, b.size.x - 22.0)
		for k in mini(2, ls.size()): ui.text(b.position + Vector2(11, 17 + k * 14), ls[k], UI.INK, Color("c8ccd8"))
	func _eyes(p: Vector2, happy: bool) -> void:
		p = p.floor(); var shut := fmod(ui.t, 2.3) < 0.12
		for d in [-10, 5]:
			if happy or shut: ui.rect(Rect2(p.x + d - 1, p.y + 1, 7, 2), UI.INK); if happy: ui.rect(Rect2(p.x + d + 1, p.y - 1, 3, 2), UI.INK)
			if not happy and not shut: ui.rect(Rect2(p.x + d - 1, p.y - 4, 7, 9), UI.INK); ui.rect(Rect2(p.x + d, p.y - 3, 5, 7), Color.WHITE); ui.rect(Rect2(p.x + d, p.y - 1, 3, 4), UI.INK)
	func key(k: String) -> void:
		if k == "A" and phase == "aim": phase = "fly"; stage = 0.0; ui.sfx.play("putt")
		elif k == "A" and phase in ["caught", "fled"] and stage > 0.6: finish(phase == "caught")
		elif k == "B" and phase == "aim": phase = "fled"; stage = 0.0; msg = "You let it roll on by."
	func miss() -> void: key("A")
