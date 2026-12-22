class_name Net extends RefCounted
## Talks to the relay in server.mjs: rooms of up to four, messages passed along as they are.
signal message(from: String, d: Dictionary)
signal joined(id: String)
signal left(id: String)
signal opened
signal failed(why: String)
var ws: WebSocketPeer
var url := ""
var room := ""
var ids: Array = [] ## oldest first; the first one is in charge
var me := ""
var on := false
var offset := 0.0 ## add to our clock to get the room's
var best := 9.0
var ping_t := 0.0
var retry := 0.0
var tries := 0
var make := false
var last_in := 0.0
static func address() -> String:
	if OS.has_feature("web"): return str(JavaScriptBridge.eval("(location.protocol==='https:'?'wss://':'ws://')+location.host+location.pathname.replace(/[^/]*$/,'')+'ws'", true))
	return "ws://localhost:8791/ws"
var host: bool:
	get: return on and not ids.is_empty() and ids[0] == me
func open(code: String, m: bool, id: String) -> void: close(); url = address(); room = code; make = m; me = id; tries = 0; best = 9.0; offset = 0.0; _dial()
func _dial() -> void:
	ws = WebSocketPeer.new(); ws.inbound_buffer_size = 1 << 17
	if ws.connect_to_url(url) != OK: ws = null; failed.emit("off")
	sent_hi = false; last_in = Time.get_ticks_msec() / 1000.0
var sent_hi := false
func close() -> void:
	if ws: if ws.get_ready_state() == WebSocketPeer.STATE_OPEN: ws.send_text('{"t":"bye"}'); ws.close()
	ws = null; on = false; ids = []; room = ""; retry = 0.0
func send(d: Dictionary, to := "") -> void:
	if not on or ws == null or ws.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	var m := {"t": "m", "d": d}
	if to != "": m.to = to
	ws.send_text(JSON.stringify(m))
func poll(dt: float) -> void:
	if room == "": return
	if ws == null:
		retry -= dt
		if retry <= 0.0 and room != "": _dial()
		return
	ws.poll(); var st := ws.get_ready_state(); var now := Time.get_ticks_msec() / 1000.0
	if st == WebSocketPeer.STATE_OPEN:
		if not sent_hi: sent_hi = true; ws.send_text(JSON.stringify({"t": "hi", "room": room, "id": me, "make": make}))
		while ws and ws.get_available_packet_count() > 0:
			var j = JSON.parse_string(ws.get_packet().get_string_from_utf8()); last_in = now
			if j is Dictionary: _got(j)
		if on and not host:
			ping_t -= dt
			if ping_t <= 0.0: ping_t = 0.4 if best > 0.5 else 4.0; send({"k": "c", "a": Time.get_ticks_usec() / 1e6}, ids[0])
	elif st == WebSocketPeer.STATE_CLOSED or (st == WebSocketPeer.STATE_CONNECTING and now - last_in > 12.0):
		ws = null; tries += 1
		if tries > (12 if on or was_on else 2): was_on = false; var r := room; room = ""; on = false; ids = []; failed.emit("off" if r != "" else "")
		else: retry = 1.5; if on: on = false; was_on = true; make = true
var was_on := false
func _got(m: Dictionary) -> void:
	match m.get("t", ""):
		"in":
			var old := ids; ids = m.get("ids", []).map(func(x): return str(x)); on = true; tries = 0; make = false
			for i in old: if not i in ids: left.emit(i)
			if was_on: was_on = false
			opened.emit()
			for i in ids: if i != me and not i in old: joined.emit(i)
		"join": var i := str(m.get("id", "")); if not i in ids: ids.append(i); joined.emit(i)
		"left": var i := str(m.get("id", "")); ids.erase(i); best = 9.0; left.emit(i)
		"no": var w := str(m.get("why", "")); if was_on and w == "taken": make = false; ws.close(); ws = null; retry = 1.0; return
		"m":
			var d = m.get("d"); var f := str(m.get("f", ""))
			if not d is Dictionary: return
			if d.get("k", "") == "c": send({"k": "C", "a": d.get("a", 0), "h": Time.get_ticks_usec() / 1e6 + offset}, f); return
			if d.get("k", "") == "C":
				var now := Time.get_ticks_usec() / 1e6; var rt := now - float(d.get("a", now)); if rt >= 0.0 and rt < best + 0.02: best = rt; offset = float(d.get("h", 0.0)) + rt * 0.5 - now
				return
			message.emit(f, d)
	if m.get("t", "") == "no": var w := str(m.get("why", "bad")); ws = null; room = ""; on = false; was_on = false; failed.emit(w)
