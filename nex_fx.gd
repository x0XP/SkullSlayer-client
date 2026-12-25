extends Node3D







const Crack: = preload("res://crack_fx.gd")
const Layers: = preload("res://layer_fx.gd")
const FX: = preload("res://fx.gd")
const FORMS: = [11278, 11279, 11280, 11281, 11282]
const MAGES: = {11283: ["smoke", 0], 11284: ["shadow", 1], 11285: ["blood", 2], 11286: ["ice", 3]}
const REAVER: = 11294
const THEMES: = ["smoke", "shadow", "blood", "ice", "zaros"]
const LINES: = ["Darken my shadow!", "Flood my lungs with blood!", "Infuse me with the power of ice!", "NOW, THE POWER OF ZAROS!"]
const CALLS: = ["Fumus, don't fail me!", "Umbra, don't fail me!", "Cruor, don't fail me!", "Glacies, don't fail me!"]
const PHASE_OF: = {1997: 0, 2012: 0, 1998: 0, 1999: 1, 2000: 2, 2004: 3, 2007: 4}
const LANDINGS: = [1998, 2001, 2005]
const WRATH: = 2013
const FLIGHT: = 11.0
const LAMPS: = 8
const GLOW: = {"smoke": Color("ff8a30"), "shadow": Color("7a50e0"), "blood": Color("e03020"), "ice": Color("8fd4ff"), "zaros": Color("9a40ff"), "rot": Color("a8c040")}
const AFTER: = 0.9
const SOOT: = Color("3a3431")
const ASH: = Color("6f5a4c")
const BLOOD: = Color("5a0c0e")
const GORE: = Color("8c1a16")

const ROOM: = Rect2(2905, -5223, 40, 40)
const FLOOR: = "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"

const STONE: = "/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAYEBQYFBAYGBQYHBwYIChAKCgkJChQODwwQFxQYGBcUFhYaHSUfGhsjHBYWICwgIyYnKSopGR8tMC0oMCUoKSj/2wBDAQcHBwoIChMKChMoGhYaKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCj/wAARCABAAEADASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwDiREXBx0681O8AEAfIGOtVZZnViB09qXa024tIQAM9DXqnMDSAnJoQRjKt34BFVnIDhT0HOKVWyfk4HvRcB8wHmcHB460Rrlm3A4xkYqRPmOGxwOppLaLLYbhugpgShU8peM/jSmPdnaOD6mhUKv03EH8qSeVg5UMMY9KLiCW3dmyhw1RSQSpyxJXOBk96vxysF2qApxjdSz5ZQuATtyxI+7/nFZpltGaINxPzA/SkK4+XOSO2KmCA7dpyx56VHLwwwMn271VxWEjYF9uOamgYK5JIwPxqGCPLFiDntU724C4yoJPrTTEOE5Yk4JPYelV5EZ2zwG9ak8sIOCS3vT45CjDAGSc5NMC0AuQEzn880x93mFWJCY6dqr7mjcHOQPSpVfehA4Y/3jWJYhjEgZgANvANV2BUn16nNWVkCuycVDIuzJZsA84PeqAITti3HqTjBqZVIzxkEZHFQRx4G4tkCp4ZMna54/lTQhEXIYlsD0NIqIeAx3dj1qGXh27L2oxsAI707iHzRbgpU/L7UJEQNyA8dc1ZMbuuACw61PJb/ulfhQBzWZRnkFpOFxSybj8zL04yatGRSB2ye/ao9qYKucN296YES7VG8AE+nQVXaRjJyCWJwQKsS8ONp9OtR+UZHPBwBk0xCRgOSWII9D1p0sXyZj4X0FTeUiqOSSeeKlMRdcLkg9qpCP/Z"

const SPELLS: = ["shell|ice", "grip|shadow", "thorns|zaros", "might|zaros", "might|blood"]

const BREAK: = {"smoke": "lumps", "shadow": "wedges", "blood": "lumps", "ice": "wedges", "zaros": "wedges"}
const LOCKS: = {"smoke": ["ball", "smoke"], "shadow": ["ball", "shadow"], "blood": ["ball", "blood"], "ice": ["ball", "ice"], "zaros": ["ball", "zaros"], "choke": ["ball", "rot"], "drag": ["ball", "ember"]}

static var on: = true

var npcs: Node3D
var gfx: RefCounted
var phase: = 0
var nex: = -1
var bodies: = PackedVector4Array()
var live: = []
var circles: = []
var cast: = []
var guess: = {}
var aura: = {}
var dark: = {}
var siphon: = {}
var siphon_until: = 0.0
var seals: = {}
var called: = 0
var reavers: = {}
var levels: = []
var clawed: = 0.0
var way: = []
var _floor: PackedByteArray
var _stone: Texture2D
var _scan: = 0.0
var _party: = {}
var _party_frame: = -1
var _ahead: = []
var _baking: = -1


func _init(owner: Node3D) -> void :
	npcs = owner
	name = "NexFx"
	bodies.resize(Crack.BODIES)



func _read_room() -> void :
	if _stone != null:
		return
	var im: = Image.new()
	im.load_png_from_buffer(Marshalls.base64_to_raw(FLOOR))
	im.convert(Image.FORMAT_L8)
	_floor = im.get_data()
	var st: = Image.new()
	st.load_jpg_from_buffer(Marshalls.base64_to_raw(STONE))
	_stone = ImageTexture.create_from_image(st)



func switch(v: bool) -> void :
	on = v
	set_process(v)
	if not v:
		_drop()


func _drop() -> void :
	_wait()
	for f in live:
		if f["node"] != null:
			(f["node"] as Node).queue_free()
	live.clear()
	nex = -1
	circles = [];cast = [];guess = {};aura = {};dark = {};siphon = {}
	seals.clear()
	reavers.clear()


func _wait() -> void :
	for f in live:
		if int(f["job"]) >= 0:
			WorkerThreadPool.wait_for_task_completion(f["job"])
			f["job"] = -1
	for q in _ahead:
		WorkerThreadPool.wait_for_task_completion(q[2])
	_ahead = []
	if _baking >= 0:
		WorkerThreadPool.wait_for_task_completion(_baking)
		_baking = -1


func _exit_tree() -> void :
	_wait()
	live.clear()


func open_floor(p: Vector3) -> bool:
	var x: = int((p.x - ROOM.position.x) * 16.0)
	var y: = int((p.z - ROOM.position.y) * 16.0)
	return x >= 0 and y >= 0 and x < 640 and y < 640 and _floor[y * 640 + x] > 127


static func now() -> float:
	return Time.get_ticks_msec() / 1000.0


func in_room(p: Vector3) -> bool:
	return ROOM.has_point(Vector2(p.x, p.z)) and nex >= 0


func at_of(key: int) -> Vector3:
	var p: Vector3 = (npcs.npcs[key]["node"] as Node3D).global_position
	return Vector3(p.x, floor_y(p), p.z)


func floor_y(p: Vector3) -> float:
	return npcs._ground(p.x, - p.z).y



func party() -> Dictionary:
	if _party_frame == Engine.get_process_frames():
		return _party
	var out: = {}
	_party_frame = Engine.get_process_frames()
	_party = out
	if npcs.player != null and in_room(npcs.player.global_position):
		out[npcs.my_slot] = npcs.player.global_position
	for s in npcs.others:
		var p: Vector3 = (npcs.others[s]["node"] as Node3D).global_position
		if in_room(p) and out.size() < 8:
			out[s] = p
	return out





func start(th: String, at: Vector3, secs: float, make: Callable, more: = {}) -> Dictionary:
	_read_room()
	at.y = floor_y(at)
	var f: = {"th": th, "at": at, "make": make, "t": now(), "u0": 0.0, "hit": now() + maxf(secs, 0.05), "after": AFTER, "amt": 0.0, "goal": 1.0, "hold": 0.0, 
		"who": null, "slack": 1.0, "node": null, "build": Crack.Build.new(open_floor), "hopped": now(), "done": false, "rise": 0.12}
	f.merge(more, true)
	var build: RefCounted = f["build"]
	f["job"] = -1 if f.has("lock") or Crack.kept(f.get("key", "")) else WorkerThreadPool.add_task( func(): make.call(build, at))
	live.append(f)
	return f


func u_of(f: Dictionary) -> float:
	var t: = now()
	if f["hold"] > t:
		return minf(lerpf(f["u0"], 1.0, clampf((t - f["t"]) / maxf(f["hit"] - f["t"], 0.01), 0.0, 1.0)), 0.999)
	if t < f["hit"]:
		return lerpf(f["u0"], 1.0, (t - f["t"]) / maxf(f["hit"] - f["t"], 0.01))
	return 1.0 + gone_of(f) / f["after"]



func gone_of(f: Dictionary) -> float:
	var gone: float = now() - f["hit"]
	if f.has("stay"):
		gone = minf(gone, 0.25) + maxf(gone - 0.25 - f["stay"], 0.0)
	return gone



func retime(f: Dictionary, secs: float) -> void :
	if now() >= f["hit"] + 0.05:
		return
	f["u0"] = minf(u_of(f), 0.98)
	f["t"] = now()
	f["hit"] = now() + maxf(secs, 0.02)


func release(f: Dictionary, secs: = 0.5) -> void :
	if not f.is_empty():
		f["goal"] = 0.0
		f["fall"] = 1.0 / secs


func _process(delta: float) -> void :
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.2
		_look()
	if not circles.is_empty() and now() - float(circles[0][2]) > 0.3:
		circles.clear()
	if not _ahead.is_empty() and WorkerThreadPool.is_task_completed(_ahead[0][2]):
		var q: Array = _ahead.pop_front()
		WorkerThreadPool.wait_for_task_completion(q[2])
		Crack.keep(q[0], q[1])
	if _baking >= 0 and WorkerThreadPool.is_task_completed(_baking):
		WorkerThreadPool.wait_for_task_completion(_baking)
		_baking = -1
	if live.is_empty():
		return
	var n: = 0
	bodies.fill(Vector4.ZERO)
	for p in party().values():
		if n < Crack.BODIES - 1:
			bodies[n] = Vector4(p.x, p.z, 0.5, 0)
			n += 1
	if npcs.npcs.has(nex):
		var p: = at_of(nex)
		bodies[n] = Vector4(p.x, p.z, 0.9, 0)
	for f in live.duplicate():
		_step(f, delta)


func _step(f: Dictionary, delta: float) -> void :
	if f["node"] == null:
		if int(f["job"]) >= 0:
			if not WorkerThreadPool.is_task_completed(f["job"]):
				return
			WorkerThreadPool.wait_for_task_completion(f["job"])
			f["job"] = -1
		if f.has("lock"):
			if not Layers.ready(f["lock"][0], f["lock"][1]):
				return
			f["node"] = Layers.lock(f["lock"][0], f["lock"][1])
		else:
			f["node"] = Crack.instance(f["build"], f["th"], f["at"].y, _stone, f.get("key", ""))
			_breaks(f)
		_lamps(f)
		f["build"] = null
		add_child(f["node"])
		if f.has("ready"):
			(f["ready"] as Callable).call(f)
	var u: = u_of(f)
	f["amt"] = move_toward(f["amt"], f["goal"], delta * (f.get("fall", 3.0) if f["goal"] < 0.5 else 1.0 / f["rise"]))
	if u >= f.get("end", 2.0) or (f["goal"] < 0.5 and f["amt"] <= 0.0):
		(f["node"] as Node3D).queue_free()
		live.erase(f)
		return
	if not f.has("lock"):
		Crack.drive(f["node"], u, f["amt"], bodies)
	if f.has("each"):
		(f["each"] as Callable).call(f, u, delta)
	_layers(f, u)
	if f.has("lamps"):
		_shine(f, u)

	if f["who"] != null and f["goal"] > 0.5 and u < 1.0 and now() - f["hopped"] > 0.18:
		var p = where(f["who"])
		if p is Vector3 and Vector2(p.x - f["at"].x, p.z - f["at"].z).length() > f["slack"]:
			hop(f, p)



func _out(b: RefCounted, z: Dictionary, size: float, gap: float, at: Variant = null) -> void :
	if at == null:
		at = Layers.spots(z, open_floor, PackedVector4Array(), gap, 0.55 * size)
	var late: = PackedFloat32Array()
	if z.has("lag"):
		for p in at:
			late.append(Crack.Geo.reach(z, p) * float(z["lag"]) * AFTER)
	b.set_meta("out", [at, z["c"], size, late])


func _breaks(f: Dictionary) -> void :
	var b: RefCounted = f["build"]
	if not b.has_meta("out") or not Layers.ready(BREAK[f["th"]], f["th"]):
		return
	var q: Array = b.get_meta("out")
	f["out"] = Layers.area(BREAK[f["th"]], f["th"], q[0], q[1], q[3])
	f["wide"] = 0.35 * float(q[2])
	for c in f["out"].get_children():
		c.scale = Vector3.ONE * float(q[2])
		if f.has("inward"):
			c.rotation.y += PI
	f["node"].add_child(f["out"])



func _layers(f: Dictionary, u: float) -> void :
	if not f.has("lock") and not f.has("out"):
		return
	var secs: = maxf((float(f["hit"]) - float(f["t"])) / maxf(1.0 - float(f["u0"]), 0.02), 0.05)
	var gone: = gone_of(f) if u >= 1.0 else -1.0
	var w: = u if u < 1.0 else 1.0 + gone / secs
	if f.has("lock"):
		f["node"].visible = f["goal"] > 0.5
		Layers.drive(f["node"], w, secs, f.get("from", f["at"]), f["at"])
		return
	Layers.drive(f["out"], w, secs)
	if f["goal"] < 0.5 and not f.has("cut"):
		f["cut"] = gone
	var late: PackedFloat32Array = f["out"].get_meta("late")
	for i in f["out"].get_child_count():
		var c: = f["out"].get_child(i) as Node3D
		var shown: bool = not f.has("cut") or float(f["cut"]) >= (late[i] if not late.is_empty() else 0.0)
		for o in bodies:
			if o.z > 0.0 and Vector2(c.position.x - o.x, c.position.z - o.y).length() < o.z + float(f["wide"]):
				shown = false
				break
		c.visible = shown



func _lamps(f: Dictionary) -> void :
	var at: Array = f["build"].lamps
	if str(f.get("tag", "")) in ["spell", "frozen"]:
		at = [[f["at"] + Vector3(0, 1.0, 0), 0.0, 4.5]]
	if at.is_empty() or f["hold"] == INF or not GLOW.has(f["th"]):
		return
	var most: int = LAMPS if gfx == null else clampi(int(gfx.p.get("lights", LAMPS)) / 2, 0, LAMPS)
	var lit: = 0
	for g in live:
		lit += g["lamps"].size() if g.has("lamps") else 0
	if lit + at.size() > most:
		return
	f["lamps"] = []
	for q in at:
		var l: = OmniLight3D.new()
		l.light_color = GLOW[f["th"]]
		l.light_energy = 0.0
		l.light_specular = 0.0
		l.omni_range = q[2]
		l.shadow_enabled = false
		f["node"].add_child(l)
		l.position = q[0] + Vector3(0, 0.8, 0)
		f["lamps"].append([l, q[1]])


func _shine(f: Dictionary, u: float) -> void :
	var flick: = 0.92 + 0.08 * sin(now() * 13.0 + float(f["t"]))
	for q in f["lamps"]:
		var l: OmniLight3D = q[0]
		var e: = 0.0
		match str(f.get("tag", "")):
			"spell":
				var top: Vector3 = f["at"] + Vector3(0, 3.0, 0)
				l.position = (f.get("from", top) as Vector3).lerp(top, smoothstep(0.2, 0.62, u)) if u < 0.6 else top.lerp(f["at"] + Vector3(0, 1.2, 0), smoothstep(0.75, 1.0, u))
				e = 1.1 * smoothstep(0.0, 0.2, u) + 1.8 * smoothstep(0.58, 0.63, u) * (1.0 - smoothstep(0.64, 0.8, u)) + 2.2 * smoothstep(0.97, 1.02, u) * (1.0 - smoothstep(1.04, 1.3, u))
				e *= 1.0 - smoothstep(1.1, 1.5, u)
			"frozen":
				l.position = f["at"] + Vector3(0, 1.2, 0)
				e = 0.6 * minf(u, 1.0) * (1.0 - smoothstep(1.3, 1.6, u))
			_:
				var t: = u if u < 1.0 else maxf(1.0, u - float(q[1]))
				e = 1.5 * smoothstep(0.25, 1.0, t) + 2.0 * smoothstep(1.0, 1.05, t) * (1.0 - smoothstep(1.08, 1.5, t))
				e *= 1.0 - smoothstep(1.15, 1.8, t)
		l.light_energy = e * flick * f["amt"]



func where(who: Variant) -> Variant:
	if who is Array:
		return at_of(who[0]) if npcs.npcs.has(who[0]) else null
	if who is String:
		return at_of(nex) if npcs.npcs.has(nex) else null
	return party().get(who)


func hop(f: Dictionary, p: Vector3) -> void :
	var g: = {}
	for k in ["t", "u0", "hit", "after", "hold", "who", "slack", "each", "end", "ready", "tag", "fall", "key"]:
		if f.has(k):
			g[k] = f[k]
	g["rise"] = 0.25
	var next: = start(f["th"], p, 1.0, f["make"], g)
	next["old"] = f["tag"] if f.has("tag") else ""
	for list in [cast]:
		if f in list:
			list.erase(f)
			list.append(next)
	if is_same(guess, f): guess = next
	if is_same(aura, f): aura = next
	if is_same(dark, f): dark = next
	f["who"] = null
	f.erase("each")
	release(f, 0.3)



func draw_out(from: Callable, into: Callable, col: Color, col2: Color, secs: = 0.8, after: = 0.0) -> void :
	var f: = start("blood", Vector3(ROOM.position.x + 20, 0, ROOM.position.y + 20), 0.01, func(b, _at): b.stream(col, col2), {"rise": 0.01})
	f["t"] = now() + after
	f["hit"] = f["t"] + secs
	f["end"] = 1.0
	f["each"] = func(g: Dictionary, _u: float, _d: float) -> void :
		var a = from.call()
		var b = into.call()
		if a is Vector3 and b is Vector3:
			Crack.link(g["node"], a, b)


func chest(slot: Variant) -> Variant:
	var p = where(slot)
	return p + Vector3(0, 1.1, 0) if p is Vector3 else null


func heart() -> Variant:
	return at_of(nex) + Vector3(0, 1.7, 0) if npcs.npcs.has(nex) else null




func takes(e: Array) -> bool:
	if not on:
		return false
	match e[0]:
		"wu":
			if str(e[1]) == "n" and is_nex(int(e[2])):
				nex = int(e[2])
				_windup(float(e[3]) / 1000.0, int(e[4]) if e.size() > 4 else 0, str(e[5]) if e.size() > 5 else "")
		"aoe":
			var p: = Vector3(float(e[1]), 0, - float(e[2]))
			if nex >= 0 and in_room(p):
				circles.append([p, float(e[3]), now()])
				return true
		"tell":
			if is_nex(int(e[1])):
				nex = int(e[1])
				if e.size() > 6 and int(e[6]) == 1:
					_dash(float(e[2]), float(e[3]), float(e[4]) / 1000.0, float(e[5]))
				else:
					_claws(float(e[2]), float(e[3]), float(e[4]) / 1000.0, float(e[5]))
				return true
		"gfx":
			var p: = Vector3(float(e[2]), 0, - float(e[3]))
			if int(e[1]) == WRATH and ROOM.has_point(Vector2(p.x, p.z)):
				_wrath(p)
				return true
			if nex >= 0 and in_room(p):
				return int(e[1]) in LANDINGS
		"pj":
			if e.size() > 8 and str(e[7]) == "n" and int(e[8]) == nex and PHASE_OF.has(int(e[1])):
				_shot(int(e[1]), float(e[6]) / 1000.0, Vector3(float(e[4]), 0, - float(e[5])))
				return _heard(e)
		"h":
			_hurt(e)
		"ex":
			if int(e[1]) == nex:
				for f in cast:
					if f.has("dash") and now() > f["hit"] and now() < f["hit"] + float(way[1]) - 0.1:
						release(f, 0.2)
	return false



func freezes(who: Node3D, secs: float) -> bool:
	if not on or nex < 0 or who == null or not in_room(who.global_position):
		return false
	var at: = who.global_position
	var best: = {}
	for f in live:
		var spell: = str(f.get("tag", "")) == "spell"
		if f["th"] == "ice" and (spell or not f.has("each")) and f["goal"] > 0.5 and absf(now() - f["hit"]) < 0.5 and Vector2(f["at"].x - at.x, f["at"].z - at.z).length() < 2.5:
			best = f
	if best.is_empty():
		return false
	var stay: = maxf(secs - 0.25, 0.0)
	if str(best.get("tag", "")) != "spell":
		best["stay"] = stay
	var slot: = nearest(at)
	for f in live:
		if f.get("block", -1) == slot:
			release(f, 0.1)
	_spell("shell", slot, 0.3, {"rise": 0.05, "tag": "frozen", "block": slot, "stay": stay})
	return true


func is_nex(key: int) -> bool:
	return npcs.npcs.has(key) and int(npcs.npcs[key]["id"]) in FORMS


func set_phase(p: int) -> void :
	if p == phase:
		return
	phase = p
	called = maxi(called, p)
	if p != 1:
		release(dark, 0.8)
		dark = {}



func on_msg(m: Dictionary) -> void :
	var text: = str(m.get("text", ""))
	if nex < 0:
		return
	for i in 4:
		if text.contains(LINES[i]):
			set_phase(i + 1)
			_transform()
		elif text.contains(CALLS[i]):
			called = maxi(called, i + 1)
	if text.contains("The darkness recedes."):
		release(dark, 0.8)
		dark = {}
	elif text.contains("The darkness starts to engulf you!"):
		grab(npcs.my_slot)


func on_stats(m: Dictionary) -> void :

	var lv: Array = m.get("lv", [])
	if phase == 4 and nex >= 0 and now() - clawed < 1.0 and levels.size() == lv.size() and lv.size() > 2:
		if level(lv[0]) < level(levels[0]) and level(lv[1]) < level(levels[1]) and level(lv[2]) < level(levels[2]):
			_turmoil(npcs.my_slot)
			clawed = 0.0
	levels = lv


static func level(v: Variant) -> int:
	return int(v[0]) if v is Array else int(v)



func _look() -> void :
	if nex < 0 and seals.is_empty() and (npcs.player == null or not ROOM.grow(48.0).has_point(Vector2(npcs.player.global_position.x, npcs.player.global_position.z))):
		return
	var here: = -1
	for k in npcs.npcs:
		var id: = int(npcs.npcs[k]["id"])
		if id < 11278 or id > REAVER:
			continue
		if id in FORMS:
			here = k
		elif MAGES.has(id) and nex >= 0:
			_seal(k, id)
		elif id == REAVER and not reavers.has(k) and nex >= 0:
			reavers[k] = true
			_reaver(k)
	if here != nex:
		nex = here
		if here < 0:
			for f in live:
				if f.get("lasts", false) or f["hold"] > now():
					release(f)
			aura = {};dark = {};siphon = {};guess = {};cast = []
			phase = 0
			called = 0
			reavers.clear()
		else:
			var share: = float(npcs.npcs[here]["hp"]) / maxf(float(npcs.npcs[here]["maxhp"]), 1.0)
			phase = 0 if share > 0.8 else 1 if share > 0.6 else 2 if share > 0.4 else 3 if share > 0.2 else 4
			called = phase
			_warm()
	for k in seals.keys():
		if not npcs.npcs.has(k):
			release(seals[k])
			seals.erase(k)
	if nex < 0:
		return
	var form: = int(npcs.npcs[nex]["id"])
	if form != int(aura.get("tag", 11278)):
		release(aura)
		aura = {}
		if form == 11280:
			_souls()
		elif form == 11281:
			_thorns()



func _warm() -> void :
	for k in SPELLS:
		if not Crack.kept(k):
			var b: = Crack.Build.new()
			var part: PackedStringArray = k.split("|")
			_ahead.append([k, b, WorkerThreadPool.add_task( func(): b.spell(part[0], part[1]))])
	if _baking < 0:
		_baking = Layers.warm(LOCKS.values() + BREAK.keys().map( func(th): return [BREAK[th], th]) + MAGES.values().map( func(m): return ["ring", m[0]]))
	start("smoke", Vector3(ROOM.position.x + 20.0, 0.0, ROOM.position.y + 20.0), 0.3, func(b, at):
		var z: = Crack.circle(at, 1.1)
		b.ground(z)
		b.flames(b.corners(z), z, 1.0)
		b.smoke(at, 0.6, 0.95, 0.5, 1.2, 4, 1.6, 0.4, SOOT, ASH)
		b.spell("ice")
		b.low = Vector3.ONE * INF, {"after": 0.3, "rise": 1000000.0, "ready": func(f): Layers.sample(f["node"])})


func _windup(secs: float, style: int, anim: String) -> void :
	var mine: = circles
	circles = []
	cast = []
	guess = {}
	if not mine.is_empty():
		match anim:
			"blast":
				set_phase(2)
				_sacrifice(mine[0], secs)
			"atk_m2":
				set_phase(3)
				_prison(mine[0], secs)
			_:
				if mine.size() > 1:
					set_phase(1)
					for c in mine:
						_smash(c, secs)
				else:
					set_phase(3)
					_containment(mine[0], secs)
		return
	match anim:
		"atk_m":
			if style == 4:
				set_phase(1)
			_barrage(secs)
		"atk_m2":
			_hex(secs)
		"blast":
			_darkness(secs)
		"siphon":
			_siphon(secs)



func victim() -> int:
	var best: = -1
	var least: = INF
	var p: = at_of(nex)
	var all: = party()
	for s in all:
		var d: Vector3 = all[s] - p
		var score: = absf(angle_difference(atan2(d.x, d.z), float(npcs.npcs[nex]["yaw"]))) + Vector2(d.x, d.z).length() * 0.02
		if score < least:
			least = score
			best = s
	return best


func flight_to(p: Vector3) -> float:
	return at_of(nex).distance_to(p) / FLIGHT


func _shot(id: int, secs: float, to: Vector3) -> void :
	set_phase(PHASE_OF[id])
	for f in cast:
		retime(f, secs)
	if id == 2000:
		var s: = nearest(to)
		draw_out( func(): return chest(s), heart, BLOOD, GORE, 0.75, secs + 0.1)
	if guess.is_empty():
		return
	var g: = guess
	guess = {}
	if id == 2012 or id == 1998:
		release(g, 0.15)
		var on: int = g["on"]
		if where(on) == null:
			return
		cast.append(_spell("choke" if id == 2012 else "drag", on, secs, {"t": g["t"], "u0": g["u0"], "hit": g["hit"], "after": 1.3, "from": g.get("from", at_of(nex) + Vector3(0, 2.7, 0))}))
		if id == 1998:
			draw_out( func(): return chest(on), heart, SOOT, Color("c65a18"), 0.6, secs)


func nearest(p: Vector3) -> int:
	var best: = -1
	var all: = party()
	for s in all:
		if best < 0 or (all[s] as Vector3).distance_squared_to(p) < (all[best] as Vector3).distance_squared_to(p):
			best = s
	return best



func _hurt(e: Array) -> void :
	if nex < 0 or e.size() < 6:
		return
	if str(e[1]) == "n" and int(e[2]) == nex and str(e[4]) == "p" and now() < siphon_until:
		var s: = int(e[5])
		siphon["squeeze"] = now()
		draw_out( func(): return chest(s), heart, BLOOD, GORE, 0.5)
	elif str(e[1]) == "p" and str(e[4]) == "n" and int(e[5]) == nex:
		var s: = int(e[2])
		var form: = int(npcs.npcs[nex]["id"]) if npcs.npcs.has(nex) else 0
		if form == 11280 and int(e[3]) > 0:
			_take_soul(s)
		elif form == 11281 and int(e[3]) > 0 and cast.all( func(f): return now() > f["hit"] + 0.25):
			_lunge(s)
		if s == npcs.my_slot:
			clawed = now()




func _barrage(secs: float) -> void :
	var aim: = victim()
	var all: = party()
	var th: String = THEMES[phase]
	for s in ([aim] if phase == 2 else all.keys()):
		if all.has(s):
			cast.append(_spell(th, s, secs + flight_to(all[aim if all.has(aim) else s])))



func _spell(kind: String, who: Variant, secs: float, more: = {}) -> Dictionary:
	var th: String = more.get("th", {"choke": "rot", "drag": "smoke", "shell": "ice", "thorns": "zaros", "might": "zaros", "grip": "shadow"}.get(kind, kind))
	var made: = {"lock": LOCKS[kind]} if LOCKS.has(kind) else {} if more.has("lock") else {"key": kind + "|" + th}
	var f: = start(th, where(who), secs, func(b, _at): b.spell(kind, th), {"tag": "spell"}.merged(made).merged(more, true))
	f["each"] = func(g: Dictionary, u: float, _d: float) -> void :
		var p = where(who)
		if p is Vector3:
			g["at"] = p
		if (u < 0.2 or not g.has("from")) and npcs.npcs.has(nex):
			g["from"] = at_of(nex) + Vector3(0, 2.7, 0)
		if not g.has("lock"):
			Crack.link(g["node"], g.get("from", g["at"]), g["at"])
	return f



func _heard(e: Array) -> bool:
	if e.size() > 9:
		return false
	if npcs.sfx != null:
		npcs.sfx.cast(int(e[1]), npcs._ground(float(e[2]), float(e[3])) + Vector3(0, 2.0, 0), false)
		npcs.sfx.impact(int(e[1]), npcs._ground(float(e[4]), float(e[5])) + Vector3(0, 1.1, 0), float(e[6]) / 1000.0)
	return true



func _hex(secs: float) -> void :
	set_phase(0)
	var aim: = victim()
	var all: = party()
	if not all.has(aim):
		return
	guess = _spell("smoke", aim, secs + flight_to(all[aim]))
	guess["on"] = aim
	cast.append(guess)



func _dash(length: float, width: float, secs: float, track: float) -> void :
	var th: String = THEMES[phase]
	var half: = width * 0.5
	_swing(secs, track, func(at: Vector3, yaw: float) -> Callable:
		way = _charge(at, yaw, length - half, half - 0.75)
		var z: = Crack.path(way[0], half, way[1] / AFTER)
		return func(b, _at):
			b.ground(z, 0.085, 0.12, 0.0, 0.62)
			_out(b, z, 1.35, 1.6), th, {"end": 2.7, "dash": true})


func _claws(length: float, arc: float, secs: float, track: float) -> void :
	var th: String = THEMES[phase]
	_swing(secs, track, func(at: Vector3, yaw: float) -> Callable:
		var z: = Crack.wedge(at, length, yaw, arc)
		return func(b, _at):
			b.ground(z, 0.085, 0.1, 0.06, 0.42)
			_out(b, z, 1.1, 1.3), th, {})


const CHARGE_SPEED: = 15.0
const SERVER_DT: = 1.0 / 30.0




func _charge(at: Vector3, yaw: float, dist: float, radius: float) -> Array:
	var p: = Vector2(at.x, - at.z)
	var dir: = Vector2(sin(yaw), - cos(yaw))
	var out: = PackedVector3Array([at])
	var left: = dist / CHARGE_SPEED
	var t: = 0.0
	var heading: = Vector2.ZERO
	while left > 0.0001:
		var step: = CHARGE_SPEED * minf(SERVER_DT, left)
		var q: = _pushed(p + dir * step, radius)
		var went: = q - p
		p = q
		left -= SERVER_DT
		t += SERVER_DT
		if went.length() > 0.001:
			var here: = Vector3(p.x, at.y, - p.y)
			if out.size() > 1 and went.normalized().dot(heading) > 0.9998:
				out[-1] = here
			else:
				out.append(here)
			heading = went.normalized()
		if went.length() < step * 0.4:
			break
	return [out, t]


func _pushed(p: Vector2, radius: float) -> Vector2:
	var me: Node3D = npcs.player
	var jump: float = me.jump_h
	me.jump_h = 0.0
	var solids: Array = me._solids_near(p.x, p.y)
	me.jump_h = jump
	for i in 4:
		var moved: = false
		for b in solids:
			var near: Vector2
			var face: = Vector2.ZERO
			if b.size() == 8:
				var a: = Vector2(b[0], b[1])
				face = Vector2(b[6], b[7])
				if (p - a).dot(face) < -0.02:
					continue
				near = Geometry2D.get_closest_point_to_segment(p, a, Vector2(b[2], b[3]))
			else:
				near = Vector2(clampf(p.x, b[0], b[2]), clampf(p.y, b[1], b[3]))
			var d: = p.distance_to(near)
			if d >= radius:
				continue
			if d > 1e-05:
				p = near + (p - near) / d * radius
			elif face != Vector2.ZERO:
				p += face * radius
			else:
				var gaps: = [p.x - b[0], b[2] - p.x, p.y - b[1], b[3] - p.y]
				match gaps.find(gaps.min()):
					0: p.x = b[0] - radius
					1: p.x = b[2] + radius
					2: p.y = b[1] - radius
					3: p.y = b[3] + radius
			moved = true
		if not moved:
			break
	return p



func server_at() -> Vector3:
	var p: Vector3 = npcs.npcs[nex]["to"]
	return Vector3(p.x, floor_y(p), p.z)



func _swing(secs: float, track: float, shape: Callable, th: String, more: Dictionary) -> void :
	var yaw: = float(npcs.npcs[nex]["yaw"])
	var at: = server_at()
	var lock: = now() + secs * track + 0.05
	var f: = start(th, at, secs, shape.call(at, yaw), more)
	cast.append(f)
	f["each"] = _aim.bind(shape, lock, yaw, more)


func _aim(f: Dictionary, u: float, _d: float, shape: Callable, lock: float, yaw: float, more: Dictionary) -> void :
	if u >= 1.0 or f["hit"] - now() < 0.15 or not npcs.npcs.has(nex) or f["goal"] < 0.5 or now() - f["hopped"] < 0.12:
		return
	var y: = float(npcs.npcs[nex]["yaw"])
	var at: = server_at()
	var fine: = now() > lock
	if absf(angle_difference(y, yaw)) < (0.01 if fine else 0.14) and at.distance_to(f["at"]) < (0.08 if fine else 0.3):
		return
	var m: = more.duplicate()
	m.merge({"t": f["t"], "u0": f["u0"], "hit": f["hit"], "rise": 0.15}, true)
	var g: = start(f["th"], at, 1.0, shape.call(at, y), m)
	g["each"] = _aim.bind(shape, lock, y, more)
	cast.erase(f)
	cast.append(g)
	f.erase("each")
	release(f, 0.2)




func _smash(c: Array, secs: float) -> void :
	var r: float = c[1]
	cast.append(start("shadow", c[0], secs, func(b, at):
		var z: = Crack.circle(at, r)
		b.ground(z, 0.085, 0.15, 0.25, 0.5)
		_out(b, z, 1.0, 1.15)))


func _darkness(secs: float) -> void :
	set_phase(1)
	release(dark)
	dark = start("shadow", at_of(nex), secs + 0.6, func(b, at):
		var z: = Crack.box(at, 2.5)
		b.ground(z, 0.085, 0.07, 0.42, 0.6)
		b.ring(at, 2.4, 26, "shadow", 0.8, 0.1, -0.12, 0.45, 0.8, false, true), {"hold": now() + 19.5, "who": "nex", "slack": 0.9, "lasts": true})



func grab(slot: int) -> void :
	if where(slot) is Vector3:
		_spell("grip", slot, 0.5, {"after": 1.6})




func _sacrifice(c: Array, secs: float) -> void :
	var r: float = c[1]
	var mid: Vector3 = c[0]
	cast.append(start("blood", mid, secs, func(b, at):
		var z: = Crack.circle(at, r)
		b.ground(z, 0.06, 0.08, 0.75)
		_out(b, z, 1.3, 1.5)))
	var up: = Vector3(mid.x, floor_y(mid) + 0.4, mid.z)
	draw_out( func(): return up, heart, BLOOD, GORE, 0.8, secs + 0.15)


func _siphon(secs: float) -> void :
	set_phase(2)
	siphon_until = now() + 4.8
	siphon = start("blood", at_of(nex), secs + 0.5, func(b, at):
		for i in 10:
			var a: = TAU * i / 10.0
			var o: = Vector3(sin(a), 0, cos(a))
			for r in [1.6, 1.35, 1.15, 1.0]:
				var p: Vector3 = at + o * r
				if not b.fits(p, 0.14):
					continue
				b.rng.seed = i
				var pts: = [p - Vector3(0, 0.4, 0)]
				var shut: = [Vector3.ZERO]
				for q in 7:
					var v: = q / 6.0
					pts.append(p + Vector3(0, v * 2.7, 0) + o * (0.42 * sin(v * PI * 0.9) - 0.55 * v * v))
					shut.append(o * -0.4 * v * v)
				b.limb(pts, shut, 0.13, 0.075, Color("6b1512"), Color("d9bfa0"), 3.1, 1)
				break, {"hold": siphon_until, "lasts": true, "end": 1.9})
	siphon["each"] = func(f: Dictionary, _u: float, _d: float) -> void :
		var q: = now() - float(f.get("squeeze", -9.0))
		Crack.put(f["node"], "clench", smoothstep(0.0, 0.08, q) * (1.0 - smoothstep(0.18, 0.45, q)))



func _reaver(key: int) -> void :
	_spell("might", [key], 0.8, {"th": "blood", "key": "might|blood", "tag": "rise"})
	draw_out(heart, func(): return chest([key]), BLOOD, GORE, 0.8)




func _containment(c: Array, secs: float) -> void :
	var r: float = c[1]
	cast.append(start("ice", c[0], secs, func(b, at):
		var z: = Crack.circle(at, r)
		b.ground(z, 0.075, 0.13, 0.18)
		_out(b, z, 1.4, 1.7)))


func _prison(c: Array, secs: float) -> void :
	var r: float = c[1]
	cast.append(start("ice", c[0], secs, func(b, at):
		var z: = Crack.circle(at, r)
		b.ground(z, 0.075, 0.09, 0.14, 0.52)
		var round_: = range(9).map( func(i): return at + Vector3(sin(TAU * i / 9.0), 0, cos(TAU * i / 9.0)) * r * 0.77)
		_out(b, z, 1.5, 0.0, round_.filter( func(p): return b.fits(p, 0.4))), {"inward": true}))




func _souls() -> void :
	aura = {"tag": 11280, "goal": 1.0}
	var ring: = Node3D.new()
	add_child(ring)
	for i in 5:
		ring.add_child(_skull())
	var born: = now()
	var tw: = ring.create_tween().set_loops()
	tw.tween_interval(0.01)
	tw.loop_finished.connect( func(_n: int) -> void :
		var up: bool = aura.get("tag", 0) == 11280 and npcs.npcs.has(nex)
		if up:
			ring.global_position = at_of(nex)
		elif not ring.has_meta("left"):
			ring.set_meta("left", now())
		var out: = 1.0 - clampf((now() - float(ring.get_meta("left", INF))) / 0.4, 0.0, 1.0) if ring.has_meta("left") else 1.0
		if out <= 0.0:
			ring.queue_free()
			return
		for i in 5:
			var t: = now() - born
			var r: = smoothstep(0.3 + i * 0.16, 1.0 + i * 0.16, t) * out
			var a: = TAU * i / 5.0 + t * 1.5
			var s: Node3D = ring.get_child(i)
			s.position = Vector3(sin(a) * 1.75, 0.3 + 1.5 * r + 0.12 * sin(t * 4 + i), cos(a) * 1.75)
			s.rotation = Vector3(0, a + PI / 2, 0)
			s.scale = Vector3.ONE * maxf(r * 0.27, 0.001))



func _take_soul(slot: int) -> void :
	var s: = _skull()
	add_child(s)
	s.scale = Vector3.ONE * 0.001
	var tw: = s.create_tween()
	tw.tween_method( func(q: float) -> void :
		var a = chest(slot)
		var b = heart()
		if a is Vector3 and b is Vector3:
			s.global_position = (a as Vector3).lerp(b, q) + Vector3(0, 0.5 * sin(q * PI), 0)
			s.rotation.y = atan2(b.x - a.x, b.z - a.z)
			s.scale = Vector3.ONE * (0.3 * smoothstep(0.0, 0.25, q) * (1.0 - smoothstep(0.85, 1.0, q)) + 0.001), 0.0, 1.0, 0.8)
	tw.tween_callback(s.queue_free)


func _thorns() -> void :
	aura = _spell("thorns", "nex", 1.2, {"hold": INF, "lasts": true, "tag": 11281})



func _lunge(slot: int) -> void :
	draw_out(heart, func(): return chest(slot), Color("26123c"), Color("7446a4"), 0.35)


func _turmoil(slot: int) -> void :
	_spell("might", "nex", 0.9)
	draw_out( func(): return chest(slot), heart, Color("4c1f78"), Color("8d4fc0"), 0.8, 0.35)





func _seal(key: int, id: int) -> void :
	var n: Dictionary = npcs.npcs[key]
	var free: bool = called > int(MAGES[id][1]) or int(n["hp"]) < int(n["maxhp"])
	if free:
		if seals.has(key) and not seals[key].has("broken"):
			var f: Dictionary = seals[key]
			f["broken"] = true
			f["hold"] = 0.0
			f["t"] = now()
			f["hit"] = now()
		return
	if seals.has(key):
		return
	var th: String = MAGES[id][0]
	var f: = _spell("seal", [key], 2.4, {"th": th, "lock": ["ring", th], "hold": INF, "tag": "seal"})
	var follow: Callable = f["each"]
	f["each"] = func(g: Dictionary, u: float, d: float) -> void :
		follow.call(g, u, d)
		(g["node"].get_child(0) as Node3D).rotation.y = floorf(now() * Layers.POSES) / Layers.POSES * 0.8
	seals[key] = f



func _transform() -> void :
	_spell("might", "nex", 1.4, {"th": THEMES[phase], "tag": "rise"})


func _wrath(p: Vector3) -> void :
	start("zaros", p, 4.2, func(b, at):
		var z: = Crack.box(at, 3.5)
		b.ground(z, 0.1, 0.24, 0.3, 0.78)
		_out(b, z, 1.75, 1.75))




static var _soul: ArrayMesh
static var _soul_mat: StandardMaterial3D

static func _skull() -> MeshInstance3D:
	if _soul == null:
		var b = Crack.Build.new()
		var bone: = Color("7f5cab")
		var night: = Color("1c1428")
		var rows: = [[0.42, 0.05, 0.62, -0.75], [0.74, -0.2, 0.8, -0.35], [0.8, -0.25, 0.86, 0.1], [0.66, -0.3, 0.62, 0.52], [0.4, -0.42, 0.45, 0.74]]
		var rings: = []
		for r in rows:
			rings.append([Vector3( - r[0], r[1], r[3]), Vector3(r[0], r[1], r[3]), Vector3(r[0], r[2], r[3]), Vector3( - r[0], r[2], r[3])])
		for i in 4:
			for k in 4:
				b.quad(rings[i][k], rings[i][(k + 1) % 4], rings[i + 1][(k + 1) % 4], rings[i + 1][k], bone)
		b.quad(rings[4][0], rings[4][1], rings[4][2], rings[4][3], bone)
		b.quad(rings[0][0], rings[0][1], rings[0][2], rings[0][3], bone)
		for x in [-1.0, 1.0]:
			var c: = Vector3(x * 0.31, 0.2, 0.0)
			for q in [[0.27, 0.76, night], [0.08, 0.79, Color("b56cf5")]]:
				for i in 6:
					b.tri(c + Vector3(0, 0, q[1]), c + Vector3(sin(TAU * i / 6), cos(TAU * i / 6), 0) * q[0] + Vector3(0, 0, q[1] - 0.03), c + Vector3(sin(TAU * (i + 1) / 6), cos(TAU * (i + 1) / 6), 0) * q[0] + Vector3(0, 0, q[1] - 0.03), q[2])
		b.tri(Vector3(-0.1, -0.2, 0.78), Vector3(0.1, -0.2, 0.78), Vector3(0, 0.08, 0.79), night)
		b.quad(Vector3(-0.42, -0.62, -0.1), Vector3(0.42, -0.62, -0.1), Vector3(0.32, -0.86, 0.62), Vector3(-0.32, -0.86, 0.62), bone)
		for i in 5:
			b.jag(Vector3((i - 2) * 0.15, -0.4, 0.68), Vector3((i - 2) * 0.15, -0.68, 0.7), 0.075, bone, bone, 3, 0.05)
		for i in 3:
			b.rng.seed = 70 + i
			b.jag(Vector3(0, -0.15, -0.5), Vector3((i - 1) * 0.6, -0.5, -2.4 - 0.5 * i), 0.42, Color("4d2f78"), Color("2a1747"), 4, 0.1)
		var arrays: = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = b.parts[0]["v"]
		arrays[Mesh.ARRAY_COLOR] = b.parts[0]["c"]
		_soul = ArrayMesh.new()
		_soul.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_soul_mat = StandardMaterial3D.new()
		_soul_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_soul_mat.vertex_color_use_as_albedo = true
		_soul_mat.vertex_color_is_srgb = true
		_soul_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var m: = MeshInstance3D.new()
	m.mesh = _soul
	m.material_override = _soul_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
