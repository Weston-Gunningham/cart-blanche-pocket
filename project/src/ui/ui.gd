class_name UI extends Node2D
## Text, frames and the stack of open panels. Everything here is drawn by hand, once a frame.
const INK := Color("1a1c2c")
const PAPER := Color("fffdf0")
var font: Font = load("res://art/font.fnt")
var balls: Texture2D = load("res://art/balls.png")
var area := Rect2(0, 0, 234, 300) ## where menus go
var whole := Rect2(0, 0, 234, 300) ## all of the picture
var off := Vector2.ZERO ## where menus start, clear of a phone's notch
var row := 15.0 ## height of a line you can pick; taller for thumbs
var home := Vector2.ZERO
var stack: Array = []
var sfx: Sfx
var ctl: Controls
var t := 0.0
var hud: Callable
var iris := -1.0 ## 0 shut .. 1 open; below 0 means not drawn
var iris_at := Vector2.ZERO
var flash := 0.0
var toast: Array = [] ## [text, seconds, small text]
func _process(dt: float) -> void:
	t += dt; flash = maxf(0.0, flash - dt * 2.0)
	if not stack.is_empty(): stack[-1].tick(dt)
	if not toast.is_empty(): toast[1] -= dt; if toast[1] <= 0.0: toast = []
	queue_redraw()
func busy() -> bool: return not stack.is_empty()
func push(p: Panel_) -> Variant:
	p.ui = self; stack.append(p); if p.has_method("start"): p.call("start")
	return await p.done
func drop(p: Panel_) -> void: stack.erase(p)
func clear() -> void: ## closes everything without answering
	while not stack.is_empty(): stack[-1].finish(-1)
func key(k: String) -> void: if busy(): stack[-1].key(k)
func tap(p: Vector2) -> void: if busy(): stack[-1].tap(p - off)
func slide(dy: float) -> void: if busy(): stack[-1].slide(dy)
func say(s: String, who := "") -> Variant: return await push(Panel_.Talk.new(s, who))
func menu(items: Array, o := {}) -> int: var v = await push(Panel_.Menu.new(items, o)); return int(v) if v != null else -1
func ask(s: String, items: Array = ["YES", "NO"], who := "") -> int: ## text stays while you choose
	var k := Panel_.Talk.new(s, who); k.ui = self; k.hold = true; k.start(); stack.append(k)
	while is_instance_valid(self) and not k.over and (k.n < k.length() or k.i + 1 < k.pages.size()): await get_tree().process_frame
	if k.over: return -1
	var i := await menu(items, {"side": "low"}); k.finish(); return i
func letters(title: String, most: int, word := "", code := false) -> String: var v = await push(Panel_.Letters.new(title, most, word, code)); return v if v is String else ""
func wipe(open: bool, at := Vector2(-1, -1), secs := 0.4) -> void: ## a circle closing or opening
	iris_at = at if at.x >= 0.0 else whole.get_center(); var k := 0.0
	while k < 1.0: k = minf(1.0, k + get_process_delta_time() / secs); iris = k if open else 1.0 - k; await get_tree().process_frame
	if open: iris = -1.0
# ---- drawing
func box() -> Rect2: var w := minf(area.size.x - 6.0, 340.0); return Rect2(floorf((area.size.x - w) / 2.0), area.size.y - 48.0, w, 45)
func rect(r: Rect2, c: Color, fill := true) -> void: draw_rect(r, c, fill)
func oval(p: Vector2, rx: float, ry: float, c: Color) -> void:
	for y in range(-int(ry), int(ry) + 1): var w := floorf(rx * sqrt(maxf(0.0, 1.0 - y * y / (ry * ry)))); draw_rect(Rect2(floorf(p.x) - w, floorf(p.y) + y, w * 2.0 + 1.0, 1), c)
func width(s: String) -> float: return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
func text(p: Vector2, s: String, c := INK, shade := Color(0, 0, 0, 0)) -> void:
	p = p.round()
	if shade.a > 0.0: draw_string(font, p + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, shade)
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c)
func big(p: Vector2, s: String, k: float, c: Color, edge := INK, thick := 1) -> void: ## centred, k times as large, outlined
	var w := width(s) * k; var o := Vector2(floorf(p.x - w / 2.0), floorf(p.y)); draw_set_transform(o + home, 0.0, Vector2(k, k)); var e := float(thick) / k
	for d in [Vector2(-e, 0), Vector2(e, 0), Vector2(0, -e), Vector2(0, e), Vector2(-e, -e), Vector2(e, -e), Vector2(-e, e), Vector2(e, e), Vector2(0, e * 2.0), Vector2(e, e * 2.0), Vector2(-e, e * 2.0)]: draw_string(font, d, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, edge)
	draw_string(font, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c); draw_set_transform(home)
func outlined(p: Vector2, s: String, c := Color.WHITE) -> void:
	for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1)]: text(p + d, s, INK)
	text(p, s, c)
var props: Texture2D = load("res://art/props.png")
var parts := {}
func prop(n: String, base: Vector2, k: float) -> void: var r: Rect2 = parts[n]; draw_texture_rect_region(props, Rect2(base - Vector2(floorf(r.size.x * k / 2.0), r.size.y * k), r.size * k), r)
func fit(s: String, w: float) -> String:
	while s.length() > 1 and width(s) > w: s = s.left(-1)
	return s
func wrap(s: String, w: float) -> PackedStringArray:
	var out: PackedStringArray = []; var l := ""
	for word in s.split(" "):
		var n := word if l == "" else l + " " + word
		if l != "" and width(n) > w: out.append(l); l = word
		else: l = n
	out.append(l); return out
func frame(r: Rect2, c := PAPER) -> void: ## a cartridge-era window
	r = Rect2(r.position.round(), r.size.round()); var a := r.position; var z := r.size
	draw_rect(Rect2(a + Vector2(2, 0), z - Vector2(4, 0)), INK); draw_rect(Rect2(a + Vector2(0, 2), z - Vector2(0, 4)), INK); draw_rect(Rect2(a + Vector2(1, 1), z - Vector2(2, 2)), INK)
	draw_rect(Rect2(a + Vector2(2, 1), z - Vector2(4, 2)), Color("7fb0e8")); draw_rect(Rect2(a + Vector2(1, 2), z - Vector2(2, 4)), Color("7fb0e8")); draw_rect(Rect2(a + Vector2(3, 3), z - Vector2(6, 6)), Color("3a5fa8")); draw_rect(Rect2(a + Vector2(4, 4), z - Vector2(8, 8)), c)
func _draw() -> void:
	if hud.is_valid(): hud.call(self)
	if not toast.is_empty():
		var w := maxf(width(toast[0]), width(toast[2])) + 22.0; var y := minf(0.0, (toast[1] - 0.25) * 120.0); var r := Rect2(off.x + 5, off.y + 35 + y, w, 30 if toast[2] != "" else 19); frame(r, Color("f8e8c0")); text(r.position + Vector2(10, 13), toast[0], Color("5b3a29")); if toast[2] != "": text(r.position + Vector2(10, 24), toast[2], Color("a06a3a"))
	home = off; draw_set_transform(home)
	for p in stack: p.draw()
	home = Vector2.ZERO; draw_set_transform(home)
	if flash > 0.0: draw_rect(whole, Color(1, 1, 1, flash))
	if iris >= 0.0:
		var m := whole.size.length(); var r := iris * m * 0.62; var y := 0.0
		while y < whole.size.y: var d := y + 2.0 - iris_at.y; var w := floorf(sqrt(maxf(0.0, r * r - d * d)) / 4.0) * 4.0; draw_rect(Rect2(0, y, maxf(0.0, iris_at.x - w), 4), Color("0c0c16")); draw_rect(Rect2(iris_at.x + w, y, whole.size.x, 4), Color("0c0c16")); y += 4.0
