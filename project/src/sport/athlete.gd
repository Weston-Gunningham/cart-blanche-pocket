class_name Athlete extends RefCounted
## Somebody in a match: you, a friend on another phone, or a computer player.
var ix := 0 ## place in the list, the same on every phone
var id := "" ## a friend's phone, or empty
var name := ""
var w: Walker
var tier := -1 ## 0 to 3 for a computer player
var who := -1 ## which face from town, or -1 for the well-known rival of that level
var skill := {} ## in place of the numbers for their level, for tests
var team := 0
var you := false
var away := false ## their phone has gone: the computer fills in
var heard := 0.0 ## when a friend's phone last said anything
var since := -99.0 ## when they last came back
var stale := -99.0 ## until then, what their phone says may come from a match played apart from ours
var at := Vector2.ZERO ## on the court
var v := Vector2.ZERO
var to := Vector2.ZERO ## where another phone last said they were
var goal := Vector2.INF ## where the computer wants them
var pace := 1.0 ## how fast they go there
var jump := -9.0 ## when the last jump began
var swing := -9.0 ## when the last swing began, and what kind it was
var how := ""
var side := 1.0 ## 1 forehand, -1 backhand
var armed := -9.0 ## when you flicked or tapped, and which way
var flick := Vector2.ZERO
var hand := -9.0 ## when you last steered
var near := INF
var plan := {} ## a computer player's idea for this ball
var react := 0.0
var pts := 0
var list: Array = [] ## letters, or frames
func _init(wk: Walker, n: String, t: int, tm: int, i := "") -> void: w = wk; name = n; tier = t; team = tm; id = i
