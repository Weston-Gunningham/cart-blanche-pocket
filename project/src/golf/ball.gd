class_name Ball extends RefCounted
## One ball's whole state. Positions are pixels inside its hole.
enum { REST, ROLL, HELD, CUP, SPLASH, OUT }
var x := 0.0
var y := 0.0
var z := 0.0
var vx := 0.0
var vy := 0.0
var vz := 0.0
var st := REST
var lx := 0.0 ## where the shot began, for penalties
var ly := 0.0
var run := 0 ## steps since the shot
var still := 0
var ramp := -1
var led := -1
var boost := 0 ## steps until a boost or jelly can fire again
var imm := 0 ## steps until pipes work again
var lip := 0
# held: hidden in a pipe, or flying along an arc
var hold := 0.0
var hold_t := 0.0
var arc := 0.0
var hx := 0.0
var hy := 0.0
var ex := 0.0
var ey := 0.0
var evx := 0.0
var evy := 0.0
var how := "" ## what is carrying it

func copy() -> Ball:
	var b := Ball.new()
	b.x = x; b.y = y; b.z = z; b.vx = vx; b.vy = vy; b.vz = vz; b.st = st; b.lx = lx; b.ly = ly
	return b

func put(px: float, py: float) -> void:
	x = px; y = py; z = 0.0; vx = 0.0; vy = 0.0; vz = 0.0; st = REST; lx = px; ly = py; how = ""

func shoot(ang: float, power: float) -> void:
	var v := Hole.power_speed(power)
	lx = x; ly = y; vx = cos(ang) * v; vy = sin(ang) * v; vz = 0.0; z = 0.0
	st = ROLL; run = 0; still = 0; ramp = -1; led = -1; boost = 0; imm = 0; lip = 0; how = ""
