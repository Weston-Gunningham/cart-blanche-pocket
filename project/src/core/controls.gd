class_name Controls extends Node2D
## Thumbs, mouse and keyboard. Nothing is drawn for walking: a thumb that slides anywhere is a stick, right where it landed.
signal key(k: String)            ## A, B, menu, map, join, up, right, down, left (~ in front when a direction repeats)
signal tapped(p: Vector2)
signal pulled(p: Vector2, from: Vector2) ## while aiming
signal let_go
signal flicked(v: Vector2)      ## a finger that leaves the glass in a hurry, during a match: which way, and how hard up to 1
signal slid(dy: float)           ## a finger moving over an open panel
const INK := Color("1a1c2c")
const DN := ["up", "right", "down", "left"]
const KEYS := {KEY_UP: "up", KEY_RIGHT: "right", KEY_DOWN: "down", KEY_LEFT: "left", KEY_W: "up", KEY_D: "right", KEY_S: "down", KEY_A: "left", KEY_Z: "A", KEY_ENTER: "A", KEY_KP_ENTER: "A", KEY_SPACE: "A", KEY_E: "A", KEY_X: "B", KEY_SHIFT: "B", KEY_BACKSPACE: "B", KEY_Q: "B", KEY_ESCAPE: "menu", KEY_TAB: "menu", KEY_M: "map", KEY_C: "join", KEY_F: "join"}
const REACH := 26.0 ## how far a thumb slides for full speed
var size := Vector2(234, 416)
var safe := Rect2() ## what is left between a phone's notch and its home bar
var held := {} ## key name -> true
var dirs: Array[String] = [] ## arrows held, most recent last
var rep := 0.0
var fingers := {} ## finger -> {from, now, kind, t, b}. Kinds: "" not sure yet, stick, aim, panel
var aiming := false ## a slide pulls the shot back instead of walking
var flicks := false ## quick swipes count as swings
var panel := false ## something is open on top
var thumbs := DisplayServer.is_touchscreen_available() ## played with fingers
var spots := {} ## name -> Rect2 of the buttons showing now
var words := {} ## name -> text on it
var look := {} ## whose cart and clothes the button shows
var riding := false: ## in a cart, so the round button gets you out
	set(v):
		if v != riding: riding = v; queue_redraw()
func set_size(s: Vector2, r: Rect2) -> void: size = s; safe = r; fingers.clear(); held.clear(); dirs.clear(); _place()
var stick: Vector2: ## up to 1 long
	get:
		var v := Vector2(int(held.has("right")) - int(held.has("left")), int(held.has("down")) - int(held.has("up")))
		if v != Vector2.ZERO: return v.normalized()
		for i in fingers:
			var f: Dictionary = fingers[i]
			if f.kind == "stick" and not (flicks and f.t < 0.09): v = f.now - f.from; return v.normalized() * clampf((v.length() - 3.0) / (REACH - 3.0), 0.0, 1.0)
		return Vector2.ZERO
var dir: int: ## arrow held now, or -1
	get: return DN.find(dirs[dirs.size() - 1]) if not dirs.is_empty() else -1
var peeking: bool: ## a still finger, or the up arrow
	get:
		if held.has("up"): return true
		for i in fingers: if fingers[i].kind == "" and fingers[i].t > 0.22 and fingers[i].b == "": return true
		return false
func is_held(k: String) -> bool: return held.has(k)
func show_buttons(w: Dictionary) -> void: ## name -> text. menu, map, ride, leave, act, join
	if w == words: return
	words = w; _place()
func _place() -> void:
	spots = {}; var a := safe
	for k in words:
		match k:
			"menu": spots[k] = Rect2(a.position + Vector2(5, 5), Vector2(25, 25))
			"map": spots[k] = Rect2(a.position + Vector2(35, 5), Vector2(25, 25))
			"ride", "leave": spots[k] = Rect2(a.end - Vector2(60, 62), Vector2(53, 53))
			"act", "join": var w := _wide(words[k]) + 26.0; spots[k] = Rect2(Vector2(a.end.x - w - 7.0, a.end.y - (126.0 if k == "join" and words.has("act") else 94.0)), Vector2(w, 25))
	queue_redraw()
func _wide(s: String) -> float: return (load("res://art/font.fnt") as Font).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
func _press(k: String) -> void:
	if held.has(k): return
	held[k] = true
	if k in DN: dirs.erase(k); dirs.append(k); rep = 0.38
	key.emit(k)
func _release(k: String) -> void: held.erase(k); dirs.erase(k)
func _process(dt: float) -> void:
	for i in fingers: fingers[i].t += dt
	if not dirs.is_empty():
		rep -= dt
		if rep <= 0.0: rep = 0.11; key.emit("~" + dirs[dirs.size() - 1])
func _input(e: InputEvent) -> void:
	if e is InputEventKey:
		if e.echo or not KEYS.has(e.keycode): return
		if e.pressed: _press(KEYS[e.keycode])
		else: _release(KEYS[e.keycode])
	elif e is InputEventScreenTouch:
		if not thumbs: thumbs = true; queue_redraw()
		if e.pressed: _down(e.index, e.position)
		else: _up(e.index, e.position)
	elif e is InputEventScreenDrag: _slide(e.index, e.position)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.pressed: _down(99, e.position)
		else: _up(99, e.position)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION: _slide(99, e.position)
func _down(i: int, p: Vector2) -> void:
	var b := ""
	if not panel: for k in spots: if spots[k].grow(5.0).has_point(p): b = k
	fingers[i] = {"from": p, "now": p, "kind": "panel" if panel else "", "t": 0.0, "b": b, "far": false, "hist": [[0.0, p]]}
	if b != "": queue_redraw()
func _slide(i: int, p: Vector2) -> void:
	if not fingers.has(i): return
	var f: Dictionary = fingers[i]; var was: Vector2 = f.now; f.now = p; var far: float = f.from.distance_to(p); f.hist.append([f.t, p]); if f.hist.size() > 12: f.hist.pop_front()
	if far > 6.0: f.far = true
	match f.kind:
		"": if far > (9.0 if f.b != "" else 5.0):
			f.kind = "aim" if aiming else "stick"
			if f.b != "": f.b = ""; queue_redraw()
			if f.kind == "aim": pulled.emit(p, f.from)
		"aim": pulled.emit(p, f.from)
		"panel": if f.far: slid.emit(p.y - was.y)
	if f.kind == "stick" and far > REACH: f.from = p + (f.from - p).normalized() * REACH ## the stick follows, so turning back is quick
func _up(i: int, p: Vector2) -> void:
	if not fingers.has(i): return
	var f: Dictionary = fingers[i]; fingers.erase(i)
	if flicks and f.b == "" and f.kind != "panel":
		var v := _whip(f, p)
		if v != Vector2.ZERO: flicked.emit(v); return
	if f.b != "":
		queue_redraw(); if thumbs: Input.vibrate_handheld(12)
		key.emit({"menu": "menu", "map": "map", "ride": "B", "leave": "B", "act": "A", "join": "join"}[f.b])
	elif f.kind == "aim": let_go.emit()
	elif f.kind == "" and f.t < 0.6 or f.kind == "panel" and not f.far: tapped.emit(p)
func _whip(f: Dictionary, p: Vector2) -> Vector2: ## how fast was it going over its last tenth of a second?
	var a: Array = f.hist[0]
	for h in f.hist: if f.t - h[0] > 0.085: a = h
	var d: Vector2 = p - a[1]; var s := d.length() / maxf(0.03, f.t - a[0])
	return d.normalized() * clampf((s - 120.0) / 620.0, 0.05, 1.0) if d.length() > 9.0 and s > 170.0 else Vector2.ZERO
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT or w == NOTIFICATION_WM_WINDOW_FOCUS_OUT: held.clear(); dirs.clear(); fingers.clear(); queue_redraw()
# ---- the few buttons there are, small and see-through
func _plate(r: Rect2, c: Color) -> void: draw_rect(Rect2(r.position + Vector2(2, 0), r.size - Vector2(4, 0)), c); draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(1, r.size.y - 2)), c); draw_rect(Rect2(Vector2(r.end.x - 2, r.position.y + 1), Vector2(1, r.size.y - 2)), c); draw_rect(Rect2(r.position + Vector2(0, 2), Vector2(1, r.size.y - 4)), c); draw_rect(Rect2(Vector2(r.end.x - 1, r.position.y + 2), Vector2(1, r.size.y - 4)), c)
func _draw() -> void:
	if panel: return
	var f: Font = load("res://art/font.fnt"); var down := {}
	for i in fingers: down[fingers[i].b] = true
	for k in spots:
		var r: Rect2 = Rect2(spots[k].position.round(), spots[k].size.round()); var on := down.has(k); var c := r.get_center().floor(); var w := Color(1, 1, 1, 0.92)
		match k:
			"menu": _plate(r, Color(0.07, 0.08, 0.16, 0.8 if on else 0.42)); for y in [-5, 0, 5]: draw_rect(Rect2(c.x - 6, c.y + y - 1, 13, 2), w)
			"map":
				_plate(r, Color(0.07, 0.08, 0.16, 0.8 if on else 0.42))
				for x in 3: draw_rect(Rect2(c.x - 7 + x * 5, c.y - 6 + (x % 2) * 2, 4, 11), w)
				draw_rect(Rect2(c.x + 1, c.y - 3, 3, 3), Color("e2443b"))
			"ride", "leave":
				var q := int(r.size.x / 2.0)
				for y in range(-q, q + 1): ## a dark disc with a light ring, so it never passes for a cart parked in the park
					var x := floorf(sqrt(q * q - y * y)); var n := q - 2; var m := floorf(sqrt(maxf(0.0, n * n - y * y))) if absi(y) <= n else -1.0
					draw_rect(Rect2(c.x - x, c.y + y, x * 2.0 + 1.0, 1), Color(0.07, 0.08, 0.16, 0.8 if on else 0.5))
					if m < 0.0: draw_rect(Rect2(c.x - x, c.y + y, x * 2.0 + 1.0, 1), Color(1, 1, 1, 0.75))
					else: draw_rect(Rect2(c.x - x, c.y + y, x - m, 1), Color(1, 1, 1, 0.75)); draw_rect(Rect2(c.x + m + 1.0, c.y + y, x - m, 1), Color(1, 1, 1, 0.75))
				if k == "ride" and not riding: draw_texture_rect_region(Look.cart(look, 10), Rect2(c.x - 20, c.y - 24, 40, 50), Rect2(0, 0, 40, 50))
				else: draw_texture_rect_region(Look.people(look), Rect2(c.x - 7, c.y - 14, 16, 24), Rect2(80, 0, 16, 24))
				if not thumbs: draw_string(f, c + Vector2(-2, 19), "X", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, w)
			"act", "join":
				_plate(r, INK); _plate(r.grow(-1), Color("ffd23f") if on else Color("fffdf0")); draw_string(f, Vector2(r.position.x + 13.0, c.y + 4.0), words[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, INK)
