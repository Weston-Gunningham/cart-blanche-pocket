class_name Sfx extends Node
## Plays music and effects. Quiet until the first touch, because phones insist.
var pool: Array[AudioStreamPlayer] = []
var tunes: Array[AudioStreamPlayer] = []
var on := 0
var song := ""
var cache := {}
var fade := 0.0
var last := {}
func _ready() -> void:
	for i in 10: var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	for i in 2: var p := AudioStreamPlayer.new(); add_child(p); tunes.append(p)
func _get_s(n: String) -> AudioStream:
	if not cache.has(n): cache[n] = load("res://audio/%s.wav" % n) if ResourceLoader.exists("res://audio/%s.wav" % n) else null
	return cache[n]
func play(n: String, vol := 1.0, pitch := 1.0) -> void:
	var g: float = Save.d.sound / 10.0 * vol; var now := Time.get_ticks_msec()
	if g <= 0.01 or now - int(last.get(n, -999)) < 30: return
	last[n] = now; var s := _get_s(n)
	if s == null: return
	for p in pool:
		if not p.playing: p.stream = s; p.volume_db = linear_to_db(g * 0.9); p.pitch_scale = pitch; p.play(); return
	pool[randi() % 10].stop()
func music(n: String) -> void:
	if n == song: return
	song = n; on = 1 - on; fade = 1.0; var p := tunes[on]; p.stop()
	if n != "": p.stream = _get_s("m_" + n); p.volume_db = -60.0; p.play()
func _process(dt: float) -> void:
	var g: float = Save.d.get("music", 7) / 10.0 * 0.62; fade = maxf(0.0, fade - dt * 2.2); tunes[on].volume_db = linear_to_db(maxf(0.0001, g * (1.0 - fade))); tunes[1 - on].volume_db = linear_to_db(maxf(0.0001, g * fade))
	if fade <= 0.0 and tunes[1 - on].playing: tunes[1 - on].stop()
	if song != "" and not tunes[on].playing and tunes[on].stream: tunes[on].play()
