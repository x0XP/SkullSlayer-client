extends Node







const SIZE_TILES: = 24
const PX: = 20
const N: = SIZE_TILES * PX
const RECENTRE: = 4
const STEP: = 0.42
const FOOT_SIDE: = 0.085
const FOOT_LEN: = 0.12
const FOOT_W: = 0.05
const UPLOAD_SECS: = 0.2
const SCAN_SECS: = 0.05
const FILL_WHILE_SNOWING: = 3.0
const NEVER: = -1000000.0

var main
var gfx
var rain
var _img: Image
var _tex: ImageTexture
var _origin: = Vector2i(0, 0)
var _time: = 0.0
var _last: = {}
var _dirty: = false
var _upload_wait: = 0.0
var _scan_wait: = 0.0
var _placed: = false
var _floor: = 0


func setup(m, g, r) -> void :
	main = m
	gfx = g
	rain = r
	_img = Image.create(N, N, false, Image.FORMAT_RF)
	_img.fill(Color(NEVER, 0, 0))
	_tex = ImageTexture.create_from_image(_img)
	RenderingServer.global_shader_parameter_set("snow_prints", _tex)


func _process(delta: float) -> void :
	_time += delta * (1.0 + FILL_WHILE_SNOWING * float(rain.snow_level if rain != null else 0.0))
	RenderingServer.global_shader_parameter_set("snow_time", _time)
	if gfx == null or gfx.snow_now() <= 0.0 or main == null or main.get("player") == null:
		return
	var me: Node3D = main.player
	if int(me.level) != _floor:
		_floor = int(me.level)
		_last.clear()
		_placed = false
	_recentre(me.global_position)
	_scan_wait -= delta
	if _scan_wait <= 0.0:
		_scan_wait = SCAN_SECS
		_scan()
	_upload_wait -= delta
	if _dirty and _upload_wait <= 0.0:
		_upload_wait = UPLOAD_SECS
		_dirty = false
		_tex.update(_img.duplicate())



func _recentre(at: Vector3) -> void :
	var want: = Vector2i(floori(at.x) - SIZE_TILES / 2, floori(at.z) - SIZE_TILES / 2)
	if _placed and absi(want.x - _origin.x) < RECENTRE and absi(want.y - _origin.y) < RECENTRE:
		return
	if _placed and absi(want.x - _origin.x) < SIZE_TILES and absi(want.y - _origin.y) < SIZE_TILES:
		var moved: = Image.create(N, N, false, Image.FORMAT_RF)
		moved.fill(Color(NEVER, 0, 0))
		moved.blit_rect(_img, Rect2i(0, 0, N, N), (_origin - want) * PX)
		_img = moved
	else:
		_img.fill(Color(NEVER, 0, 0))
	_origin = want
	_placed = true
	_dirty = true
	_upload_wait = 0.0
	RenderingServer.global_shader_parameter_set("snow_prints_rect", Vector4(_origin.x, _origin.y, SIZE_TILES, PX))




func _scan() -> void :
	var walkers: = [["me", main.player.global_position, -1]]
	var npcs = main.get("npcs")
	if npcs != null:
		for table in [npcs.npcs, npcs.others]:
			for k in table:
				var n: Dictionary = table[k]
				var node: = n["node"] as Node3D
				if node != null and node.visible and int(n.get("lv", -1)) < 0:
					walkers.append([str(table == npcs.others) + str(k), node.global_position, int(n.get("lv", -1))])
	var seen: = {}
	for w in walkers:
		var key: String = w[0]
		var p: Vector3 = w[1]
		var xz: = Vector2(p.x, p.z)
		if xz.x < _origin.x or xz.y < _origin.y or xz.x >= _origin.x + SIZE_TILES or xz.y >= _origin.y + SIZE_TILES:
			continue
		if main.player.snow_sink(p.x, - p.z, w[2]) <= 0.0 or p.y > main.player.height_at(p.x, - p.z, w[2]) + 0.2:
			continue
		seen[key] = true
		if not _last.has(key):
			_last[key] = [xz, 1.0]
			continue
		var from: Vector2 = _last[key][0]
		var d: = xz - from
		if d.length() > 3.0:
			_last[key] = [xz, 1.0]
			continue
		if d.length() < STEP:
			continue
		var dir: = d.normalized()
		var side: float = - float(_last[key][1])
		_stamp(xz + Vector2( - dir.y, dir.x) * FOOT_SIDE * side, dir)
		_last[key] = [xz, side]
	for key in _last.keys():
		if not seen.has(key):
			_last.erase(key)




const EDGE_AGE: = 100.0
func _stamp(c: Vector2, dir: Vector2) -> void :
	var across: = Vector2( - dir.y, dir.x)
	var r: = FOOT_LEN * 1.3
	var x0: = maxi(floori((c.x - r - _origin.x) * PX), 0)
	var x1: = mini(ceili((c.x + r - _origin.x) * PX), N - 1)
	var z0: = maxi(floori((c.y - r - _origin.y) * PX), 0)
	var z1: = mini(ceili((c.y + r - _origin.y) * PX), N - 1)
	for px in range(x0, x1 + 1):
		for pz in range(z0, z1 + 1):
			var rel: = Vector2(_origin.x + (px + 0.5) / PX, _origin.y + (pz + 0.5) / PX) - c
			var a: = rel.dot(dir) / FOOT_LEN
			var b: = rel.dot(across) / FOOT_W
			var e: = sqrt(a * a + b * b)
			if e > 1.3:
				continue
			var t: = _time - EDGE_AGE * smoothstep(0.75, 1.3, e)
			if t > _img.get_pixel(px, pz).r:
				_img.set_pixel(px, pz, Color(t, 0, 0))
				_dirty = true
