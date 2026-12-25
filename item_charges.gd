extends Control











const Mods: = preload("res://mods.gd")
const UiFont: = preload("res://ui_font.gd")
const MOD: = "mod_item_charges"

const SERVER_KINDS: = {21143: "dodgy", 2568: "forging", 21160: "bounty", 21183: "slaughter", 21177: "expeditious", 21163: "chemistry"}

const TOGGLES: = {"teleport": "ic_teleport", "abyssal_bracelet": "ic_abyssal", "bellows": "ic_bellows", "fruit_basket": "ic_basket", "fungicide": "ic_fungicide", 
	"guthix_rest": "ic_guthix", "sack": "ic_sack", "watercan": "ic_watercan", "waterskin": "ic_waterskin", "impbox": "ic_impbox", "potion": "ic_potion", 
	"dodgy": "ic_dodgy", "forging": "ic_forging", "bounty": "ic_bounty", "slaughter": "ic_slaughter", "expeditious": "ic_expeditious", "chemistry": "ic_chemistry"}

const CRUMBLE: = {"dodgy": ["ic_n_dodgy", "Your dodgy necklace has crumbled to dust."], "forging": ["ic_n_forging", "Your ring of forging has melted."], 
	"slaughter": ["ic_n_slaughter", "Your Bracelet of Slaughter has crumbled to dust."], "expeditious": ["ic_n_expeditious", "Your Expeditious Bracelet has crumbled to dust."], 
	"chemistry": ["ic_n_chemistry", "Your amulet of chemistry has crumbled to dust."]}

var items_ui
var side: Node
var chat: Node
var worn: = false
var table: = {}
var server: = {}
var shared: Control
var infoboxes: Control
static var _dose: = RegEx.create_from_string("\\((\\d+)\\)$")


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 6
	if shared == null:
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://item_charges.json"))
		if data is Dictionary:
			for k in data:
				table[int(k)] = [String(data[k][0]), int(data[k][1])]


func _val(key: String) -> Variant:
	return side.settings.get(key, Mods.defaults().get(key)) if side != null else Mods.defaults().get(key)



func on_charges(msg: Dictionary) -> void :
	for r in msg.get("c", []):
		var id: = int(r[0])
		var left: = int(r[1])
		var before: = int(server.get(id, -1))
		server[id] = left
		var kind: String = SERVER_KINDS.get(id, "")
		if before == 1 and left > 1 and CRUMBLE.has(kind) and chat != null and Mods.on(side, MOD) and bool(_val(CRUMBLE[kind][0])):
			chat.add_message(CRUMBLE[kind][1])
	queue_redraw()



func charges_of(id: int) -> int:
	if id <= 0:
		return -1
	var kind: = ""
	var n: = -1
	var src: Dictionary = shared.server if shared != null else server
	if SERVER_KINDS.has(id) and src.has(id):
		kind = SERVER_KINDS[id]
		n = int(src[id])
	elif (shared.table if shared != null else table).has(id):
		var row: Array = (shared.table if shared != null else table)[id]
		kind = row[0]
		n = int(row[1])
	elif items_ui != null:
		var m = items_ui.meta.get(id)
		if m != null and m.has("i") and (m["i"] as Array).has("Drink"):
			var hit: = _dose.search(str(items_ui.item_name(id)))
			if hit != null:
				kind = "potion"
				n = int(hit.get_string(1))
	if kind == "" or not bool(_val(TOGGLES[kind])):
		return -1
	return n


func colour_of(n: int) -> Color:
	if n <= int(_val("ic_very_low")):
		return Color.from_string(str(_val("ic_very_low_col")), Color.RED)
	if n <= int(_val("ic_low")):
		return Color.from_string(str(_val("ic_low_col")), Color.YELLOW)
	return Color.WHITE


func _process(_delta: float) -> void :
	queue_redraw()
	if worn and infoboxes != null:
		_update_infoboxes()


func _update_infoboxes() -> void :
	var keep: = []
	if Mods.on(side, MOD) and bool(_val("ic_infobox")) and items_ui != null:
		for slot in items_ui.worn_icons:
			if slot >= items_ui.worn_items.size():
				continue
			var id: = int(items_ui.worn_items[slot][0])
			var n: = charges_of(id)
			if n <= 0:
				continue
			var key: = "charge:%d" % int(slot)
			keep.append(key)
			var text: = str(n)
			var b: Dictionary = infoboxes.box(key)
			if b.get("text", "") != text or b.get("tip", "") != items_ui.item_name(id):
				infoboxes.put(key, items_ui.icon_for(id, 1), text, colour_of(n), items_ui.item_name(id), 40 + int(slot))
	infoboxes.drop_all("charge:", keep)


func _draw() -> void :
	if items_ui == null or not Mods.on(side, MOD):
		return
	var font: Font = UiFont.get_font("p11")
	if worn:
		for slot in items_ui.worn_icons:
			if slot < items_ui.worn_items.size():
				_draw_on(items_ui.worn_icons[slot], int(items_ui.worn_items[slot][0]), font)
	else:
		for i in mini(28, items_ui.inv_items.size()):
			_draw_on(items_ui.inv_icons[i], int(items_ui.inv_items[i][0]), font)


func _draw_on(icon: TextureRect, id: int, font: Font) -> void :
	if not icon.visible:
		return
	var n: = charges_of(id)
	if n < 0:
		return
	var at: = icon.position + Vector2(-1, 15)
	draw_string(font, at + Vector2(1, 1), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.BLACK)
	draw_string(font, at, str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, colour_of(n))
