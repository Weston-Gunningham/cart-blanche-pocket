class_name Sfx extends Node
signal knocked(n: String) ## for the tests, which compare what is heard on each phone
## Plays music and effects. Quiet until the first touch, because phones insist. The music steps back for a moment when something important is hit.
var pool: Array[AudioStreamPlayer] = []
var tunes: Array[AudioStreamPlayer] = []
var on := 0
var song := ""
var cache := {}
var fade := 0.0
var last := {}
var since: Array[int] = [] ## when each of the pool was last put to work
var dip := 0.0 ## how far the music has stepped back now, in dB
var deep := 0.0 ## how far it should
var hold := 0.0 ## and for how much longer
func _ready() -> void:
	for i in 10: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p); since.append(0)
	for i in 2: var p := AudioStreamPlayer.new(); add_child(p); tunes.append(p)
func _get_s(n: String) -> AudioStream:
	if not cache.has(n): cache[n] = load("res://audio/%s.wav" % n) if ResourceLoader.exists("res://audio/%s.wav" % n) else null
	return cache[n]
func play(n: String, vol := 1.0, pitch := 1.0) -> void:
	var g: float = Save.d.sound / 10.0 * vol; var now := Time.get_ticks_msec()
	if g <= 0.01 or now - int(last.get(n, -999)) < 30: return
	last[n] = now; var s := _get_s(n)
	if s == null: return
	var k := 0 ## a free one, or else the one that has been busy longest
	for i in pool.size():
		if not pool[i].playing: k = i; break
		if since[i] < since[k]: k = i
	var p := pool[k]; since[k] = now; p.stop(); p.stream = s; p.volume_db = linear_to_db(g * 0.9); p.pitch_scale = pitch; p.play()
func knock(n: String, vol := 1.0, pitch := 1.0, db := 0.0, secs := 0.14) -> void: ## a ball hits something: never twice quite the same. db: how far the music steps back for it
	knocked.emit(n); play(n, vol, pitch * randf_range(0.965, 1.035)); if db > 0.0: duck(db, secs)
func duck(db: float, secs := 0.14) -> void: deep = maxf(db, deep if hold > 0.0 else 0.0); hold = maxf(hold, secs)
func music(n: String) -> void:
	if n == song: return
	song = n; on = 1 - on; fade = 1.0; var p := tunes[on]; p.stop()
	if n != "": p.stream = _get_s("m_" + n); p.volume_db = -60.0; p.play()
func _process(dt: float) -> void:
	var g: float = Save.d.get("music", 7) / 10.0 * 0.62; fade = maxf(0.0, fade - dt * 2.2)
	if hold > 0.0: hold -= dt; dip = minf(deep, dip + dt * 450.0) ## down in a fiftieth of a second
	else: dip = maxf(0.0, dip * exp(-dt * 7.0) - dt * 2.0) ## and back up in about a third
	g *= db_to_linear(-dip); tunes[on].volume_db = linear_to_db(maxf(0.0001, g * (1.0 - fade))); tunes[1 - on].volume_db = linear_to_db(maxf(0.0001, g * fade))
	if fade <= 0.0 and tunes[1 - on].playing: tunes[1 - on].stop()
	if song != "" and not tunes[on].playing and tunes[on].stream: tunes[on].play()
