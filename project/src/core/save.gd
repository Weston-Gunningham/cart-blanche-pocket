class_name Save extends RefCounted
## Everything the game remembers, in one small file on this device.
const FILE := "user://pocket.json"
static var d := {}
static func fresh() -> Dictionary:
	return {"v": 1, "name": "", "look": Look.make(), "tickets": 60, "balls": [0], "hats": [0, 1, 2], "paints": [0, 1, 2], "gifts": [], "stars": [0, 0, 0, 0, 0], "best": {}, "low": {}, "beat": [], "music": 7, "sound": 8, "at": [], "ride": false, "aces": 0, "holes": 0, "wins": 0, "met": 0, "id": ""}
static func load_all() -> void:
	d = fresh()
	if FileAccess.file_exists(FILE):
		var j = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if j is Dictionary:
			for k in d: if j.has(k) and typeof(j[k]) == typeof(d[k]) or j.has(k) and j[k] is float and d[k] is int: d[k] = int(j[k]) if d[k] is int else j[k]
	d.look = Look.clean(d.look)
	for k in ["balls", "hats", "paints", "gifts", "beat", "stars"]: d[k] = d[k].map(func(x): return int(x) if x is float else x)
	if d.stars.size() != 5: d.stars = [0, 0, 0, 0, 0]
	if d.id == "":
		var r := RandomNumberGenerator.new(); r.randomize()
		for i in 10: d.id += "abcdefghjkmnpqrstuvwxyz23456789"[r.randi() % 31]
static func store() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(d)); f.close()
static func has(kind: String, i: int) -> bool: return i in d[kind]
static func gain(kind: String, i: int) -> bool:
	if i in d[kind]: return false
	d[kind].append(i); store(); return true
