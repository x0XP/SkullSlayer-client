extends RefCounted










const PAD: = 3
const MARK: = Color8(167, 60, 0, 2)
const TITLE_COLOUR: = Color("ffdf00")
const FOUNDER: = 9
const STORE: = 10
const FLIES: = 11
const INFERNO: = 12
const CAVES: = 13
const SALAMANDER: = 14
const DIVINE: = 15

const DIVINE_SILVER: = "divine​"
const ZERO_WIDTH: = 8203


const CUSTOM_TITLES: = {"Lord of the Flies": FLIES, "the Infernal": INFERNO, "the Caver": CAVES, "Salamander": SALAMANDER, "divine": DIVINE, DIVINE_SILVER: DIVINE}

const FIRE_TEXTURES: = {"inferno_tex": "res://assets/tex/59.png", "caves_tex": "res://assets/tex/40.png"}


const TITLE_COLOURS: = {
	"Bald": "f0c8a0", "The DDSer": "6ee05a", "Sit Rat": "b8a890", "Ragger": "ff9a3a", "Buying GF": "ff7ab8", 
	"Wife Left Me": "8fb0e0", "The Unwashed": "b8a060", "XP Waste": "a8e040", "Shitter": "c08040", "GE Goblin": "5ad05a", 
	"Divorced": "a8b8d0", "Bloodbourne": "e83a3a", "Harbinger": "b890ff", "Dreadlord": "a060e0", "World Eater": "ff6a1f", 
	"The Bankstander": "ffdf00", "Clown King": "ff4a4a", 
	"The Tyler": "e0825a", "Toe Tickler": "ffa890", "Rat": "b0b0b0", "Pirate": "3ac0b8", "Captain Hook": "c8d4e0", 
	"The Grinder": "f0b030", "Skulled 24/7": "f4f0e0", "OnlyRevs": "5ac8fa", "Brutus Farmer": "8cc063", 
	"Bad RNG": "8088d0", "RNG God": "ffe870", "The Swimmer": "3aa0ff", "Chanced": "3ae08a", 
	"PK Zemon": "f6ec3a", "Bug Abuser": "7cff3a", "Sleepy": "7aa0f0", "Eeepy": "c8b8ff", "Housewife": "f8b8d0", 
	"Gooner": "c878ff", "Vibecoder": "40e8e0", 
	"The Miner": "146e9c", "IQLess": "12c924", 
	"The Streamer": "ff8c1a", "The TikToker": "f5e6c8", 
}

static var _fonts: = {}
static var _cache: = {}
static var _material: ShaderMaterial
static var animated: = true



static func material() -> ShaderMaterial:
	if _material == null:
		var sh: Shader = load("res://rank_fx.gdshader")
		if sh == null:
			return null
		_material = ShaderMaterial.new()
		_material.shader = sh
		_material.set_shader_parameter("animate", animated)
		_material.set_shader_parameter("soft", preload("res://pixel_aa.gd").smooth)
		for u in FIRE_TEXTURES:
			var img: = Image.load_from_file(preload("res://asset_path.gd").of(FIRE_TEXTURES[u]))
			if img != null:
				_material.set_shader_parameter(u, ImageTexture.create_from_image(img))
	return _material



static func set_animated(tree: SceneTree, on: bool) -> void :
	animated = on
	if _material != null:
		_material.set_shader_parameter("animate", on)
	if tree != null:
		tree.call_group("rank_fx_vp", "set", "render_target_update_mode", SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_ONCE)






static func name_rank(rank: int, nc: int, any_mode: = false) -> int:
	var sup: = preload("res://supporter_ranks.gd")
	if not any_mode and (sup.plain or not sup.effects):
		return 0
	if nc == 4:
		return FOUNDER
	if nc >= 5 and nc <= 12:
		return nc - 4
	if nc >= 1 and nc <= 3 or rank == 2 or rank == 3:
		return 0
	return 1 if rank == 5 else 0



static func title_rank(title: String) -> int:
	if title == "" or preload("res://supporter_ranks.gd").plain or not preload("res://supporter_ranks.gd").effects:
		return 0
	if title == "Founder":
		return FOUNDER
	if CUSTOM_TITLES.has(title):
		return CUSTOM_TITLES[title]
	if TITLE_COLOURS.has(title):
		return STORE
	var names: Dictionary = preload("res://supporter_ranks.gd").NAMES
	for id in names:
		if names[id] == title:
			return int(preload("res://supporter_ranks.gd").BADGE_NO[id]) - 4
	var old: Dictionary = preload("res://supporter_ranks.gd").OLD_NAMES
	if old.has(title):
		return int(preload("res://supporter_ranks.gd").BADGE_NO[old[title]]) - 4
	return 0





static func piece(badge: Texture2D, helm: Texture2D, title: String, tag_rank: int, name: String, name_fx: int, on_box: bool, font: = "p12", bare: = false) -> Texture2D:
	var key: = "%s|%s|%s|%d|%s|%d|%d|%s|%d" % [badge.get_instance_id() if badge != null else 0, helm.get_instance_id() if helm != null else 0, title, tag_rank, name, name_fx, int(on_box), font, int(bare)]
	if _cache.has(key):
		return _cache[key]
	var f: = _font(font)
	if f.is_empty():
		return null
	var space: = _advance(f, " ")
	var tag: = (title if bare else "[%s]" % title) if title != "" else ""
	var w: = PAD
	if badge != null:
		w += badge.get_width() + space
	if helm != null:
		w += helm.get_width() + space
	if tag != "":
		w += _advance(f, tag) + (space if name != "" else 0)
	if name != "":
		w += _advance(f, name)
	w += PAD
	var h: int = f["line"]
	var img: = Image.create(maxi(w, 4), h * 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		for x in img.get_width():
			img.set_pixel(x, h + y, Color(0, 0, 0, 1))
	img.set_pixel(0, 0, MARK)
	var x: = PAD
	var letter: = [0]
	var t0: = 0
	var t1: = 0
	if badge != null:
		x = _blit_icon(img, badge, x, h) + space
	if helm != null:
		x = _blit_icon(img, helm, x, h) + space
	if tag != "":
		if tag_rank > 0:
			t0 = x
			x = _write(img, f, tag, x, h, 1, letter)
			t1 = x
		else:
			x = _write(img, f, tag, x, h, -1, letter)
		if name != "":
			x += space
	var x0: = x
	if name != "":
		x = _write(img, f, name, x, h, 0, letter)
	img.set_pixel(1, 0, Color8(x0 & 255, x0 >> 8, 0, name_fx))
	img.set_pixel(2, 0, Color8(x & 255, x >> 8, 0, tag_rank))
	if tag_rank == STORE:
		img.set_pixel(3, 0, Color(String(TITLE_COLOURS.get(title, "ffdf00"))))
	elif tag_rank in [FLIES, INFERNO, SALAMANDER]:
		img.set_pixel(3, 0, Color8(t0, t1 & 255, t1 >> 8))
	elif tag_rank == DIVINE:
		img.set_pixel(3, 0, Color8(t0, t1 & 255, t1 >> 8, 128 if title == DIVINE_SILVER else 255))
	if _cache.size() > 256:
		_cache.clear()
	var tex: = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex



static func _write(img: Image, f: Dictionary, text: String, x: int, h: int, channel: int, letter: Array) -> int:
	var src: Image = f["img"]
	for ch in text:
		if ch.unicode_at(0) == ZERO_WIDTH:
			continue
		var c: Array = f["chars"].get(ch.unicode_at(0), f["chars"].get(63, [0, 0, 0, 0, 0, 0, 6]))
		var idx: int = letter[0]
		for cx in range(x, mini(x + int(c[6]), img.get_width())):
			for y in h:
				var p: = img.get_pixel(cx, h + y)
				p.a8 = 255 - (idx % 200)
				img.set_pixel(cx, h + y, p)
		for gy in int(c[3]):
			var ty: = int(c[5]) + gy
			if ty < 0 or ty >= h:
				continue
			for gx in int(c[2]):
				var tx: = x + int(c[4]) + gx
				if tx < 0 or tx >= img.get_width():
					continue
				var a: = src.get_pixel(int(c[0]) + gx, int(c[1]) + gy).a
				if a < 0.5:
					continue
				if channel < 0:
					img.set_pixel(tx, ty, TITLE_COLOUR)
				else:
					var p: = img.get_pixel(tx, h + ty)
					if channel == 0:
						p.r = 1.0
					else:
						p.g = 1.0
					img.set_pixel(tx, h + ty, p)
		x += int(c[6])
		if ch != " ":
			letter[0] += 1
	return x



static func _blit_icon(img: Image, tex: Texture2D, x: int, h: int) -> int:
	var src: = tex.get_image()
	if src == null:
		return x
	if src.is_compressed():
		src.decompress()
	src.convert(Image.FORMAT_RGBA8)
	var top: = (h - src.get_height()) / 2
	for y in src.get_height():
		var ty: = top + y
		if ty < 1 or ty >= h:
			continue
		for ix in src.get_width():
			if x + ix < img.get_width():
				img.set_pixel(x + ix, ty, src.get_pixel(ix, y))
	return x + src.get_width()


static func _advance(f: Dictionary, text: String) -> int:
	var w: = 0
	for ch in text:
		if ch.unicode_at(0) == ZERO_WIDTH:
			continue
		var c: Array = f["chars"].get(ch.unicode_at(0), f["chars"].get(63, [0, 0, 0, 0, 0, 0, 6]))
		w += int(c[6])
	return w



static func text_width(text: String, font: = "p12") -> int:
	var f: = _font(font)
	return 0 if f.is_empty() else _advance(f, text)



static func _font(kind: String) -> Dictionary:
	if _fonts.has(kind):
		return _fonts[kind]
	var out: = {}
	var fa: = FileAccess.open(preload("res://asset_path.gd").of("res://assets/ui/fonts/%s.fnt" % kind), FileAccess.READ)
	var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/ui/fonts/%s.png" % kind))
	if fa != null and img != null:
		img.convert(Image.FORMAT_RGBA8)
		var chars: = {}
		var line: = 16
		while not fa.eof_reached():
			var l: = fa.get_line()
			if l.begins_with("common "):
				line = int(_field(l, "lineHeight", "16"))
			elif l.begins_with("char "):
				chars[int(_field(l, "id", "0"))] = [int(_field(l, "x", "0")), int(_field(l, "y", "0")), int(_field(l, "width", "0")), 
					int(_field(l, "height", "0")), int(_field(l, "xoffset", "0")), int(_field(l, "yoffset", "0")), int(_field(l, "xadvance", "0"))]
		if not chars.is_empty():
			out = {"img": img, "chars": chars, "line": line}
	_fonts[kind] = out
	return out


static func _field(line: String, key: String, fallback: String) -> String:
	for part in line.split(" ", false):
		if part.begins_with(key + "="):
			return part.substr(key.length() + 1)
	return fallback
