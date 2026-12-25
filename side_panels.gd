extends Control








signal style_chosen(xp_type: int, atk_type: int, kind: int, style_index: int)
signal spell_chosen(id: int)
signal autocast_chosen(id: int, defensive: bool)
signal util_cast(id: int, slot: int)
signal inventory_requested
signal spellbook_requested
signal emote_requested(slot: int, loops: bool)
signal spec_pressed
signal drag_to_hotbar(payload: Dictionary)
signal set_effect_toggled(on: bool)
signal accept_aid_toggled(on: bool)
signal shield_bash_pressed
signal pray_toggled(index: int)
signal house_command(line: String)
signal name_change_requested
signal advanced_settings(page: String)
signal setting_changed(key: String, value: Variant)
signal logout_requested
signal message(text: String)
signal quest_menu(name: String)
signal quest_clicked(quest: Dictionary)
signal music_picked(name: String)
signal music_skipped
signal achievements_requested
signal collection_log_requested
signal summary_opened
signal sailing_command(line: String)

const UiFont: = preload("res://ui_font.gd")
const AchUi: = preload("res://achievements_ui.gd")
const SailingUi: = preload("res://sailing_ui.gd")
const US: = preload("res://ui_scale.gd")
const SpellTip: = preload("res://spell_tip.gd")
const PANEL: = Vector2(190, 261)
const YELLOW: = Color(1.0, 1.0, 0.0)
const WHITE: = Color(1, 1, 1)
const ORANGE: = Color(1.0, 0.565, 0.251)
const QUEST_ORANGE: = Color("ff981f")
const RED: = Color(1.0, 0.0, 0.0)
const GREEN: = Color(0.0, 1.0, 0.0)
const BLACK: = Color(0, 0, 0)
const SETTINGS_PATH: = "user://settings.cfg"
const RQ: = preload("res://render_quality.gd")
const GFX_KEYS: = ["gq", "atmos", "weather_auto", "g_aa", "g_shadow", "g_ao", "g_bloom", "g_haze", "g_mist", "g_veg", "g_trees", "g_water", "g_view", "g_scale"]


const PRAYERS: = [
	["Thick Skin", 1, "Increases your Defence by 5%"], 
	["Burst of Strength", 4, "Increases your Strength by 5%"], 
	["Clarity of Thought", 7, "Increases your Attack by 5%"], 
	["Rock Skin", 10, "Increases your Defence by 10%"], 
	["Superhuman Strength", 13, "Increases your Strength by 10%"], 
	["Improved Reflexes", 16, "Increases your Attack by 10%"], 
	["Rapid Restore", 19, "2x restore rate for all stats except Hitpoints and Prayer"], 
	["Rapid Heal", 22, "2x restore rate for the Hitpoints stat"], 
	["Protect Item", 25, "Keep 1 extra item if you die"], 
	["Steel Skin", 28, "Increases your Defence by 15%"], 
	["Ultimate Strength", 31, "Increases your Strength by 15%"], 
	["Incredible Reflexes", 34, "Increases your Attack by 15%"], 
	["Protect from Magic", 37, "Protects you from magical attacks: all of an npc's, 40% of a player's"], 
	["Protect from Missiles", 40, "Protects you from ranged attacks: all of an npc's, 40% of a player's"], 
	["Protect from Melee", 43, "Protects you from melee attacks: all of an npc's, 40% of a player's"], 
	["Retribution", 46, "Damages nearby targets, up to 25% of your Prayer level, if you die"], 
	["Redemption", 49, "Heals 25% of your Prayer level when you fall below 10% Hitpoints, draining your Prayer points"], 
	["Smite", 52, "Drains 1/4 of the damage you deal from your opponent's Prayer"], 
	["Sharp Eye", 8, "Increases your Ranged attack and strength by 5%"], 
	["Mystic Will", 9, "Increases your Magic attack and Defence by 5%"], 
	["Hawk Eye", 26, "Increases your Ranged attack and strength by 10%"], 
	["Mystic Lore", 27, "Increases your Magic attack and Defence by 10%, Magic damage by 1%"], 
	["Eagle Eye", 44, "Increases your Ranged attack and strength by 15%"], 
	["Mystic Might", 45, "Increases your Magic attack and Defence by 15%, Magic damage by 2%"], 
	["Chivalry", 60, "Increases Attack 15%, Strength 18%, Defence 20%"], 
	["Piety", 70, "Increases Attack 20%, Strength 23%, Defence 25%"], 
	["Preserve", 55, "Boosted stats last 50% longer"], 
	["Rigour", 74, "Increases Ranged attack 20%, Ranged strength 23%, Defence 25%"], 
	["Augury", 77, "Increases Magic attack and Defence 25%, Defence 25%, Magic damage 4%"], 
	["Deadeye", 62, "Increases Ranged attack and strength by 18%, Defence by 5%"], 
	["Mystic Vigour", 63, "Increases Magic attack and Defence by 18%, Defence by 5%, Magic damage by 3%"], 
	["Zeal", 84, "Increases Attack 25%, Strength 28%, Defence 25%. Needs 75 Attack and Strength"], 
]



const PRAYER_SPRITE: = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 16, 15, 17, 18, 19, 20, 21, 22, 23, 25, 26, 27, 28, 29, 30, 31, 9]
const ZEAL: = 31

const PRAYER_GRID: = [0, 1, 2, 18, 19, 3, 4, 5, 6, 7, 8, 20, 21, 9, 10, 11, 12, 13, 14, 22, 23, 15, 16, 17, 26, 
	24, 29, 30, 25, 27, 28, 31]


static func prayer_sprite(idx: int, on: bool) -> String:
	return ("prayeron_%d" if on else "prayeroff_%d") % PRAYER_SPRITE[clampi(idx, 0, PRAYER_SPRITE.size() - 1)]

const QUESTS: = ["Black Knights' Fortress", "Cook's Assistant", "The Corsair Curse", "Demon Slayer", "Doric's Quest", 
	"Dragon Slayer I", "Ernest the Chicken", "Goblin Diplomacy", "Imp Catcher", "The Knight's Sword", 
	"Misthalin Mystery", "Pirate's Treasure", "Prince Ali Rescue", "The Restless Ghost", "Romeo & Juliet", 
	"Rune Mysteries", "Sheep Shearer", "Shield of Arrav", "Vampyre Slayer", "Witch's Potion", "X Marks the Spot", 
	"Below Ice Mountain"]






const STYLES: = {
	"unarmed": [["Punch", 0, 14, 2, 0], ["Kick", 1, 15, 2, 1], ["Block", 2, 16, 2, 2]], 
	"axe": [["Chop", 0, 1, 1, 0], ["Hack", 1, 2, 1, 1], ["Smash", 1, 3, 2, 1], ["Block", 2, 0, 1, 2]], 
	"blunt": [["Pound", 0, 102, 2, 0], ["Pummel", 1, 103, 2, 1], ["Block", 2, 100, 2, 2]], 
	"bludgeon": [["Pound", 0, 102, 2, 0], ["Pummel", 1, 103, 2, 1], ["Block", 2, 100, 2, 2]], 
	"bow": [["Accurate", 4, 115, 0, 0], ["Rapid", 4, 116, 0, 1], ["Longrange", 6, 117, 0, 2]], 
	"crossbow": [["Accurate", 4, 105, 0, 0], ["Rapid", 4, 106, 0, 1], ["Longrange", 6, 107, 0, 2]], 
	"thrown": [["Accurate", 4, 115, 0, 0], ["Rapid", 4, 116, 0, 1], ["Longrange", 6, 117, 0, 2]], 
	"chinchompa": [["Short fuse", 4, 215, 0, 0], ["Medium fuse", 4, 209, 0, 1], ["Long fuse", 6, 208, 0, 2]], 
	"gun": [["Aim and fire", 4, 105, 0, 0], ["Kick", 1, 15, 2, 1]], 
	"salamander": [["Scorch", 1, 216, 1, 1], ["Flare", 4, 217, 0, 0], ["Blaze", 5, 218, 0, 2]], 
	"claw": [["Chop", 0, 206, 1, 0], ["Slash", 1, 205, 1, 1], ["Lunge", 3, 204, 0, 3], ["Block", 2, 207, 1, 2]], 
	"slash": [["Chop", 0, 6, 1, 0], ["Slash", 1, 5, 1, 1], ["Lunge", 3, 7, 0, 3], ["Block", 2, 4, 1, 2]], 
	"2hsword": [["Chop", 0, 6, 1, 0], ["Slash", 1, 5, 1, 1], ["Smash", 1, 102, 2, 1], ["Block", 2, 4, 1, 2]], 
	"godsword": [["Chop", 0, 6, 1, 0], ["Slash", 1, 5, 1, 1], ["Smash", 1, 102, 2, 1], ["Block", 2, 4, 1, 2]], 
	"stab": [["Stab", 0, 7, 0, 0], ["Lunge", 1, 8, 0, 1], ["Slash", 1, 5, 1, 1], ["Block", 2, 4, 0, 2]], 
	"multimelee": [["Poke", 0, 8, 0, 0], ["Slash", 1, 5, 1, 1], ["Pound", 1, 9, 2, 1], ["Block", 2, 4, 1, 2]], 
	"pickaxe": [["Spike", 0, 201, 0, 0], ["Impale", 1, 203, 0, 1], ["Smash", 1, 202, 2, 1], ["Block", 2, 200, 0, 2]], 
	"halberd": [["Jab", 3, 211, 0, 3], ["Swipe", 1, 212, 1, 1], ["Fend", 2, 210, 0, 2]], 
	"polestaff": [["Bash", 0, 113, 2, 0], ["Pound", 1, 114, 2, 1], ["Block", 2, 19, 2, 2]], 
	"banner": [["Lunge", 0, 8, 0, 0], ["Swipe", 1, 18, 1, 1], ["Pound", 3, 9, 2, 3], ["Block", 2, 17, 0, 2]], 
	"scythe": [["Reap", 0, 119, 1, 0], ["Chop", 1, 109, 1, 1], ["Jab", 1, 118, 2, 1], ["Block", 2, 108, 1, 2]], 
	"spear": [["Lunge", 3, 8, 0, 3], ["Swipe", 3, 18, 1, 3], ["Pound", 3, 9, 2, 3], ["Block", 2, 17, 0, 2]], 
	"partisan": [["Stab", 0, 8, 0, 0], ["Lunge", 1, 8, 0, 1], ["Pound", 1, 9, 2, 1], ["Block", 2, 17, 0, 2]], 
	"spiked": [["Pound", 0, 13, 2, 0], ["Pummel", 1, 11, 2, 1], ["Spike", 3, 12, 0, 3], ["Block", 2, 10, 2, 2]], 
	"chainmace": [["Thrust", 0, 12, 2, 0], ["Thrust", 1, 12, 2, 1], ["Smash", 1, 11, 2, 1]], 
	"staff": [["Bash", 0, 113, 2, 0], ["Pound", 1, 114, 2, 1], ["Focus", 2, 19, 2, 2]], 
	"bladedstaff": [["Jab", 0, 8, 0, 0], ["Swipe", 1, 18, 1, 1], ["Fend", 2, 17, 2, 2]], 
	"bulwark": [["Pummel", 0, 103, 2, 0], ["Block", 2, 100, 2, 2]], 
	"whip": [["Flick", 0, 213, 1, 0], ["Lash", 3, 214, 1, 3], ["Deflect", 2, 214, 1, 2]], 
	"poweredstaff": [["Accurate", 5, 110, 2, 0], ["Longrange", 7, 112, 2, 2]], 
}
const TRAINS: = {0: "Attack", 1: "Strength", 2: "Defence", 3: "Controlled", 4: "Ranged", 5: "Magic", 6: "Range+Def", 7: "Magic+Def"}




const SPELLS: = [
	[0, "Wind Strike", 1, 2, "1 air, 1 mind", 0], [1, "Water Strike", 5, 4, "1 water, 1 air, 1 mind", 2], 
	[2, "Earth Strike", 9, 6, "2 earth, 1 air, 1 mind", 4], [3, "Fire Strike", 13, 8, "3 fire, 2 air, 1 mind", 6], 
	[4, "Wind Bolt", 17, 9, "2 air, 1 chaos", 8], [5, "Water Bolt", 23, 10, "2 water, 2 air, 1 chaos", 11], 
	[6, "Earth Bolt", 29, 11, "3 earth, 2 air, 1 chaos", 14], [7, "Fire Bolt", 35, 12, "4 fire, 3 air, 1 chaos", 17], 
	[8, "Wind Blast", 41, 13, "3 air, 1 death", 20], [9, "Water Blast", 47, 14, "3 water, 3 air, 1 death", 23], 
	[10, "Earth Blast", 53, 15, "4 earth, 3 air, 1 death", 25], [11, "Fire Blast", 59, 16, "5 fire, 4 air, 1 death", 29], 
	[12, "Wind Wave", 62, 17, "5 air, 1 blood", 31], [13, "Water Wave", 65, 18, "7 water, 5 air, 1 blood", 33], 

	[14, "Ice Burst", 70, 22, "4 water, 4 chaos, 2 death", 7, 1], [15, "Ice Blitz", 82, 26, "3 water, 2 death, 2 blood", 8, 1], 
	[16, "Ice Barrage", 94, 30, "6 water, 4 death, 2 blood", 9, 1], [17, "Blood Blitz", 80, 25, "2 death, 4 blood", 16, 1], 
	[18, "Blood Barrage", 92, 29, "4 death, 4 blood", 17, 1], 
	[19, "Wind Surge", 81, 24, "7 air, 1 wrath", 31, 2], 
	[20, "Trident of the Swamp", 75, 31, "none (the staff)", -1, 3], [21, "Eye of Ayak", 83, 27, "none (the staff)", -1, 3], 

	[22, "Earth Wave", 70, 19, "5 air, 7 earth, 1 blood", 36], [23, "Fire Wave", 75, 20, "5 air, 7 fire, 1 blood", 37], 
	[24, "Water Surge", 85, 22, "7 air, 10 water, 1 wrath", 33, 2], [25, "Earth Surge", 90, 23, "7 air, 10 earth, 1 wrath", 36, 2], 
	[26, "Fire Surge", 95, 24, "7 air, 10 fire, 1 wrath", 37, 2], [27, "Crumble Undead", 39, 15, "2 air, 2 earth, 1 chaos (undead only)", 19], 
	[28, "Iban Blast", 50, 25, "5 fire, 1 death, Iban's staff", -1, 4], [29, "Magic Dart", 50, 19, "1 death, 4 mind, a slayer's staff", -1, 4], 
	[30, "Saradomin Strike", 60, 20, "4 air, 2 fire, 2 blood, Saradomin staff and cape", -1, 4], 
	[31, "Claws of Guthix", 60, 20, "4 air, 1 fire, 2 blood, Guthix staff and cape", -1, 4], 
	[32, "Flames of Zamorak", 60, 20, "1 air, 4 fire, 2 blood, Zamorak staff and cape", -1, 4], 
	[33, "Confuse", 3, 0, "2 earth, 3 water, 1 body: Attack -5%", 1], [34, "Weaken", 11, 0, "2 earth, 3 water, 1 body: Strength -5%", 5], 
	[35, "Curse", 19, 0, "3 earth, 2 water, 1 body: Defence -5%", 9], [36, "Bind", 20, 0, "3 earth, 3 water, 2 nature", -1, 4], 
	[37, "Snare", 50, 3, "4 earth, 4 water, 3 nature", -1, 4], [38, "Entangle", 79, 5, "5 earth, 5 water, 4 nature", -1, 4], 
	[39, "Vulnerability", 66, 0, "5 earth, 5 water, 1 soul: Defence -10%", -1, 4], [40, "Enfeeble", 73, 0, "8 earth, 8 water, 1 soul: Strength -10%", -1, 4], 
	[41, "Stun", 80, 0, "12 earth, 12 water, 1 soul: Attack -10%", -1, 4], 
	[42, "Zorya's tome", 85, 18, "none (the tome)", -1, 3], 
	[43, "Ghostly Grasp", 35, 12, "4 air, 1 chaos", -1], 
	[44, "Skeletal Grasp", 56, 17, "8 earth, 1 death", -1], 
	[45, "Undead Grasp", 79, 24, "12 fire, 1 blood", -1], 
	[46, "Inferior Demonbane", 44, 16, "3 fire, 1 chaos", -1], 
	[47, "Superior Demonbane", 62, 23, "5 fire, 1 soul", -1], 
	[48, "Dark Demonbane", 82, 30, "7 fire, 2 soul", -1], 
	[49, "Trident of the Seas", 75, 20, "none (the weapon)", -1, 3], 
	[50, "Sanguinesti staff", 82, 27, "none (the weapon)", -1, 3], 
	[51, "Tumeken's shadow", 85, 29, "none (the weapon)", -1, 3], 
	[52, "Thammaron's sceptre", 60, 12, "none (the weapon)", -1, 3], 
	[53, "Accursed sceptre", 70, 17, "none (the weapon)", -1, 3], 
	[54, "Warped sceptre", 62, 16, "none (the weapon)", -1, 3], 
	[55, "Crystal staff (basic)", 50, 23, "none (the weapon)", -1, 3], 
	[56, "Crystal staff (attuned)", 60, 31, "none (the weapon)", -1, 3], 
	[57, "Crystal staff (perfected)", 70, 39, "none (the weapon)", -1, 3], 
	[58, "Fire Strike", 1, 8, "none (the weapon)", -1, 3], 
	[59, "Bone staff", 50, 21, "none (the weapon)", -1, 3], 
	[60, "Holy Sanguinesti staff", 82, 27, "none (the weapon)", -1, 3], 
	[61, "Corrupted staff (basic)", 50, 23, "none (the weapon)", -1, 3], 
	[62, "Corrupted staff (attuned)", 60, 31, "none (the weapon)", -1, 3], 
	[63, "Corrupted staff (perfected)", 70, 39, "none (the weapon)", -1, 3], 
	[64, "Tele Block", 85, 0, "1 law, 1 chaos, 1 death; blocks player teleports for 5 minutes (2:30 with Protect from Magic)", -1, 4], 
	[65, "Swamp lizard", 1, 0, "none (the weapon)", -1, 3], [66, "Orange salamander", 1, 0, "none (the weapon)", -1, 3], 
	[67, "Red salamander", 1, 0, "none (the weapon)", -1, 3], [68, "Black salamander", 1, 0, "none (the weapon)", -1, 3], 

	[69, "Smoke Rush", 50, 13, "1 air, 1 fire, 2 chaos, 2 death: can poison", 10, 1], [70, "Shadow Rush", 52, 14, "1 air, 2 chaos, 2 death, 1 soul: Attack -10%", 18, 1], 
	[71, "Blood Rush", 56, 15, "1 blood, 2 chaos, 2 death: heals 25% of the damage", 14, 1], [72, "Ice Rush", 58, 16, "2 water, 2 chaos, 2 death: freezes 4.8 s", 6, 1], 
	[73, "Smoke Burst", 62, 17, "2 air, 2 fire, 4 chaos, 2 death: a group, can poison", 11, 1], [74, "Shadow Burst", 64, 18, "1 air, 4 chaos, 2 death, 2 soul: a group, Attack -10%", 19, 1], 
	[75, "Blood Burst", 68, 21, "2 blood, 4 chaos, 2 death: a group, heals 25%", 15, 1], [76, "Smoke Blitz", 74, 23, "2 air, 2 fire, 2 blood, 2 death: can poison", 12, 1], 
	[77, "Shadow Blitz", 76, 24, "2 air, 2 blood, 2 death, 2 soul: Attack -15%", 20, 1], [78, "Smoke Barrage", 86, 27, "4 air, 4 fire, 2 blood, 4 death: a group, can poison", 13, 1], 
	[79, "Shadow Barrage", 88, 28, "4 air, 2 blood, 4 death, 3 soul: a group, Attack -15%", 21, 1], 
]


const UTILITY: = [
	[100, "Lumbridge Home Teleport", 0, 0, "none", -1, 0], 
	[101, "Minigame Teleport", 0, 0, "none", -1, 0], 
	[102, "Varrock Teleport", 25, 35, "3 air, 1 fire, 1 law", 12, 0], 
	[103, "Lumbridge Teleport", 31, 41, "3 air, 1 earth, 1 law", 15, 0], 
	[104, "Falador Teleport", 37, 48, "3 air, 1 water, 1 law", 18, 0], 
	[105, "Teleport to House", 40, 30, "1 air, 1 earth, 1 law", -1, 0], 
	[106, "Camelot Teleport", 45, 55.5, "5 air, 1 law", 22, 0], 
	[107, "Kourend Castle Teleport", 48, 58, "1 fire, 1 water, 2 law", -1, 0], 
	[108, "Ardougne Teleport", 51, 61, "2 water, 2 law", 39, 0], 
	[109, "Civitas illa Fortis Teleport", 54, 64, "1 earth, 1 fire, 2 law", -1, 0], 
	[110, "Watchtower Teleport", 58, 68, "2 earth, 2 law", 40, 0], 
	[111, "Trollheim Teleport", 61, 68, "2 fire, 2 law", -1, 0], 
	[112, "Ape Atoll Teleport", 64, 74, "2 fire, 2 water, 2 law, 1 banana", 47, 0], 
	[113, "Teleport to Boat", 67, 77, "2 earth, 2 water, 2 law", -1, 0], 
	[114, "Teleother Lumbridge", 74, 84, "1 earth, 1 law, 1 soul", 48, 2], 
	[115, "Teleother Falador", 82, 92, "1 water, 1 law, 1 soul", 48, 2], 
	[116, "Teleport to Target", 85, 45, "1 chaos, 1 death, 1 law", -1, 0], 
	[117, "Teleother Camelot", 90, 100, "1 law, 2 soul", 48, 2], 
	[118, "Lvl-1 Enchant", 7, 17.5, "1 water, 1 cosmic", 3, 1], 
	[119, "Lvl-2 Enchant", 27, 37, "3 air, 1 cosmic", 13, 1], 
	[120, "Lvl-3 Enchant", 49, 59, "5 fire, 1 cosmic", 24, 1], 
	[121, "Lvl-4 Enchant", 57, 67, "10 earth, 1 cosmic", 28, 1], 
	[122, "Lvl-5 Enchant", 68, 78, "15 earth, 15 water, 1 cosmic", 35, 1], 
	[123, "Lvl-6 Enchant", 87, 97, "20 earth, 20 fire, 1 cosmic", -1, 1], 
	[124, "Lvl-7 Enchant", 93, 110, "20 blood, 1 cosmic, 20 soul", -1, 1], 
	[125, "Opal Bolt Enchant", 4, 9, "2 air, 1 cosmic", -1, 0], 
	[126, "Sapphire Bolt Enchant", 7, 17.5, "1 water, 1 cosmic, 1 mind", -1, 0], 
	[127, "Jade Bolt Enchant", 14, 19, "2 earth, 1 cosmic", -1, 0], 
	[128, "Pearl Bolt Enchant", 24, 29.5, "2 water, 1 cosmic", -1, 0], 
	[129, "Emerald Bolt Enchant", 27, 37, "3 air, 1 cosmic, 1 nature", -1, 0], 
	[130, "Red Topaz Bolt Enchant", 29, 33, "2 fire, 1 cosmic", -1, 0], 
	[131, "Ruby Bolt Enchant", 49, 59, "5 fire, 1 blood, 1 cosmic", -1, 0], 
	[132, "Diamond Bolt Enchant", 57, 67, "10 earth, 1 cosmic, 2 law", -1, 0], 
	[133, "Dragonstone Bolt Enchant", 68, 78, "15 earth, 1 cosmic, 1 soul", -1, 0], 
	[134, "Onyx Bolt Enchant", 87, 97, "20 fire, 1 cosmic, 1 death", -1, 0], 
	[135, "Charge Water Orb", 56, 56, "30 water, 3 cosmic", 27, 0], 
	[136, "Charge Earth Orb", 60, 70, "30 earth, 3 cosmic", 30, 0], 
	[137, "Charge Fire Orb", 63, 73, "30 fire, 3 cosmic", 32, 0], 
	[138, "Charge Air Orb", 66, 76, "30 air, 3 cosmic", 34, 0], 
	[139, "Bones to Bananas", 15, 25, "2 earth, 2 water, 1 nature", 7, 0], 
	[140, "Low Level Alchemy", 21, 31, "3 fire, 1 nature", 10, 1], 
	[141, "Superheat Item", 43, 53, "4 fire, 1 nature", 21, 1], 
	[142, "High Level Alchemy", 55, 65, "5 fire, 1 nature", 26, 1], 
	[143, "Bones to Peaches", 60, 35.5, "2 earth, 4 water, 2 nature", -1, 0], 
	[144, "Telekinetic Grab", 33, 43, "1 air, 1 law", 16, 0], 
	[145, "Monster Inspect", 42, 30.5, "2 body, 2 mind", -1, 0], 
	[146, "Summon Boat", 56, 66, "1 earth, 1 water, 2 law", -1, 0], 
	[147, "Charge", 80, 180, "3 air, 3 fire, 3 blood", -1, 0], 
]


var groups_ui: RefCounted
var pages: = {}
var current: = ""
var tooltip: Control
var tooltip_label: Label
var _tex_cache: = {}
var _font_cache: = {}


var bases: Array = []
var levels: Array = []
var weapon_name: = "Unarmed"
var gear_info: = {}
var style_index: = 0
var _style_wid: = -1
var style_buttons: Array = []
var combat_title: Label
var combat_level: Label
var prayer_active: = {}
var prayer_cells: Array = []
var prayer_points: Label
var prayer_editing: = false
var prayer_edit_button: Control
var prayer_edit_label: Button
var _prayer_drag_slot: = -1
var _prayer_drag_from: = Vector2.ZERO
var _prayer_drag_icon: TextureRect
var prayer_menu: = Callable()
var settings: = {"middle_mouse_camera": false, "sens": 0.5, "fov": 0.4, "bright": 0.5, "fullscreen": false, "fps": false, "frame_stats": false, "roofs": 0, 

	"sfx": 0.6, "ambience": 1.0, "gq": 2, "atmos": 0, "weather_auto": true, "g_aa": 0, "g_shadow": 0, "g_ao": 0, "g_bloom": 0, "g_haze": 0, "g_mist": 0, "g_veg": 0, "g_trees": 0, "g_water": 0, 
	"g_view": 0, "g_scale": 0, "fps_cap": 0, 
	"music": 0.5, "music_mute": false, "music_auto": true, "music_shuffle": false, 
	"master": 1.0, "mute_all": false, 
	"tag_size": 0.375, "tag_mode": 0, "target_mode": 0, "hp_bar_style": 0, "npc_levels": 0, 
	"crosshair": false, "hotbar": true, "hotbar_v2": true, "hotbar_layout": 0, "hotbar_cols": 4, "hotbar_rows": 1, "hotbar_set": 0, "hotbar_sets": [], "aim_hints": true, "npc_timers": false, "hit_flash": true, "shake": 1.0, "warn_open": 0.5, "warn_cave": 0.5, "lock_cam": 0.64, "lock_face": true, "lock_mode": 2, "lock_nearest": true, "lock_priority": 0, "loot_hold": false, "loot_popup": true, "hold_fire": true, "auto_retaliate": true, "cam_collision": true, "first_person": true, "camera_style": 0, "camera_offset": 0.5, "key_hints": true, "text_size": 0, "smooth_text": false, "hud_size": 2, "hub_names": true, "chat_tips": true, "clog_chat": true, "clog_popup": true, "cos_all": true, "cos_gear": true, "cos_skins": true, "cos_hair": true, "cos_eyes": true, "cos_glow": true, "cos_wings": true, "hide_wings": false, "alch_warn": true, "alch_warn_gp": 20000, "drop_warn": true, "drop_warn_gp": 50000, "sb_combat": true, "sb_teleport": true, "sb_utility": true, "sb_level": true, "sb_runes": true, "sb_resize": true, "cos_pets": true, "cos_tele": true, "cos_ranks": true, "chat_rank_fx": 0, "tag_rank_fx": 0, "chat_style": 0, "chat_bg": 0.4, "ui_opacity": 1.0, 

	"pad_dead": 0.2, "pad_trig": 0.4, "pad_swap": false, "pad_camx": 0.5, "pad_camy": 0.5, "pad_inv": false, "pad_curve": 1, "pad_ptr": 0.5, 
	"pad_auto": true, "pad_lock": 0, "pad_sprint": 0, "pad_prompts": 0, "pad_rumble": true, "pad_rumble_s": 0.7, 
	"weather_fx": true, "enhanced_fx": true, "crash_send": true, "cursor": 0, "sidebar_layout": 0, "hide_closed_tabs": false, "xp_drops_on": false, "prayer_hidden": [], "prayer_order": []}
var defaults: = {}
var settings_tab: RefCounted
var fps_label: Label
var _measuring: = false
var music_now: Label
var music_where: Label
var music_rows: = {}
var _music_tick: Label
var _watchers: = {}
var quest_text: RichTextLabel
var quest_tabs: Array = []
var quest_title: Label
var quest_done: Label
var quest_tab_line: Array = []
var ach_view: Control
var helper_view: Control
var ach_rank: Label
var ach_points: Label
var ach_next: Label
var ach_bar: ColorRect
var ach_earned: Label
var ach_close: Array = []
var ach_rows: Array = []
var ach_points_value: = 0
var ach_rank_name: = "Bronze"
var quest_view: = "quests"
var summary_view: Control
var summary_values: = {}
var clog_got: = -1
var clog_total: = 0
var xp_total: = Callable()
var played_secs: = -1
var played_at: = 0
var sailing_ui: RefCounted
var combat_over: = false



func sailing_hint() -> void :
	message.emit("Sailing Options open aboard a boat.")


func _ready() -> void :
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_to_group("pad_snap")
	settings.merge(preload("res://mods.gd").defaults())
	settings.merge(preload("res://chat_colours.gd").defaults())
	if OS.has_feature("android"):
		settings.merge({"gq": 0, "g_scale": 4, "fps_cap": 2, "g_view": 1, "g_bloom": 1, "hud_size": 3, "phone_ui": 1, "fps": true, "key_hints": false, "hide_closed_tabs": false, "fullscreen": true}, true)
		if RQ.phone_lite():
			settings.merge(RQ.LITE_SETTINGS, true)
	elif OS.has_feature("web"):
		settings.merge({"gq": 0, "fps_cap": 2, "g_hidpi": false, "music_mute": true}, true)
		if OS.has_feature("web_dev"):
			settings["fps_cap"] = 5
			settings["weather_auto"] = false
	defaults = settings.duplicate(true)
	_load_settings()
	if OS.has_feature("web"):
		settings["g_aa"] = mini(3, int(settings.get("g_aa", 0)))
	_lite_once()
	_build_tooltip()
	_build_combat()
	sailing_ui = SailingUi.new()
	sailing_ui.build(self)
	sailing_ui.command.connect( func(line): sailing_command.emit(line))
	sailing_ui.build_switch(pages["combat"])
	sailing_ui.combat_requested.connect( func():
		combat_over = true
		show_page("combat"))
	sailing_ui.sailing_requested.connect( func():
		combat_over = false
		show_page("combat"))
	_build_quests()
	_build_prayer()
	_build_magic()
	groups_ui = preload("res://groups_ui.gd").new()
	groups_ui.build(self)
	_build_logout()
	_build_options()
	_build_emotes()
	_build_music()
	for p in pages:
		pages[p].visible = false
	apply_all_settings()



func on_sailing(msg: Dictionary) -> void :
	var was: bool = sailing_ui.aboard
	sailing_ui.on_sailing(msg)
	if was != sailing_ui.aboard:
		combat_over = false
		if current in ["combat", "sailing"]:
			show_page("combat")


func has_page(page: String) -> bool:
	return pages.has(page)


func show_page(page: String) -> void :
	if page != "magic" and _autocast_pick >= 0:
		_autocast_pick = -1
		_autocast_cancel.hide()
		_fill_magic()
	if page == "combat" and sailing_ui.aboard and not combat_over:
		page = "sailing"
	current = page
	if page == "options":
		house_command.emit("settings")
	for p in pages:
		(pages[p] as Control).visible = p == page
	if _magic_menu != null and page != "magic":
		_open_filters(false)
	tooltip.visible = false
	if page != "":
		relayout()


func relayout() -> void :
	if groups_ui != null and groups_ui.settings_window != null:
		groups_ui.settings_window._place()
	var pos: Vector2 = preload("res://tabs.gd").panel_origin(preload("res://tabs.gd").game_view(get_viewport_rect().size))
	for p in pages:
		(pages[p] as Control).scale = Vector2(US.s, US.s)
		(pages[p] as Control).position = pos
		preload("res://panel_frame.gd").apply_layout(pages[p])
	tooltip.scale = Vector2(US.s, US.s)
	fps_label.scale = Vector2(US.s, US.s)




func _sprite(name: String) -> Texture2D:
	if _tex_cache.has(name):
		return _tex_cache[name]
	var path: = preload("res://asset_path.gd").of("res://assets/ui/sprites/%s.png" % name)
	var t: Texture2D = null
	if FileAccess.file_exists(path):
		t = ImageTexture.create_from_image(Image.load_from_file(path))
	_tex_cache[name] = t
	return t


func _font(name: String) -> Font:
	return UiFont.get_font(name)


func _label(text: String, font_name: String, color: Color, shadow: = true) -> Label:
	var l: = Label.new()
	l.text = text
	var s: = LabelSettings.new()
	s.font = _font(font_name)
	s.font_size = 12 if font_name == "p11" else 16
	s.font_color = color
	if shadow:
		s.shadow_color = BLACK
		s.shadow_offset = Vector2(1, 1)
	l.label_settings = s
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _new_page(name: String) -> Control:
	var page: = Control.new()
	page.scale = Vector2(US.s, US.s)
	page.size = PANEL
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	page.clip_contents = true
	var bg: = preload("res://panel_frame.gd").background(_sprite("side_background"), PANEL)
	page.add_child(bg)
	page.add_child(preload("res://panel_frame.gd").make(PANEL))
	add_child(page)
	pages[name] = page
	return page


func _centered(page: Control, text: String, y: float, color: Color, font: = "p12") -> Label:
	var l: = _label(text, font, color)
	l.position = Vector2(0, y)
	l.size = Vector2(PANEL.x, 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(l)
	return l


func _plate(page: Control, rect: Rect2, _fill: = Color(0, 0, 0, 0.3), _border: = Color(0, 0, 0, 0.85)) -> Control:
	var panel: = Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.add_theme_stylebox_override("panel", preload("res://polished_ui.gd").box(false, true))
	page.add_child(panel)
	return panel


func _build_tooltip() -> void :
	tooltip = PanelContainer.new()
	tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip.z_index = 100
	var sb: = StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.2, 0.15, 0.97)
	sb.border_color = Color(0, 0, 0)
	sb.set_border_width_all(1)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	(tooltip as PanelContainer).add_theme_stylebox_override("panel", sb)
	tooltip_label = _label("", "p12", WHITE)
	tooltip.add_child(tooltip_label)
	tooltip.scale = Vector2(US.s, US.s)
	tooltip.visible = false
	add_child(tooltip)


func _show_tip(text: String, combat_style: = false) -> void :
	var box: = tooltip.get_theme_stylebox("panel") as StyleBoxFlat
	box.bg_color = Color("ffffa0") if combat_style else Color(0.22, 0.2, 0.15, 0.97)
	tooltip_label.label_settings.font_color = BLACK if combat_style else WHITE
	tooltip_label.label_settings.shadow_color = Color.TRANSPARENT if combat_style else BLACK
	tooltip_label.text = text
	tooltip.reset_size()
	var extent: = tooltip.size * US.s
	var limit: = get_viewport_rect().size - extent - Vector2(4, 4)
	var pos: = get_viewport().get_mouse_position() + Vector2( - extent.x - 8, 14)
	tooltip.position = pos.clamp(Vector2(4, 4), limit.max(Vector2(4, 4)))
	tooltip.visible = true





static func _style_tip(st: Array) -> String:
	var xp: = int(st[1])
	var kind: = int(st[4])
	var stance: String = ["Accurate", "Aggressive", "Defensive", "Controlled"][kind]
	var attack_type: String = ["Stab", "Slash", "Crush"][int(st[3])]
	if xp in [4, 6]:
		stance = ["Accurate", "Rapid", "Longrange", "Controlled"][kind]
		attack_type = "Ranged"
	elif xp in [5, 7]:
		stance = "Longrange" if xp == 7 else stance
		attack_type = "Magic"
	var skills: Array = [["Attack"], ["Strength"], ["Defence"], ["Attack", "Strength", "Defence"], 
		["Ranged"], ["Magic"], ["Ranged", "Defence"], ["Magic", "Defence"]][xp]
	var text: = "(%s)\n(%s)" % [stance, attack_type]
	for skill in skills:
		text += "\n(%s XP)" % skill
	return text



func _style_key() -> String:
	if int(gear_info.get("wid", -1)) in [34715, 34717] or "obligator" in weapon_name.to_lower():
		return "chainmace"
	var k: = str(gear_info.get("scat", ""))
	return k if STYLES.has(k) else _weapon_class(weapon_name)


func _weapon_class(name: String) -> String:
	var n: = name.to_lower()
	if n == "unarmed" or n == "":
		return "unarmed"
	if "crossbow" in n:
		return "crossbow"
	if "bow" in n or "dart" in n or "knife" in n or "javelin" in n or "throwing" in n or "thrownaxe" in n:
		return "bow"
	if "staff" in n or "wand" in n:
		return "staff"
	if "scimitar" in n or "longsword" in n or "claws" in n:
		return "slash"
	if "pickaxe" in n:
		return "pickaxe"
	if "hammer" in n or "maul" in n or "club" in n:
		return "blunt"
	if " axe" in n or "hatchet" in n or "battleaxe" in n:
		return "axe"
	if "mace" in n or "flail" in n or "kisten" in n:
		return "spiked"
	if "halberd" in n:
		return "halberd"
	if "spear" in n or "hasta" in n:
		return "spear"
	return "stab"


var spec_bar: ColorRect
var spec_fill: ColorRect
var spec_label: Label
var spec_cost: = 0
var spec_armed: = false
var spec_energy: = 100
var spec_free: = false
var shatter_stacks: = -1
var shield_bar: ColorRect
var shield_fill: ColorRect
var shield_label: Label
var shield_ready: = false
var cast_buttons: Array = []
var _autocast_pick: = -1
var _autocast_cancel: Control
var selected_spell: = -1
var style_chosen_cached: = [0, 1, 0, 0]
var set_effect_button: Control
var set_effect_labels: Array[Label] = []
var frostweaver_on: = false
var accept_aid: = false
var retaliate_button: Control
const RETALIATE_SIZE: = Vector2(150, 46)
const Polished: = preload("res://polished_ui.gd")
var combat_category: Label

const CATEGORY: = {"2hsword": "2h Sword", "godsword": "2h Sword", "axe": "Axe", "banner": "Banner", "bladedstaff": "Bladed Staff", 
	"bludgeon": "Bludgeon", "blunt": "Blunt", "bow": "Bow", "bulwark": "Bulwark", "chainmace": "Extending Chain Mace", "chinchompa": "Chinchompas", 
	"claw": "Claw", "crossbow": "Crossbow", "gun": "Gun", "halberd": "Polearm", "multimelee": "Multi-melee", "partisan": "Partisan", 
	"pickaxe": "Pickaxe", "polestaff": "Polestaff", "poweredstaff": "Powered Staff", "salamander": "Salamander", "scythe": "Scythe", 
	"slash": "Slash Sword", "spear": "Spear", "spiked": "Spiked", "stab": "Stab Sword", "staff": "Staff", "thrown": "Thrown", 
	"unarmed": "Unarmed", "whip": "Whip"}


func _build_combat() -> void :
	var page: = _new_page("combat")
	combat_title = _centered(page, "Unarmed", 6, ORANGE)
	combat_level = _centered(page, "Combat Lvl: 3", 22, YELLOW, "p11")
	var level_hover: = preload("res://combat_level.gd").Hover.new()
	level_hover.position = Vector2(PANEL.x / 2.0 - 60.0, 20.0)
	level_hover.size = Vector2(120.0, 18.0)
	level_hover.tooltip_text = " "
	level_hover.mouse_filter = Control.MOUSE_FILTER_STOP
	level_hover.lines = func():
		var Mods = preload("res://mods.gd")
		if not Mods.on(self, "mod_combat_level") or not bool(settings.get("cl_next", true)):
			return []
		return preload("res://combat_level.gd").next_lines(bases)
	page.add_child(level_hover)
	setting_changed.connect( func(k, _v):
		if str(k).begins_with("cl_") or str(k) == "mod_combat_level":
			combat_level.text = _combat_level_text())



	var retaliate: = TextureRect.new()
	retaliate.texture = _sprite("combatboxes_very_large_0")
	retaliate.size = RETALIATE_SIZE
	retaliate.mouse_filter = Control.MOUSE_FILTER_STOP
	page.add_child(retaliate)
	Polished.plate(retaliate)
	var figure: = TextureRect.new()
	figure.name = "GlassFigure"
	figure.texture = _retaliate_figure()
	figure.position = Vector2(3, 3)
	figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	retaliate.add_child(figure)
	retaliate_button = retaliate
	var lines: Array[Label] = []
	for row in 2:
		var line: = _label("Auto Retaliate" if row == 0 else "", "p12", ORANGE)
		line.position = Vector2(36, 7 + row * 15)
		line.size = Vector2(112, 16)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		retaliate.add_child(line)
		lines.append(line)
	var redraw: = func():
		var on: = bool(settings.auto_retaliate)
		lines[1].text = "(%s)" % ("On" if on else "Off")
		retaliate.texture = _sprite("combatboxes_very_large_1" if on else "combatboxes_very_large_0")
		var pane: = retaliate.get_node_or_null("GlassPlate") as CanvasItem
		if pane != null:
			pane.self_modulate = Color(1.0, 0.5, 0.42) if on else Color(1, 1, 1)
		figure.visible = Polished.glass
	_watch("auto_retaliate", redraw)
	redraw.call()
	retaliate.gui_input.connect( func(ev):
		if _pressed(ev):
			settings.auto_retaliate = not bool(settings.auto_retaliate)
			_refresh("auto_retaliate")
			setting_changed.emit("auto_retaliate", settings.auto_retaliate)
			_save_settings()
			retaliate.accept_event())

	set_effect_button = NinePatchRect.new()
	set_effect_button.texture = _sprite("stat_plate")
	for edge in ["left", "right", "top", "bottom"]:
		set_effect_button.set("patch_margin_" + edge, 7)
	set_effect_button.position = Vector2(97, 176)
	set_effect_button.size = Vector2(84, 14)
	set_effect_button.mouse_filter = Control.MOUSE_FILTER_STOP
	page.add_child(set_effect_button)
	Polished.plate(set_effect_button)
	for row in 1:
		var text: = _label("Set Effect: Off", "p11", ORANGE)
		text.position = Vector2(1, 0)
		text.size = Vector2(82, 14)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_effect_button.add_child(text)
		set_effect_labels.append(text)
	set_effect_button.gui_input.connect( func(ev):
		if _pressed(ev):
			set_effect_toggled.emit( not frostweaver_on)
			set_effect_button.accept_event())
	_refresh_set_effect()

	spec_bar = ColorRect.new()
	spec_bar.color = Color(0, 0, 0, 0)
	spec_bar.position = Vector2(8, 238)
	spec_bar.size = Vector2(174, 16)
	spec_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	page.add_child(spec_bar)
	_well(spec_bar)
	shield_bar = ColorRect.new()
	shield_bar.color = spec_bar.color
	shield_bar.position = Vector2(8, 218)
	shield_bar.size = Vector2(174, 16)
	shield_bar.visible = false
	shield_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	page.add_child(shield_bar)
	_well(shield_bar)
	shield_fill = ColorRect.new()
	shield_fill.color = Color(0.1, 0.55, 0.15)
	shield_fill.position = Vector2(2, 2)
	shield_fill.size = Vector2(0, 12)
	shield_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield_bar.add_child(shield_fill)
	shield_label = _label("Shield bash: 0/20", "p11", WHITE)
	shield_label.position = Vector2(0, 2)
	shield_label.size = Vector2(174, 12)
	shield_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shield_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield_bar.add_child(shield_label)
	shield_bar.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and shield_ready:
			shield_bash_pressed.emit()
			shield_bar.accept_event())
	spec_fill = ColorRect.new()
	spec_fill.color = Color(0.1, 0.55, 0.15)
	spec_fill.position = Vector2(2, 2)
	spec_fill.size = Vector2(170, 12)
	spec_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spec_bar.add_child(spec_fill)
	spec_label = _label("Special attack: 100%", "p11", WHITE)
	spec_label.position = Vector2(0, 2)
	spec_label.size = Vector2(174, 12)
	spec_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spec_bar.add_child(spec_label)
	spec_bar.gui_input.connect( func(ev):
		if _pressed(ev):
			if spec_cost > 0 or shatter_stacks >= 0:
				_pull_begin(ev, {"type": "spec", "n": 0}, func(): spec_pressed.emit())
		else:
			_pull_continue(ev))
	combat_category = _centered(page, "", 242, ORANGE, "p11")
	_rebuild_styles()



func _well(bar: Control) -> void :
	var well: = Panel.new()
	well.size = bar.size
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var box: = Polished.box(false, true)
	box.set_content_margin_all(0)
	well.add_theme_stylebox_override("panel", box)
	bar.add_child(well)




func _refresh_set_effect() -> void :
	if set_effect_button == null:
		return
	set_effect_button.visible = int(gear_info.get("wid", -1)) in [28988, 29849]
	set_effect_labels[0].text = "Set Effect: On" if frostweaver_on else "Set Effect: Off"


func _layout_combat() -> void :
	if retaliate_button == null:
		return


	var top: = 190.0 if _has_autocast() else 153.0
	retaliate_button.position = Vector2((PANEL.x - RETALIATE_SIZE.x) / 2.0, top)
	var y: = top + 52.0
	for bar in [shield_bar, spec_bar]:
		if bar != null:
			bar.position = Vector2(8, y)
			if bar.visible:
				y += 19.0
	if combat_category != null:
		combat_category.visible = y <= 242.0


func _rebuild_styles() -> void :
	var page: Control = pages["combat"]
	for b in style_buttons:
		(b["node"] as Node).queue_free()
	style_buttons.clear()
	for button in cast_buttons:
		button.node.queue_free()
	cast_buttons.clear()
	var list: Array = STYLES[_style_key()]
	style_index = clampi(style_index, 0, list.size() - 1)
	for i in list.size():
		var st: Array = list[i]
		var pos: = Vector2(10 + (i % 2) * 87, 40 + (i / 2) * 50)
		if _has_autocast():
			pos = Vector2(10, 40 + i * 50)
		var holder: = Control.new()
		holder.position = pos
		holder.size = Vector2(84, 47)
		holder.mouse_filter = Control.MOUSE_FILTER_STOP
		page.add_child(holder)
		var back: = NinePatchRect.new()
		back.texture = _sprite("stat_plate")
		for edge in ["left", "right", "top", "bottom"]:
			back.set("patch_margin_" + edge, 7)
		back.size = holder.size
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(back)
		Polished.plate(back)
		holder.tooltip_text = "%s: trains %s" % [st[0], TRAINS[st[1]]]
		var icon: = TextureRect.new()
		icon.texture = _sprite(_style_icon(int(st[2])))
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if icon.texture != null:
			icon.position = Vector2((84 - icon.texture.get_width()) / 2.0, 7)
		holder.add_child(icon)
		var name: = _label(st[0], "p12", ORANGE)
		name.position = Vector2(0, 26)
		name.size = Vector2(84, 16)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.clip_text = true
		name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		holder.add_child(name)
		var idx: = i
		holder.gui_input.connect( func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				if _has_autocast() and selected_spell >= 0:
					spell_chosen.emit(-1)
					selected_spell = -1
				style_index = idx
				_refresh_styles()
				_emit_style())
		style_buttons.append({"node": holder, "back": back})
	if _has_autocast():
		for mode in 2:
			_build_cast_button(page, mode)
	_refresh_styles()
	_layout_combat()



static func _style_icon(n: int) -> String:
	if n >= 200:
		return "combaticons3_%d" % (n - 200)
	if n >= 100:
		return "combaticons2_%d" % (n - 100)
	return "combaticons_%d" % n


func _emit_style() -> void :
	var list: Array = STYLES[_style_key()]
	var st: Array = list[clampi(style_index, 0, list.size() - 1)]
	var actual_index: = clampi(style_index, 0, list.size() - 1)
	style_chosen_cached = [int(st[1]), int(st[3]), int(st[4]), actual_index]
	style_chosen.emit(int(st[1]), int(st[3]), int(st[4]), actual_index)


func _has_autocast() -> bool:
	return bool(gear_info.get("autocast", _style_key() in ["staff", "bladedstaff"]))




func _retaliate_figure() -> Texture2D:
	var off_t: = _sprite("combatboxes_very_large_0")
	var on_t: = _sprite("combatboxes_very_large_1")
	if off_t == null or on_t == null:
		return null
	var region: = Rect2i(3, 3, 32, 40)
	var a: = off_t.get_image().get_region(region)
	var b: = on_t.get_image().get_region(region)
	a.convert(Image.FORMAT_RGBA8)
	b.convert(Image.FORMAT_RGBA8)
	for y in a.get_height():
		for x in a.get_width():
			if not a.get_pixel(x, y).is_equal_approx(b.get_pixel(x, y)):
				a.set_pixel(x, y, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(a)


func _build_cast_button(page: Control, mode: int) -> void :
	var holder: = Control.new()
	holder.position = Vector2(97, 40 + (1 - mode) * 72)
	holder.size = Vector2(84, 64)
	page.add_child(holder)
	var back: = NinePatchRect.new()
	back.texture = _sprite("stat_plate")
	for edge in ["left", "right", "top", "bottom"]:
		back.set("patch_margin_" + edge, 7)
	back.size = holder.size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(back)
	Polished.plate(back)
	var book: = TextureRect.new()
	book.texture = _sprite("combat_cast_book")
	book.position = Vector2(42 if mode == 1 else 25, 3)
	book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(book)
	if mode == 1:
		var shield: = TextureRect.new()
		shield.texture = _sprite("combat_cast_shield")
		shield.position = Vector2(5, 3)
		shield.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(shield)
	var label: = _label("Spell", "p12", WHITE)
	label.position = Vector2(0, 39)
	label.size = Vector2(84, 16)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(label)
	holder.gui_input.connect( func(ev):
		if _pressed(ev):
			_autocast_pick = mode
			_magic_group = ""
			_autocast_cancel.show()
			_fill_magic()
			show_page("magic")
			message.emit("Choose a spell for %sautocasting." % ("defensive " if mode == 1 else "")))
	cast_buttons.append({"node": holder, "back": back, "mode": mode})


func _refresh_styles() -> void :
	var casting: = _has_autocast() and selected_spell >= 0
	for i in style_buttons.size():
		(style_buttons[i]["back"] as CanvasItem).modulate = Color(1.0, 0.5, 0.42) if i == style_index and not casting else Color(0.82, 0.82, 0.82)
	for button in cast_buttons:
		var chosen: bool = casting and int(button.mode) == (1 if bool(gear_info.get("defcast", false)) else 0)
		(button.back as CanvasItem).modulate = Color(1.0, 0.5, 0.42) if chosen else Color(0.82, 0.82, 0.82)



func forget_style() -> void :
	_style_wid = -1


func on_gear(msg: Dictionary) -> void :
	var w: = str(msg.get("weapon", "Unarmed"))
	var wid: = int(msg.get("wid", 0))
	var changed: = w != weapon_name or str(msg.get("scat", "")) != str(gear_info.get("scat", "")) or wid != _style_wid
	weapon_name = w
	var spell_readiness_changed: bool = msg.get("spell_ready", []) != gear_info.get("spell_ready", [])
	var book_changed: bool = msg.get("spellbook", 0) != gear_info.get("spellbook", 0)
	gear_info = msg
	_refresh_set_effect()
	_ready_spells.clear()
	for sid in msg.get("spell_ready", []):
		_ready_spells[int(sid)] = true
	combat_title.text = weapon_name
	if combat_category != null:
		combat_category.text = "Category: " + str(CATEGORY.get(_style_key(), _style_key().capitalize()))
	if changed:
		_style_wid = wid
		style_index = maxi(int(msg.get("wstyle", 0)), 0)
		_rebuild_styles()
		_emit_style()
	spec_cost = int(msg.get("spec", 0))
	selected_spell = int(msg.get("spell", -1))
	_refresh_styles()
	if changed and _autocast_pick >= 0:
		show_page("combat")
	_refresh_spec()
	if book_changed:
		_magic_group = ""
		armed_util = -1
		_fill_magic()
	elif not (bool(settings["sb_level"]) and bool(settings["sb_runes"])) and spell_readiness_changed:
		_fill_magic()
	else:
		_refresh_magic()


func on_spec(msg: Dictionary) -> void :
	if msg.has("aid") and bool(msg["aid"]) != accept_aid:
		accept_aid = bool(msg["aid"])
		if settings_tab != null:
			settings_tab.refresh_aid()
	if msg.has("frostweaver"):
		frostweaver_on = bool(msg.frostweaver)
		_refresh_set_effect()
	if msg.has("shatter"):
		shatter_stacks = int(msg["shatter"])
		_refresh_spec()
	if shield_bar != null and msg.has("shield_equipped"):
		var charges: = clampi(int(msg.get("shield_charges", 0)), 0, 20)
		shield_bar.visible = bool(msg["shield_equipped"])
		_layout_combat()
		shield_ready = shield_bar.visible and bool(msg.get("shield_ready", false))
		shield_fill.size.x = 170.0 * float(charges) / 20.0
		shield_fill.color = Color(0.1, 0.55, 0.15) if shield_ready else Color(0.3, 0.3, 0.3)
		shield_label.text = "Shield bash: %d/20" % charges
	if not msg.has("energy"):
		return
	spec_energy = int(msg.get("energy", 100))
	spec_free = bool(msg.get("free", false))
	spec_armed = bool(msg.get("armed", false))
	spec_cost = int(msg.get("cost", spec_cost))
	_refresh_spec()


var _spec_desc: Dictionary = {}



func _spec_tip() -> String:
	if _spec_desc.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/spec_desc.json"))
		_spec_desc = parsed if parsed is Dictionary else {"": []}
	var row = _spec_desc.get(str(int(gear_info.get("wid", -1))), null)
	if row == null:
		return "Special attack\nUses %d%% of your special attack energy." % spec_cost if spec_cost > 0 else ""
	var lines: Array[String] = []
	var line: = ""
	for word in str(row[2]).split(" "):
		if line != "" and line.length() + word.length() >= 30:
			lines.append(line)
			line = ""
		line += ("" if line == "" else " ") + word
	lines.append(line)
	var head: = "" if str(row[0]) == "None" else str(row[0]) + (" (%d%%)" % int(row[1]) if int(row[1]) > 0 else "") + "\n"
	return head + "\n".join(lines)


func _refresh_spec() -> void :
	if spec_bar == null:
		return
	spec_bar.visible = spec_cost > 0 or shatter_stacks >= 0
	_layout_combat()
	if shatter_stacks >= 0:
		spec_fill.size.x = 170.0 * clampf(float(shatter_stacks) / 14.0, 0.0, 1.0)
		spec_fill.color = Color(0.85, 0.7, 0.1) if spec_armed else Color(0.1, 0.55, 0.15)
		spec_label.text = "Shatter %d/14%s" % [shatter_stacks, " - ARMED" if spec_armed else " (cost 5)"]
		return
	spec_fill.size.x = 170.0 * clampf(float(spec_energy) / 100.0, 0.0, 1.0)
	spec_fill.color = Color(0.85, 0.7, 0.1) if spec_armed else Color(0.1, 0.55, 0.15)
	spec_label.text = "Special attack - FREE" if spec_free else "Special attack %d%%%s" % [spec_energy, " - ARMED" if spec_armed else " (%d%%)" % spec_cost]



func _combat_level_text() -> String:
	var C = preload("res://combat_level.gd")
	if preload("res://mods.gd").on(self, "mod_combat_level") and bool(settings.get("cl_precise", true)):
		return "Combat Lvl: " + C.text(C.precise(bases))
	return "Combat Lvl: %d" % combat_level_of(bases)


func combat_level_of(b: Array) -> int:
	if b.size() < 7:
		return 3
	var base: float = 0.25 * (float(b[1]) + float(b[3]) + floorf(float(b[5]) / 2.0))
	var melee: float = 0.325 * (float(b[0]) + float(b[2]))
	var ranged: float = 0.325 * floorf(float(b[4]) * 1.5)
	var magic: float = 0.325 * floorf(float(b[6]) * 1.5)
	return int(floorf(base + maxf(melee, maxf(ranged, magic))))




func on_stats(msg: Dictionary) -> void :
	bases = msg["base"]
	levels = msg["lv"]
	combat_level.text = _combat_level_text()
	_refresh_prayer()
	_refresh_magic()




var _quest_hover: = ""
var quest_data: = {}
var quest_points: = 0
var quest_names: Array = []
var qp_label: Label
var account_view: Control


func _build_quests() -> void :
	var page: = _new_page("quests")
	var backing: = TextureRect.new()
	backing.texture = _sprite("quest_backing")
	backing.stretch_mode = TextureRect.STRETCH_TILE
	backing.position = Vector2(2, 2)
	backing.size = PANEL - Vector2(4, 4)
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(backing)
	Polished.tint(backing)
	quest_tabs = [_quest_tab(page, 50, "star_blue", "Quests", "quests"), _quest_tab(page, 97, "star_green", "Achievements", "achievements")]
	for i in 2:
		var line: = ColorRect.new()
		line.color = Color8(93, 88, 72)
		line.position.y = 23
		line.size.y = 1
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(line)
		quest_tab_line.append(line)
	quest_title = _centered(page, "Quest List", 28, QUEST_ORANGE, "b12")
	var shade: = ColorRect.new()
	shade.color = Color(0, 0, 0, 0.16)
	shade.position = Vector2(6, 47)
	shade.size = Vector2(178, 172)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(shade)
	var frame: = NinePatchRect.new()
	frame.texture = _sprite("quest_frame")
	frame.patch_margin_left = 25
	frame.patch_margin_top = 30
	frame.patch_margin_right = 25
	frame.patch_margin_bottom = 30
	frame.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	frame.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE
	frame.position = Vector2(3, 44)
	frame.size = Vector2(184, 178)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(frame)
	quest_done = _quest_counter(page, 226)
	qp_label = _quest_counter(page, 241)
	quest_text = RichTextLabel.new()
	quest_text.bbcode_enabled = true
	quest_text.position = Vector2(12, 50)
	quest_text.size = Vector2(169, 166)
	quest_text.mouse_filter = Control.MOUSE_FILTER_PASS
	quest_text.meta_underlined = false
	quest_text.add_theme_font_override("bold_font", _font("b12"))
	quest_text.add_theme_font_size_override("bold_font_size", 16)
	quest_text.add_theme_color_override("font_shadow_color", BLACK)
	quest_text.add_theme_constant_override("shadow_offset_x", 1)
	quest_text.add_theme_constant_override("shadow_offset_y", 1)
	_style_quest_scrollbar(quest_text.get_v_scroll_bar())
	quest_text.add_theme_font_override("normal_font", _font("p12"))
	quest_text.add_theme_font_size_override("normal_font_size", 16)
	quest_text.add_theme_constant_override("line_separation", 0)
	quest_text.meta_clicked.connect( func(meta): _on_quest_meta(String(meta)))
	quest_text.meta_hover_started.connect( func(meta): _quest_hover = String(meta))
	quest_text.meta_hover_ended.connect( func(_meta): _quest_hover = "")
	quest_text.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT and _quest_hover != "":
			var i: = int(_quest_hover)
			if i >= 0 and i < quest_names.size() and quest_data.has(quest_names[i]):
				quest_menu.emit(str(quest_names[i]))
				quest_text.accept_event())
	pages["quests"].add_child(quest_text)
	_build_ach_view(page)
	quest_tabs.append(_quest_tab(page, 144, "star_blue", "Quest Helper", "helper"))
	(quest_tabs[2] as TextureRect).get_child(0).modulate = Color(2.2, 1.9, 0.4)
	helper_view = preload("res://quest_helper_ui.gd").new()
	helper_view.side = self
	page.add_child(helper_view)
	helper_view.build()
	quest_tabs.append(_quest_tab(page, 144, "star_green", "Account", "account"))

	var account_icon: = quest_tabs[3].get_child(0) as TextureRect
	account_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	account_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	account_icon.texture = _sprite("side_icons_8")
	account_icon.size = Vector2(18, 18)
	account_view = Control.new()
	account_view.position = Vector2(6, 48)
	account_view.size = Vector2(178, 170)
	page.add_child(account_view)
	var hint: = _centered(account_view, "Character name", 15, QUEST_ORANGE, "b12")
	hint.size.x = 178
	stone_button(account_view, Rect2(9, 48, 160, 30), "Change name", func(): name_change_requested.emit())
	var note: = _centered(account_view, "Once every 3 days", 91, Color.WHITE, "p12")
	note.size.x = 178
	quest_tabs.append(_quest_tab(page, 3, "star_grey", "Character Summary", "summary"))
	_build_summary(page)
	_quest_view("quests")
	_refresh_quests()



func on_quests(msg: Dictionary) -> void :
	quest_data.clear()
	for q in msg.get("list", []):
		quest_data[String(q["n"])] = q
	quest_points = int(msg.get("qp", 0))
	_refresh_quests()
	if msg.get("open", 0):
		show_page("quests")
		_quest_view("quests")


func _refresh_quests() -> void :
	if quest_text == null:
		return
	var qp_total: = 0
	for n in quest_data:
		qp_total += int(quest_data[n]["p"])
	qp_label.text = "Quest Points: %d/%d" % [quest_points, qp_total]
	var names: Array = QUESTS.duplicate()
	for n in quest_data:
		if not names.has(n):
			names.append(n)
	names.sort()
	quest_names = names
	var completed: = 0
	var sections: = {"Free Quests": "", "Members' Quests": ""}
	for n in names:
		var q = quest_data.get(n)
		if q == null:
			sections["Free Quests"] += "[color=#9a5555]%s[/color]\n" % n
			continue
		var colour: = "#ff0000"
		if int(q["s"]) == 1:
			colour = "#ffff00"
		elif int(q["s"]) == 2:
			colour = "#00ff00"
			completed += 1
		sections["Members' Quests" if q.get("m", false) else "Free Quests"] += "[color=%s][url=%d]%s[/url][/color]\n" % [colour, names.find(n), n]
	var t: = ""
	for title in sections:
		if sections[title] != "":
			t += "%s[b][color=#ff981f]%s[/color][/b]\n%s" % ["\n" if t != "" else "", title, sections[title]]
	quest_done.text = "Completed: %d/%d" % [completed, names.size()]
	quest_text.text = ""
	quest_text.append_text(t)


func _on_quest_meta(meta: String) -> void :
	var i: = int(meta)
	if i >= 0 and i < quest_names.size() and quest_data.has(quest_names[i]):
		quest_clicked.emit(quest_data[quest_names[i]])



func _panel_button(page: Control, rect: Rect2, text: String, on_click: Callable) -> ColorRect:
	var b: = stone_button(page, rect, text, on_click, "p11" if rect.size.y < 20 else "p12")
	var face: = ColorRect.new()
	face.color = Color(0, 0, 0, 0)
	face.size = rect.size
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(face)
	return face


func stone_button(page: Control, rect: Rect2, text: String, on_click: Callable, font: = "p12") -> Button:
	var b: = Button.new()
	b.position = rect.position
	b.size = rect.size
	b.text = text
	b.clip_text = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	preload("res://polished_ui.gd").button(b)
	b.add_theme_font_override("font", _font(font))
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.5, 0.42))
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var box: = b.get_theme_stylebox(state).duplicate() as StyleBox
		box.content_margin_top = 0
		box.content_margin_bottom = 0
		box.content_margin_left = 3
		box.content_margin_right = 3
		b.add_theme_stylebox_override(state, box)
	b.pressed.connect(on_click)
	page.add_child(b)
	return b




func _quest_view(view: String) -> void :
	var helper_on: bool = preload("res://mods.gd").on(self, "mod_quest_helper")
	if view == "helper" and not helper_on:
		view = "quests"
	quest_view = view
	var quests: = view == "quests"
	if quest_text != null:
		quest_text.visible = quests
		qp_label.visible = quests
		quest_done.visible = quests
		quest_title.text = "Quest List" if quests else ({"helper": "Quest Helper", "account": "Account", "summary": "Character Summary"} as Dictionary).get(view, "Achievements")
	if ach_view != null:
		ach_view.visible = view == "achievements"
	if helper_view != null:
		helper_view.visible = view == "helper"
	if account_view != null:
		account_view.visible = view == "account"
	if summary_view != null:
		summary_view.visible = view == "summary"
		if view == "summary":
			_refresh_summary()
			summary_opened.emit()
	var at: = ["quests", "achievements", "helper", "account", "summary"].find(view)
	var narrow: = helper_on and quest_tabs.size() > 4
	for i in quest_tabs.size():
		var face: = quest_tabs[i] as TextureRect
		face.texture = _sprite(("quest_tab_on" if i == at else "quest_tab_off") + ("_narrow" if narrow else ""))
		face.size.x = 36 if narrow else 44
		face.position.x = ([40, 77, 114, 151, 3] if narrow else ([3, 50, 97, 144] if helper_on else [50, 97, 97, 144, 3]))[i]
		var star: = face.get_child(0) as Control
		star.position.x = (face.size.x - star.size.x) * 0.5
	if quest_tabs.size() > 2:
		(quest_tabs[2] as TextureRect).visible = helper_on
	if quest_tab_line.is_empty():
		return
	var open: TextureRect = quest_tabs[at]
	quest_tab_line[0].position.x = 3
	quest_tab_line[0].size.x = open.position.x - 3
	quest_tab_line[1].position.x = open.position.x + open.size.x
	quest_tab_line[1].size.x = PANEL.x - 3 - quest_tab_line[1].position.x



func _build_summary(page: Control) -> void :
	summary_view = Control.new()
	summary_view.position = Vector2(6, 48)
	summary_view.size = Vector2(178, 170)
	summary_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(summary_view)
	var rows: = [["combat", "Combat Level"], ["total", "Total Level"], ["xp", "Total XP"], ["quests", "Quests"], ["ach", "Achievements"], 
		["clog", "Collections Logged"], ["played", "Time Played"]]
	for i in rows.size():
		var rect: = Rect2(0, i * 24.0, 178, 22)
		var holder: Control
		if rows[i][0] == "clog":
			holder = stone_button(summary_view, rect, "", func(): collection_log_requested.emit())
			holder.tooltip_text = "Open the Collection log"
		else:
			holder = _plate(summary_view, rect)
		var cap: = _label(String(rows[i][1]), "p11", QUEST_ORANGE)
		cap.position = Vector2(4, 4)
		cap.size = Vector2(100, 14)
		holder.add_child(cap)
		var value: = _label("...", "p11", WHITE)
		value.position = Vector2(68, 4)
		value.size = Vector2(106, 14)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.clip_text = true
		holder.add_child(value)
		summary_values[rows[i][0]] = value


func _refresh_summary() -> void :
	if summary_view == null:
		return
	var commas: = func(n: int) -> String: return preload("res://collection_log_ui.gd").commas(n)
	var total: = 0
	for v in bases:
		total += int(v)
	summary_values["combat"].text = str(combat_level_of(bases)) if bases.size() >= 7 else "..."
	summary_values["total"].text = commas.call(total) if not bases.is_empty() else "..."
	summary_values["xp"].text = commas.call(int(xp_total.call())) if xp_total.is_valid() and int(xp_total.call()) >= 0 else "..."
	var names: = {}
	var done: = 0
	for n in QUESTS:
		names[n] = true
	for n in quest_data:
		names[n] = true
		if int(quest_data[n]["s"]) == 2:
			done += 1
	summary_values["quests"].text = "%d/%d" % [done, names.size()]
	var got: = 0
	for a in ach_rows:
		if a.get("done", false):
			got += 1
	summary_values["ach"].text = "%d/%d" % [got, ach_rows.size()]
	summary_values["clog"].text = "%s/%s" % [commas.call(clog_got), commas.call(clog_total)] if clog_got >= 0 else "..."
	if played_secs >= 0:
		var secs: = played_secs + (Time.get_ticks_msec() - played_at) / 1000
		summary_values["played"].text = "%s h %d m" % [commas.call(secs / 3600), (secs % 3600) / 60] if secs >= 3600 else "%d m" % (secs / 60)
	else:
		summary_values["played"].text = "..."



func on_clog_sum(msg: Dictionary) -> void :
	clog_got = int(msg.get("got", clog_got))
	clog_total = int(msg.get("total", clog_total))
	if summary_view != null and summary_view.visible:
		_refresh_summary()



func _quest_tab(page: Control, x: float, star: String, tip: String, view: String) -> TextureRect:
	var face: = TextureRect.new()
	face.position = Vector2(x, 3)
	face.size = Vector2(44, 21)
	face.mouse_filter = Control.MOUSE_FILTER_STOP
	face.tooltip_text = tip
	face.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_quest_view(view))
	page.add_child(face)
	var icon: = TextureRect.new()
	icon.texture = _sprite("quest_" + star)
	icon.position = Vector2(13, 2)
	icon.size = Vector2(18, 18)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(icon)
	return face



func _quest_counter(page: Control, y: float) -> Label:
	var l: = _label("", "p11", QUEST_ORANGE)
	l.position = Vector2(6, y)
	l.size = Vector2(PANEL.x - 12, 14)
	page.add_child(l)
	return l


func _style_quest_scrollbar(bar: VScrollBar) -> void :
	bar.custom_minimum_size.x = 16
	bar.add_theme_icon_override("decrement", _sprite("scrollbar_v2_0"))
	bar.add_theme_icon_override("decrement_highlight", _sprite("scrollbar_v2_0"))
	bar.add_theme_icon_override("increment", _sprite("scrollbar_v2_1"))
	bar.add_theme_icon_override("increment_highlight", _sprite("scrollbar_v2_1"))
	var track: = StyleBoxTexture.new()
	track.texture = _sprite("quest_scroll_track")
	track.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("scroll_focus", track)
	var thumb: = StyleBoxTexture.new()
	thumb.texture = _sprite("quest_scroll_thumb")
	thumb.texture_margin_top = 5
	thumb.texture_margin_bottom = 5
	thumb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(state, thumb)


func _build_ach_view(page: Control) -> void :
	ach_view = Control.new()
	ach_view.size = PANEL
	ach_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(ach_view)
	ach_rank = _centered(ach_view, "Bronze", 50, YELLOW, "p12")
	ach_next = _centered(ach_view, "", 66, WHITE, "p11")
	var track: = ColorRect.new()
	track.color = Color(0, 0, 0, 0.5)
	track.position = Vector2(12, 83)
	track.size = Vector2(PANEL.x - 24, 7)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ach_view.add_child(track)
	ach_bar = ColorRect.new()
	ach_bar.color = Color(0.29, 0.48, 0.21)
	ach_bar.size = Vector2(0, 7)
	ach_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(ach_bar)
	ach_earned = _quest_counter(ach_view, 226)
	ach_points = _quest_counter(ach_view, 241)
	_centered(ach_view, "Closest to done", 96, QUEST_ORANGE, "p12")
	for i in 2:
		var y: = 113.0 + i * 28.0
		var n: = _label("", "p11", YELLOW)
		n.position = Vector2(12, y)
		n.size = Vector2(PANEL.x - 16, 14)
		ach_view.add_child(n)
		var p: = _label("", "p11", WHITE)
		p.position = Vector2(12, y + 13)
		p.size = Vector2(PANEL.x - 16, 14)
		ach_view.add_child(p)
		ach_close.append([n, p])
	_panel_button(ach_view, Rect2(20, 174, 150, 22), "Open achievements", func(): achievements_requested.emit())
	_refresh_ach()



func on_ach(msg: Dictionary) -> void :
	ach_points_value = int(msg.get("pts", 0))
	ach_rank_name = str(msg.get("rank", "Bronze"))
	ach_rows = msg.get("list", [])
	_refresh_ach()



func on_achp(msg: Dictionary) -> void :
	for pair in msg.get("p", []):
		for a in ach_rows:
			if a.get("id", "") == pair[0]:
				a["cur"] = pair[1]
	_refresh_ach()


func _refresh_ach() -> void :
	if ach_view == null:
		return
	var idx: = 0
	for i in AchUi.RANKS.size():
		if ach_points_value >= int(AchUi.RANKS[i][1]):
			idx = i
	ach_rank.text = ach_rank_name
	ach_rank.label_settings.font_color = AchUi.RANKS[idx][2]
	ach_points.text = "Points: %d" % ach_points_value
	var frac: = 1.0
	if idx + 1 < AchUi.RANKS.size():
		var lo: int = AchUi.RANKS[idx][1]
		var hi: int = AchUi.RANKS[idx + 1][1]
		ach_next.text = "%d more for %s" % [hi - ach_points_value, AchUi.RANKS[idx + 1][0]]
		frac = float(ach_points_value - lo) / float(hi - lo)
	else:
		ach_next.text = "The top rank"
	ach_bar.size.x = (PANEL.x - 24) * clampf(frac, 0.0, 1.0)
	var done: = 0
	var open: Array = []
	for a in ach_rows:
		if a.get("done", false):
			done += 1
		else:
			open.append(a)
	ach_earned.text = "Completed: %d/%d" % [done, ach_rows.size()]
	open.sort_custom( func(a, b): return float(a["cur"]) / maxf(float(a["goal"]), 1.0) > float(b["cur"]) / maxf(float(b["goal"]), 1.0))
	for i in ach_close.size():
		var n: Label = ach_close[i][0]
		var p: Label = ach_close[i][1]
		if i < open.size():
			n.text = str(open[i]["n"])
			p.text = "%d of %d" % [mini(int(open[i]["cur"]), int(open[i]["goal"])), int(open[i]["goal"])]
		else:
			n.text = ""
			p.text = ""




func _build_prayer() -> void :
	var page: = _new_page("prayer")
	_sanitize_hidden_prayers()
	_sanitize_prayer_order()
	var order: = _prayer_order()
	for i in order.size():
		var idx: int = order[i]
		var pos: = Vector2(5 + (i % 5) * 36, 3 + (i / 5) * 34)
		var rect: = Rect2(pos, Vector2(35, 34))
		var glow: = TextureRect.new()
		glow.texture = _sprite("prayerglow_0")
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glow.visible = false
		if glow.texture != null:
			glow.position = pos + (rect.size - glow.texture.get_size()) / 2.0
		page.add_child(glow)
		var icon: = TextureRect.new()
		icon.texture = _prayer_texture(idx, false)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if icon.texture != null:
			icon.position = pos + (rect.size - icon.texture.get_size()) / 2.0
		page.add_child(icon)
		for t in [glow, icon]:
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_SCALE
		prayer_cells.append({"idx": idx, "rect": rect, "home": rect, "icon": icon, "glow": glow})
	prayer_points = _centered(page, "Prayer: 1/1", 246, YELLOW, "p12")
	prayer_points.size.x = 128
	prayer_edit_button = _panel_button(page, Rect2(132, 244, 54, 16), "Edit", func(): _edit_prayers( not prayer_editing)).get_parent()
	prayer_edit_label = prayer_edit_button as Button
	_prayer_drag_icon = TextureRect.new()
	_prayer_drag_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prayer_drag_icon.modulate.a = 0.6
	_prayer_drag_icon.visible = false
	page.add_child(_prayer_drag_icon)
	page.gui_input.connect(_prayer_input)
	_refresh_prayer()


func _sanitize_hidden_prayers() -> void :
	var valid: Array = []
	var saved: Variant = settings.get("prayer_hidden", [])
	if saved is Array:
		for id in saved:
			if id is int and id in PRAYER_GRID and id not in valid:
				valid.append(id)
	settings["prayer_hidden"] = valid



func _prayer_order() -> Array:
	var order: Array = settings.get("prayer_order", [])
	return order if not order.is_empty() else PRAYER_GRID


func _sanitize_prayer_order() -> void :
	var saved: Variant = settings.get("prayer_order", [])
	var valid: bool = saved is Array and (saved as Array).size() == PRAYER_GRID.size()
	if valid:
		for id in saved:
			if not (id is int) or id not in PRAYER_GRID or (saved as Array).count(id) != 1:
				valid = false
				break
	settings["prayer_order"] = (saved as Array).duplicate() if valid and saved != PRAYER_GRID else []


func _apply_prayer_order() -> void :
	var order: = _prayer_order()
	for i in prayer_cells.size():
		prayer_cells[i]["idx"] = order[i]
	_save_settings()
	_refresh_prayer()



func _swap_prayer_slots(a: int, b: int) -> void :
	var order: = _prayer_order().duplicate()
	var t: int = order[a]
	order[a] = order[b]
	order[b] = t
	settings["prayer_order"] = [] if order == PRAYER_GRID else order
	_apply_prayer_order()


func _reset_prayer_order() -> void :
	settings["prayer_order"] = []
	_apply_prayer_order()



func pad_snap_rects() -> Array:
	var out: Array = []
	for c in prayer_cells:
		var icon: Control = c["icon"]
		if icon.visible and icon.is_visible_in_tree():
			out.append({"rect": (icon.get_parent() as Control).get_global_transform_with_canvas() * (c["rect"] as Rect2)})
	if _magic_grid != null and _magic_grid.is_visible_in_tree() and not _magic_menu.visible:
		var t: = _magic_grid.get_global_transform_with_canvas()
		for c in spell_cells:
			if c["tex"] is CanvasItem and not (c["tex"] as CanvasItem).visible:
				continue
			out.append({"rect": t * (c["rect"] as Rect2), "scroll": _magic_scroll})
	return out


func _prayer_slot_at(point: Vector2) -> int:
	for i in prayer_cells.size():
		var c: Dictionary = prayer_cells[i]
		if c["icon"].visible and (c["rect"] as Rect2).has_point(point):
			return i
	return -1


func _end_prayer_drag() -> void :
	_prayer_drag_slot = -1
	if _prayer_drag_icon != null:
		_prayer_drag_icon.visible = false
	for c in prayer_cells:
		(c["icon"] as TextureRect).self_modulate.a = 1.0


func _edit_prayers(on: bool) -> void :
	_end_prayer_drag()
	prayer_editing = on

	_pull_from = Vector2(-1, -1)
	_pull_payload = {}
	prayer_edit_label.text = "Done" if on else "Edit"
	_refresh_prayer()


func _set_prayer_hidden(idx: int, hidden: bool) -> void :
	if idx not in PRAYER_GRID:
		return
	var ids: Array = settings["prayer_hidden"]
	if hidden and idx not in ids:
		ids.append(idx)
	elif not hidden:
		ids.erase(idx)
	_save_settings()
	_refresh_prayer()


func _show_all_prayers() -> void :
	settings["prayer_hidden"] = []
	_save_settings()
	_refresh_prayer()


func _prayer_input(ev: InputEvent) -> void :
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
		if not prayer_menu.is_valid():
			return
		var options: Array = []
		for c in prayer_cells:
			if c["icon"].visible and (c["rect"] as Rect2).has_point(ev.position):
				var idx: int = c["idx"]
				var hidden: bool = idx in settings["prayer_hidden"]
				options.append(["Unhide" if hidden else "Hide", str(PRAYERS[idx][0]), func(): _set_prayer_hidden(idx, not hidden)])
				break
		options.append(["Done editing" if prayer_editing else "Edit prayers", "", func(): _edit_prayers( not prayer_editing)])
		options.append(["Show all prayers", "", _show_all_prayers])
		options.append(["Reset prayer order", "", _reset_prayer_order])
		prayer_menu.call(options)
		return
	if prayer_editing:
		_prayer_edit_input(ev)
		return
	if not _pressed(ev):
		_pull_continue(ev)
		return
	var slot: = _prayer_slot_at(ev.position)
	if slot >= 0:
		var idx: int = prayer_cells[slot]["idx"]
		_pull_begin(ev, {"type": "pray", "n": idx}, func(): _click_prayer(idx))



func _prayer_edit_input(ev: InputEvent) -> void :
	if _pressed(ev):
		_end_prayer_drag()
		_prayer_drag_slot = _prayer_slot_at(ev.position)
		_prayer_drag_from = ev.position
	elif _prayer_drag_slot < 0:
		return
	elif ev is InputEventMouseMotion:
		var src: TextureRect = prayer_cells[_prayer_drag_slot]["icon"]
		if not _prayer_drag_icon.visible and (ev.position - _prayer_drag_from).length() > 6.0:
			_prayer_drag_icon.texture = src.texture
			_prayer_drag_icon.size = src.size
			_prayer_drag_icon.visible = true
			src.self_modulate.a = 0.0
		if _prayer_drag_icon.visible:
			_prayer_drag_icon.position = ev.position - _prayer_drag_icon.size / 2.0
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
		var from: = _prayer_drag_slot
		var dragged: = _prayer_drag_icon.visible
		_end_prayer_drag()
		if not dragged:
			var idx: int = prayer_cells[from]["idx"]
			_set_prayer_hidden(idx, idx not in settings["prayer_hidden"])
			return
		var to: = _prayer_slot_at(ev.position)
		if to >= 0 and to != from:
			_swap_prayer_slots(from, to)


var prayer_open: = false
var prayer_replacements: = {}
var prayer_locked: = {}


func _prayer_level() -> int:
	return int(bases[5]) if bases.size() > 5 else 1


func _click_prayer(idx: int) -> void :
	var p: Array = PRAYERS[idx]
	if not prayer_open and _prayer_level() < int(p[1]):
		message.emit("You need a Prayer level of %d to use %s." % [p[1], p[0]])
		return
	if idx == ZEAL and not prayer_open and bases.size() > 2 and (int(bases[0]) < 75 or int(bases[2]) < 75):
		message.emit("You need 75 Attack and 75 Strength to use Zeal.")
		return
	if levels.size() > 5 and int(levels[5]) <= 0:
		message.emit("You have run out of Prayer points; recharge at an altar.")
		return
	pray_toggled.emit(idx)


func on_pray(msg: Dictionary) -> void :
	prayer_active.clear()
	for i in msg["active"]:
		prayer_active[int(i)] = true
	prayer_open = bool(msg.get("open", false))
	if msg.has("replacements"):
		prayer_replacements.clear()
		for pair in msg["replacements"]:
			prayer_replacements[int(pair[0])] = int(pair[1])
	if msg.has("locked"):
		prayer_locked.clear()
		for i in msg["locked"]:
			prayer_locked[int(i)] = true
	_refresh_prayer()




func _layout_prayers() -> float:
	var shown: Array = []
	var order: = _prayer_order()
	for i in prayer_cells.size():
		var c: Dictionary = prayer_cells[i]
		c["rect"] = c["home"]
		var original: int = order[i]
		c["idx"] = prayer_replacements.get(original, original)
		if original in [29, 30, 31]:
			continue
		if prayer_editing or int(c["idx"]) not in settings["prayer_hidden"]:
			shown.append(c)
	if prayer_editing or settings["prayer_hidden"].is_empty():
		for i in shown.size():
			shown[i]["rect"] = Rect2(Vector2(5 + (i % 5) * 36, 3 + (i / 5) * 34), Vector2(35, 34))
		return 1.0
	if shown.is_empty():
		return 1.0
	var area: = Vector2(180, 238)
	var cols: = 5
	var cell: = 0.0
	for n in range(5, 0, -1):
		var fit: = minf(area.x / n, area.y / ceili(shown.size() / float(n)))
		if fit > cell + 0.01:
			cell = fit
			cols = n
	var zoom: = clampf(floorf(cell / 36.0 * 4.0) / 4.0, 1.0, 2.0)
	var x0: = 5.0 + (area.x - cols * cell) / 2.0
	for i in shown.size():
		shown[i]["rect"] = Rect2(Vector2(x0 + (i % cols) * cell, 3 + (i / cols) * cell), Vector2(cell, cell))
	return zoom


func _refresh_prayer() -> void :
	var lvl: = _prayer_level()
	var zoom: = _layout_prayers()
	var order: = _prayer_order()
	for i in prayer_cells.size():
		var c: Dictionary = prayer_cells[i]
		var idx: int = c["idx"]
		var req: int = PRAYERS[idx][1]
		var original: int = order[i]
		var absent: bool = original in [29, 30, 31]
		var hidden: bool = idx in settings["prayer_hidden"]

		var icon: = c["icon"] as TextureRect
		var glow: = c["glow"] as TextureRect
		var rect: = c["rect"] as Rect2
		icon.texture = _prayer_texture(idx, prayer_open or (lvl >= req and not prayer_locked.has(idx)))
		for t in [icon, glow]:
			if t.texture != null:
				t.size = (t.texture.get_size() * zoom).round()
				t.position = (rect.position + (rect.size - t.size) / 2.0).round()
		(c["icon"] as TextureRect).visible = not absent and (prayer_editing or not hidden)
		(c["icon"] as TextureRect).modulate.a = 0.25 if hidden else 1.0
		(c["glow"] as TextureRect).visible = not absent and not hidden and prayer_active.has(idx)
	if levels.size() > 5:
		prayer_points.text = "Prayer: %d/%d" % [int(levels[5]), int(bases[5])]



func _prayer_texture(idx: int, on: bool) -> Texture2D:
	if idx != ZEAL:
		return _sprite(prayer_sprite(idx, on))
	var key: = "zeal_on" if on else "zeal_off"
	if not _tex_cache.has(key):
		var t: Texture2D = null
		var img: = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/menu/prayer_zeal.png"))
		if img != null:
			img.convert(Image.FORMAT_RGBA8)
			if not on:
				for y in img.get_height():
					for x in img.get_width():
						var px: = img.get_pixel(x, y)
						img.set_pixel(x, y, Color(px.r * 0.35, px.g * 0.35, px.b * 0.35, px.a))
			t = ImageTexture.create_from_image(img)
		_tex_cache[key] = t
	return _tex_cache[key]




var spell_cells: Array = []

const FREEZE_SECONDS: = {36: 4.8, 37: 9.6, 38: 14.4}
var freeze_scale_cb: = Callable()
var armed_util: = -1
var keeps_armed: = Callable()
var item_at: = Callable()
var _magic_scroll: ScrollContainer
var _magic_grid: Control
var _magic_menu: Control
var _spell_box: Control
var rune_count_cb: = Callable()
const BOOK_AREA: = Vector2(184, 240)
const JEWELLERY: = 10

const SPELL_FILTERS: = [["sb_combat", "Show [color=#ffffff]Combat[/color] spells"], ["sb_teleport", "Show [color=#ffffff]Teleport[/color] spells"], 
	["sb_utility", "Show [color=#ffffff]Utility[/color] spells"], ["sb_level", "Show spells you lack the Magic level to cast"], 
	["sb_runes", "Show spells you lack the runes to cast"], ["sb_resize", "Enable icon resizing"]]
var _extra_spells: = {}
var _ready_spells: = {}
var _magic_group: = ""
var _book_order: = {}

const BOOK_NAMES: = {"Enchant Jewellery": "Jewellery Enchantments", "Enchant Crossbow Bolt": "Crossbow Bolt Enchantments"}



func _book_rows(book: int) -> Dictionary:
	if _book_order.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://spellbook_order.json"))
		if data is Dictionary:
			for key in data:
				var rows: = {}
				for r in data[key]:
					rows[str(r[0])] = [rows.size(), str(r[2]), str(r[3]), str(r[4]), str(r[5]), int(r[6]), str(r[7]), r[8], r[9], int(r[10]), int(r[1])]
				_book_order[int(key)] = rows
	return _book_order.get(book, {})



func _book_sort(entries: Array, book: int) -> Array:
	var rows: = _book_rows(book)
	var place: = func(e: Dictionary) -> int:
		var name: = str(e["name"])
		var r = rows.get(BOOK_NAMES.get(name, name))
		return int(r[0]) if r != null else 1000 + int(e["level"])
	entries.sort_custom( func(a, b): return place.call(a) < place.call(b))
	return entries



func _anc2_frame(name: String) -> int:
	var r = _book_rows(1).get(name)
	return int(str(r[1]).get_slice("_", 2)) if r != null and str(r[1]).begins_with("anc2_on_") else -1



const STD2_ICON: = {
	0: 0, 1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 6, 7: 7, 8: 8, 9: 9, 10: 10, 11: 11, 12: 12, 13: 13, 19: 16, 22: 14, 23: 15, 24: 17, 25: 18, 26: 19, 
	27: 47, 28: 40, 29: 66, 30: 43, 31: 42, 32: 41, 33: 50, 34: 51, 35: 52, 36: 56, 37: 57, 38: 58, 39: 53, 40: 54, 41: 55, 64: 60, 
	100: 70, 101: 76, 102: 20, 103: 21, 104: 22, 105: 23, 106: 24, 107: 29, 108: 25, 109: 72, 110: 26, 111: 27, 112: 28, 113: 74, 
	114: 30, 115: 31, 116: 67, 117: 32, 118: 33, 119: 34, 120: 35, 121: 36, 122: 37, 123: 38, 124: 39, 
	135: 61, 136: 62, 137: 63, 138: 64, 139: 45, 140: 48, 141: 68, 142: 49, 143: 69, 144: 46, 145: 73, 146: 75, 147: 44, 
}

const GROUPS: = {
	"enchant": ["Enchant Jewellery", 71, [118, 119, 120, 121, 122, 123, 124]], 
	"bolts": ["Enchant Crossbow Bolt", 65, [125, 126, 127, 128, 129, 130, 131, 132, 133, 134]], 
}



func spell_texture(id: int) -> Texture2D:
	if _extra_spells.has(id):
		return _sprite("spell_%d" % int(_extra_spells[id]["on"]))
	if id in GROUPS["bolts"][2]:
		return _sprite("std2_on_%d" % int(GROUPS["bolts"][1]))
	if id < 0 or (id >= SPELLS.size() and not STD2_ICON.has(id)):
		return null
	if id >= SPELLS.size():
		return _sprite("std2_on_%d" % int(STD2_ICON[id]))
	var place: = int(SPELLS[id][6]) if SPELLS[id].size() > 6 else 0
	if place == 1:
		return _sprite("anc2_on_%d" % _anc2_frame(str(SPELLS[id][1])))
	return _sprite("std2_on_%d" % int(STD2_ICON[id])) if STD2_ICON.has(id) else null



func spell_mark(id: int) -> String:
	return _abbr(str(_util_row(id)[1])) if id in GROUPS["bolts"][2] else ""


func _util_row(id: int) -> Array:
	if _extra_spells.has(id):
		var sp: Dictionary = _extra_spells[id]
		return [id, sp["name"], sp["level"], sp["xp"], _extra_runes(sp), sp["on"], {"item": 1, "player": 2, "npctarget": 3, "loc": 4}.get(str(sp["target"]), 0)]
	return UTILITY[id - 100] if id >= 100 and id - 100 < UTILITY.size() else []


func on_spell_catalog(msg: Dictionary) -> void :
	_extra_spells.clear()
	for sp in msg.get("spells", []):
		_extra_spells[int(sp["id"])] = sp
	if _magic_grid != null:
		_fill_magic()


func _extra_runes(sp: Dictionary) -> String:
	var names: = {556: "air", 555: "water", 557: "earth", 554: "fire", 558: "mind", 559: "body", 562: "chaos", 560: "death", 565: "blood", 566: "soul", 561: "nature", 563: "law", 564: "cosmic", 9075: "astral"}
	var parts: = PackedStringArray()
	for cost in sp.get("runes", []):
		parts.append("%d %s" % [int(cost[1]), str(names.get(int(cost[0]), "rune"))])
	return ", ".join(parts) if not parts.is_empty() else "none"



func _spell_entries(ancient_extras: = false) -> Array:
	var spellbook: = int(gear_info.get("spellbook", 0))
	if spellbook in [2, 3] or (spellbook == 1 and ancient_extras):
		var entries: Array = []
		for sp in _extra_spells.values():
			if int(sp["book"]) == spellbook:
				entries.append({"kind": "c" if str(sp["target"]) == "combat" else "u", "id": int(sp["id"]), "name": str(sp["name"]), "level": int(sp["level"]), "sprite": "extra", "icon": int(sp["on"])})
		for id in [101, 116]:
			var u: = _util_row(id)
			entries.append({"kind": "u", "id": id, "name": str(u[1]), "level": int(u[2]), "sprite": "std2", "icon": int(STD2_ICON[id])})
		return _book_sort(entries, spellbook)
	if _magic_group != "":
		var g: Array = GROUPS[_magic_group]
		var inside: Array = [{"kind": "b", "id": -1, "name": "Back", "level": 0, "sprite": "plate", "icon": -1}]
		for id in g[2]:
			var u: = _util_row(int(id))
			inside.append({"kind": "u", "id": int(id), "name": str(u[1]), "level": int(u[2]), 
				"sprite": "std2" if _magic_group == "enchant" else "plate", "icon": int(STD2_ICON.get(int(id), -1))})
		return inside
	var grouped: = {}
	for key in GROUPS:
		for id in GROUPS[key][2]:
			grouped[int(id)] = true
	var book: Array = []
	var ancients: Array = []
	for sp in SPELLS:
		if int(sp[0]) in range(43, 49):
			continue
		var place: = int(sp[6]) if sp.size() > 6 else 0
		if place == 3:
			continue
		var id: = int(sp[0])
		if place == 1:
			ancients.append({"kind": "c", "id": id, "name": str(sp[1]), "level": int(sp[2]), "sprite": "anc2", "icon": _anc2_frame(str(sp[1]))})
		else:
			book.append({"kind": "c", "id": id, "name": str(sp[1]), "level": int(sp[2]), 
				"sprite": "std2" if STD2_ICON.has(id) else "plate", "icon": int(STD2_ICON.get(id, -1))})
	for u in UTILITY:
		var id: = int(u[0])
		if grouped.has(id):
			continue
		book.append({"kind": "u", "id": id, "name": str(u[1]), "level": int(u[2]), 
			"sprite": "std2" if STD2_ICON.has(id) else "plate", "icon": int(STD2_ICON.get(id, -1))})
	for key in GROUPS:
		var low: = 1000
		for id in GROUPS[key][2]:
			low = mini(low, int(_util_row(int(id))[2]))
		book.append({"kind": "g", "id": -1, "group": key, "name": str(GROUPS[key][0]), "level": low, "sprite": "std2", "icon": int(GROUPS[key][1])})
	_book_sort(book, 0)
	if spellbook == 1:
		return _book_sort(ancients + _spell_entries(true), 1)
	return book + _book_sort(ancients, 1) if spellbook < 0 else book



func _entry_row(e: Dictionary) -> Array:
	var name: = str(e["name"])
	var book: = 0
	if str(e["kind"]) == "b" or _magic_group == "enchant":
		book = JEWELLERY
	elif str(e["sprite"]) == "anc2":
		book = 1
	elif str(e["sprite"]) == "extra":
		book = int(_extra_spells[int(e["id"])]["book"])
	return _book_rows(book).get(BOOK_NAMES.get(name, name), [])



func _passes_filters(e: Dictionary) -> bool:
	var kind: = str(e["kind"])
	if kind == "b":
		return true
	var row: = _entry_row(e)
	var type: = int(row[5]) if not row.is_empty() else (0 if kind == "c" else 1)
	if _autocast_pick < 0 and type < 3 and not bool(settings[["sb_combat", "sb_utility", "sb_teleport"][type]]):
		return false
	var lvl: = int(levels[6]) if levels.size() > 6 else 1
	if lvl < int(e["level"]):
		return bool(settings["sb_level"])
	return bool(settings["sb_runes"]) or kind == "g" or _ready_spells.has(int(e["id"]))



static func spell_layout(n: int, resize: bool) -> Array:
	var w: = int(BOOK_AREA.x)
	var h: = int(BOOK_AREA.y)
	var size: = 24
	var cols: = clampi((n + 8) / 9, 4, 7)
	if resize and n <= 20:
		size = 40
		cols = 3 if n <= 15 else 4
	elif not resize and n <= 28:
		cols = 4
	var gx: = clampi((w - size * cols) / (cols - 1), 0, size * 5 / 7 if resize else size)
	var rows: = maxi(1, (n + cols - 1) / cols)
	var gy: = clampi((h - size * rows) / (rows - 1), 0, gx) if rows > 1 else 0
	var high: = rows * size + (rows - 1) * gy
	if not resize:
		high = maxi(high, h - 30)
	return [size, cols, gx, gy, (w - cols * size - (cols - 1) * gx) / 2, maxi(0, (h - high) / 2)]



func _abbr(name: String) -> String:
	if name == "Back":
		return "<"
	if name.ends_with("Bolt Enchant"):
		return name.substr(0, 2)
	var out: = ""
	for w in name.split(" "):
		if w != "" and w != "to" and w != "of":
			out += w.substr(0, 1)
	return out.substr(0, 3)


func _build_magic() -> void :
	var page: = _new_page("magic")
	_magic_scroll = ScrollContainer.new()
	_magic_scroll.position = Vector2(3, 2)
	_magic_scroll.size = BOOK_AREA
	_magic_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(_magic_scroll)
	_magic_grid = Control.new()
	_magic_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_magic_scroll.add_child(_magic_grid)
	_magic_menu = Control.new()
	_magic_menu.position = Vector2(5, 6)
	_magic_menu.size = Vector2(180, 25 * SPELL_FILTERS.size())
	_magic_menu.hide()
	page.add_child(_magic_menu)
	for i in SPELL_FILTERS.size():
		_filter_row(i)
	_panel_button(page, Rect2(68, 244, 54, 16), "Filters", func(): _open_filters( not _magic_menu.visible))
	_autocast_cancel = _panel_button(page, Rect2(4, 244, 60, 16), "Cancel", func(): show_page("combat")).get_parent() as Control
	_autocast_cancel.hide()
	_magic_grid.gui_input.connect( func(ev):
		if not _pressed(ev):
			_pull_continue(ev)
			return
		var local: = (ev as InputEventMouseButton).position
		for c in spell_cells:
			if (c["rect"] as Rect2).has_point(local):
				var cell: Dictionary = c
				_pull_begin(ev, {"type": "spell", "n": int(c["spell"])} if str(c["kind"]) in ["c", "u"] else {}, func(): _click_spell(cell))
				return )
	_spell_box = SpellTip.new()
	_spell_box.hide()
	page.add_child(_spell_box)
	_fill_magic()


func _open_filters(on: bool) -> void :
	_magic_menu.visible = on
	_magic_scroll.visible = not on



func _filter_row(i: int) -> void :
	var key: String = SPELL_FILTERS[i][0]
	var row: = Control.new()
	row.position = Vector2(0, i * 25)
	row.size = Vector2(180, 25)
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_magic_menu.add_child(row)
	var box: = TextureRect.new()
	box.position = Vector2(5, 4)
	box.size = Vector2(17, 17)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(box)
	var middle: = VBoxContainer.new()
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.position = Vector2(27, 0)
	middle.size = Vector2(152, 25)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(middle)
	var text: = RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_font_override("normal_font", _font("p11"))
	text.add_theme_font_size_override("normal_font_size", 12)
	text.add_theme_color_override("default_color", ORANGE)
	text.add_theme_color_override("font_shadow_color", Color.BLACK)
	text.add_theme_constant_override("shadow_offset_x", 1)
	text.add_theme_constant_override("shadow_offset_y", 1)
	text.text = SPELL_FILTERS[i][1]
	middle.add_child(text)
	var redraw: = func(): box.texture = _sprite("checkbox_2" if bool(settings[key]) else "checkbox_0")
	redraw.call()
	_watch(key, redraw)
	row.gui_input.connect( func(ev):
		if _pressed(ev):
			settings[key] = not bool(settings[key])
			redraw.call()
			setting_changed.emit(key, settings[key])
			_save_settings()
			_fill_magic())



func _fill_magic() -> void :
	for ch in _magic_grid.get_children():
		ch.queue_free()
	spell_cells.clear()
	var entries: = _spell_entries()
	if _autocast_pick >= 0:
		entries = entries.filter( func(e): return str(e["kind"]) == "c")
	entries = entries.filter(_passes_filters)
	if entries.is_empty():
		var none: = _label("No spells match your selected filters.", "p12", ORANGE)
		none.size = BOOK_AREA
		none.autowrap_mode = TextServer.AUTOWRAP_WORD
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_magic_grid.add_child(none)
	var lay: = spell_layout(entries.size(), bool(settings["sb_resize"]))
	var cell: = Vector2(lay[0], lay[0])
	var rows: = ceili(entries.size() / float(lay[1]))
	_magic_grid.custom_minimum_size = Vector2(BOOK_AREA.x - 8.0, maxf(BOOK_AREA.y, rows * (cell.y + float(lay[3])) - float(lay[3])))
	for i in entries.size():
		var e: Dictionary = entries[i]
		var row: = _entry_row(e)
		var pos: = Vector2(int(lay[4]) + (i % int(lay[1])) * (int(lay[0]) + int(lay[2])), int(lay[5]) + (i / int(lay[1])) * (int(lay[0]) + int(lay[3])))
		var glow: = TextureRect.new()
		glow.texture = _sprite("prayerglow_0")
		glow.position = pos - Vector2(5, 5)
		glow.size = cell + Vector2(10, 10)
		glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glow.visible = false
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_magic_grid.add_child(glow)
		var icon: Control
		if str(e["sprite"]) != "plate" or not row.is_empty():
			var tr: = TextureRect.new()
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			tr.size = cell
			icon = tr
		else:
			var plate: = Panel.new()
			var sb: = StyleBoxFlat.new()
			sb.bg_color = Color(0.2, 0.16, 0.1)
			sb.border_color = Color(0.55, 0.47, 0.3)
			sb.set_border_width_all(1)
			sb.set_corner_radius_all(3)
			plate.add_theme_stylebox_override("panel", sb)
			plate.size = cell
			var lab: = _label(_abbr(str(e["name"])), "p11", YELLOW)
			lab.position = Vector2(0, (cell.y - 14.0) / 2.0)
			lab.size = Vector2(cell.x, 14)
			lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			plate.add_child(lab)
			icon = plate
		icon.position = pos
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_magic_grid.add_child(icon)
		spell_cells.append({"rect": Rect2(pos, cell), "icons": row.slice(1, 3) if int(lay[0]) >= 40 else row.slice(3, 5), "tex": icon, "glow": glow, "spell": int(e["id"]), "kind": str(e["kind"]), 
			"group": str(e.get("group", "")), "name": str(e["name"]), "need": int(e["level"]), "sprite": str(e["sprite"]), "icon_index": int(e["icon"])})
	_magic_scroll.scroll_vertical = 0
	_refresh_magic()


var _pull_from: = Vector2(-1, -1)
var _pull_payload: = {}
var _pull_click: = Callable()


func _pressed(ev: InputEvent) -> bool:
	return ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed



func _pull_begin(ev: InputEvent, payload: Dictionary, click: Callable) -> void :
	_pull_from = ev.global_position
	_pull_payload = payload
	_pull_click = click



func _pull_continue(ev: InputEvent) -> void :
	if _pull_from.x < 0.0:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
		_pull_from = Vector2(-1, -1)
		_pull_click.call()
	elif ev is InputEventMouseMotion and not _pull_payload.is_empty() and (ev.global_position - _pull_from).length() > 6.0:
		_pull_from = Vector2(-1, -1)
		drag_to_hotbar.emit(_pull_payload)



func cast_spell(id: int) -> void :
	var extra: Dictionary = _extra_spells.get(id, {})
	var combat: = str(extra["target"]) == "combat" if not extra.is_empty() else id < 100
	_click_spell({"kind": "c" if combat else "u", "spell": id})


func _click_spell(c: Dictionary) -> void :
	var kind: = str(c["kind"])
	if kind == "g":
		_magic_group = str(c["group"])
		_fill_magic()
		return
	if kind == "b":
		_magic_group = ""
		_fill_magic()
		return
	var id: int = c["spell"]
	if kind == "c":
		if _autocast_pick >= 0:
			autocast_chosen.emit(id, _autocast_pick == 1)
			show_page("combat")
			return
		spell_chosen.emit(id)
		return
	var u: = _util_row(id)
	if u.is_empty():
		return
	var lvl: = int(levels[6]) if levels.size() > 6 else 1
	if lvl < int(u[2]):
		message.emit("You need a Magic level of %d to cast %s." % [int(u[2]), str(u[1])])
		return
	if int(u[6]) in [1, 2, 3, 4]:
		armed_util = id if armed_util != id else -1
		if armed_util >= 0:
			message.emit(["", "Cast %s on which item of your pack? (Esc cancels)", "Cast %s on which player? (Esc cancels)", "Cast %s on which creature? (Esc cancels)", "Cast %s on what? (Esc cancels)"][int(u[6])] %str(u[1]))
			if int(u[6]) == 1:
				inventory_requested.emit()
		_refresh_magic()
		return
	util_cast.emit(id, -1)



func cast_armed(slot: int) -> bool:
	if armed_util < 0 or armed_player_spell() >= 0:
		return false
	var id: = armed_util
	armed_util = -1
	util_cast.emit(id, slot)
	_refresh_magic()
	spellbook_requested.emit()
	return true



func armed_target_spell() -> int:
	var row: = _util_row(armed_util)
	return armed_util if not row.is_empty() and int(row[6]) in [3, 4] else -1



func cast_target(arg: int, expected: = -1) -> void :
	var id: = armed_target_spell()
	if id < 0 or (expected >= 0 and id != expected):
		return
	disarm_util()
	util_cast.emit(id, arg)


func armed_player_spell() -> int:
	var row: = _util_row(armed_util)
	return armed_util if not row.is_empty() and int(row[6]) == 2 else -1


func cast_player(slot: int, expected: = -1) -> void :
	var id: = armed_player_spell()
	if id < 0 or (expected >= 0 and id != expected):
		return
	disarm_util()
	util_cast.emit(id, slot)




func _input(event: InputEvent) -> void :
	if armed_util < 0 or (keeps_armed.is_valid() and keeps_armed.call(event, armed_util)):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]:
			return
		disarm_util()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var p: Vector2 = event.global_position
		if item_at.is_valid() and item_at.call(p):
			return
		if _magic_grid != null and _magic_grid.is_visible_in_tree() and _magic_grid.get_global_rect().has_point(p):
			return
		disarm_util()


func disarm_util() -> void :
	if armed_util >= 0:
		armed_util = -1
		_refresh_magic()



const RUNE_OBJS: = {"air": 556, "water": 555, "earth": 557, "fire": 554, "mind": 558, "body": 559, "chaos": 562, "death": 560, "blood": 565, "soul": 566, "nature": 561, "law": 563, "cosmic": 564}



func _show_spell_tip(c: Dictionary) -> void :
	var info: = _spell_tip_info(c)
	var runes: Array = []
	for r in info["runes"]:
		var obj: = int(r[0])
		var counts: Dictionary = gear_info.get("runes", {})
		var have: int = int(counts[str(obj)]) if counts.has(str(obj)) else (int(rune_count_cb.call(obj)) if rune_count_cb.is_valid() else 0)
		var shown: = 2416 if obj == 8843 else obj
		runes.append([_item_picture(shown), have, int(r[1])])
	var stat: Array = info["stat"]
	if not stat.is_empty() and int(stat[0]) == 5:
		runes.append([_ui_picture("skill_prayer"), int(levels[5]) if levels.size() > 5 else 0, int(stat[1]), true])
	_spell_box.show_spell(info["title"], info["desc"], runes)
	var y: = (c["rect"] as Rect2).position.y - _magic_scroll.scroll_vertical
	_spell_box.position = Vector2(5, PANEL.y - _spell_box.size.y - 5.0 if y < 110.0 else 5.0)
	_spell_box.show()


func _item_picture(obj: int) -> Texture2D:
	return _ui_picture("items/%d" % obj)


func _ui_picture(name: String) -> Texture2D:
	var key: = "ui:" + name
	if not _tex_cache.has(key):
		var img: = preload("res://asset_bundle.gd").image("res://assets/ui/%s.png" % name)
		_tex_cache[key] = ImageTexture.create_from_image(img) if img != null else null
	return _tex_cache[key]



func _spell_tip_info(c: Dictionary) -> Dictionary:
	var name: = str(c["name"])
	var extra: Dictionary = _extra_spells.get(int(c["spell"]), {})
	var book: = 0
	if not extra.is_empty():
		book = int(extra["book"])
	elif str(c["kind"]) == "b" or int(c["spell"]) in GROUPS["enchant"][2]:
		book = JEWELLERY
	elif str(c["sprite"]) == "anc2":
		book = 1
	var row: Array = _book_rows(book).get(BOOK_NAMES.get(name, name), [])
	if row.is_empty():
		var u: = _util_row(int(c["spell"]))
		var costs: Array = []
		for part in str(u[4]).split(", "):
			if RUNE_OBJS.has(part.get_slice(" ", 1)):
				costs.append([RUNE_OBJS[part.get_slice(" ", 1)], int(part.get_slice(" ", 0))])
		return {"title": "Level %d: %s" % [int(u[2]), name], "desc": "", "runes": costs, "stat": []}
	var level: = int(row[10])
	var shown: = str(BOOK_NAMES.get(name, name))
	var desc: = str(row[6])
	if FREEZE_SECONDS.has(int(c["spell"])):
		var scale: float = float(freeze_scale_cb.call()) if freeze_scale_cb.is_valid() else 0.25
		var cache_seconds: = RegEx.create_from_string("\\d+ seconds").search(desc)
		if cache_seconds != null:
			desc = desc.replace(cache_seconds.get_string(), "[color=#ffffff]%s[/color] [color=#ffffff]seconds[/color]" % str(snappedf(float(FREEZE_SECONDS[int(c["spell"])]) * scale, 0.1)))
	return {"title": "Level %d: %s" % [level, shown] if level > 0 and int(row[9]) == 0 else shown, "desc": desc, "runes": row[7], "stat": row[8]}


func _refresh_magic() -> void :
	if _magic_grid == null:
		return
	var lvl: = int(levels[6]) if levels.size() > 6 else 1
	for c in spell_cells:
		var kind: = str(c["kind"])
		var castable: = lvl >= int(c["need"])
		if kind in ["c", "u"]:
			castable = castable and _ready_spells.has(int(c["spell"]))
		var icon: Control = c["tex"]
		if not (c["icons"] as Array).is_empty():
			(icon as TextureRect).texture = _sprite(str(c["icons"][0 if castable else 1]))
		else:
			icon.modulate = Color(1, 1, 1) if castable else Color(0.5, 0.5, 0.5)
		var id: int = c["spell"]
		(c["glow"] as TextureRect).visible = (kind == "c" and id == selected_spell) or (kind == "u" and id == armed_util)




func _build_social(key: String, title: String, lines: Array) -> void :
	var page: = _new_page(key)
	_centered(page, title, 5, ORANGE)
	for i in lines.size():
		_centered(page, lines[i], 40 + i * 14, YELLOW if i == 0 else WHITE, "p11")




func _build_logout() -> void :
	var page: = _new_page("logout")
	_centered(page, "World 301", 40, ORANGE)
	stone_button(page, Rect2(25, 80, 140, 30), "Click here to logout", func(): logout_requested.emit())
	_centered(page, "The server saves your progress.", 130, WHITE, "p11")




func _build_options() -> void :
	settings_tab = preload("res://settings_tab.gd").new()
	settings_tab.build(self, _new_page("options"))
	fps_label = _label("", "p12", YELLOW)
	fps_label.scale = Vector2(US.s, US.s)
	fps_label.position = Vector2(16, 70)
	fps_label.visible = false
	add_child(fps_label)


func _slider(page: Control, title: String, key: String, y: float) -> void :
	var l: = _label(title, "p12", ORANGE)
	l.position = Vector2(20, y)
	page.add_child(l)
	var w: = 150.0
	var track: = Control.new()
	track.position = Vector2(20, y + 19)
	track.size = Vector2(w, 16)
	track.mouse_filter = Control.MOUSE_FILTER_STOP
	page.add_child(track)
	for part in [["options_slider_8", Rect2(0, 0, 32, 16), 16.0, w - 32.0], ["options_slider_0", Rect2(0, 0, 16, 16), 0.0, 16.0], 
			["options_slider_3", Rect2(16, 0, 16, 16), w - 16.0, 16.0], ["options_slider_5", Rect2(7, 0, 16, 16), 0.0, 16.0]]:
		var at: = AtlasTexture.new()
		at.atlas = _sprite(part[0])
		at.region = part[1]
		var t: = TextureRect.new()
		t.texture = at
		t.position = Vector2(part[2], 0)
		t.size = Vector2(part[3], 16)
		t.stretch_mode = TextureRect.STRETCH_TILE
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.add_child(t)
	var knob: = track.get_child(3) as TextureRect
	var place: = func():
		knob.position = Vector2(8.0 + clampf(float(settings[key]), 0.0, 1.0) * (w - 32.0), 0)
	place.call()
	_watch(key, place)
	track.gui_input.connect( func(ev):
		var down: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or \
		(ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0)
		if down:
			var v: = clampf((track.get_local_mouse_position().x - 16.0) / (w - 32.0), 0.0, 1.0)
			settings[key] = v
			_refresh(key)
			setting_changed.emit(key, v)
			_save_settings())



func _link(page: Control, text: String, y: float, on_click: Callable) -> void :
	var l: = _label(text, "p12", YELLOW)
	l.position = Vector2(20, y)
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	l.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	page.add_child(l)
	l.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			on_click.call())



func _cycle(page: Control, title: String, key: String, y: float, choices: Array) -> void :
	var l: = _label("", "p12", WHITE)
	l.position = Vector2(20, y)
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	l.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	page.add_child(l)
	var show: = func():
		l.text = "%s: %s" % [title, choices[int(settings[key]) % choices.size()]]
	show.call()
	_watch(key, show)
	l.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			settings[key] = (int(settings[key]) + 1) % choices.size()
			show.call()
			setting_changed.emit(key, settings[key])
			_save_settings())



func _checkbox(page: Control, title: String, key: String, y: float, x: = 20.0) -> Label:
	var box: = TextureRect.new()
	box.position = Vector2(x, y - 1)
	box.size = Vector2(16, 16)
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	page.add_child(box)
	var l: = _label(title, "p12", ORANGE)
	l.position = Vector2(x + 20, y - 1)
	page.add_child(l)
	var redraw: = func(): box.texture = _sprite("checkbox_2" if bool(settings[key]) else "checkbox_0")
	redraw.call()
	_watch(key, redraw)
	box.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			settings[key] = not bool(settings[key])
			_refresh(key)
			setting_changed.emit(key, settings[key])
			_save_settings())
	return l



func _watch(key: String, redraw: Callable) -> void :
	if not _watchers.has(key):
		_watchers[key] = []
	_watchers[key].append(redraw)


func _refresh(key: String) -> void :
	for redraw in _watchers.get(key, []):
		(redraw as Callable).call()


func apply_all_settings() -> void :
	for k in settings:
		if not GFX_KEYS.has(k):
			setting_changed.emit(k, settings[k])


func _load_settings() -> void :
	var cfg: = ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		for k in settings:
			settings[k] = cfg.get_value("options", k, settings[k])
		settings["ad_delay_ms"] = preload("res://anti_drag.gd").saved_delay_ms(cfg)
		if str(settings.get("gi_hidden", "")) == "Vial, Ashes, Coins, Bones, Bucket, Jug, Seaweed":
			settings["gi_hidden"] = ""
		if not cfg.has_section_key("options", "chat_rank_fx"):
			if cfg.has_section_key("options", "name_fx") and not bool(cfg.get_value("options", "name_fx")):
				settings["chat_rank_fx"] = 2
			elif cfg.has_section_key("options", "rank_fx") and not bool(cfg.get_value("options", "rank_fx")):
				settings["chat_rank_fx"] = 1
		if not cfg.has_section_key("options", "hud_size"):
			settings["hud_size"] = clampi(int(cfg.get_value("options", "ui_size")) + 1, 1, 3) if cfg.has_section_key("options", "ui_size") else US.migrated_size()
		if settings.has("phone_ui") and not cfg.has_section_key("options", "phone_ui"):
			settings["hud_size"] = 3
		if not cfg.has_section_key("options", "hotbar_v2"):
			settings["hotbar"] = true
		if not cfg.has_section_key("options", "lock_mode"):
			for old in ["lock_hit", "lock_auto"]:
				if cfg.has_section_key("options", old):
					settings["lock_mode"] = 2 if bool(cfg.get_value("options", old)) else 1
					break
	var gfx_saved: Dictionary = preload("res://render_quality.gd").saved_choices()
	for k in gfx_saved:
		settings[k] = gfx_saved[k]




var lite_told: = false
func _lite_once() -> void :
	if not RQ.phone_lite() or FileAccess.file_exists(RQ.LITE_DONE):
		return
	settings.merge(RQ.LITE_SETTINGS, true)
	lite_told = true
	var f: = FileAccess.open(RQ.LITE_DONE, FileAccess.WRITE)
	if f != null:
		f.store_line("1")
	_save_settings()


func _save_settings() -> void :
	var cfg: = ConfigFile.new()
	for k in settings:
		cfg.set_value("options", k, settings[k])
	cfg.save(SETTINGS_PATH)





var emote_entries: Array = []
var _emote_icons: = {}


func _build_emotes() -> void :
	var page: = _new_page("emotes")
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://emote_catalog.json"))
	if raw is Array:
		emote_entries = raw
	var scroll: = ScrollContainer.new()
	scroll.name = "EmoteScroll"
	scroll.position = Vector2(3, 4)
	scroll.size = Vector2(184, 253)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	page.add_child(scroll)
	var bar: = scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x = 16
	bar.add_theme_icon_override("decrement", _sprite("scrollbar_v2_0"))
	bar.add_theme_icon_override("increment", _sprite("scrollbar_v2_1"))
	var style: = preload("res://bank_style.gd")
	bar.add_theme_stylebox_override("scroll", style.box(Color("3d3525"), Color("211b12"), 0))
	bar.add_theme_stylebox_override("grabber", style.box(Color("887751"), Color("b2a17c"), 0))
	bar.add_theme_stylebox_override("grabber_highlight", style.box(Color("9b8963"), Color("c6b38a"), 0))
	bar.add_theme_stylebox_override("grabber_pressed", style.box(Color("776644"), Color("b2a17c"), 0))
	var grid: = GridContainer.new()
	grid.name = "EmoteGrid"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	scroll.add_child(grid)
	for entry in emote_entries:
		var e: Dictionary = entry
		var cell: = Control.new()
		cell.name = "Emote%d" % int(e["slot"])
		cell.custom_minimum_size = Vector2(42, 50)
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cell.tooltip_text = str(e["name"])
		if int(e.get("loop_seq", -1)) >= 0:
			cell.tooltip_text += "\nRight-click to loop"
		var icon: = TextureRect.new()
		icon.texture = _sprite("emote_%d" % int(e["slot"]))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if icon.texture != null:
			var native: = icon.texture.get_size()
			var fit: = minf(1.0, minf(42.0 / native.x, 48.0 / native.y))
			icon.size = (native * fit).floor()
			icon.position = ((Vector2(42, 50) - icon.size) / 2.0).floor()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon)
		_emote_icons[int(e["slot"])] = icon
		cell.gui_input.connect( func(ev):
			if _pressed(ev):
				_pull_begin(ev, {"type": "emote", "n": int(e["slot"])}, func(): emote_requested.emit(int(e["slot"]), false))
				cell.accept_event()
			elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT and int(e.get("loop_seq", -1)) >= 0:
				emote_requested.emit(int(e["slot"]), true)
				cell.accept_event()
			else:
				_pull_continue(ev))
		grid.add_child(cell)




func on_emote_locks(msg: Dictionary) -> void :
	var locked: Array = msg.get("slots", [])
	for slot in _emote_icons:
		var icon: TextureRect = _emote_icons[slot]
		var tex: = _sprite("emote_%d_locked" % slot) if float(slot) in locked or slot in locked else null
		icon.texture = tex if tex != null else _sprite("emote_%d" % slot)


func _build_music() -> void :
	var page: = _new_page("music")
	_centered(page, "Music Player", 5, ORANGE)
	music_now = _centered(page, "", 22, YELLOW, "p11")
	music_where = _centered(page, "", 36, WHITE, "p11")
	_slider(page, "Volume", "music", 50)
	_checkbox(page, "Mute", "music_mute", 96)
	_checkbox(page, "Shuffle", "music_shuffle", 96, 100.0)
	_music_tick = _checkbox(page, "Auto (by area)", "music_auto", 114)
	stone_button(page, Rect2(138, 112, 42, 18), "Skip", func(): music_skipped.emit(), "p11")
	setting_changed.connect(_one_music_mode)
	_plate(page, Rect2(8, 134, 174, 121))
	var scroll: = ScrollContainer.new()
	scroll.position = Vector2(10, 136)
	scroll.size = Vector2(170, 117)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var list: = VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	scroll.add_child(list)
	music_rows = {}
	set_meta("music_list", list)



func _one_music_mode(key: String, value: Variant) -> void :
	if key != "music_auto" and key != "music_shuffle":
		return
	var other: = "music_shuffle" if key == "music_auto" else "music_auto"
	if not bool(value) or not bool(settings[other]):
		return
	settings[other] = false
	_refresh(other)
	setting_changed.emit(other, false)
	_save_settings()



func set_music_tracks(names: Array) -> void :
	var list: VBoxContainer = get_meta("music_list")
	for c in list.get_children():
		c.queue_free()
	music_rows = {}
	for n in names:
		var l: = _label(str(n), "p11", GREEN)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		l.gui_input.connect( func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				settings["music_auto"] = false
				_refresh("music_auto")
				_save_settings()
				music_picked.emit(str(n)))
		list.add_child(l)
		music_rows[str(n)] = l
	if names.is_empty():
		list.add_child(_label("No music rendered yet:\ntools/extract/musicrender.py", "p11", WHITE))



func on_music(now: String, where: String) -> void :
	if music_now == null:
		return
	music_now.text = now if now != "" else "(silence)"
	music_where.text = where.capitalize() if where == "manual" or where == "shuffle" else ("Auto: " + where if where != "" else "")
	var web: = OS.has_feature("web")
	for n in music_rows:
		var ls: LabelSettings = (music_rows[n] as Label).label_settings
		var col: Color = YELLOW if n == now else GREEN
		if web and ls.font_color == col:
			continue
		ls.font_color = col




func _process(_delta: float) -> void :
	if fps_label != null:
		fps_label.visible = bool(settings["fps"])
		var stats: bool = fps_label.visible and OS.has_feature("android") and bool(settings["frame_stats"])
		if stats != _measuring:
			_measuring = stats
			RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), stats)
		if stats:

			if Engine.get_process_frames() % 15 == 0:
				var rid: = get_viewport().get_viewport_rid()
				fps_label.text = "%d fps   gpu %.1f ms   cpu %.1f ms   draws %d   tris %dk   nodes %d   ram %d MB   vram %d MB" % [
					Engine.get_frames_per_second(), RenderingServer.viewport_get_measured_render_time_gpu(rid), 
					RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu(), 
					Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, 
					Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576, 
					Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576]
			fps_label.position = Vector2(get_viewport_rect().size.x * 0.34, 12)
		elif fps_label.visible:
			fps_label.text = "%d fps" % Engine.get_frames_per_second()
			fps_label.position = Vector2(get_viewport_rect().size.x * 0.34 if OS.has_feature("android") else get_viewport_rect().size.x - 130, 12)
	if _spell_box != null and (current != "magic" or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
		_spell_box.hide()
	if current == "" or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		tooltip.visible = false
		return
	if current == "prayer" and not (_prayer_drag_icon != null and _prayer_drag_icon.visible):
		var local: = (pages["prayer"] as Control).get_local_mouse_position()
		for c in prayer_cells:
			if c["icon"].visible and (c["rect"] as Rect2).has_point(local):
				var p: Array = PRAYERS[int(c["idx"])]
				var visibility_hint: = "\nClick to %s, drag to move." % ("unhide" if int(c["idx"]) in settings["prayer_hidden"] else "hide") if prayer_editing else ""
				_show_tip("Level %d: %s\n%s%s" % [p[1], p[0], p[2], visibility_hint])
				return
	elif current == "combat":
		var local: = (pages["combat"] as Control).get_local_mouse_position()
		if spec_bar != null and spec_bar.visible and Rect2(spec_bar.position, spec_bar.size).has_point(local):
			var tip: = _spec_tip()
			if tip != "":
				_show_tip(tip, true)
				return
		var list: Array = STYLES[_style_key()]
		for i in style_buttons.size():
			var node: Control = style_buttons[i]["node"]
			if Rect2(node.position, node.size).has_point(local):
				_show_tip(_style_tip(list[i]), true)
				return
		for button in cast_buttons:
			var node: Control = button.node
			if Rect2(node.position, node.size).has_point(local):
				_show_tip("(Defensive Autocast)\n(Magic)\n(Magic XP)\n(Defence XP)" if int(button.mode) == 1 else "(Autocast)\n(Magic)\n(Magic XP)", true)
				return
	elif current == "magic" and _magic_grid != null:
		if _magic_scroll.visible and Rect2(Vector2.ZERO, _magic_scroll.size).has_point(_magic_scroll.get_local_mouse_position()):
			var local: = _magic_grid.get_local_mouse_position()
			for c in spell_cells:
				if (c["rect"] as Rect2).has_point(local):
					tooltip.visible = false
					_show_spell_tip(c)
					return
	if _spell_box != null:
		_spell_box.hide()
	tooltip.visible = false
