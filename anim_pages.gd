extends RefCounted












const ROWS: = 256
const MAP_W: = 4096
const START_PAGES: = 4

var map: ImageTexture
var pages: Texture2DArray
var _anims: Dictionary
var _bin: String
var _row_bytes: int
var _own: int
var _extra: PackedByteArray
var _width: int
var _map: = PackedFloat32Array()
var _map_h: = 1
var _imgs: Array[Image] = []
var _next: = 1
var _clips: = {}
var _dirty: = {}
var _map_dirty: = false
var _grown: = false
var _queued: = false


func _init(meta: Dictionary, anims: Dictionary, bin: String, own: int, extra: PackedByteArray, total: int) -> void :
	_anims = anims
	_bin = bin
	_own = own
	_extra = extra
	_width = int(meta["slot_count"]) * 3
	_row_bytes = _width * 8
	_map_h = maxi(1, (total + MAP_W - 1) / MAP_W)
	_map.resize(MAP_W * _map_h)
	_map.fill(0.0)
	map = ImageTexture.create_from_image(Image.create_from_data(MAP_W, _map_h, false, Image.FORMAT_RF, _map.to_byte_array()))
	for i in START_PAGES:
		_imgs.append(Image.create(_width, ROWS, false, Image.FORMAT_RGBAH))
	for s in _width / 3:
		_imgs[0].set_pixel(s * 3, 0, Color(1, 0, 0, 0))
		_imgs[0].set_pixel(s * 3 + 1, 0, Color(0, 1, 0, 0))
		_imgs[0].set_pixel(s * 3 + 2, 0, Color(0, 0, 1, 0))
	pages = Texture2DArray.new()
	pages.create_from_images(_imgs)
	map.set_meta("pages", pages)
	map.set_meta("tiles", 1)



func need(clip: String) -> void :
	if _clips.has(clip):
		return
	var a: Variant = _anims.get(clip)
	if not (a is Dictionary):
		_clips[clip] = -1
		return
	var start: = int(a["start"])
	var count: = int(a["count"])
	if count <= 0:
		_clips[clip] = -1
		return
	var data: = PackedByteArray()
	var from_file: = clampi(_own - start, 0, count)
	if from_file > 0:
		data = preload("res://asset_bundle.gd").joined_range(_bin, start * _row_bytes, from_file * _row_bytes)
	if count > from_file:
		var e: = (start + from_file - _own) * _row_bytes
		data.append_array(_extra.slice(e, e + (count - from_file) * _row_bytes))
	if data.size() != count * _row_bytes:
		push_error("anim_pages: clip %s: %d bytes, expected %d" % [clip, data.size(), count * _row_bytes])
		_clips[clip] = -1
		return
	while _next + count > _imgs.size() * ROWS:
		for i in _imgs.size():
			_imgs.append(Image.create(_width, ROWS, false, Image.FORMAT_RGBAH))
		_grown = true
	var src: = Image.create_from_data(_width, count, false, Image.FORMAT_RGBAH, data)
	var done: = 0
	while done < count:
		var row: = _next + done
		var page: = row / ROWS
		var y: = row % ROWS
		var n: = mini(count - done, ROWS - y)
		_imgs[page].blit_rect(src, Rect2i(0, done, _width, n), Vector2i(0, y))
		_dirty[page] = true
		done += n
	for i in count:
		_map[start + i] = float(_next + i)
	_map_dirty = true
	_clips[clip] = _next
	_next += count
	if not _queued:
		_queued = true
		_flush.call_deferred()


func _flush() -> void :
	_queued = false
	if _grown:
		_grown = false
		pages.create_from_images(_imgs)
	else:
		for page in _dirty:
			RenderingServer.texture_2d_update(pages.get_rid(), _imgs[page], page)
	_dirty.clear()
	if _map_dirty:
		_map_dirty = false
		map.update(Image.create_from_data(MAP_W, _map_h, false, Image.FORMAT_RF, _map.to_byte_array()))




func frame_rows(slot: int, frame: int) -> Array:
	var row: = int(_map[frame]) if frame >= 0 and frame < _map.size() else 0
	var img: = _imgs[row / ROWS]
	var y: = row % ROWS
	var out: = []
	for k in 3:
		var c: = img.get_pixel(slot * 3 + k, y)
		out.append(Vector4(c.r, c.g, c.b, c.a))
	return out



func usage() -> Vector2i:
	return Vector2i(_next, _imgs.size() * ROWS)
