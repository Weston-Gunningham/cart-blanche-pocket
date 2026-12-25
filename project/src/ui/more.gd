class_name More extends RefCounted
class Mirror extends Panel_: ## change your looks
	var l := {}
	var at := 0
	const ROWS := [["Skin", "s"], ["Hair", "h"], ["Hair colour", "hc"], ["Shirt", "sh"], ["Trousers", "pa"], ["Hat", "hat"], ["Hat colour", "hatc"], ["Cart", "paint"]]
	func _init(look: Dictionary) -> void: l = look.duplicate()
	func opts(k: String) -> Array:
		match k:
			"s": return range(5)
			"h": return range(6)
			"hc": return range(8)
			"sh", "hatc": return range(10)
			"pa": return range(5)
			"hat": var a: Array = Save.d.hats.duplicate(); a.sort(); return a
		var a: Array = Save.d.paints.duplicate(); a.sort(); return a
	func word(k: String) -> String:
		match k:
			"h": return Look.HAIRN[l.h]
			"sh": return Look.CLOTHN[l.sh]
			"hatc": return Look.CLOTHN[l.hatc]
			"hat": return Look.HATN[l.hat]
			"paint": return Look.PAINTN[l.paint]
		return str(int(l[k]) + 1)
	func draw() -> void:
		var a := ui.area; var H := ui.row; var b0 := floorf(H / 2.0 + 3.5); var tall := a.size.y >= 96.0 + 9.0 * H; if not tall: H = minf(H, floorf((a.size.y - 16.0) / 9.0))
		var pw := 72.0 if not tall else 0.0; var w := minf(a.size.x - 6.0 - pw, 226.0); var h := 12.0 + 9.0 * H + (78.0 if tall else 0.0); var x0 := floorf((a.size.x - w - pw) / 2.0) + pw; var sp := 0.58 if w > 165.0 else 0.49; var r := Rect2(x0, maxf(2.0, floorf((a.size.y - h) / 2.0)), w, h); ui.frame(r); hits = []
		var st := Rect2(r.position + Vector2(6, 6), Vector2(w - 12.0, 72)) if tall else Rect2(r.position + Vector2(-pw, 0), Vector2(pw - 2.0, h)); if not tall: ui.frame(st); st = st.grow(-5)
		ui.rect(st, Color("9adb6a")); for k in 5: ui.rect(Rect2(st.position + Vector2(0, st.size.y * (0.3 + k * 0.15)), Vector2(st.size.x, 2)), Color("86c95a"))
		var base := Vector2(st.position.x + st.size.x * (0.3 if tall else 0.5), st.position.y + (66.0 if tall else 74.0)); var d := int(ui.t / 1.2) % 4; var f := int(ui.t * 5.0) % 2; ui.oval(base, 15, 5, Color(0, 0, 0, 0.25)); var t := Look.people(l); var fr = [0, 4, 2, 4][d] + f; var rr := Rect2(base.x - 24.0, base.y - 68.0, 48, 72)
		if d == 1: rr = Rect2(rr.position, Vector2(-48, 72))
		ui.draw_texture_rect_region(t, rr, Rect2(fr * 16, 0, 16, 24)); var c := Look.cart(l, int(ui.t * 3.0) % 16); var cb := Vector2(st.position.x + st.size.x * (0.74 if tall else 0.5), st.position.y + (66.0 if tall else 140.0)); ui.oval(cb, 26, 6, Color(0, 0, 0, 0.25)); ui.draw_texture_rect_region(c, Rect2(cb.x - 40.0, cb.y - 80.0, 80, 100), Rect2(f * 40, 0, 40, 50))
		var y := r.position.y + (82.0 if tall else 7.0)
		for i in 9:
			hits.append([Rect2(r.position.x, y, w * 0.45, H), [i, 0]]); hits.append([Rect2(r.position.x + w * 0.45, y, w * 0.27, H), [i, -1]]); hits.append([Rect2(r.position.x + w * 0.72, y, w * 0.28, H), [i, 1]])
			if i == at: ui.text(Vector2(r.position.x + 8.0, y + b0), "\u25b6", Color("e2443b"))
			if i == 8: ui.text(Vector2(r.position.x + 18.0, y + b0), "DONE", Color("2a6aa8")); break
			ui.text(Vector2(r.position.x + 18.0, y + b0), ROWS[i][0]); var s := word(ROWS[i][1]); var col := Color("5b3a29"); ui.text(Vector2(r.position.x + w * sp, y + b0), "<", Color("9aa0b4") if i != at else Color("e2443b")); ui.text(Vector2(r.end.x - 14.0, y + b0), ">", Color("9aa0b4") if i != at else Color("e2443b")); ui.text(Vector2(floorf((r.position.x + w * sp + 6.0 + r.end.x - 14.0) / 2.0) - ui.width(s) / 2.0, y + b0), s, col); y += H
	func turn(v: int) -> void: var k: String = ROWS[at][1]; var o := opts(k); l[k] = int(o[posmod(o.find(l[k]) + v, o.size())]); ui.sfx.play("move")
	func key(k: String) -> void:
		k = k.trim_prefix("~")
		match k:
			"up": at = posmod(at - 1, 9); ui.sfx.play("move")
			"down": at = posmod(at + 1, 9); ui.sfx.play("move")
			"left": if at < 8: turn(-1)
			"right": if at < 8: turn(1)
			"A":
				if at == 8: ui.sfx.play("sel"); finish(l)
				else: turn(1)
			"B", "menu": ui.sfx.play("sel"); finish(l)
	func pick(v) -> void:
		at = v[0]
		if at == 8: key("A")
		elif v[1] != 0: turn(v[1])
		else: ui.sfx.play("move")

class Dex extends Panel_: ## the ball collection
	var at := 0
	func draw() -> void:
		var a := ui.area; var cols := 6; var c := minf(34.0, minf(floorf((a.size.x - 20.0) / cols), floorf((a.size.y - 74.0) / 4.0))); var w := c * cols + 12.0; var r := Rect2(floorf((a.size.x - w) / 2.0), maxf(2.0, floorf((a.size.y - 48.0 - c * 4.0 - 28.0) / 2.0)), w, c * 4.0 + 26.0); ui.frame(r); hits = []; ui.text(r.position + Vector2(9, 16), "BALL BAG", Color("a3262e")); var s := "%d/24" % Save.d.balls.size(); ui.text(Vector2(r.end.x - 9.0 - ui.width(s), r.position.y + 16.0), s)
		for i in 24:
			var q := Rect2(r.position.x + 6.0 + (i % cols) * c, r.position.y + 21.0 + (i / cols) * c, c, c); hits.append([q, i]); var own = i in Save.d.balls; var z := 2.0 if c >= 27.0 else 1.0
			if i == at: ui.rect(q.grow(-1), Color("ffd23f"))
			if own and int(Save.d.look.ball) == i: ui.rect(q.grow(-1), Color("e2443b"), false)
			ui.draw_texture_rect_region(ui.balls, Rect2(q.get_center() - Vector2(6, 6) * z, Vector2(12, 12) * z), Rect2((int(ui.t * 6.0) % 4 if i == at and own else 0) * 12, i * 12, 12, 12), Color.WHITE if own else Color(0.05, 0.05, 0.12, 0.3))
		cross(r); var b := ui.box(); ui.frame(b); var got = at in Save.d.balls; ui.text(b.position + Vector2(10, 14), Look.BALLN[at] if got else "? ? ?", Color("a3262e")); ui.text(b.position + Vector2(10, 26), Words.HINTS[at], Color("5b3a29")); ui.text(b.position + Vector2(10, 38), ("In play" if int(Save.d.look.ball) == at else "Tap again to play with it") if got else "Not found yet", Color("2a6aa8"))
	func key(k: String) -> void:
		k = k.trim_prefix("~"); var d: int = {"left": -1, "right": 1, "up": -6, "down": 6}.get(k, 0)
		if d != 0: at = posmod(at + d, 24); ui.sfx.play("move")
		elif k == "A":
			if at in Save.d.balls: Save.d.look.ball = at; Save.store(); ui.sfx.play("sel")
			else: ui.sfx.play("no")
		elif k != "": ui.sfx.play("back"); finish(-1)
	func pick(i) -> void:
		if i == at: key("A")
		else: at = i; ui.sfx.play("move")
	func miss() -> void: finish(-1)

class Me extends Panel_: ## the player card: numbers, then golf badges and sports medals
	func draw() -> void:
		var a := ui.area; var w := minf(a.size.x - 8.0, 226.0); var h := minf(292.0, a.size.y - 6.0); var r := Rect2(floorf((a.size.x - w) / 2.0), floorf((a.size.y - h) / 2.0), w, h); ui.frame(r, Color("eaf6d8")); var d := Save.d; ui.rect(Rect2(r.position + Vector2(5, 5), Vector2(w - 10.0, 15)), Color("3fa34d")); ui.text(r.position + Vector2(11, 16), "PLAYER CARD", Color.WHITE); var s = "No. " + d.id.left(5).to_upper(); ui.text(Vector2(r.end.x - 11.0 - ui.width(s), r.position.y + 16.0), s, Color.WHITE)
		var f := int(ui.t * 5.0) % 2; ui.draw_texture_rect_region(Look.people(d.look), Rect2(r.end.x - 66.0, r.position.y + 22.0, 48, 72), Rect2(f * 16, 0, 16, 24)); var y := r.position.y + 34.0
		for q in [["Name", d.name], ["Tickets", str(int(d.tickets))], ["Holes played", str(int(d.holes))], ["Rounds won", str(int(d.wins))], ["Aces", str(int(d.aces))], ["Parcels", "%d/100" % d.gifts.size()], ["Balls", "%d/24" % d.balls.size()], ["Duels won", "%d/40" % d.beat.size()], ["Best rally", "%d hits" % maxi(int(Save.sport(0).b), maxi(int(Save.sport(1).b), int(Save.sport(2).b)))], ["Best shot", "%d ft" % int(Save.sport(3).b)], ["Bowling", "%d pins" % int(Save.sport(4).b)]]:
			ui.text(Vector2(r.position.x + 11.0, y), q[0], Color("5b7a3a")); ui.text(Vector2(r.position.x + 82.0, y), q[1]); y += 10.0 if h < 285.0 else 13.0
		var cw := (w - 16.0) / 5.0; y = r.end.y - 100.0
		for q in 10: ## five courses, then five sports
			var i := q % 5; if q == 5: y += 46.0
			var x := r.position.x + 8.0 + i * cw; ui.rect(Rect2(x + 1.0, y, cw - 2.0, 44), Color("cfe6b0") if q < 5 else Color("c8dcea")); var n: int = d.stars[i] if q < 5 else int(Save.sport(i).m); ui.oval(Vector2(x + cw / 2.0, y + 13.0), 10, 10, UI.INK); ui.oval(Vector2(x + cw / 2.0, y + 13.0), 9, 9, Color(["42b264", "ff8ac0", "2ec5c0", "a8c452", "6a5cd8", "4a7cc0", "5aa06a", "e0b84c", "e07a3a", "8a5ad0"][q]) if n > 0 else Color("9fb088")); ui.text(Vector2(x + cw / 2.0 - 3.0, y + 17.0), "\u2605" if n > 0 else "?", Color.WHITE)
			for k in 4: ui.rect(Rect2(x + cw / 2.0 - 13.0 + k * 7.0, y + 27.0, 5, 5), Color("ffd23f") if k < n else Color("9fb088"))
			var nm: String = ["MEADOW", "SNACK", "COVE", "DIG", "SPACE", "TENNIS", "PICKLE", "VOLLEY", "HORSE", "BOWL"][q]; ui.text(Vector2(x + (cw - ui.width(nm)) / 2.0, y + 41.0), nm, Color("5b7a3a"))
		cross(r)
	func key(k: String) -> void: if k in ["A", "B", "menu"]: ui.sfx.play("back"); finish(-1)
	func miss() -> void: finish(-1)
