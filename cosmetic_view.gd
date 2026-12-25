extends RefCounted






const KEYS: = {"cos_gear": "gear", "cos_skins": "skins", "cos_hair": "hair", "cos_eyes": "eyes", "cos_glow": "glow", "cos_wings": "wings", 
	"cos_pets": "pets", "cos_tele": "tele", "cos_ranks": "ranks"}

static var all: = true
static var on: = {}


static func set_key(key: String, value: bool) -> void :
	if key == "cos_all":
		all = value
	elif KEYS.has(key):
		on[KEYS[key]] = value



static func shows(kind: String) -> bool:
	return all and bool(on.get(kind, true))



static func cs_of(cs: Dictionary) -> Dictionary:
	var out: = cs.duplicate()
	for pair in [["hair", ["hair", "hairfx"]], ["eyes", ["eyes"]], ["glow", ["weapon", "aura"]], ["wings", ["wings"]], ["pets", ["pet"]]]:
		if not shows(pair[0]):
			for k in pair[1]:
				out.erase(k)
	return out



static func rank_of(rank: int) -> int:
	return rank if shows("ranks") or rank <= 3 else 0



static func nc_of(nc: int) -> int:
	return nc if shows("ranks") or nc <= 3 else 0



static func title_of(title: String) -> String:
	return title if shows("ranks") else ""
