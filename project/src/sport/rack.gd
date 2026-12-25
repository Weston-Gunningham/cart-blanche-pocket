class_name Rack extends RefCounted
## One lane: a ball and ten pins, as discs seen from above, in fixed small steps so that every phone sees the same crash.
## Places are across from the middle of the lane, and down the picture: the front pin stands at 62, the foul line is at 296.
const D := 1.0 / 240.0
const BALL := 4.92
const PIN := 2.76
const LONG := 4.7 ## how far a falling pin reaches
const HALF := 24.0 ## beyond this is the gutter
const HEFT := 4.3 ## a ball weighs this many pins
var b := Vector2.ZERO
var bv := Vector2.ZERO
var bend := 0.0
var at := PackedVector2Array()
var v := PackedVector2Array()
var fell := PackedFloat32Array() ## seconds since it began to fall, -1 while it stands
var gone := 0 ## pins that were cleared away before this throw, one bit each
var t := 0.0
var rolled := 0.0
var in_gutter := false
var struck := -1.0 ## when it met the first pin
var over := false
var ev: Array = [] ## [what, how loud], for whoever listens
func _init() -> void: at.resize(10); v.resize(10); fell.resize(10); set_up(0)
static func home(k: int) -> Vector2:
	var r := 0
	while k > r: k -= r + 1; r += 1
	return Vector2((k - r * 0.5) * 13.9, 62.0 - r * 12.0)
func set_up(missing: int) -> void:
	gone = missing; for k in 10: at[k] = home(k); v[k] = Vector2.ZERO; fell[k] = -1.0
func roll(x: float, turned: float, speed: float, curve: float) -> void: b = Vector2(x, 290.0); bv = Vector2(sin(turned), -cos(turned)) * speed; bend = curve; t = 0.0; rolled = 0.0; in_gutter = false; struck = -1.0; over = false; ev = []
func down() -> int: ## the pins that are not standing any more, one bit each
	var m := gone; for k in 10: if fell[k] >= 0.0: m |= 1 << k
	return m
func step() -> void:
	if over: return
	t += D; var s := bv.length() * D; rolled += s
	if b.y > -20.0:
		if not in_gutter and rolled > 105.0 and struck < 0.0: bv.x += bend * D
		b += bv * D
		if not in_gutter and absf(b.x) > HALF and b.y > 70.0: in_gutter = true; b.x = signf(b.x) * 28.0; bv = Vector2(0, -bv.length()); ev.append(["gutter", 1.0])
	if b.y > 78.0: return
	for k in 10:
		if gone >> k & 1 == 1 or at[k].y < -14.0: continue
		if fell[k] >= 0.0: fell[k] += D
		if v[k] != Vector2.ZERO:
			var q := v[k].length() - 85.0 * D; v[k] = v[k].normalized() * q if q > 0.0 else Vector2.ZERO; at[k] += v[k] * D
			if absf(at[k].x) > 30.5: at[k].x = signf(at[k].x) * 30.5; v[k].x *= -0.55
		if not in_gutter and b.y > -10.0:
			var d := at[k] - b; var reach := BALL + _wide(k)
			if d.length_squared() < reach * reach:
				var u := d.normalized(); var into := (bv - v[k]).dot(u)
				if into > 0.0:
					v[k] += u * into * 1.68 * HEFT / (HEFT + 1.0); bv -= u * into * 1.68 / (HEFT + 1.0); _hit(k, into)
					if struck < 0.0: struck = t
	for i in 9:
		if gone >> i & 1 == 1 or at[i].y < -14.0: continue
		for j in range(i + 1, 10):
			if gone >> j & 1 == 1 or v[i] == Vector2.ZERO and v[j] == Vector2.ZERO: continue
			var d := at[j] - at[i]; var reach := _wide(i) + _wide(j)
			if d.length_squared() > reach * reach: continue
			var u := d.normalized(); var into := (v[i] - v[j]).dot(u)
			if into > 0.5: v[i] -= u * into * 0.8; v[j] += u * into * 0.8; _hit(i, into * 0.8); _hit(j, into * 0.8)
	if t > 9.0 or b.y < 0.0 and (struck < 0.0 or t > struck + 0.6 and _still()) or struck >= 0.0 and t > struck + 2.6: over = true
func _wide(k: int) -> float: return PIN if fell[k] < 0.0 else lerpf(PIN, LONG, minf(1.0, fell[k] / 0.1))
func _hit(k: int, into: float) -> void:
	if fell[k] < 0.0 and v[k].length() > 13.0: fell[k] = 0.0; ev.append(["pins", clampf(into / 120.0, 0.2, 1.0)])
func _still() -> bool:
	for k in 10: if gone >> k & 1 == 0 and at[k].y > -14.0 and v[k].length() > 14.0: return false
	return true
