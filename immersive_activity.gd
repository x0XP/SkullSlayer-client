extends RefCounted


const SKILLS: = ["Woodcutting", "Fishing", "Mining", "Smithing", "Fletching", "Firemaking", "Runecrafting", "Thieving", "Herblore", "Crafting", "Prayer", "Magic", "Farming", "Hunter", "Agility", "Construction", "Sailing", "Cooking"]
const FISH: = ["infernal eel", "sacred eel", "minnow", "bluegill", "common tench", "mottled eel", "greater siren"]

static func classify(skill: String, item: String, used: bool, station: String) -> String:
	var n: = item.to_lower()
	if used:
		match skill:
			"Firemaking": return "Firemaking" if "log" in n or "root" in n or "kindling" in n else ""
			"Prayer": return "Prayer" if "bones" in n or n.ends_with("ashes") else ""
			"Construction": return "Construction" if "plank" in n else ""
		return ""
	match skill:
		"Woodcutting": return skill if "log" in n or n.ends_with(" bark") or n.ends_with(" root") or n in ["sulliuscep cap", "mort myre fungus", "mushroom"] else ""
		"Fishing": return skill if n.begins_with("raw ") or "fish" in n or "leaping" in n or n in FISH else ""
		"Smithing": return "Smelting" if n.ends_with(" bar") and ("furnace" in station or "dispenser" in station) else skill if "anvil" in station and not n.ends_with(" bar") else ""
		"Runecrafting": return skill if n.ends_with(" rune") else ""
		"Magic": return "Alching" if n == "coins" else ""
		"Farming": return "" if n == "bucket" or n.begins_with("empty ") or n == "plant pot" else skill
		"Cooking": return "" if n.begins_with("burnt ") or n == "burnt" else skill
		"Mining", "Fletching", "Thieving", "Herblore", "Crafting", "Hunter": return skill
	return ""

static func pile_slot(activity: String, index: int, cap: int) -> Vector4:
	if activity == "Woodcutting":
		var base: = 2
		while base * (base + 1) / 2 < cap: base += 1
		var layer: = 0
		var count: = base
		var pos: = index
		while pos >= count and count > 1:
			pos -= count
			layer += 1
			count -= 1
		var off: = (pos * 2 - (count - 1)) * 0.14
		return Vector4(0 if layer % 2 else off, layer * 0.12, off if layer % 2 else 0, PI * 0.5 if layer % 2 else 0.0)
	var angle: = index * 2.39996
	var radius: = 0.0 if index == 0 else 0.1 + (index % 3) * 0.035
	return Vector4(cos(angle) * radius, 0.04 + floorf(index / 3.0) * 0.09, sin(angle) * radius, angle)

static func colour(activity: String) -> Color:
	match activity:
		"Woodcutting", "Fletching", "Construction": return Color("b88b50")
		"Fishing", "Sailing": return Color("81c9e8")
		"Smelting", "Smithing", "Firemaking", "Cooking": return Color("ffad46")
		"Mining", "Agility": return Color("a79a87")
		"Herblore", "Farming": return Color("8cc35a")
		"Alching": return Color("7ddd78")
	return Color("e8d99a")


static func spell(gained: String, lost: Array) -> String:
	var n: = gained.to_lower()
	if n == "coins": return ""
	var jewellery: = RegEx.create_from_string(".*\\b(ring|necklace|amulet|bracelet)\\b.*")
	for item in lost:
		var used: = String(item).to_lower()
		if n.ends_with(" bar") and (used.ends_with(" ore") or used == "coal"): return "superheat"
		if "plank" in n and "logs" in used: return "plank"
		if n.ends_with("bolts (e)") and used.ends_with("bolts"): return "bolts"
		if jewellery.search(used) != null and used != n: return "string" if used.ends_with(" (u)") else "enchant"
	return ""

static func gem_colour(names: String) -> Color:
	var gems: = {"sapphire": "4a78ff", "emerald": "3cdc78", "ruby": "ff3c50", "diamond": "dcf0ff", "dragonstone": "c060ff", "onyx": "b4b4c8", "zenyte": "ffb040", "opal": "f0e0ff", "jade": "60d080", "topaz": "ff7840", "pearl": "f5f0e6"}
	for gem in gems:
		if gem in names.to_lower(): return Color(gems[gem])
	return Color("9ec8ff")
