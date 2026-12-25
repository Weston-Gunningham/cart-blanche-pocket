class_name Save extends RefCounted
## Everything the game remembers, in one small file on this device.
static var file := "user://pocket.json" ## empty in tests: then nothing is read or written
static var d := {}
static func fresh() -> Dictionary:
	return {"v": 2, "sport": {}, "name": "", "look": Look.make(), "tickets": 60, "balls": [0], "hats": [0, 1, 2], "paints": [0, 1, 2], "gifts": [], "stars": [0, 0, 0, 0, 0], "best": {}, "low": {}, "beat": [], "music": 7, "sound": 8, "at": [], "ride": false, "aces": 0, "holes": 0, "wins": 0, "met": 0, "id": ""}
static func load_all() -> void:
	if file == "" and not d.is_empty(): return
	d = fresh()
	if file != "" and FileAccess.file_exists(file):
		var j = JSON.parse_string(FileAccess.get_file_as_string(file))
		if j is Dictionary:
			for k in d: if j.has(k) and typeof(j[k]) == typeof(d[k]) or j.has(k) and j[k] is float and d[k] is int: d[k] = int(j[k]) if d[k] is int else j[k]
	d.look = Look.clean(d.look)
	for k in ["balls", "hats", "paints", "gifts", "beat", "stars"]: d[k] = d[k].map(func(x): return int(x) if x is float else x)
	if d.stars.size() != 5: d.stars = [0, 0, 0, 0, 0]
	if d.id == "":
		var r := RandomNumberGenerator.new(); r.randomize()
		for i in 10: d.id += "abcdefghjkmnpqrstuvwxyz23456789"[r.randi() % 31]
## How you are doing at one of the sports: w matches won, p played, m the toughest rival beaten (1 to 4), b your best score
static func sport(k: int) -> Dictionary:
	var s = d.sport.get(str(k)); var o := {"w": 0, "p": 0, "m": 0, "b": 0}
	if s is Dictionary: for n in o: if s.get(n) is float or s.get(n) is int: o[n] = int(s[n])
	return o
static func store() -> void:
	if file == "": return
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(d)); f.close()
static func has(kind: String, i: int) -> bool: return i in d[kind]
static func gain(kind: String, i: int) -> bool:
	if i in d[kind]: return false
	d[kind].append(i); store(); return true
