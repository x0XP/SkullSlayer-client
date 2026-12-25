extends RefCounted







const FONT: = "res://assets/ui/fonts/b12"
const BASE: = 13
const LINE: = 16
const PAD: = 3
const WRAP: = 190.0
const PIXEL: = 0.00218
const HOLD: = 4.0
const FADE: = 0.4

const COLOURS: = {
	"yellow": Color(1, 1, 0), "red": Color(1, 0, 0), "green": Color(0, 1, 0), "cyan": Color(0, 1, 1), 
	"purple": Color(0.75, 0, 1), "white": Color(1, 1, 1), 
}

const CYCLES: = {
	"flash1": [[Color(1, 0, 0), Color(1, 1, 0)], 0.25, false], 
	"flash2": [[Color(0, 0, 1), Color(0, 1, 1)], 0.25, false], 
	"flash3": [[Color(0, 0.44, 0), Color(0, 1, 0)], 0.25, false], 
	"glow1": [[Color(1, 0, 0), Color(1, 0, 1), Color(1, 1, 1), Color(1, 1, 0)], 0.5, true], 
	"glow2": [[Color(0, 0, 1), Color(0, 1, 1), Color(1, 1, 1)], 0.5, true], 
	"glow3": [[Color(0, 0.63, 0), Color(0, 1, 0), Color(1, 1, 1)], 0.5, true], 
}
const EFFECTS: = ["wave", "wave2", "shake", "scroll", "slide"]


const RAINBOW_SPEED: = 0.5
const EMOJI: = 13
const EMOJI_CHAR: = 57344

static var emojis_on: = Callable()
static var _emoji_img: = {}

static var _glyphs: = {}
static var _atlas: Image


static func _load() -> void :
	if _atlas != null:
		return
	var re: = RegEx.create_from_string("char id=(\\d+) x=(\\d+) y=(\\d+) width=(\\d+) height=(\\d+) xoffset=(-?\\d+) yoffset=(-?\\d+) xadvance=(\\d+)")
	for line in FileAccess.get_file_as_string(FONT + ".fnt").split("\n"):
		var m: = re.search(line)
		if m != null:
			_glyphs[m.get_string(1).to_int()] = [m.get_string(2).to_int(), m.get_string(3).to_int(), m.get_string(4).to_int(), 
				m.get_string(5).to_int(), m.get_string(6).to_int(), m.get_string(7).to_int(), m.get_string(8).to_int()]
	_atlas = Image.load_from_file(preload("res://asset_path.gd").of(FONT + ".png"))
	_atlas.convert(Image.FORMAT_RGBA8)


static func _glyph(c: String) -> Array:
	var code: = c.unicode_at(0)
	if code >= EMOJI_CHAR and code < EMOJI_CHAR + 4096:
		return [0, 0, 0, 0, 0, 0, EMOJI + 2]
	return _glyphs.get(code, _glyphs.get(63, [0, 0, 0, 0, 0, 0, 6]))


static func _width(text: String) -> int:
	var w: = 0
	for c in text:
		w += _glyph(c)[6]
	return w




static func parse(raw: String) -> Dictionary:
	var out: = {"text": raw, "colour": "yellow", "effect": ""}
	for i in 2:
		var colon: int = String(out["text"]).find(":")
		if colon <= 0:
			break
		var word: = String(out["text"]).substr(0, colon).to_lower()
		if COLOURS.has(word) or CYCLES.has(word) or word == "rainbow":
			out["colour"] = word
		elif EFFECTS.has(word):
			out["effect"] = word
		else:
			break
		out["text"] = String(out["text"]).substr(colon + 1)
	return out



static func clean(raw: String) -> String:
	return String(parse(raw)["text"])



static func _wrap(text: String) -> Array:
	var lines: Array = []
	var cur: = ""
	for word in text.split(" ", false):
		var trial: = word if cur == "" else cur + " " + word
		if cur != "" and _width(trial) > WRAP:
			lines.append(cur)
			cur = word
		else:
			cur = trial
	if cur != "":
		lines.append(cur)
	return lines


static func _colour(style: Dictionary, t: float) -> Color:
	var cname: = String(style["colour"])
	if cname == "rainbow":
		return Color(1, 1, 1)
	if COLOURS.has(cname):
		return COLOURS[cname]
	var cyc: Array = CYCLES[cname]
	var cols: Array = cyc[0]
	var p: = t / float(cyc[1])
	var i: = int(p) % cols.size()
	if not cyc[2]:
		return cols[i]
	return (cols[i] as Color).lerp(cols[(i + 1) % cols.size()], p - floorf(p))



static func _shift(effect: String, i: int, t: float) -> Vector2i:
	match effect:
		"wave":
			return Vector2i(0, roundi(sin(i * 0.9 + t * 6.0) * 2.0))
		"wave2":
			return Vector2i(0, roundi(sin(i * 0.9 + t * 10.2)))
		"shake":
			var h: = int(t * 25.0) * 131 + i * 7
			return Vector2i((h * 2654435761 >> 8) % 3 - 1, (h * 40503 >> 4) % 3 - 1)
	return Vector2i.ZERO


static func _compose(lines: Array, w: int, effect: String, t: float, rainbow: = false) -> Image:
	var img: = Image.create_empty(w + PAD * 2 + 1, lines.size() * LINE + PAD * 2 + 1, false, Image.FORMAT_RGBA8)
	var n: = 0
	var count: = 0
	if rainbow:
		for l in lines:
			count += String(l).length()
	for li in lines.size():
		var text: String = lines[li]
		var x: = PAD + (w - _width(text)) / 2
		for c in text:
			var g: Array = _glyph(c)
			if g[2] > 0 and g[3] > 0:
				var s: = _shift(effect, n, t)
				var at: = Vector2i(x + g[4] + s.x, PAD + li * LINE + g[5] + s.y)
				if rainbow:
					_blit_tinted(img, Rect2i(g[0], g[1], g[2], g[3]), at, Color.from_hsv(fposmod(float(n) / maxf(count, 1) - t * RAINBOW_SPEED, 1.0), 1.0, 1.0))
				else:
					img.blit_rect_mask(_atlas, _atlas, Rect2i(g[0], g[1], g[2], g[3]), at)
			x += g[6]
			n += 1
	return img



static func _blit_tinted(img: Image, src: Rect2i, at: Vector2i, colour: Color) -> void :
	for y in src.size.y:
		for x in src.size.x:
			var a: = _atlas.get_pixel(src.position.x + x, src.position.y + y).a
			if a > 0.0:
				var p: = at + Vector2i(x, y)
				if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
					img.set_pixel(p.x, p.y, Color(colour, a))



static func _compose_emojis(lines: Array, w: int, effect: String, t: float, keys: Array) -> Image:
	var img: = Image.create_empty(w + PAD * 2 + 1, lines.size() * LINE + PAD * 2 + 1, false, Image.FORMAT_RGBA8)
	var n: = 0
	for li in lines.size():
		var text: String = lines[li]
		var x: = PAD + (w - _width(text)) / 2
		for c in text:
			var code: = c.unicode_at(0)
			if code >= EMOJI_CHAR and code - EMOJI_CHAR < keys.size():
				var pic: = _emoji(keys[code - EMOJI_CHAR])
				if pic != null:
					var s: = _shift(effect, n, t)
					img.blend_rect(pic, Rect2i(0, 0, EMOJI, EMOJI), Vector2i(x + 1 + s.x, PAD + li * LINE + BASE - EMOJI + 1 + s.y))
			x += _glyph(c)[6]
			n += 1
	return img


static func _emoji(key: String) -> Image:
	if not _emoji_img.has(key):
		var img: Image = preload("res://emojis.gd").still_image(key)
		if img != null:
			img.convert(Image.FORMAT_RGBA8)
			img.resize(EMOJI, EMOJI, Image.INTERPOLATE_LANCZOS)
		_emoji_img[key] = img
	return _emoji_img[key]




static func build(raw: String) -> Node3D:
	_load()
	var style: = parse(raw)
	var keys: Array = []
	if emojis_on.is_valid() and emojis_on.call():
		var words: = String(style["text"]).split(" ")
		for i in words.size():
			var key: String = preload("res://emojis.gd").key_for(words[i])
			if key != "":
				words[i] = String.chr(EMOJI_CHAR + keys.size())
				keys.append(key)
		style["text"] = " ".join(words)
	var lines: = _wrap(String(style["text"]).strip_edges())
	var w: = 0
	for l in lines:
		w = maxi(w, _width(l))
	var root: = Node3D.new()
	var effect: = String(style["effect"])
	var rainbow: = String(style["colour"]) == "rainbow"
	var tex: = ImageTexture.create_from_image(_compose(lines, w, effect, 0.0, rainbow))
	var sprites: Array = []
	for k in 2:
		var s: = Sprite3D.new()
		s.texture = tex
		s.pixel_size = PIXEL
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.fixed_size = true
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.no_depth_test = true
		s.shaded = false
		s.double_sided = true
		s.render_priority = 30 + k
		s.modulate = Color(0, 0, 0) if k == 0 else Color(1, 1, 1)
		root.add_child(s)
		sprites.append(s)
	var emoji_tex: ImageTexture = null
	if not keys.is_empty():
		emoji_tex = ImageTexture.create_from_image(_compose_emojis(lines, w, effect, 0.0, keys))
		var e: = Sprite3D.new()
		e.texture = emoji_tex
		e.pixel_size = PIXEL
		e.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		e.fixed_size = true
		e.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		e.no_depth_test = true
		e.shaded = false
		e.double_sided = true
		e.render_priority = 32
		root.add_child(e)
		sprites.append(e)
	root.set_meta("ol", {"style": style, "lines": lines, "w": w, "tex": tex, "sprites": sprites, "bottom": 0.0, "t": 0.0, "keys": keys, "etex": emoji_tex})
	tick(root, 0.0)
	return root



static func set_bottom(root: Node3D, bottom: float) -> void :
	var d: Dictionary = root.get_meta("ol")
	d["bottom"] = bottom
	tick(root, d["t"])



static func run(root: Node3D) -> void :
	var total: = HOLD + FADE
	root.create_tween().tween_method( func(t: float): tick(root, t), 0.0, total, total)


static func tick(root: Node3D, t: float) -> void :
	if not is_instance_valid(root):
		return
	var d: Dictionary = root.get_meta("ol")
	d["t"] = t
	var style: Dictionary = d["style"]
	var effect: = String(style["effect"])
	var rainbow: = String(style["colour"]) == "rainbow"
	if effect.begins_with("wave") or effect == "shake" or rainbow:
		(d["tex"] as ImageTexture).update(_compose(d["lines"], d["w"], effect, t, rainbow))
		if d.get("etex") != null:
			(d["etex"] as ImageTexture).update(_compose_emojis(d["lines"], d["w"], effect, t, d["keys"]))
	var sprites: Array = d["sprites"]
	var fade: = clampf((HOLD + FADE - t) / FADE, 0.0, 1.0)
	var col: = _colour(style, t)
	col.a = fade
	sprites[1].modulate = col
	sprites[0].modulate = Color(0, 0, 0, fade)

	var bottom: float = d["bottom"]
	var up: = bottom / PIXEL + (d["tex"] as ImageTexture).get_height() * 0.5 - PAD - (LINE - BASE)
	var dx: = 0.0
	var dy: = 0.0
	if effect == "scroll":
		dx = maxf(0.0, 1.0 - t / 0.5) * (d["w"] * 0.5 + 40.0)
	elif effect == "slide":
		dy = - maxf(0.0, 1.0 - t / 0.35) * 14.0
	sprites[1].offset = Vector2(dx, up + dy)
	sprites[0].offset = Vector2(dx + 1.0, up + dy - 1.0)
	if sprites.size() > 2:
		sprites[2].offset = sprites[1].offset
		sprites[2].modulate = Color(1, 1, 1, fade)
	if t >= HOLD + FADE:
		root.queue_free()
