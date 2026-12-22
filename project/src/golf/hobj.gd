class_name HObj extends RefCounted
## A moving or magic thing on a hole. Everything it does is a function of the shared clock.
var kind := ""
var skin := ""
var a := Vector2.ZERO ## pixels
var b := Vector2.ZERO
var has_b := false
var r := 8.0
var f := 0.0
var per := 3.0
var open := 0.6
var ph := 0.0
var sp := 1.0
var arms := 2
var osc := 0.0
var yaw := 0.0
var hub := 7.0
var r0 := 0.0
var inn := 0.0
var dir := -1
var col := 0
var minv := 230.0
var ax := 0 ## tilt axis: 0 sideways, 1 up and down
var on := 0.5
var loop := false
var big := false
var pts: PackedVector2Array = []
var cum: PackedFloat64Array = []
var rect := Rect2() ## for gates and zones

static func frac(v: float) -> float:
	return v - floorf(v)

## 0 open .. 1 shut
func shut(t: float) -> bool:
	return frac(t / per + ph) > open

func lift(t: float) -> float: ## 1 fully open, 0 down, for drawing
	var k := frac(t / per + ph)
	if k > open: return maxf(0.0, 1.0 - (k - open) * per / 0.08)
	if k > open - 0.22 / per: return 1.0 - 0.18 * absf(sin(t * 60.0))
	return minf(1.0, k * per / 0.18)

func mill_shut(t: float) -> bool:
	var k := frac(t / per + ph)
	return k < 0.17 or k > 0.83

func live(t: float) -> bool: ## wind and geysers
	return frac(t / per + ph) < on

func swing_x(t: float) -> float:
	return sin(TAU * (t / per + ph))

func pos(t: float) -> Vector2:
	if kind == "swing": return (a + b) * 0.5 + (b - a) * 0.5 * swing_x(t)
	var n := pts.size(); var total: float = cum[n - 1]; var s := t * sp + ph * total * (1.0 if loop else 2.0)
	if loop: s = fposmod(s, total)
	else:
		s = fposmod(s, total * 2.0)
		if s > total: s = total * 2.0 - s
	for i in range(1, n):
		if s <= cum[i]: return pts[i - 1].lerp(pts[i], (s - cum[i - 1]) / maxf(0.001, cum[i] - cum[i - 1]))
	return pts[n - 1]

func angle(t: float) -> float:
	if osc > 0.0: return yaw + osc * sin(sp * t + ph * TAU)
	return yaw + sp * t

func omega(t: float) -> float:
	if osc > 0.0: return osc * sp * cos(sp * t + ph * TAU)
	return sp
