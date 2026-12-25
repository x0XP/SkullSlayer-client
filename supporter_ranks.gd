extends RefCounted






const IDS: = ["ember", "bonebound", "reaper", "wraith", "skull_knight", "eternal", "mythic", "godslayer"]
const NAMES: = {"ember": "Ember", "bonebound": "Marauder", "reaper": "Reaper", "wraith": "Wraith", "skull_knight": "Skull Knight", 
	"eternal": "Eternal", "mythic": "Mythic", "godslayer": "Skullslayer"}

const OLD_NAMES: = {"Godslayer": "godslayer", "Bonebound": "bonebound"}
const BADGE_NO: = {"ember": 5, "bonebound": 6, "reaper": 7, "wraith": 8, "skull_knight": 9, "eternal": 10, "mythic": 11, "godslayer": 12}
const BOX: = {5: "#b84a00", 6: "#7a4a1c", 7: "#0f7a3a", 8: "#0a6c9e", 9: "#704a00", 10: "#b0206e", 11: "#7a1fc0", 12: "#6b5000"}
const GAME: = {5: "#ff9a3d", 6: "#cd8c50", 7: "#5be08f", 8: "#7fd8ff", 9: "#ffd24a", 10: "#ff8ac8", 11: "#c8a0ff", 12: "#ffe680"}

const TWO_TONE_GAME: = {11: ["#c8a0ff", "#6ee6ff"], 12: ["#ffc43c", "#fff8d6"]}
const TWO_TONE_BOX: = {11: ["#5a28b0", "#00708c"], 12: ["#7a5200", "#3c2c06"]}



const CUSTOM_GAME: = {"Lord of the Flies": "#ffffff", "the Infernal": "#fe7302", "the Caver": "#fdb13d", "Salamander": "#ff7a10", 
	"divine": "#ffcc40", "divine​": "#dbe3f2"}
const CUSTOM_BOX: = {"Lord of the Flies": "#3a3a3a", "the Infernal": "#ba1c1c", "the Caver": "#e14b18", "Salamander": "#a84300", 
	"divine": "#8f5c00", "divine​": "#4e5668"}
const MYTHIC: = 11
const GODSLAYER: = 12
const GODSLAYER_BOX: = ["#6b5000", "#1a1408"]
const GODSLAYER_GAME: = ["#ffd84a", "#ffffff"]
const RAINBOW_BOX: = ["#c00000", "#b85a00", "#8a7a00", "#0f7a3a", "#0a5ea0", "#5a1fb0"]
const RAINBOW_GAME: = ["#ff5050", "#ffaa28", "#faf03c", "#50e678", "#46aaff", "#be64ff"]
const FOUNDER_COLOUR: = Color("b98cf0")
const FOUNDER_BOX: = "#5a2a90"



const PERKS: = {
	"founder": [["Founder's cape (+9 to all defences, +4 Prayer)", true], 
		["Badge, animated title and chat name FX", true], 
		["VIP Island zipline and your own mining rocks", true]], 
	"ember": [["Ember cape (+9 to all defences, +8 Prayer)", true], 
		["Badge, animated title and chat name FX", true]], 
	"bonebound": [["Marauder cape (+9 to all defences, +8 Prayer)", true], 
		["Badge, animated title and chat name FX", true], 
		["Choose a rank colour and effect for your name", true]], 
	"reaper": [["Reaper cape (+9 to all defences, +8 Prayer)", true], 
		["Badge, animated title and chat name FX", true], 
		["VIP Island zipline and your own mining rocks", true]], 
	"wraith": [["Wraith cape (+9 to all defences, +8 Prayer)", true], 
		["Badge, animated title and chat name FX", true], 
		["Wraith Smoke teleport effect", true]], 
	"skull_knight": [["Skull Knight cape (+9 to all defences, +8 Prayer)", true], 
		["Badge, animated title and chat name FX", true], 
		["Shield Strike teleport effect", true], 
		["Bold name in Basic Chat FX Mode", true]], 
	"eternal": [["Eternal cape (+9 to all defences, +8 Prayer)", true], 
		["Badge, animated title and chat name FX", true], 
		["Mind Star teleport effect", true], 
		["A custom title", true]], 
	"mythic": [["Mythic cape (+9 to all defences, +8 Prayer)", true], 
		["Badge, animated title and chat name FX", true], 
		["Cloud Nine teleport effect", true], 
		["Two-tone name in Basic Chat FX Mode", true], 
		["A custom badge", true]], 
	"godslayer": [["Skullslayer cape (+9 to all defences, +8 Prayer)", true], 
		["Badge, animated title and chat name FX", true], 
		["Unchained teleport effect", true], 
		["A custom pet of your choice", true]], 
}

static var _tex: = {}




static var chat_mode: = 0
static var tag_mode: = 0


static var plain: = false

static var effects: = true



static func set_chat_mode(mode: int) -> void :
	chat_mode = clampi(mode, 0, 2)
	plain = chat_mode == 2
	effects = chat_mode == 0



static func two_tone(nc: int) -> Array:
	return TWO_TONE_GAME.get(nc, [])



static func bold(nc: int) -> bool:
	return not plain and nc >= 9 and nc <= 12



static func title_badge(title: String) -> int:
	for id in NAMES:
		if NAMES[id] == title:
			return int(BADGE_NO[id])
	return int(BADGE_NO.get(OLD_NAMES.get(title, ""), 0))




static func name_colour(nc: int, fallback: Color) -> Color:
	if plain:
		return fallback
	if nc == 4:
		return FOUNDER_COLOUR
	if not letters(nc, false).is_empty():
		return Color(letters(nc, false)[0])
	return Color(GAME[nc]) if GAME.has(nc) else fallback



static func title_colour(title: String, fallback: Color) -> Color:
	if not plain and CUSTOM_GAME.has(title):
		return Color(CUSTOM_GAME[title])
	var b: = title_badge(title) if not plain else 0
	return Color(GAME[b]) if GAME.has(b) else fallback




static func use_bold(view: RichTextLabel, size: int = 16) -> void :
	view.add_theme_font_override("bold_font", preload("res://ui_font.gd").get_font("b12"))
	view.add_theme_font_size_override("bold_font_size", size)



static func blend(cols: Array, i: int, n: int) -> Color:
	return Color(cols[0]).lerp(Color(cols[1]), 0.0 if n <= 1 else float(i) / float(n - 1))



static func shown(nc: int) -> int:
	return 0 if plain and nc >= 4 else nc



static func badge(id: String) -> Texture2D:
	var file: = {"founder": "rank_founder.png", "admin": "rank_admin.png", "mod": "rank_tester.png"}.get(id, "rank_%s.png" % id) as String
	if not _tex.has(file):
		var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/menu/" + file))
		_tex[file] = ImageTexture.create_from_image(img) if img != null else null
	return _tex[file]



static func colour(id: String) -> Color:
	if id == "founder":
		return FOUNDER_COLOUR
	return Color(GAME.get(BADGE_NO.get(id, 0), "#ffffff"))





static func letters(nc: int, on_box: bool) -> Array:
	if plain:
		return []
	return ((TWO_TONE_BOX if on_box else TWO_TONE_GAME) as Dictionary).get(nc, [])




static func name_bb(safe_name: String, nc: int, on_box: bool) -> String:
	if plain and nc >= 4:
		return ""
	var out: = ""
	if not letters(nc, on_box).is_empty():
		var cols: Array = letters(nc, on_box)
		var plain_name: = safe_name.replace("[lb]", "[")
		var n: = plain_name.replace(" ", "").length()
		var i: = 0
		for ch in plain_name:
			out += "[color=#%s]%s[/color]" % [blend(cols, i, n).to_html(false), "[lb]" if ch == "[" else ch]
			if ch != " ":
				i += 1
	elif nc == 4:
		out = "[color=%s]%s[/color]" % [FOUNDER_BOX if on_box else "#" + FOUNDER_COLOUR.to_html(false), safe_name]
	else:
		var table: Dictionary = BOX if on_box else GAME
		if not table.has(nc):
			return ""
		out = "[color=%s]%s[/color]" % [table[nc], safe_name]
	return "[b]%s[/b]" % out if bold(nc) else out
