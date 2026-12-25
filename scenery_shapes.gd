extends RefCounted

const Bundle = preload("res://asset_bundle.gd")
const WebFiles = preload("res://web_files.gd")
const LIMIT: = 8
const BYTE_LIMIT: = 64 * 1024 * 1024
var regions: = {}
var sizes: = {}
var retained_bytes: = 0
var _recent: = Vector2i(-1, -1)

var _tasks: = {}
var _ready: = {}
var _mutex: = Mutex.new()
var loads: = 0
var worker_usec: = 0
var demand_wait_usec: = 0
var prefetched: = 0
var _wanted: Array[Vector2i] = []

static func _decode(key: Vector2i) -> Array:
	var started: = Time.get_ticks_usec()
	var path: = "res://assets/world/scenery/%d_%d.bin" % [key.x, key.y]
	var tiles: = {}
	var decoded_size: = 0
	var web: = OS.has_feature("web") and WebFiles.want(path) == "+"
	if web or Bundle.has(path):
		var packed: = WebFiles.take(path) if web else Bundle.bytes(path)
		if packed.size() >= 4:
			var data: = packed.slice(4).decompress(packed.decode_u32(0), FileAccess.COMPRESSION_DEFLATE)
			if data.size() >= 8 and data.decode_u32(0) == 844122195:
				decoded_size = data.size()
				var o: = 8
				for _i in data.decode_u32(4):
					var tile: = (data.decode_s32(o) * 16384 + data.decode_s32(o + 4)) * 4 + data[o + 8]
					var code: int = data[o + 9]
					var nw: = data.decode_u16(o + 10)
					var nt: = data.decode_u16(o + 12)
					o += 14
					var walls: = data.slice(o, o + nw * 32).to_float32_array()
					o += nw * 32
					var tops: = data.slice(o, o + nt * 36).to_float32_array()
					o += nt * 36
					tiles[tile] = {"free": code == 255, "native": true, "w": walls, "t": tops}
	return [tiles, decoded_size, Time.get_ticks_usec() - started]

func _work(key: Vector2i) -> void :
	var result: = _decode(key)
	_mutex.lock()
	_ready[key] = result
	_mutex.unlock()

func _request(key: Vector2i, urgent: = false) -> void :
	if not regions.has(key) and not _tasks.has(key):
		_tasks[key] = WorkerThreadPool.add_task(_work.bind(key), urgent, "Scenery collision %s" % key)

func _admit(key: Vector2i, result: Array) -> void :
	var decoded_size: int = result[1]
	while not regions.is_empty() and (regions.size() >= LIMIT or retained_bytes + decoded_size > BYTE_LIMIT):
		var oldest: Vector2i = regions.keys()[0]
		retained_bytes -= int(sizes[oldest])
		sizes.erase(oldest)
		regions.erase(oldest)
	regions[key] = result[0]
	_recent = Vector2i(-1, -1)
	sizes[key] = decoded_size
	retained_bytes += decoded_size
	loads += 1
	worker_usec += int(result[2])

func _finish(key: Vector2i) -> void :
	WorkerThreadPool.wait_for_task_completion(_tasks[key])
	_tasks.erase(key)
	_mutex.lock()
	var result: Array = _ready[key]
	_ready.erase(key)
	_mutex.unlock()
	_admit(key, result)

func poll() -> void :
	for key in _tasks.keys():
		if WorkerThreadPool.is_task_completed(_tasks[key]):
			_finish(key)




func prefetch(east: float, north: float) -> void :
	if OS.has_feature("web"):
		_web_ahead(east, north)
		return
	poll()
	var x: = floori(east)
	var z: = floori(north)
	var center: = Vector2i(x >> 6, z >> 6)
	_wanted.assign([center])
	var dx: = -1 if (x & 63) < 16 else (1 if (x & 63) >= 48 else 0)
	var dz: = -1 if (z & 63) < 16 else (1 if (z & 63) >= 48 else 0)
	if dx != 0:
		_wanted.append(center + Vector2i(dx, 0))
	if dz != 0:
		_wanted.append(center + Vector2i(0, dz))
	if dx != 0 and dz != 0:
		_wanted.append(center + Vector2i(dx, dz))
	for key in _wanted:
		if _tasks.size() >= 1:
			break
		if not regions.has(key) and not _tasks.has(key):
			_request(key)
			prefetched += 1

func close() -> void :
	for key in _tasks.keys():
		_finish(key)

func at(tx: int, ty: int, level: int) -> Variant:
	var key: = Vector2i(tx >> 6, ty >> 6)
	if not regions.has(key):


		var started: = Time.get_ticks_usec()
		if OS.has_feature("web"):
			var web: = WebFiles.want(_web_path(key))
			if web == "-":
				return null
			_admit(key, _decode(key))
			if web == "+":
				print("[scenery] region %d_%d: collision fetched, %d tiles" % [key.x, key.y, regions[key].size()])
		else:
			_request(key, true)
			_finish(key)
		demand_wait_usec += Time.get_ticks_usec() - started
	elif key != _recent:
		var recent: Dictionary = regions[key]
		regions.erase(key)
		regions[key] = recent
	_recent = key
	return regions[key].get((tx * 16384 + ty) * 4 + level)


static func _web_path(key: Vector2i) -> String:
	return "res://assets/world/scenery/%d_%d.bin" % [key.x, key.y]




func _web_ahead(east: float, north: float) -> void :
	var x: = floori(east)
	var z: = floori(north)
	var c: = Vector2i(x >> 6, z >> 6)
	var dx: = -1 if (x & 63) < 16 else (1 if (x & 63) >= 48 else 0)
	var dz: = -1 if (z & 63) < 16 else (1 if (z & 63) >= 48 else 0)
	for key in [c, c + Vector2i(dx, 0), c + Vector2i(0, dz), c + Vector2i(dx, dz)]:
		if not regions.has(key):
			WebFiles.want(_web_path(key))


func web_waiting(east: float, north: float) -> bool:
	var key: = Vector2i(floori(east) >> 6, floori(north) >> 6)
	return OS.has_feature("web") and not regions.has(key) and WebFiles.want(_web_path(key)) == "-"
