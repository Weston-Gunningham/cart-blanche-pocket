class_name Walker extends RefCounted
## Somebody on the grid: walking, riding, hopping, sliding, flying. One tile at a time, like the old handhelds.
const WALK := 4.4
const CART := [7.0, 9.5, 12.5]
var tile := Vector2i.ZERO
var from := Vector2.ZERO ## pixels
var to := Vector2.ZERO
var p := 1.0 ## progress of the current move
var speed := WALK
var dir := 2
var foot := 0
var riding := false
var gear := 0.0
var hop := 0.0 ## how high the current move jumps
var spin := 0.0 ## seconds left spinning
var spin_to := Vector2i.ZERO
var spin_up := false
var flat := 0.0 ## seconds left squashed
var poof := 0.0
var mood := ""
var mood_t := 0.0
var idle := 0.0
var look := {}
var name := ""
var route := PackedInt32Array()
var forced := -1 ## ice and belts keep pushing
var hidden := false
var free_pos = null ## set while putting: stands off the grid
var pose := -1
var swing := 0.0
var pose_ang := 0.0
var putt_at := Vector2.ZERO ## where the ball was
var back := 0.0 ## how far the club is drawn back
var on_sound := Callable()
var on_arrive := Callable()
var data := {} ## what a park golfer is about
var asked := false
var surefoot := false ## belts and pads don't move this one
var tier_done := false
var think := 1.0
var bump_t := 0.0
var gone := 0.0 ## seconds out of sight, inside a pipe
func _init(l := {}, n := "") -> void: look = l if not l.is_empty() else Look.make(); name = n
func put(t: Vector2i, d := -1) -> void: tile = t; from = Vector2(t) * 16.0; to = from; p = 1.0; route = []; forced = -1; hop = 0.0; gear = 0.0; if d >= 0: dir = d
var pos: Vector2: ## the point between the feet
	get: return free_pos if free_pos != null else from.lerp(to, p) + Vector2(8, 14)
var busy: bool:
	get: return p < 1.0 or spin > 0.0
func lift() -> float: return 4.0 * hop * p * (1.0 - p) if p < 1.0 else 0.0
func say(s: String) -> void: if on_sound.is_valid(): on_sound.call(s)
func feel(m: String, t := 0.9) -> void: mood = m; mood_t = t
## Try to move one tile. Returns what is there.
func go(world: World, d: int) -> int:
	if busy or flat > 0.0: return World.BLOCK
	dir = d; var r := world.step(tile.x, tile.y, d); var k: int = r[0]
	if k == World.BLOCK or k == World.DOOR: gear = 0.0; return k
	_move(tile + Vector2i(Hole.DX[d], Hole.DY[d]) * int(r[1]), 11.0 if k == World.HOP else 0.0)
	if k == World.HOP: say("hop")
	return k
func _move(t: Vector2i, h: float, sp := 0.0) -> void:
	from = Vector2(tile) * 16.0; to = Vector2(t) * 16.0; tile = t; p = 0.0; hop = h; foot = 1 - foot; speed = sp if sp > 0.0 else (CART[int(gear)] if riding else WALK)
	var n := (to - from).length() / 16.0
	if n > 1.5: speed = minf(speed, 7.0) / n * 1.5 if h > 0.0 else speed / n
func fly(t: Vector2i, h: float, secs: float) -> void: _move(t, h, 1.0 / secs)
func zip(t: Vector2i) -> void: ## spin up, land somewhere else
	spin = 0.9; spin_to = t; spin_up = true; route = []; forced = -1; say("zip")
func update(dt: float, world: World) -> void:
	if mood_t > 0.0: mood_t -= dt
	if flat > 0.0: flat -= dt
	if poof > 0.0: poof -= dt
	if swing > 0.0: swing -= dt
	if bump_t > 0.0: bump_t -= dt
	if gone > 0.0: gone -= dt
	if spin > 0.0:
		spin -= dt; dir = [2, 3, 0, 1][int(spin * 16.0) % 4]
		if spin_up and spin <= 0.45: spin_up = false; put(spin_to); say("land")
		if spin <= 0.0: dir = 2
		return
	if p < 1.0:
		p += dt * speed; idle = 0.0
		if p >= 1.0:
			p = 1.0; hop = 0.0
			if riding: gear = minf(2.0, gear + 0.34)
			_arrive(world)
			if on_arrive.is_valid(): on_arrive.call()
		return
	idle += dt
	if idle > 0.12: gear = 0.0
	if forced >= 0: var d := forced; forced = -1; go(world, d); return
	if not route.is_empty():
		var d := route[0]; route.remove_at(0)
		if go(world, d) == World.BLOCK: route = []
func _arrive(world: World) -> void:
	var s := world.surface(tile.x, tile.y)
	if s < 0 or surefoot: return
	match s:
		Hole.ICE:
			if world.step(tile.x, tile.y, dir)[0] == World.FREE: forced = dir
		Hole.JELLY:
			for k in [4, 3, 2]:
				var t = tile + Vector2i(Hole.DX[dir], Hole.DY[dir]) * k
				if world.stand(t.x, t.y): say("boing"); fly(t, 30.0, 0.55); return
		_:
			if s >= Hole.BELT and s < Hole.BOOST: forced = s - Hole.BELT
			elif s >= Hole.BOOST and s < Hole.RAMP:
				var t := tile; var d := s - Hole.BOOST
				for k in 4:
					var n := t + Vector2i(Hole.DX[d], Hole.DY[d])
					if not world.stand(n.x, n.y): break
					t = n
				if t != tile: dir = d; say("boost"); var n := (t - tile).length(); _move(t, 0.0, 14.0 * 1.0); speed = 14.0 / n
			elif s >= Hole.RAMP and s < Hole.LEDGE and riding and dir == s - Hole.RAMP:
				for k in [6, 5, 4, 3]:
					var t = tile + Vector2i(Hole.DX[dir], Hole.DY[dir]) * k
					if world.stand(t.x, t.y): say("jump"); fly(t, 26.0, 0.6); return
