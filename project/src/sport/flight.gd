class_name Flight extends RefCounted
## A ball through the air, worked out to its last bounce the moment it is hit, so every phone sees the same path.
## Places are (across, along, height), measured from the middle of the net, in dots and seconds.
var t0 := 0.0
var legs: Array = [] ## [seconds after the hit, place, speed]
var ev: Array = [] ## [seconds, what, place]: over, net, floor
var G := 300.0
var r := 3.0
## o: r ball size, net its height, low where the net starts, post how far it reaches, up and on what a bounce keeps, g gravity
func _init(t: float, p: Vector3, v: Vector3, o := {}) -> void:
	t0 = t; G = o.get("g", 300.0); r = o.get("r", 3.0)
	var net: float = o.get("net", 13.0); var low: float = o.get("low", -9.0); var post: float = o.get("post", 98.0); var up: float = o.get("up", 0.7); var on: float = o.get("on", 0.72); var s := 0.0
	for k in 8:
		legs.append([s, p, v])
		var tf := (v.z + sqrt(maxf(0.0, v.z * v.z + 2.0 * G * maxf(0.0, p.z - r)))) / G; var tn := -p.y / v.y if absf(v.y) > 0.5 else -1.0
		if tn > 0.002 and tn < tf:
			var q := _fly(p, v, tn)
			if absf(q.x) < post and q.z - r * 0.6 < net and q.z + r * 0.6 > low: ## into the net, and down it goes
				ev.append([s + tn, "net", q]); s += tn; var b := signf(p.y); p = Vector3(q.x, b * 1.6, q.z); v = Vector3(v.x * 0.25, b * minf(24.0, absf(v.y) * 0.1), minf(0.0, v.z * 0.2)); continue
			ev.append([s + tn, "over", q])
		var f := _fly(p, v, tf); ev.append([s + tf, "floor", f]); s += tf; p = Vector3(f.x, f.y, r); v = Vector3(v.x * on, v.y * on, (G * tf - v.z) * up)
		if v.z < 18.0: legs.append([s, p, Vector3.ZERO]); break
func _fly(p: Vector3, v: Vector3, t: float) -> Vector3: return Vector3(p.x + v.x * t, p.y + v.y * t, p.z + v.z * t - 0.5 * G * t * t)
func _leg(t: float) -> Array:
	var l: Array = legs[0]
	for q in legs: if q[0] <= t: l = q
	return l
func at(t: float) -> Vector3: var l := _leg(t); return l[1] if l[2] == Vector3.ZERO else _fly(l[1], l[2], maxf(0.0, t - l[0]))
func speed(t: float) -> Vector3: var l := _leg(t); return l[2] - Vector3(0, 0, G * maxf(0.0, t - l[0])) if l[2] != Vector3.ZERO else Vector3.ZERO
func first(what: String) -> Array: ## the first time something happens, or an empty list
	for e in ev: if e[1] == what: return e
	return []
## The speed that brings a ball from a place to a spot on the ground after so many seconds
static func toward(p: Vector3, to: Vector2, secs: float, ball: float, grav := 300.0) -> Vector3: return Vector3((to.x - p.x) / secs, (to.y - p.y) / secs, (ball - p.z) / secs + 0.5 * grav * secs)
