class_name Deck extends Node2D
## The handheld's buttons, plus keyboard and touches on the picture above them.
signal key(k: String)            ## A, B, menu, map, up, right, down, left (repeats for directions)
signal touched(p: Vector2)
signal dragged(p: Vector2, from: Vector2)
signal lifted(p: Vector2, from: Vector2, far: bool)
const INK := Color("1a1c2c")
const DN := ["up", "right", "down", "left"]
const KEYS := {KEY_UP: "up", KEY_RIGHT: "right", KEY_DOWN: "down", KEY_LEFT: "left", KEY_W: "up", KEY_D: "right", KEY_S: "down", KEY_A: "left", KEY_Z: "A", KEY_ENTER: "A", KEY_KP_ENTER: "A", KEY_SPACE: "A", KEY_E: "A", KEY_X: "B", KEY_SHIFT: "B", KEY_BACKSPACE: "B", KEY_Q: "B", KEY_ESCAPE: "menu", KEY_TAB: "menu", KEY_M: "map"}
var size := Vector2(234, 416)
var deck := Rect2() ## where the buttons are; empty when they float over the picture
var mode := "deck" ## deck, over, none
var pad := Vector2.ZERO
var btn := {}
var held := {} ## key name -> true
var touch := {} ## finger -> [what, start, now, far]
var dirs: Array[String] = [] ## most recent last
var rep := 0.0
var used_touch := false
var quiet := false ## a menu is open, so MAP and MENU step aside when they float
var hint := {} ## words under A and B
func layout(s: Vector2) -> Rect2: ## returns what is left for the picture
	size = s; var portrait := s.y > s.x * 1.15; held.clear(); dirs.clear(); touch.clear()
	if portrait:
		mode = "deck"; var h := clampf(s.y * 0.36, 128.0, 190.0); deck = Rect2(0, s.y - h, s.x, h); var c := deck.position.y + h * 0.5 - 6.0; pad = Vector2(minf(58.0, s.x * 0.25), c); btn = {"A": [Vector2(s.x - 34.0, c - 14.0), 21.0], "B": [Vector2(s.x - 82.0, c + 12.0), 21.0], "menu": [Vector2(s.x * 0.5 + 24.0, s.y - 16.0), 15.0], "map": [Vector2(s.x * 0.5 - 24.0, s.y - 16.0), 15.0]}; queue_redraw(); return Rect2(0, 0, s.x, s.y - h)
	mode = "over" if used_touch else "none"; deck = Rect2(); var y := s.y - 56.0; pad = Vector2(56.0, y); btn = {"A": [Vector2(s.x - 32.0, y - 12.0), 21.0], "B": [Vector2(s.x - 78.0, y + 14.0), 21.0], "menu": [Vector2(s.x - 22.0, 14.0), 15.0], "map": [Vector2(s.x - 60.0, 14.0), 15.0]}; queue_redraw(); return Rect2(0, 0, s.x, s.y)
var dir: int: ## direction held now, or -1
	get: return DN.find(dirs[dirs.size() - 1]) if not dirs.is_empty() else -1
func is_held(k: String) -> bool: return held.has(k)
func _press(k: String) -> void:
	if held.has(k): return
	held[k] = true; queue_redraw()
	if k in DN: dirs.erase(k); dirs.append(k); rep = 0.38
	key.emit(k)
	if mode != "none" and used_touch and k in ["A", "B"]: Input.vibrate_handheld(12)
func _release(k: String) -> void: held.erase(k); dirs.erase(k); queue_redraw()
func _process(dt: float) -> void:
	if not dirs.is_empty():
		rep -= dt
		if rep <= 0.0: rep = 0.11; key.emit("~" + dirs[dirs.size() - 1])
func _what(p: Vector2) -> String:
	if mode == "none": return "world"
	for k in btn:
		if quiet and mode == "over" and (k == "menu" or k == "map"): continue
		if p.distance_to(btn[k][0]) < btn[k][1] + (9.0 if k == "A" or k == "B" else 5.0): return k
	if p.distance_to(pad) < 60.0: return "pad"
	return "world" if deck.size.y == 0.0 or p.y < deck.position.y else "none"
func _steer(p: Vector2) -> void:
	var v := p - pad; var k := ""
	if v.length() > 7.0: k = ("right" if v.x > 0 else "left") if absf(v.x) > absf(v.y) else ("down" if v.y > 0 else "up")
	for d in DN: if d != k and held.has(d): _release(d)
	if k != "": _press(k)
func _input(e: InputEvent) -> void:
	if e is InputEventKey:
		if e.echo or not KEYS.has(e.keycode): return
		if e.pressed: _press(KEYS[e.keycode])
		else: _release(KEYS[e.keycode])
	elif e is InputEventScreenTouch:
		if e.pressed and not used_touch: used_touch = true; if mode == "none": mode = "over"; queue_redraw()
		if e.pressed: _down(e.index, e.position)
		else: _up(e.index, e.position)
	elif e is InputEventScreenDrag: _slide(e.index, e.position)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.pressed: _down(99, e.position)
		else: _up(99, e.position)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION: _slide(99, e.position)
func _down(i: int, p: Vector2) -> void:
	var w := _what(p); touch[i] = [w, p, p, false]
	if w == "pad": _steer(p)
	elif w == "world": touched.emit(p)
	elif w != "none": _press(w)
func _up(i: int, p: Vector2) -> void:
	if not touch.has(i): return
	var t: Array = touch[i]; touch.erase(i)
	if t[0] == "pad":
		for d in DN: if held.has(d): _release(d)
	elif t[0] == "world": lifted.emit(p, t[1], t[3])
	elif t[0] != "none": _release(t[0])
func _slide(i: int, p: Vector2) -> void:
	if not touch.has(i): return
	var t: Array = touch[i]; t[2] = p
	if t[1].distance_to(p) > 6.0: t[3] = true
	if t[0] == "pad": _steer(p)
	elif t[0] == "world": dragged.emit(p, t[1])
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT or w == NOTIFICATION_WM_WINDOW_FOCUS_OUT: held.clear(); dirs.clear(); touch.clear(); queue_redraw()
func _disc(c: Vector2, r: float, col: Color) -> void: # crisp circle
	c = c.round()
	for y in range(-int(r), int(r) + 1): var w := floorf(sqrt(r * r - y * y)); draw_rect(Rect2(c.x - w, c.y + y, w * 2.0 + 1.0, 1), col)
func _draw() -> void:
	if mode == "none": return
	var f: Font = load("res://art/font.fnt"); var al := 1.0 if mode == "deck" else 0.55
	if mode == "deck":
		draw_rect(deck, Color("d8d4e4")); draw_rect(Rect2(deck.position, Vector2(size.x, 3)), INK); draw_rect(Rect2(deck.position + Vector2(0, 3), Vector2(size.x, 2)), Color("ffffff")); draw_rect(Rect2(deck.position + Vector2(0, 5), Vector2(size.x, 7)), Color("a02c50")); draw_rect(Rect2(deck.position + Vector2(0, 12), Vector2(size.x, 1)), Color("b4aec8"))
		for i in 5: var a := Vector2(size.x - 14.0 - i * 7.0, size.y - 12.0); for k in 3: draw_rect(Rect2(a + Vector2(-k * 3, k * -3 + 2), Vector2(3, 3)), Color("b4aec8"))
	# d-pad
	var p := pad.round(); var ink := Color(INK, al); var body := Color("3a3d56") if mode == "deck" else Color(0.23, 0.24, 0.34, al)
	if mode == "deck": _disc(p, 46.0, Color("c6c0d6"))
	draw_rect(Rect2(p + Vector2(-14, -40), Vector2(28, 80)), ink); draw_rect(Rect2(p + Vector2(-40, -14), Vector2(80, 28)), ink); draw_rect(Rect2(p + Vector2(-12, -38), Vector2(24, 76)), body); draw_rect(Rect2(p + Vector2(-38, -12), Vector2(26, 24)), body); draw_rect(Rect2(p + Vector2(12, -12), Vector2(26, 24)), body)
	for i in 4:
		var u := Vector2(Hole.DX[i], Hole.DY[i]); var on := held.has(DN[i]); var c := p + u * 26.0; var w := Vector2(-u.y, u.x)
		if on: draw_rect(Rect2(c - Vector2(12, 12), Vector2(24, 24)), Color(0.13, 0.14, 0.22, al))
		else: draw_rect(Rect2(c - Vector2(12, 12), Vector2(24, 2)) if i != 2 else Rect2(c + Vector2(-12, -12), Vector2(0, 0)), Color(0.45, 0.47, 0.62, al))
		draw_colored_polygon(PackedVector2Array([c + u * 6.0, c + w * 5.0 - u * 3.0, c - w * 5.0 - u * 3.0]), Color(0.8, 0.8, 0.9, al))
	for k in btn:
		if quiet and mode == "over" and (k == "menu" or k == "map"): continue
		var c: Vector2 = btn[k][0].round(); var r: float = btn[k][1]; var on := held.has(k)
		if k == "A" or k == "B":
			_disc(c, r + 2.0, ink); _disc(c + Vector2(0, 0), r, Color(0.48, 0.1, 0.24, al)); _disc(c + Vector2(0, 0 if on else -2), r - 1.0, Color(0.8, 0.22, 0.42, al)); draw_string(f, c + Vector2(-2, 4 if on else 2), k, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
			var h: String = hint.get(k, "")
			if h != "": var w := f.get_string_size(h, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x; var q := Vector2(clampf(c.x - w / 2.0, 3.0, size.x - w - 3.0), c.y + r + 12.0).round(); draw_string(f, q, h, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, INK if mode == "deck" else Color.WHITE)
		else:
			var q := Rect2(c - Vector2(16, 6), Vector2(33, 13)); draw_rect(q, ink); draw_rect(q.grow(-1), Color(0.36, 0.38, 0.52, al) if not on else Color(0.2, 0.2, 0.3, al)); var s: String = k.to_upper(); var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x; draw_string(f, Vector2(c.x - floorf(w / 2.0) + 1.0, c.y + 4.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
