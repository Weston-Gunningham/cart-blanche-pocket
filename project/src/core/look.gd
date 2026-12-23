class_name Look extends RefCounted
## Puts a person together from the parts sheet and swaps in their colours.
const SKIN := [["ffdcc0", "e0aa8a", "ffb0b0"], ["f2c29b", "d1926b", "f0a08a"], ["c98a5e", "a0683f", "c87858"], ["a86a42", "7d4a2c", "b06048"], ["6e4128", "4c2a1a", "864c38"]]
const HAIRC := [["5a3521", "3b2014"], ["2a2a38", "15151f"], ["f4d35e", "c79a2a"], ["c8512e", "8a2f1a"], ["d8d8e0", "a0a0b0"], ["ff8ac0", "c4508a"], ["4aa3e0", "2a6aa8"], ["5cc45a", "2f8a3f"]]
const CLOTH := [["e2443b", "a3262e"], ["4aa3e0", "2a6aa8"], ["3fa34d", "1f6b3a"], ["ffd23f", "d99a1c"], ["9b5de5", "6a2fb0"], ["ff8a3d", "c2551a"], ["f8f8f0", "c8ccd8"], ["ff8ac0", "c4508a"], ["2a2d44", "1a1c2c"], ["57e6c0", "2a9c84"]]
const CLOTHN := ["Red", "Sky", "Green", "Gold", "Purple", "Orange", "White", "Pink", "Black", "Mint"]
const PANTS := [["3b5dc9", "29366f"], ["4a5170", "2f3450"], ["c8a878", "957a50"], ["5b3a29", "3a2418"], ["f8f8f0", "c8ccd8"]]
const PAINT := [["e2443b", "a3262e", "ff8a7a"], ["4aa3e0", "2a6aa8", "a0dcff"], ["5cc45a", "2f8a3f", "a8f088"], ["ffd23f", "d99a1c", "fff0a0"], ["9b5de5", "6a2fb0", "c8a0ff"], ["ff8ac0", "c4508a", "ffc8e0"], ["f8f8f0", "c8ccd8", "ffffff"], ["2a2d44", "1a1c2c", "565f78"]]
const PAINTN := ["Cherry", "Sky", "Lime", "Taxi", "Grape", "Bubblegum", "Pearl", "Midnight"]
const HAIRN := ["None", "Short", "Long", "Curly", "Ponytail", "Bun"]
const HATN := ["No hat", "Cap", "Visor", "Bucket hat", "Propeller hat", "Cowboy hat", "Crown", "Dino hood", "Party hat"]
const BALLN := ["Plain Jane", "Lemon Drop", "Beach Ball", "Eight Ball", "Ladybug", "Melon", "Jawbreaker", "Meatball", "Sprinkle", "Pearl", "Puffer", "Cannonball", "Dino Egg", "Molten", "Fossil", "Amber", "Moonrock", "Neon", "Disco", "Black Hole", "Planet", "Eyeball", "Golden", "Rainbow"]
static var _people: Image
static var _carts: Image
static var _tex := {}
static func make(s := 1, h := 1, hc := 0, sh := 0, pa := 0, hat := 0, hatc := 1, paint := 0, ball := 0) -> Dictionary:
	return {"s": s, "h": h, "hc": hc, "sh": sh, "pa": pa, "hat": hat, "hatc": hatc, "paint": paint, "ball": ball}
static func clean(d) -> Dictionary: ## anything that came over the network
	var o := make(); var top := {"s": 4, "h": 5, "hc": 7, "sh": 9, "pa": 4, "hat": 8, "hatc": 9, "paint": 7, "ball": 23}
	if d is Dictionary:
		for k in o: if d.has(k) and (d[k] is float or d[k] is int): o[k] = clampi(int(d[k]), 0, top[k])
	return o
static func _load() -> void:
	if _people: return
	_people = (load("res://art/people.png") as Texture2D).get_image(); _people.convert(Image.FORMAT_RGBA8); _carts = (load("res://art/carts.png") as Texture2D).get_image(); _carts.convert(Image.FORMAT_RGBA8)
static func _keys(l: Dictionary) -> Array:
	return ["", SKIN[l.s][0], SKIN[l.s][1], HAIRC[l.hc][0], HAIRC[l.hc][1], CLOTH[l.sh][0], CLOTH[l.sh][1], PANTS[l.pa][0], PANTS[l.pa][1], CLOTH[l.hatc][0], CLOTH[l.hatc][1], PAINT[l.paint][0], PAINT[l.paint][1], PAINT[l.paint][2], SKIN[l.s][2]].map(func(c): return Color(c) if c != "" else Color.WHITE)
static func _swap(im: Image, l: Dictionary) -> void:
	var d := im.get_data(); var ks := _keys(l); var i := 0; var n := d.size()
	while i < n:
		if d[i + 2] == 254 and d[i + 1] == 1 and d[i + 3] > 0:
			var c: Color = ks[clampi(d[i] / 10, 1, 14)]; d[i] = c.r8; d[i + 1] = c.g8; d[i + 2] = c.b8
		i += 4
	im.set_data(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8, d)
static func _part(im: Image, row: int, column: int, at: Vector2i) -> void: im.blend_rect(_people, Rect2i(column * 16, row * 24, 16, 24), at)
static func _person(im: Image, l: Dictionary, body: int, dir: int, x: int, y: int, bob: int) -> void:
	_part(im, 0, body, Vector2i(x, y)); _part(im, 1, dir, Vector2i(x, y + bob))
	if l.h > 0 and l.hat != 7: _part(im, 2 + l.h, dir, Vector2i(x, y + bob))
	if l.hat > 0: _part(im, 8 + l.hat, dir, Vector2i(x, y + bob))
## 9 frames, 16x24: down, down step, up, up step, side, side step, putt down, putt up, putt side (sides face left)
static func people(l: Dictionary) -> Texture2D:
	var k := "p" + str(l.s, l.h, l.hc, l.sh, l.pa, l.hat, l.hatc)
	if _tex.has(k): return _tex[k]
	_load(); var im := Image.create_empty(144, 24, false, Image.FORMAT_RGBA8)
	for i in 9: _person(im, l, i, [0, 0, 1, 1, 2, 2, 0, 1, 2][i], i * 16, 0, 1 if i == 1 or i == 3 or i == 5 else 0)
	_swap(im, l); _tex[k] = ImageTexture.create_from_image(im); return _tex[k]
## One of sixteen sides, two frames of 40x50 next to each other. The cart's middle on the ground is at (20, 40)
static func side(a: float) -> int: return posmod(roundi(a / (PI / 8)), 16)
static func cart(l: Dictionary, q: int) -> Texture2D:
	var k := "c" + str(l.s, l.h, l.hc, l.sh, l.hat, l.hatc, l.paint, "/", q)
	if _tex.has(k): return _tex[k]
	_load(); var im := Image.create_empty(80, 50, false, Image.FORMAT_RGBA8); var c := cos(q * PI / 8); var s := sin(q * PI / 8); var d := 2 if absf(s) < 0.5 else (0 if s > 0.0 else 1); var m := Image.create_empty(16, 24, false, Image.FORMAT_RGBA8); _person(m, l, d * 2, d, 0, 0, 0)
	if d == 2 and c > 0.0: m.flip_x()
	for f in 2: im.blend_rect(_carts, Rect2i(q * 40, f * 100, 40, 50), Vector2i(f * 40, 0)); im.blend_rect(m, Rect2i(0, 0, 16, 18), Vector2i(f * 40 + roundi(12.0 - 3.0 * c), roundi(13.0 - 1.35 * s) - f)); im.blend_rect(_carts, Rect2i(q * 40, f * 100 + 50, 40, 50), Vector2i(f * 40, 0))
	_swap(im, l); _tex[k] = ImageTexture.create_from_image(im); return _tex[k]
static func random(r: RandomNumberGenerator) -> Dictionary:
	return make(r.randi() % 5, 1 + r.randi() % 5, [0, 1, 1, 2, 3, 4, 0][r.randi() % 7], r.randi() % 10, r.randi() % 4, [0, 0, 0, 1, 2, 3, 5][r.randi() % 7], r.randi() % 10, r.randi() % 8, 0)
const RIVALS := [{"s": 0, "h": 3, "hc": 3, "sh": 5, "pa": 0, "hat": 4, "hatc": 1, "paint": 2, "ball": 5}, {"s": 2, "h": 1, "hc": 1, "sh": 1, "pa": 2, "hat": 3, "hatc": 3, "paint": 3, "ball": 1}, {"s": 4, "h": 5, "hc": 4, "sh": 4, "pa": 4, "hat": 6, "hatc": 4, "paint": 4, "ball": 9}, {"s": 1, "h": 1, "hc": 1, "sh": 2, "pa": 1, "hat": 7, "hatc": 2, "paint": 7, "ball": 13}]
