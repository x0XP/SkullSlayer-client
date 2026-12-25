extends RefCounted





const LIST: = [
	["mod_immersive_cooking", "Immersive Cooking", "Food rests on the range or fire, turns cooked or burnt, and smokes when it burns. Adapted from Jin-Jiyunsun. Cosmetic only.", true], 
	["mod_immersive_skilling", "Immersive Skilling", "Local skilling props, particles and item piles, adapted from AoceanP's plugin. Works in first and third person; nothing changes your items or XP.", true], 
	["mod_best_food", "Eat Best Food", "Drag food onto the hotbar to eat the food that heals the most. Shift-drag to bind a specific food. Turn off to hide the Best Food slot and bind each food separately.", true], 
	["mod_auto_loot", "Auto-loot", "Picks up nearby loot you own, and world spawns, when they are on your list. Items other players drop are picked up too; what you drop yourself stays on the ground.", false], 
	["mod_slayer", "Slayer", "Your task's monsters lit up, the kills left on your Slayer helmet, gem and ring, the item a monster needs to finish it, and when the task box hides.", true], 
	["mod_slayer_task", "Slayer Task", "Your current Slayer creature and how many remain. Move it with the interface padlock.", true], 
	["mod_hunter", "Hunter", "A pie over each hunter trap near you, coloured by its state: set, caught, failed or closing; a set trap's pie runs down to its collapse.", true], 
	["mod_implings", "Implings", "Highlights the impling types you pick (glow, name, minimap colour), can tell you when one is near, and marks Puro-Puro's spawn points.", true], 
	["mod_inventory_grid", "Inventory Grid", "While you drag an item in your inventory: the slots as a grid, the slot under the mouse lit up and the item where it would land.", true], 
	["mod_inventory_tags", "Inventory Tags", "Shift + right click an item > Inventory tag to give it a colour: every item of that kind is outlined (or filled) in it.", true], 
	["mod_inventory_setups", "Inventory Setups", "Save what you wear and carry as named setups (the dock's equipment tab), see what is missing or different, and show only a setup's items in the bank.", true], 
	["mod_item_charges", "Item Charges", "The charges left drawn on charged items in your inventory and equipment: teleport jewellery, waterskins, the dodgy necklace, Slayer bracelets and more.", true], 
	["mod_item_prices", "Item Prices", "Grand Exchange price and high alchemy value lines under an item's tooltip in the bank (and the inventory, if set).", true], 
	["mod_item_stats", "Item Stats", "Hover food, potions and gear to see what they heal, boost or change against what you wear.", true], 
	["mod_chat_commands", "Chat Commands", "Type !kc, !lvl, !price, !clues, !qp, !pb, !duels, !lms, !sw or !cmb in public chat: everyone with this on sees the answer.", true], 
	["mod_clue_scroll", "Clue Scroll", "When you read a clue: what it asks (who, where, what to dig or search), a challenge's answer, the emotes and gear, the fight, an arrow and a world map pin, and the npc, object, emotes or song lit up.", true], 
	["mod_combat_level", "Combat Level", "Your combat level with decimals in the combat tab; hover it to see how many levels of each skill raise it.", true], 
	["mod_door_kicker", "Door Kicker", "Assert your dominance against the doors: open a door and your character kicks it as you reach it (only you see it).", true], 
	["mod_emojis", "Emojis", "Text faces such as :) <3 (Y) and Discord-style :skull: in chat become small pictures, as RuneLite's Emojis plugin.", true], 
	["mod_examine", "Examine", "After an item's examine text, a chat line with its Grand Exchange price and high alchemy value.", true], 
	["mod_farm_timers", "Farming Timers", "A small list of what you have planted, with the time until each is ready.", true], 
	["mod_did_i_compost", "Did I Compost?", "The compost, supercompost or ultracompost icon over your farming patches that have it, and (if set) a grey one over those that could take some. After AbusiveTuna's plugin.", false], 
	["mod_loot_beams", "Loot Beams", "Coloured beams with rising sparks over ground items worth 10K or more: green, then blue, purple and orange at 1M.", true], 
	["mod_ground_items", "Ground Items", "Names, amounts and prices over items on the ground, coloured by value as the Loot Beams; highlight or hide items (hold Alt and click), timers and the Take menu by value. After RuneLite's Ground Items plugin.", true], 
	["mod_ground_markers", "Ground Markers", "Marks tiles on the ground: hold Shift and right click a tile to mark it, and a marked one to label or colour it. Kept on this computer. Right click the world map orb to export, import or clear them. After RuneLite's Ground Markers plugin.", true], 
	["mod_rune_pouch", "Rune Pouch", "What is in your rune pouch, drawn over it in the inventory and listed when you hover it.", true], 
	["mod_sailing_helper", "Sailing Helper", "While aboard: heading and speed, the speed boost left, the nearest rapids (safe or dangerous for your hull) and the hull's hit points, with a warning when it is low.", true], 
	["mod_barrows", "Barrows Brothers", "At the Barrows: which brothers you have killed and the chest's reward potential, their mounds on the minimap, the prayer drain timer, the chest's worth and the puzzle's answer.", true], 
	["mod_house_thieving", "House Thieving", "In Civitas illa Fortis: which house is empty and when its owner is back, the time since the last distraction and bonus chest, and the locked door, escape windows, citizens, owners and bonus chest lit up. After sololegends' plugin.", false], 
	["mod_gotr", "Guardians of the Rift", "In the Temple of the Eye: the active altars' guardians outlined with their rune and timer, the Great Guardian, cell table, Deposit Pool and essence piles when you need them, the portal's timer, your reward points and notices. After DatBear's plugin.", true], 
	["mod_tempoross", "Tempoross", "At Tempoross: the fires, storm clouds, the double fishing spot and the masts during a wave marked with their timers, your fish, damage and the phase, the reward permits in the Ruins of Unkah, and notices. After Mlynch's plugin.", true], 
	["mod_zalcano", "Zalcano", "In Zalcano's prison: the players inside, her health and phase, your damage against the reward thresholds and your tool seed chance. After Tjieco's plugin.", true], 
	["mod_boosts", "Boosts Information", "A small list of the skills boosted above or drained below their real level, and the time to the next restore tick. What it shows is set below.", true], 
	["mod_boss_timers", "Boss Timers", "When a boss you fought dies, the time until it respawns.", true], 
	["mod_dps_calculator", "DPS Calculator", "Try equipment, compare boss damage and inspect individual hits and procs.", true], 
	["mod_item_find", "Item Find", "Type an item's name to see where it comes from here: who sells it and for how much, what drops it, how to make it and what you need. Its key is in Settings > Keybinds.", true], 
	["mod_boss_guide", "Boss Guide", "Pick a boss to see its stats and everything it can drop here, with the odds and what each drop is worth, or roll up to 1,000 pretend kills for fun. Its key is in Settings > Keybinds.", true], 
	["mod_bossing_info", "Bossing Info", "A tab on the dock for the boss you are killing: kills per hour, average and fastest kill, session time and loot, boss goals and each boss's history. After Mrnice98's plugin.", false], 
	["mod_buff_timers", "Timers & Buffs", "A small list of the timed effects on you with the time left: potions and stat boosts, Tele Block, freezes, Power of Death, poison and venom. What it lists is set below.", true], 
	["mod_xp_globes", "XP Globes", "A round globe at the top of the screen for each skill that just gained experience, with a ring that fills towards its next level. Hover one for details.", true], 
	["mod_xp_tracker", "XP Tracker", "A tab on the dock with a box for each skill you train: experience gained, per hour, actions and time left, and a bar to the next level. Kept on this computer. After RuneLite's XP Tracker plugin.", true], 
	["mod_skill_bars", "Skill Bars", "A thin bar along the bottom of each skill in the Skills tab: how far it is to the next level.", true], 
	["mod_resource_timers", "Resource Timers", "A pie and the time left over used-up trees, rocks and stalls until they grow back.", true], 
	["mod_bank", "Bank", "The bank's value in its title (the open tab or search only), value searches such as ge>1m or qty>10, a search shortcut, a typed bank PIN, and footer buttons that only work from their right-click menu. After RuneLite's Bank plugin.", true], 
	["mod_bank_memory", "Bank Memory", "Remembers your bank each time you close it: a tab on the dock lists it with icons, amounts and value, with a search, saved snapshots and a comparison of two saves. Inventory tooltips show how many are banked. Kept on this computer. After Lazyfaith's plugin.", false], 
	["mod_notes", "Notes", "A tab on the dock to write notes in, kept on your account so they follow you to any computer. After RuneLite's Notes plugin.", true], 
	["mod_anti_drag", "Anti-Drag", "An item only starts to drag once the mouse has been held for the drag delay, so a slipped click never moves it. Inventory and bank. After RuneLite's Anti Drag plugin.", false], 
	["mod_hitsplat_clarity", "Hitsplat Clarity", "Tidier hitsplats: a 3x3 grid, darker colours for other players' hits or none of theirs at all, your own first, and how long they stay. Off: the original hitsplats.", true], 
	["mod_spec_counter", "Special Attack Counter", "Counts your special attacks that land on a monster, a box for each weapon: Dragon warhammer, Bandos godsword, Arclight, Elder maul and more, with the defence drained. Resets on a new monster or its death. After RuneLite's plugin.", false], 
	["mod_friend_notes", "Friend Notes", "Right click a name on your friends or ignore list to add a note; a noted name shows an icon and its note when you hover it. Kept on this computer. After RuneLite's Friend Notes plugin.", true], 
	["mod_wintertodt", "Wintertodt", "In the Wintertodt: what you are doing (or IDLE), the points your roots and kindling are worth, and what stopped you. Damage lines get a colour. After RuneLite's Wintertodt plugin.", true], 
	["mod_runecraft", "Runecraft", "The essence in your pouches and the fills left before they decay, the Abyss's rifts outlined and on the minimap, and the Dark Mage lit up while a pouch is degraded. After RuneLite's Runecraft plugin.", true], 
	["mod_xp_drop", "XP Drop", "XP drops without skill icons, in a colour of your choice, and in a prayer's colour while a prayer boosting that style is on. After RuneLite's XP Drop plugin.", false], 
	["mod_ping_graph", "Ping Grapher", "Your ping to the server as a small graph with its highest, lowest and average, or just the number. Move it with the interface padlock.", false], 
	["mod_loot_tracker", "Loot Tracker", "Keeps what your kills, chests and rewards were worth, by source or by kill (chat: /loot).", true], 
	["mod_quest_helper", "Quest Helper", "Step-by-step quest guide: current step, items, and highlights on npcs, objects, tiles and the minimap.", false], 
	["mod_quest_step", "Quest Helper step box", "A small box on the screen with the tracked quest's current step.", false], 
	["mod_agility", "Agility", "A lap counter with laps per hour and laps to your next level, course obstacles and shortcuts outlined, marks of grace lit up, and the Agility Arena's ticket timer. After RuneLite's Agility plugin.", true], 
	["mod_entity_hider", "Entity Hider", "Hides other players (friends, clan and channel members each by choice), npcs, pets, thralls, attackers, dead npcs, projectiles or yourself; hidden ones can't be clicked. Never hides anyone in the Wilderness or a PvP fight. After RuneLite's Entity Hider plugin.", false], 
	["mod_better_teleport_menu", "Better Teleport Menu", "Keys on teleport cards (jewellery box, spirit trees, portal nexus, /tele and other card menus): press 1-9 or A-Z to go. Right click a card to give it your own hotkey. After Abex's Better Teleport Menu plugin.", true], 
	["mod_better_npc_highlight", "Better NPC Highlight", "Highlights the npcs you list by name or id: tiles, true tiles, glow, names and minimap dots, each in its own colour. Shift + right click an npc to tag it. Respawn timers for listed npcs. After riktenx's Better NPC Highlight plugin.", true], 
]



const BETTER_NPC: = [["tile", "Tile", true, true], ["true", "True tile", true, true], ["sw", "SW tile", true, true], ["swtrue", "SW true tile", false, true], 
	["hull", "Hull", false, false], ["area", "Area", false, false], ["outline", "Outline", false, false], ["click", "Clickbox", false, false]]

const BETTER_NPC_EXTRA: = {"bn_tag_style": 0, "bn_global_col": "#00ffff", "bn_slayer": false, "bn_slayer_dep": false, "bn_task_style": 8, "bn_task_col": "#e03c31", 
	"bn_preset_1": "#e03c31", "bn_preset_2": "#25c54f", "bn_preset_3": "#cf8afd", "bn_preset_4": "#26ffa9", "bn_preset_5": "#0096c8", 
	"bn_ignore_dead": false, "bn_dead_names": "", "bn_dead_ids": "", "bn_distance": 2, "bn_pets": false, "bn_respawn": 0, "bn_respawn_col": "#ffffff", 
	"bn_respawn_line": "#00ffff", "bn_respawn_width": 2, "bn_display": "", "bn_minimap": 0, "bn_hide_tag": false}




const SAILING: = [
	["sh_heading", "Heading and speed", "The boat's compass heading and its speed in the box.", true], 
	["sh_boost", "Speed boost", "The time left of an active speed boost.", true], 
	["sh_rapids", "Nearest rapids", "The nearest rapids within 40 tiles: safe (cyan) or dangerous (red) for your hull.", true], 
	["sh_hull", "Hull hit points", "Your boat's hull hit points, green to red as it wears down.", true], 
	["sh_hull_warn", "Low hull warning", "One chat warning when the hull drops below half; again after a repair.", true], 
	["sh_courier", "Courier task box", "The box with a courier task's next step and how far it is (the arrow to it stays).", true], 
	["sh_charting", "Charting marks", "A ring over each sea charting spot near you.", true], 
	["sh_chart_text", "  What to use", "Next to each charting mark when you are near it: the item to use or what to do there.", true], 
	["sh_chart_new", "  Uncharted", "Show the spots you have not charted yet (green).", true], 
	["sh_chart_done", "  Charted", "Show the spots you have already charted (yellow).", false], 
	["sh_chart_locked", "  Locked", "Show the spots whose sea needs a higher Sailing level (red).", true], 
	["sh_wrecks", "Shipwreck marks", "A diamond over each shipwreck near you.", true], 
	["sh_wreck_active", "  Raised", "Show the raised wrecks you can salvage (green).", true], 
	["sh_wreck_sunken", "  Sunken", "Show the wrecks that are under the water now (dark grey).", true], 
	["sh_wreck_high", "  Above your level", "Show the raised wrecks that need more Sailing than you have (faint red).", false], 
]




const TIMERS: = [
	["tb_stat_boost", "Stat boosts", "How long until a potion's boost to your combat or other skill levels has worn off (a point is lost every minute).", true], 
	["tb_stat_drain", "Stat drains", "How long until a drained level (the Saradomin brew lowering Attack, Strength, Ranged and Magic) is back to normal (a point is restored every minute).", true], 
	["tb_divine", "Divine potions", "The time left on a divine potion (super combat, ranging, magic, bastion, battlemage ...).", true], 
	["tb_overload", "Overload", "The time left on an overload.", true], 
	["tb_stamina", "Stamina potion", "The time left of a stamina potion's slower run energy drain.", true], 
	["tb_antifire", "Antifire", "The time left on an antifire or super antifire potion.", true], 
	["tb_immunity", "Poison and venom immunity", "How long an antipoison, antidote or anti-venom keeps poison or venom off.", true], 
	["tb_remedy", "Menaphite remedy", "The time left on a Menaphite remedy's restoring.", true], 
	["tb_prayer_regen", "Prayer regeneration", "The time left on a prayer regeneration potion.", true], 
	["tb_heart", "Imbued heart", "How long until an imbued heart can be used again.", true], 
	["tb_teleblock", "Tele Block", "How long a Tele Block on you lasts, and the immunity after it.", true], 
	["tb_freeze", "Freeze and bind", "How long you are frozen or bound, and the freeze immunity after it.", true], 
	["tb_sotd", "Power of Death", "The time left of the Staff of the Dead's special attack ward.", true], 
	["tb_venom", "Venom", "The time until the next venom hit and how hard it hits (it hits harder each time).", true], 
	["tb_poison", "Poison", "The time until the next poison hit and how hard it hits.", true], 
	["tb_scroll", "Boost scrolls", "The time left on a 2x Experience or 2x Drop rate scroll you have read.", true], 
	["tb_server_boost", "Server boosts", "The time left on a server-wide Exp or Drop rate boost.", true], 
	["tb_party", "Party Room drop", "The time left until a called Falador Party Room drop starts.", true], 
	["tb_worldboss", "Next world boss", "The time left until the next timed world boss spawns.", true], 
	["tb_pktourney", "PK tournament", "The time left until the next PK tournament's sign-ups open, then until it starts.", true], 
	["tb_misc", "Other effects", "Goading potion and the Forinthry Surge.", true], 
]



const GLOBES: = [
	["xg_tooltip", "Tooltips", "Hover a globe for its skill's level and experience.", true], 
	["xg_xp_left", "  XP left", "The experience left to the next level, in the tooltip.", true], 
	["xg_actions", "  Actions left", "How many more actions like your last one it takes to level, in the tooltip.", true], 
	["xg_rate", "  XP per hour", "The experience per hour since you began training the skill, in the tooltip.", true], 
]



const SKILLBARS: = [
	["sb_virtual", "Virtual levels", "Past level 99, show the bar towards virtual levels 100 to 126.", false], 
	["sb_dark_99", "Darken level 99", "Darken the skills that have reached level 99, so the ones left to train stand out.", false], 
	["sb_dark_200m", "Darken 200M XP", "Darken the skills that have reached 200,000,000 experience.", false], 
	["sb_hover", "Only the hovered skill", "Show only the bar of the skill under the mouse.", false], 
	["sb_thick", "Taller bars", "Draw the bars taller.", false], 
]




const LOOT: = [
	["lb_green", "Green beams: 10K+", "A green beam over items worth 10K to 50K.", true], 
	["lb_blue", "Blue beams: 50K+", "A blue beam over items worth 50K to 250K.", true], 
	["lb_purple", "Purple beams: 250K+", "A purple beam over items worth 250K to 1M.", true], 
	["lb_orange", "Orange beams: 1M+", "An orange beam over items worth 1M or more.", true], 
	["lb_untradeable", "Untradeable drops", "A pale beam over untradeable items on the ground (Warrior Guild defenders, Fire capes, Mark of grace ...). Bones and other junk get none.", true], 
]



const EXTRA: = {
	"bg_wiki": true, "bg_button": true, 
	"bk_ge": true, "bk_ha": true, "bk_exact": false, "bk_rc_inv": false, "bk_rc_worn": false, "bk_rc_ph": false, "bk_pin_keys": false, 
	"bm_tooltips": true, 
	"hc_grid": true, "hc_others": true, "hc_colours": true, "hc_first": true, "hc_time": 2, 
	"ad_delay_ms": 600, "ad_shift": true, "ad_ctrl": false, "ad_bank_off": false, 
	"xd_hide_icons": false, "xd_std_col": "#ffffff", "xd_melee_col": "#1580ad", "xd_range_col": "#1580ad", "xd_mage_col": "#1580ad", 
	"isk_spell_preview": 1, "ic_smoke": true, "isk_enchant": true, "isk_superheat": true, "isk_plank": true, "isk_string": true, 
	"isk_pause": false, "isk_props": true, "isk_particles": true, "isk_piles": true, "isk_pops": true, "isk_rare": true, 
	"isk_amount": 1, "isk_pile_size": 1, "isk_odds": 1, "isk_clear_when": 0, 
	"xt_save": true, "xt_hide_maxed": false, "xt_logout_pause": true, "xt_levels": false, "xt_pause_after": 0, "xt_reset_after": 0, 
	"xt_label1": 1, "xt_label2": 3, "xt_label3": 2, "xt_label4": 4, "xt_bar": 0, "xt_tip": 1, "xt_recent": false, 
	"bi_overlay": false, "bi_infobox": true, "bi_infobox_content": 0, "bi_avg": true, "bi_fastest": true, "bi_kills": true, "bi_session": true, "bi_idle": false, 
	"bi_goals_panel": true, "bi_goals_overlay": true, "bi_relative": true, "bi_goal_top": 2, "bi_goal_bottom": 3, 
	"bi_kill_time": true, "bi_output": false, "bi_kph_chat": false, "bi_timeout": 0, "bi_kph_method": 0, "bi_loot": 0, "bi_dks": 3, 
	"al_items": "", 
	"bo_show": 1, "bo_relative": false, "bo_infobox": true, "bo_panel": false, "bo_compact": false, "bo_next": 1, "bo_threshold": 0, "bo_notify": false, 
	"ig_item": true, "ig_grid": true, "ig_highlight": true, "ig_grid_col": "#ffffff2d", "ig_hl_col": "#00ff002d", 
	"imp_spawns": false, "imp_spawn_col": "#ffffff", "imp_minimap_names": false, 
	"imp_mode_1": 0, "imp_col_1": "#b18fb3", "imp_mode_2": 0, "imp_col_2": "#afa488", "imp_mode_3": 0, "imp_col_3": "#a98362", "imp_mode_4": 0, "imp_col_4": "#3e5640", "imp_mode_5": 0, "imp_col_5": "#20595a", "imp_mode_6": 0, "imp_col_6": "#919b45", "imp_mode_7": 0, "imp_col_7": "#5c8a5f", "imp_mode_8": 0, "imp_col_8": "#8e8e13", "imp_mode_9": 0, "imp_col_9": "#47464b", "imp_mode_10": 1, "imp_col_10": "#d2554b", "imp_mode_11": 1, "imp_col_11": "#660765", "imp_mode_12": 0, "imp_col_12": "#5dbcd2", 
	"cc_price": true, "cc_lvl": true, "cc_clues": true, "cc_kc": true, "cc_qp": true, "cc_pb": true, "cc_duels": true, "cc_lms": true, "cc_sw": true, "cc_cmb": true, "sl_task_cmd": true, 
	"cs_arrows": true, "cs_identify": 0, "cl_next": true, "cl_precise": true, "cl_wild": true, 
	"ba_loc": true, "ba_chest": true, "ba_loc_col": "#00ffff", "ba_dead_col": "#ff0000", "ba_puzzle": true, "ba_drain": true, 
	"sl_count": true, "sl_expiry": 5, "sl_hull": false, "sl_tile": false, "sl_outline": false, "sl_colour": "#ff0000", "sl_weakness": true, 
	"rp_colour": "#ffff00", "rp_mode": 2, 
	"ic_very_low_col": "#ff0000", "ic_low_col": "#ffff00", "ic_very_low": 1, "ic_low": 2, "ic_infobox": false, "ic_teleport": true, "ic_dodgy": true, "ic_impbox": true, "ic_fungicide": true, 
	"ic_watercan": true, "ic_waterskin": true, "ic_bellows": true, "ic_basket": true, "ic_sack": true, "ic_abyssal": true, "ic_chemistry": true, "ic_bounty": true, 
	"ic_forging": true, "ic_potion": false, "ic_slaughter": true, "ic_expeditious": true, "ic_guthix": true, 
	"ic_n_dodgy": true, "ic_n_forging": true, "ic_n_slaughter": true, "ic_n_expeditious": true, "ic_n_chemistry": true, 
	"ip_ge": true, "ip_ha": true, "ip_each": true, "ip_hide_inventory": true, "ip_profit": false, "ip_while_alching": true, 
	"hu_open": "#ffff00", "hu_full": "#00ff00", "hu_empty": "#ff0000", "hu_trans": "#ffc800", 
	"is_def_filter": true, "is_def_hl": true, "is_def_col": "#ff0000", "is_def_unord": false, "is_def_fuzzy": false, "is_def_stack": 0, 
	"is_view": 0, "is_sort": 0, "is_sections": false, "is_layout": 0, "is_gi_hl": false, "is_gi_col": "#87cefa", "is_gi_swap": false, 
	"pg_display": 0, "pg_tl": 2, "pg_tr": 3, "pg_bl": 0, "pg_br": 0, "pg_simple": false, "pg_font": 0, "pg_size": 1, "pg_every": 0, "pg_by_ping": 1, "pg_good": 50, 
	"pg_text_col": "#ffff00", "pg_line_col": "#ffff00", "pg_box": true, "pg_graph_box": true, "pg_range": false, "pg_margin": false, "pg_updates": false, 
	"pg_warn_ping": 100, "pg_warn_gap": 150, "pg_warn_hold": false, "pg_warn_only": false, "pg_warn_text": false, "pg_warn_line": false, "pg_warn_box": false, "pg_warn_col": "#ff0000", 
	"pg_spikes": false, "pg_limit": 3, 
	"sc_notify": false, "sc_drops": true, "sc_drop_miss": false, "sc_drop_col": "#ffffff", "sc_infobox": true, "sc_drain": true, 
	"sc_t_dwh": 0, "sc_t_elder": 0, "sc_t_arclight": 0, "sc_t_darklight": 0, "sc_t_emberlight": 0, "sc_t_bgs": 0, "sc_t_bulwark": 0, "sc_t_ayak": 0, 
	"fn_icons": true, 
	"wt_overlay": true, "wt_damage_col": "#00ffff", 
	"dc_size": 1, "dc_needs": false, "dc_applied": true, 
	"gr_panel": true, "gr_potential": true, "gr_potential_col": true, "gr_balanced_col": "#00ff00", "gr_unbalanced_col": "#ff0000", 
	"gr_guardians": true, "gr_icons": true, "gr_timers": true, "gr_by_tier": false, "gr_unusable": false, "gr_great": true, "gr_cell_table": true, "gr_pool": true, 
	"gr_piles": true, "gr_portal": true, "gr_portal_timer": true, "gr_main_col": "#00ff00", "gr_elem_col": "#00ff00", "gr_cat_col": "#ff0000", "gr_weak_col": "#ffffff", 
	"gr_medium_col": "#0000ff", "gr_strong_col": "#00ff00", "gr_over_col": "#ff0000", "gr_unusable_col": "#ffafaf", "gr_pile_col": "#00ff00", 
	"gr_notify_portal": true, "gr_notify_start": false, "gr_start_secs": 0, "gr_notify_altar": false, "gr_altar_secs": 0, "gr_notify_frags": true, "gr_frags": 0, 
	"gr_notify_altars": "", "gr_notify_when": "With a full pack", 
	"zl_players": true, "zl_health": true, "zl_damage": true, "zl_seed": true, 
	"ht_distract_box": true, "ht_owner_box": true, "ht_bonus_box": true, "ht_mute_statue": false, "ht_no_flash": false, 
	"ht_doors": true, "ht_windows": true, "ht_citizens": true, "ht_distracted": true, "ht_owners": true, "ht_bonus": true, "ht_all_chests": false, 
	"ht_door_col": "#00ff00", "ht_window_col": "#ff0000", "ht_citizen_col": "#00ffff", "ht_distract_col": "#00ff00", "ht_owner_col": "#ff0000", 
	"ht_bonus_col": "#00ff00", "ht_chest_col": "#00ffff80", "ht_in_house_box": false, "ht_in_house_icon": false, 
	"ht_say_distract": true, "ht_say_since": 0, "ht_say_bonus": true, "ht_say_owner": true, "ht_say_empty": true, "ht_arrow": false, 
	"itag_outline": true, "itag_underline": false, "itag_fill": false, "itag_fill_opacity": 50, "itag_items": {}, 
	"ag_clickboxes": true, "ag_lap_count": true, "ag_lap_timeout": 5, "ag_laps_goal": true, "ag_laps_hour": true, "ag_col": "#00ff00", 
	"ag_marks": true, "ag_mark_col": "#ff0000", "ag_shortcuts": true, "ag_arena_notify": true, "ag_arena_timer": true, 
	"eh_others": true, "eh_friends": false, "eh_channel": false, "eh_clan": false, "eh_ignores": false, "eh_self": false, "eh_npcs": false, "eh_npc_names": "", 
	"eh_pets": false, "eh_attackers": false, "eh_projectiles": false, "eh_dead": false, "eh_thralls": false, "eh_random": false, 
	"bt_numpad": true, "bt_alt_names": true, "bt_keys": {}, 
	"gi_highlighted": "", "gi_hidden": "", "gi_hl_only": false, "gi_keep_untradeable": true, 
	"gi_menu_hide": false, "gi_menu_sort": true, "gi_price": 2, "gi_hl_mode": 3, "gi_value_mode": 2, "gi_hide_under": 0, 
	"gi_default_col": "#ffffff", "gi_hl_col": "#aa00ff", "gi_hidden_col": "#808080", "gi_ownership": 0, "gi_double_tap": 250, 
	"gi_timers": 0, "gi_outline": false, "gi_hl_beams": false, 
	"gm_col": "#ffff00", "gm_alpha": 255, "gm_remember": true, "gm_minimap": false, "gm_share": true, "gm_border": 2, "gm_fill": 50, 
	"tr_reward": true, "tr_fires": 1, "tr_fire_col": "#ff9900", "tr_cloud_notify": false, "tr_double": true, "tr_double_col": "#00ffff", "tr_double_notify": false, 
	"tr_wave": 1, "tr_wave_col": "#00ffff", "tr_tied_col": "#00ff00", "tr_broken_col": "#ff0000", "tr_wave_notify": false, 
	"tr_fish": true, "tr_damage": true, "tr_phase": true, "tr_vuln_notify": false, "tr_storm_notify": false, "tr_storm_pct": 90, 
}




const RUNECRAFT: = [
	["rc_pouch", "Show pouch count", "The essence in each essence pouch, drawn over it.", true], 
	["rc_fills", "Show pouch fills", "Under it, about how many more fills before the pouch decays (red once it has).", true], 
	["rc_dark_mage", "Highlight Dark mage NPC", "The Dark Mage in the Abyss glows green while you carry a degraded pouch.", true], 
	["rc_rifts", "Show rifts in abyss", "The Abyss's rifts with their rune on the minimap.", true], 
	["rc_clickbox", "Show rift click box", "Each rift outlined in magenta.", true], 
	["rc_air", "  Show air rift", "The Air rift.", true], 
	["rc_blood", "  Show blood rift", "The Blood rift.", true], 
	["rc_body", "  Show body rift", "The Body rift.", true], 
	["rc_chaos", "  Show chaos rift", "The Chaos rift.", true], 
	["rc_cosmic", "  Show cosmic rift", "The Cosmic rift.", true], 
	["rc_death", "  Show death rift", "The Death rift.", true], 
	["rc_earth", "  Show earth rift", "The Earth rift.", true], 
	["rc_fire", "  Show fire rift", "The Fire rift.", true], 
	["rc_law", "  Show law rift", "The Law rift.", true], 
	["rc_mind", "  Show mind rift", "The Mind rift.", true], 
	["rc_nature", "  Show nature rift", "The Nature rift.", true], 
	["rc_soul", "  Show soul rift", "The Soul rift.", true], 
	["rc_water", "  Show water rift", "The Water rift.", true], 
]



const COLOURS: = [["Red", "#ff0000"], ["Orange", "#ff9900"], ["Yellow", "#ffff00"], ["Green", "#00ff00"], ["Cyan", "#00ffff"], ["Blue", "#3366ff"], 
	["Purple", "#cc33ff"], ["Pink", "#ff66cc"], ["White", "#ffffff"], ["Black", "#000000"]]




static func page(mod_key: String) -> Array:
	if mod_key == "mod_dps_calculator":
		return [["button", "dps_open", "Open calculator", "Compare your worn gear or try items you do not own."]]
	if mod_key == "mod_item_find":
		return [["button", "item_find_open", "Open Item Find", "Search for an item and see every way to get it here."]]
	if mod_key == "mod_boss_guide":
		return [["button", "boss_guide_open", "Open Boss Guide", "Every boss's stats and drops, and a loot simulator."], 
			["check", "bg_button", "Minimap button", "The horned head with one eye, under the minimap."], 
			["check", "bg_wiki", "Show the wiki's numbers", "Where a boss differs here, the wiki's number follows ours in brackets."]]
	if mod_key == "mod_hitsplat_clarity":
		return [["check", "hc_grid", "3x3 grid", "Up to nine hitsplats on a target in a square that never overlaps. Off: the original places."], 
			["check", "hc_others", "Other players' hitsplats", "Show the hits other players deal and take. Off: only your own, and those between monsters."], 
			["check", "hc_colours", "Colour differences", "Other players' hits in a darker red and blue. Off: every hit looks the same."], 
			["check", "hc_first", "Your hits first", "Other players' hits never replace or cover yours."], 
			["choice", "hc_time", "Vanish after", "How long a hitsplat stays. When a target is full, a new hit replaces the oldest.", ["0.5 s", "0.8 s", "1.1 s (normal)", "1.5 s", "2 s", "3 s"]]]
	if mod_key == "mod_immersive_cooking":
		return [["check", "ic_smoke", "Burnt food smoke", "A grey puff at the stove when food burns."]]
	if mod_key == "mod_immersive_skilling":
		var effects: = [["choice", "isk_spell_preview", "Magic preview", "Which spell the Magic Preview button shows.", ["Alchemy", "Enchant jewellery", "Enchant bolts", "Superheat Item", "Plank Make", "String Jewellery"]], ["check", "isk_enchant", "Enchanting", "Gem-coloured glints for jewellery and enchanted bolts."], ["check", "isk_superheat", "Superheat Item", "Ore transforms into a hot bar, then cools."], ["check", "isk_plank", "Plank Make", "Logs transform into planks with wood shavings."], ["check", "isk_string", "String Jewellery", "Unstrung amulets transform in a soft glow."], ["button", "isk_open", "Previews and golden log", "Preview effects, clear props and view your cosmetic golden moments."], ["check", "isk_pause", "Pause effects", "Pause and clear local props."], 
			["check", "isk_props", "Animated items", "Actual cache item models arc, spin and cool."], 
			["check", "isk_particles", "Particles", "Wood chips, splashes, dust, sparks and glints."], 
			["check", "isk_piles", "Item piles", "Decorative piles on free ground beside you; on deck while sailing."], 
			["check", "isk_pops", "Item pop text", "The product name and quantity above the action."], 
			["choice", "isk_amount", "Particle amount", "Cap particle density.", ["Subtle", "Normal", "Lots"]], 
			["choice", "isk_pile_size", "Pile size", "Maximum visible items per pile.", ["3", "6", "10"]], 
			["choice", "isk_clear_when", "Clear piles", "Logout, teleports and floor changes always clear props.", ["Walk away", "Bank", "Logout"]], 
			["check", "isk_rare", "Golden moments", "Cosmetic golden items only. No gameplay rewards."], 
			["choice", "isk_odds", "Golden chance", "Odds per confirmed visual action.", ["1 in 128", "1 in 512", "1 in 1,024"]]]
		for skill in preload("res://immersive_activity.gd").SKILLS:
			if skill == "Cooking": continue
			effects.append(["check", "isk_" + skill.to_lower(), skill, "Show " + skill.to_lower() + " effects."])
		return effects
	if mod_key == "mod_auto_loot":
		return [["items", "al_items", "Items to loot", "Search for an item and click it to add it. It is picked up noted and unnoted: click it on the list to choose only one. An empty list loots nothing."]]
	var table: Array = {"mod_sailing_helper": SAILING, "mod_buff_timers": TIMERS, "mod_xp_globes": GLOBES, "mod_skill_bars": SKILLBARS, 
		"mod_loot_beams": LOOT, "mod_runecraft": RUNECRAFT}.get(mod_key, [])
	var rows: Array = table.map( func(m): return ["check", m[0], m[1], m[2]])
	match mod_key:
		"mod_combat_level":
			rows = [["check", "cl_next", "Calculate next level", "Mouse over the combat level to calculate what skill levels will increase combat."], 
				["check", "cl_precise", "Show precise combat level", "Displays your combat level with accurate decimals."], 
				["check", "cl_wild", "Show level range in wilderness", "The Wilderness box's attack range (the levels who can attack you and you them)."]]
		"mod_clue_scroll":
			rows = [["check", "cs_arrows", "Display hint arrows", "An arrow over the npc to talk to, or the spot to dig or search, and on the minimap."], 
				["choice", "cs_identify", "Identify", "When a clue's step shows: when read, a clue picked up while none shows, or every clue picked up.", ["On read", "If inactive", "On pickup"]]]
		"mod_chat_commands":
			rows = [["check", "cc_price", "Price command", "!price <item>: its Grand Exchange price and high alchemy value."], 
				["check", "cc_lvl", "Level command", "!lvl <skill> and !total: the level and experience."], 
				["check", "cc_clues", "Clue command", "!clues [tier]: the clue scrolls done."], 
				["check", "cc_kc", "Killcount command", "!kc <boss>: a boss's kill count."], 
				["check", "cc_qp", "QP command", "!qp: quest points."], 
				["check", "cc_pb", "PB command", "!pb <boss>: the Boss Arena's best time."], 
				["check", "cc_duels", "Duels command", "!duels: duel wins and losses."], 
				["check", "cc_lms", "LMS command", "!lms: Last Man Standing points."], 
				["check", "cc_sw", "SW command", "!sw: Soul Wars zeal."], 
				["check", "cc_cmb", "CMB command", "!cmb: the combat level and its skills."]]
		"mod_barrows":
			rows = [["check", "ba_loc", "Show brothers location", "Each brother's initial over his mound on the minimap."], 
				["check", "ba_chest", "Show value of chests", "A chat line with the chest's Grand Exchange worth."], 
				["col", "ba_loc_col", "Brother location color", "The initial of a brother still alive."], 
				["col", "ba_dead_col", "Dead brother loc. color", "The initial of a brother killed this run."], 
				["check", "ba_puzzle", "Show puzzle answer", "The right answer outlined in green."], 
				["check", "ba_drain", "Show prayer drain timer", "Underground: the time to the brothers' next prayer drain."]]
		"mod_slayer":
			rows = [["check", "mod_slayer_task", "Task infobox", "The Slayer Task box with your task and the kills left (its own switch, Slayer Task)."], 
				["check", "sl_count", "Count on items", "The kills left drawn on your Slayer helmet, enchanted gem and Slayer ring."], 
				["num", "sl_expiry", "Infobox expiry (minutes)", "Hide the task box after this many minutes without a task kill (0: never)."], 
				["check", "sl_hull", "Highlight hull", "Your task's monsters glow."], 
				["check", "sl_tile", "Highlight tile", "A square under your task's monsters."], 
				["check", "sl_outline", "Highlight outline", "Your task's monsters glow (the same glow as hull)."], 
				["col", "sl_colour", "Target color", "The highlight's colour."], 
				["check", "sl_weakness", "Show monster weakness", "Over a task monster held at 1 hit point, the item that finishes it."], 
				["check", "sl_task_cmd", "Task command", "!task in public chat: your Slayer task and the kills left (with Chat Commands on)."]]
		"mod_rune_pouch":
			rows = [["col", "rp_colour", "Font color", "The colour of the counts drawn on the pouch."], 
				["choice", "rp_mode", "Display mode", "Draw the runes on the pouch, list them when you hover it, or both.", ["Inventory", "Mouse hover", "Both"]]]
		"mod_item_charges":
			rows = [["col", "ic_very_low_col", "Very low warning color", "The colour at or under the very low warning."], 
				["col", "ic_low_col", "Low warning color", "The colour at or under the low warning."], 
				["num", "ic_very_low", "Very low warning", "Charges at or under this are drawn in the very low colour."], 
				["num", "ic_low", "Low warning", "Charges at or under this are drawn in the low colour."], 
				["check", "ic_infobox", "Infoboxes", "Each worn charged item as a box in the infobox bar."], 
				["check", "ic_teleport", "Teleport charges", "Glories, rings of dueling, games necklaces and the other teleport jewellery."], 
				["check", "ic_dodgy", "Dodgy necklace count", "The dodgy necklace's charges."], 
				["check", "ic_impbox", "Imp-in-a-box charges", "Half or full."], 
				["check", "ic_fungicide", "Fungicide charges", "The fungicide spray."], 
				["check", "ic_watercan", "Watering can charges", "Watering cans."], 
				["check", "ic_waterskin", "Waterskin charges", "Waterskins."], 
				["check", "ic_bellows", "Bellows charges", "Ogre bellows."], 
				["check", "ic_basket", "Basket charges", "Fruit baskets."], 
				["check", "ic_sack", "Sack charges", "Vegetable sacks."], 
				["check", "ic_abyssal", "Abyssal bracelet charges", "Abyssal bracelets."], 
				["check", "ic_chemistry", "Amulet of chemistry charges", "The amulet of chemistry."], 
				["check", "ic_bounty", "Amulet of bounty charges", "The amulet of bounty."], 
				["check", "ic_forging", "Ring of forging charges", "The ring of forging."], 
				["check", "ic_potion", "Potion doses", "The doses left in potions."], 
				["check", "ic_slaughter", "Bracelet of slaughter charges", "The bracelet of slaughter."], 
				["check", "ic_expeditious", "Expeditious bracelet charges", "The expeditious bracelet."], 
				["check", "ic_guthix", "Guthix rest doses", "Guthix rest."], 
				["check", "ic_n_dodgy", "Dodgy necklace notification", "A chat line when the dodgy necklace crumbles."], 
				["check", "ic_n_forging", "Ring of forging notification", "A chat line when the ring of forging melts."], 
				["check", "ic_n_slaughter", "Bracelet of slaughter notification", "A chat line when the bracelet of slaughter crumbles."], 
				["check", "ic_n_expeditious", "Expeditious bracelet notification", "A chat line when the expeditious bracelet crumbles."], 
				["check", "ic_n_chemistry", "Amulet of chemistry notification", "A chat line when the amulet of chemistry crumbles."]]
		"mod_item_prices":
			rows = [["check", "ip_ge", "Show Grand Exchange prices", "The GE price line."], 
				["check", "ip_ha", "Show high alchemy values", "The high alchemy value line."], 
				["check", "ip_each", "Show price each on stacks", "For a stack, the price of one in brackets."], 
				["check", "ip_hide_inventory", "Hide tooltips on inventory items", "Only the bank shows prices."], 
				["check", "ip_profit", "Show high alchemy profit", "High alchemy value less the GE price and a nature rune."], 
				["check", "ip_while_alching", "Show prices while alching", "With High Level Alchemy armed, the inventory shows prices even when hidden."]]
		"mod_hunter":
			rows = [["col", "hu_open", "Open trap", "A set trap waiting for a catch."], 
				["col", "hu_full", "Full trap", "A trap with a catch in it."], 
				["col", "hu_empty", "Empty trap", "A trap that failed or collapsed."], 
				["col", "hu_trans", "Transitioning trap", "A trap closing or being set."]]
		"mod_implings":
			rows = [["check", "imp_spawns", "Show spawn locations", "In Puro-Puro: the spawn points of the types not set to None."], 
				["col", "imp_spawn_col", "Impling spawn color", "The spawn points' colour."], 
				["check", "imp_minimap_names", "Show name on minimap", "Highlighted implings' names by their minimap dots."]]
			for i in range(1, 13):
				var n: String = ["Baby", "Young", "Gourmet", "Earth", "Essence", "Eclectic", "Nature", "Magpie", "Ninja", "Dragon", "Lucky", "Crystal"][i - 1]
				rows.append(["choice", "imp_mode_%d" % i, "%s implings" % n, "None, Highlight (glow, name, minimap colour) or Notify (also a chat line when one comes into view).", ["None", "Highlight", "Notify"]])
				rows.append(["col", "imp_col_%d" % i, "%s impling color" % n, "The colour it is highlighted in."])
		"mod_inventory_grid":
			rows = [["check", "ig_item", "Show item", "Draw the dragged item where it would land."], 
				["check", "ig_grid", "Show grid", "Draw the inventory's slots as a grid while dragging."], 
				["check", "ig_highlight", "Highlight background", "Light up the slot under the mouse."], 
				["col", "ig_grid_col", "Grid color", "The grid's colour."], 
				["col", "ig_hl_col", "Highlight color", "The lit slot's colour."]]
		"mod_inventory_setups":
			rows = [["check", "is_def_filter", "Default filter bank", "A new setup starts with Filter bank on: the bank shows only its items while it is open in the panel."], 
				["check", "is_def_hl", "Default highlight difference", "A new setup starts with Highlight on: slots that differ from it are filled in its colour."], 
				["col", "is_def_col", "Default highlight color", "The colour a new setup highlights in."], 
				["check", "is_def_unord", "Default highlight unordered", "A new setup starts with Unordered on: only the items you lack are marked, wherever they sit."], 
				["check", "is_def_fuzzy", "Default fuzzy", "New setups' items match any variant: a glory of any charge, a potion of any dose."], 
				["choice", "is_def_stack", "Default stack compare", "New setups' items are marked by their count: Standard when it differs, Less than when you have fewer, Greater than when more.", ["None", "Standard", "Less than", "Greater than"]], 
				["choice", "is_layout", "Bank filter layout", "Preset: the bank lays the setup out as you wear and carry it, with what you lack greyed. Plain: only what the bank holds, one after another.", ["Preset", "Plain"]], 
				["choice", "is_view", "Panel view", "How the list shows the setups.", ["Standard", "Compact", "Icon"]], 
				["choice", "is_sort", "Sorting mode", "The list in your order (move setups with a right click) or A to Z.", ["Default", "Alphabetical"]], 
				["check", "is_sections", "Section mode", "Group the list into sections (right click a setup to add it to one)."], 
				["check", "is_gi_hl", "Highlight ground items", "Items on the ground that the open setup has get their menu name in a colour of their own (for a pile you dropped)."], 
				["col", "is_gi_col", "Ground item color", "That colour."], 
				["check", "is_gi_swap", "Swap ground item menu", "The open setup's items come first in the Take menu of a pile."]]
		"mod_inventory_tags":
			rows = [["check", "itag_outline", "Outline", "Outline tagged items in their colour."], 
				["check", "itag_underline", "Underline", "A line under tagged items."], 
				["check", "itag_fill", "Fill", "Fill tagged items with their colour."], 
				["num", "itag_fill_opacity", "Fill opacity", "How strong the fill is, 0 to 255."]]
		"mod_boosts":
			rows = [["choice", "bo_show", "Display boosts", "Which skills to list.", ["None", "Combat", "Non-combat", "Both"]], 
				["check", "bo_relative", "Show relative boosts", "Show the difference (+4) instead of boosted/real (103/99)."], 
				["check", "bo_infobox", "Display infoboxes", "Each boost as a box in the infobox bar."], 
				["check", "bo_panel", "Display panel", "The boosts as a list in a box of their own."], 
				["check", "bo_compact", "Compact display", "The list: only each skill's icon and value."], 
				["choice", "bo_next", "Next restore", "When to show the time to the next restore tick (it lowers boosts and raises drained levels).", ["Always", "Changed", "Never"]], 
				["num", "bo_threshold", "Boost threshold", "A boost at or under this many levels is drawn yellow (0: only no boost)."], 
				["check", "bo_notify", "Notify on boost threshold", "A chat line when a boost falls to the threshold."]]
		"mod_ping_graph":
			var labels: Array = preload("res://ping_graph_ui.gd").NAMES
			rows = [["choice", "pg_display", "Display", "The graph with its labels, only the labels, only your ping as one number, or only the graph.", ["Graph and text", "Text only", "Ping only", "Graph only"]], 
				["choice", "pg_tl", "Top left label", "What the top left corner says. Max, min and average are of the pings on the graph (the last 100).", labels], 
				["choice", "pg_tr", "Top right label", "What the top right corner says.", labels], 
				["choice", "pg_bl", "Bottom left label", "What the bottom left corner says.", labels], 
				["choice", "pg_br", "Bottom right label", "What the bottom right corner says.", labels], 
				["check", "pg_simple", "Simple labels", "Only the numbers, without Ping: or Max: before them."], 
				["choice", "pg_font", "Font", "The labels' font.", ["Regular", "Small", "Bold"]], 
				["choice", "pg_size", "Graph size", "How big the graph is.", ["Small", "Normal", "Large"]], 
				["choice", "pg_every", "Ping every", "How often to measure. Less often makes the graph cover more time.", ["1 second", "2 seconds", "5 seconds"]], 
				["choice", "pg_by_ping", "Color by ping", "Green for a good ping, red over the ping threshold, yellow between.", ["Off", "Text", "Text and line"]], 
				["num", "pg_good", "Good ping (ms)", "Pings up to this are green."], 
				["col", "pg_text_col", "Text color", "The labels' colour (with Color by ping off, and for the labels that are not pings)."], 
				["col", "pg_line_col", "Graph line color", "The line's colour (unless Color by ping is on Text and line)."], 
				["check", "pg_box", "Box background", "The dark box behind it all."], 
				["check", "pg_graph_box", "Graph background", "The darker panel behind the graph."], 
				["check", "pg_range", "Scale between max and min", "The graph covers only the range between your highest and lowest ping, so small changes show."], 
				["check", "pg_margin", "Remove margins", "The graph reaches the edges of the box."], 
				["check", "pg_updates", "Graph world updates", "Graph the longest gap between the server's world updates instead of your ping. They come 30 times a second, so about 33 ms is normal."], 
				["num", "pg_warn_ping", "Ping threshold (ms)", "A ping over this is a warning, for the settings below."], 
				["num", "pg_warn_gap", "Update threshold (ms)", "A gap between world updates over this is a warning too."], 
				["check", "pg_warn_hold", "Persisting warning", "The warning stays until every value on the graph is under its threshold."], 
				["check", "pg_warn_only", "Hide unless warning", "Only show the box during a warning."], 
				["check", "pg_warn_text", "Swap text color", "The labels take the warning colour during a warning."], 
				["check", "pg_warn_line", "Swap line color", "The line takes the warning colour during a warning."], 
				["check", "pg_warn_box", "Swap box color", "The box takes the warning colour during a warning."], 
				["col", "pg_warn_col", "Warning color", "The colour those three take."], 
				["check", "pg_spikes", "Graph time outs", "A ping without an answer before the next one is drawn as a spike to the top of the graph."], 
				["num", "pg_limit", "Time out limit", "After this many pings in a row without an answer, the ping reads -."]]
		"mod_ground_items":
			rows = [["items", "gi_highlighted", "Highlighted items", "Search for items to add, or edit the list: * matches any letters (Rune*), > 5 or < 5 after a name sets the amount. Hold Alt and click an item to add it."], 
				["items", "gi_hidden", "Hidden items", "Search for items to hide, or edit the list as above. Hold Alt and right click an item to add it."], 
				["check", "gi_hl_only", "Show highlighted items only", "Draw only the items on your highlighted list."], 
				["check", "gi_keep_untradeable", "Do not hide untradeables", "Untradeable items are never hidden by the value setting."], 
				["check", "gi_menu_hide", "Hide hidden items in the menu", "Hidden items are left out of the Take menu, and F does not pick them up."], 
				["check", "gi_menu_sort", "Sort the menu by value", "The Take menu lists the most valuable item first."], 
				["choice", "gi_price", "Price display mode", "Which prices follow an item's name.", ["High Alchemy", "Grand Exchange", "Both", "Off"]], 
				["choice", "gi_hl_mode", "Item highlight mode", "Colour items over the ground, in the Take menu, or both.", ["None", "Overlay", "Take menu", "Both"]], 
				["choice", "gi_value_mode", "Highlight value", "Which value picks an item's colour (the Loot Beams' tiers: 10K, 50K, 250K, 1M).", ["High Alchemy", "Grand Exchange", "Highest"]], 
				["choice", "gi_hide_under", "Hide under value", "Hide items worth less than this by both prices.", ["Off", "100", "1K", "5K", "10K", "50K", "100K", "1M"]], 
				["col", "gi_default_col", "Default items", "The colour of items under every value tier."], 
				["col", "gi_hl_col", "Highlighted items", "The colour of items on your highlighted list."], 
				["col", "gi_hidden_col", "Hidden items", "The colour of hidden items while Alt is held."], 
				["choice", "gi_ownership", "Ownership filter", "All items, the items you can take, or only your own drops.", ["All", "Takeable", "Drops"]], 
				["num", "gi_double_tap", "Double-tap delay", "Milliseconds between two Alt taps that hide every label (0: off)."], 
				["choice", "gi_timers", "Despawn timer", "A pie or countdown by each item: green while only you see it, yellow once anyone can.", ["Off", "Pie", "Ticks", "Seconds"]], 
				["check", "gi_outline", "Text outline", "An outline around the text instead of a shadow."], 
				["check", "gi_hl_beams", "Highlighted item lootbeams", "Highlighted items get the Loot Beams' pale beam."]]
		"mod_loot_beams":
			rows.append(["items", "lb_items", "Always show these items", "Search for items to add, or edit their comma-separated names. Each gets a pale beam wherever it lies, whatever it is worth."])
		"mod_bank":
			rows = [["check", "bk_ge", "Show Grand Exchange price", "The bank's G.E. value in its title (EX)."], 
				["check", "bk_ha", "Show high alchemy price", "The bank's high alchemy value in its title (HA)."], 
				["check", "bk_exact", "Show exact bank value", "The whole number instead of 1.2M."], 
				["check", "bk_rc_inv", "Disable left-click bank inventory", "Deposit inventory only from its right-click menu."], 
				["check", "bk_rc_worn", "Disable left-click bank equipment", "Deposit worn items only from its right-click menu."], 
				["check", "bk_rc_ph", "Disable left-click placeholders", "Always set placeholders only from its right-click menu."], 
				["check", "bk_pin_keys", "Keyboard bank PIN", "Type the bank PIN with the number keys."]]
		"mod_bank_memory":
			rows = [["check", "bm_tooltips", "Show tooltips", "Show count of items in bank on item tooltips."]]
		"mod_xp_drop":
			rows = [["check", "xd_hide_icons", "Hide skill icons", "Drops show only the number."], 
				["col", "xd_std_col", "Standard color", "The drop's colour when no prayer is active."], 
				["col", "xd_melee_col", "Melee prayer color", "Attack, Strength and Defence drops while a melee prayer is on."], 
				["col", "xd_range_col", "Range prayer color", "Ranged drops while a ranged prayer is on."], 
				["col", "xd_mage_col", "Mage prayer color", "Magic drops while a magic prayer is on."]]
		"mod_bossing_info":
			var goal_lines: = ["Kills done", "Kills left", "KPH", "TTG"]
			rows = [["check", "bi_overlay", "Enable Overlay", "An on-screen box with the session's numbers."], 
				["check", "bi_infobox", "Display Infobox", "An infobox with the boss's picture and one number; hover it for the session."], 
				["choice", "bi_infobox_content", "Infobox Content", "What number the infobox shows.", ["KPH", "Kills this session", "Session time", "Avg kill", "Fastest kill", "Idle time"]], 
				["check", "bi_avg", "Average Kill Time", "Shows the average kill time."], 
				["check", "bi_fastest", "Fastest Kill", "Shows the fastest kill this session."], 
				["check", "bi_kills", "Kills This Session", "Shows the kills this session."], 
				["check", "bi_session", "Session Time", "Shows the session's time."], 
				["check", "bi_idle", "Idle Time", "Shows the time between kills (when every kill was timed)."], 
				["check", "bi_goals_panel", "Display Boss Goals Panel", "The Boss Goals card on the tab (right click it to set a goal)."], 
				["check", "bi_goals_overlay", "Display Boss Goals Overlay", "An on-screen box with the goal's progress."], 
				["check", "bi_relative", "Display relative kills", "The goal bar counts from 0 instead of the start kill count."], 
				["choice", "bi_goal_top", "Boss Goals Top", "The goal box's top line.", goal_lines], 
				["choice", "bi_goal_bottom", "Boss Goals Bottom", "The goal box's bottom line.", goal_lines], 
				["check", "bi_kill_time", "Kill Duration", "Says each kill's time in chat (when the boss does not say its own)."], 
				["check", "bi_output", "Output Info", "Says the session's numbers in chat when it ends or switches."], 
				["check", "bi_kph_chat", "Kph In Chat Box", "Says the kills per hour in chat after every kill."], 
				["num", "bi_timeout", "Session Timeout", "Minutes after the last kill before the session ends. 0 turns it off."], 
				["choice", "bi_kph_method", "KPH Calc", "Precise (one decimal), rounded, rounded up or rounded down.", ["Precise", "Rounded", "Round up", "Traditional"]], 
				["choice", "bi_loot", "Loot Display", "The loot of this session or of all time.", ["Session", "All time"]], 
				["choice", "bi_dks", "Dagannoth Selector", "Which Dagannoth King to track; Kings tracks all three as one.", ["Rex", "Prime", "Supreme", "Kings"]]]
		"mod_xp_tracker":
			var labels: = ["TTL", "XP Gained", "XP/hr", "XP Left", "Actions", "Actions/hr", "Actions Done"]
			var bars: = ["Percentage", "Time to level", "Hours to level"]
			rows = [["check", "xt_save", "Save between sessions", "Keeps the trackers on this computer between sessions."], 
				["check", "xt_hide_maxed", "Hide maxed skills", "Level 99 skills are no longer tracked."], 
				["check", "xt_logout_pause", "Pause on logout", "Skills pause while you are logged out."], 
				["check", "xt_levels", "Show intermediate level markers", "Marks the levels in between on the progress bar."], 
				["num", "xt_pause_after", "Auto pause after", "Minutes without XP before a skill pauses while in game. 0 turns it off."], 
				["num", "xt_reset_after", "Auto reset after", "Minutes without XP before a skill's per hour rates reset while in game. 0 turns it off."], 
				["choice", "xt_label1", "Top-left XP info label", "What the top left of a skill's box shows.", labels], 
				["choice", "xt_label2", "Top-right XP info label", "What the top right of a skill's box shows.", labels], 
				["choice", "xt_label3", "Bottom-left XP info label", "What the bottom left of a skill's box shows.", labels], 
				["choice", "xt_label4", "Bottom-right XP info label", "What the bottom right of a skill's box shows.", labels], 
				["choice", "xt_bar", "Progress bar label", "The progress bar shows the percentage done or the time to the next level.", bars], 
				["choice", "xt_tip", "Tooltip label", "The progress bar's tooltip shows the percentage done or the time to the next level.", bars], 
				["check", "xt_recent", "Move recently trained skills to top", "The skill that gained XP last goes to the top."]]
		"mod_gotr":
			rows = [["check", "gr_guardians", "Outline active guardians", "The two altars open now, on their guardians."], 
				["check", "gr_icons", "Show Rune Icons", "The open altars' runes over their guardians."], 
				["check", "gr_timers", "Altar timers", "The seconds until the altars change, under the runes."], 
				["check", "gr_by_tier", "Color guardians by cell tier", "Colour the guardians by the cell their altar gives."], 
				["check", "gr_unusable", "Recolor Unusable Guardians", "Guardians above your Runecraft level in their own colour."], 
				["check", "gr_great", "Outline Great Guardian", "While you hold guardian stones."], 
				["check", "gr_cell_table", "Outline cell table", "The Uncharged cells while you have none."], 
				["check", "gr_pool", "Outline deposit pool", "The Deposit Pool while you hold runes."], 
				["check", "gr_piles", "Outline essence piles", "With a chisel and an overcharged cell, when a rift guardian can be made."], 
				["check", "gr_portal", "Outline portal", "The huge-remains portal while it is open."], 
				["check", "gr_portal_timer", "Portal timer", "The seconds left over the huge-remains portal."], 
				["col", "gr_main_col", "Main outline", "The Great Guardian, cell table and Deposit Pool."], 
				["col", "gr_elem_col", "Elemental outline", "The elemental guardian."], 
				["col", "gr_cat_col", "Catalytic outline", "The catalytic guardian."], 
				["col", "gr_weak_col", "Weak outline", "By cell tier: weak."], 
				["col", "gr_medium_col", "Medium outline", "By cell tier: medium."], 
				["col", "gr_strong_col", "Strong outline", "By cell tier: strong."], 
				["col", "gr_over_col", "Overcharged outline", "By cell tier: overcharged."], 
				["col", "gr_unusable_col", "Unusable Guardian Colors", "Guardians above your level."], 
				["col", "gr_pile_col", "Essence pile outline", "The essence piles."], 
				["check", "gr_panel", "Show Points Overlay", "Time to start or since the portal, and your reward points."], 
				["check", "gr_potential", "Show potential points", "Your points plus this game's energy."], 
				["check", "gr_potential_col", "Highlight potential points", "Green when balanced, red when not."], 
				["col", "gr_balanced_col", "Balanced potential color", "Elemental and catalytic even."], 
				["col", "gr_unbalanced_col", "Unbalanced potential color", "Elemental and catalytic apart."], 
				["check", "gr_notify_portal", "Notify on portal spawn", "A chat line when a huge-remains portal opens."], 
				["check", "gr_notify_start", "Notify before game start", "A chat line before the next game."], 
				["num", "gr_start_secs", "Before game seconds", "Seconds before the start (0: at the start)."], 
				["check", "gr_notify_altar", "Notify before first altar", "A chat line before the first altars open."], 
				["num", "gr_altar_secs", "First altar seconds", "Seconds before the first altars (0: as they open)."], 
				["check", "gr_notify_frags", "Notify on Guardian Fragments", "A chat line when you reach the amount below."], 
				["num", "gr_frags", "Guardian Fragments", "Fragments to reach (0: off)."], 
				["text", "gr_notify_altars", "Notify on guardians", "Altars to call out when they open, e.g. Nature, Law."], 
				["choice", "gr_notify_when", "Notify on", "When the altars above are called out.", ["Always", "With guardian essence", "With a full pack"]]]
		"mod_zalcano":
			rows = [["check", "zl_players", "Show amount of players in the room", "The players in Zalcano's prison."], 
				["check", "zl_health", "Show Zalcano health & phase", "Her health, the phase, and her armour while she stands."], 
				["check", "zl_damage", "Show damage dealt by player", "Your armour and total damage against the reward thresholds."], 
				["check", "zl_seed", "Show chance of getting tool seed", "Your chance of the tool seed this kill, as the server rolls it."]]
		"mod_house_thieving":
			rows = [["check", "ht_distract_box", "When Distracted Overlay", "The time since the last urchin distraction you saw."], 
				["check", "ht_owner_box", "Owner Returning Overlay", "The empty house and the time until its owner is back."], 
				["check", "ht_bonus_box", "Bonus chest Overlay", "In a house: the time since your last bonus chest."], 
				["check", "ht_mute_statue", "Disable Bonus Item Sounds", "No sound for a blessed statuette or jewellery in a house."], 
				["check", "ht_no_flash", "Disable Icon Flashing", "The distracted citizen's icon stays on instead of flashing."], 
				["check", "ht_arrow", "Use Arrow Icon", "A flashing arrow over the distracted citizen instead of the Thieving icon."], 
				["check", "ht_say_distract", "Notify: Distracted", "A chat line when a Wealthy citizen is being distracted."], 
				["num", "ht_say_since", "Notify: seconds since", "A chat line this many seconds after the last distraction (0: never). Needs Notify: Distracted."], 
				["check", "ht_say_bonus", "Notify: Bonus Chest", "A chat line when a bonus chest appears."], 
				["check", "ht_say_owner", "Notify: Owner Returning", "A chat line when the owner is at the door and you are inside."], 
				["check", "ht_say_empty", "Notify: Empty Container", "A chat line when there is nothing left to take where you search."], 
				["check", "ht_doors", "Locked Doors", "The door of the house ready to be robbed."], 
				["check", "ht_windows", "Escape Window", "The houses' escape windows."], 
				["check", "ht_citizens", "Wealthy Citizens", "The Wealthy citizens."], 
				["check", "ht_distracted", "Distracted Citizens", "The citizen being distracted, with the Thieving icon and its seconds left."], 
				["check", "ht_owners", "Home Owners", "Lavinia, Victor and Caius."], 
				["check", "ht_bonus", "Bonus Chests", "Your shining bonus chest."], 
				["check", "ht_all_chests", "All Chests", "Every chest, wardrobe and jewellery case in the houses."], 
				["col", "ht_door_col", "Locked Doors color", "The locked door's outline."], 
				["col", "ht_window_col", "Escape Window color", "The escape windows' outline."], 
				["col", "ht_citizen_col", "Wealthy Citizens color", "The Wealthy citizens' outline."], 
				["col", "ht_distract_col", "Distracted color", "The distracted citizen's outline and timer."], 
				["col", "ht_owner_col", "Home Owners color", "The house owners' outline."], 
				["col", "ht_bonus_col", "Bonus Chests color", "The bonus chest's outline."], 
				["col", "ht_chest_col", "All Chests color", "The other chests' outline."], 
				["check", "ht_in_house_box", "Distracted Counter in House", "The distraction time while you are in Lavinia's house."], 
				["check", "ht_in_house_icon", "Distracted Notice in House", "The distracted citizen's icon, and its chat line, while you are in a house."]]
		"mod_did_i_compost":
			rows = [["choice", "dc_size", "Compost icon size", "The size of the icon over a patch.", ["Large", "Medium", "Small"]], 
				["check", "dc_needs", "Show needs compost", "A grey icon over your raked empty or growing patches that have no compost yet."], 
				["check", "dc_applied", "Show applied compost", "The compost's icon over patches that already have compost."]]
		"mod_tempoross":
			rows = [["check", "tr_reward", "Show Reward Count", "Your reward permits, in the Ruins of Unkah."], 
				["choice", "tr_fires", "Highlight Fires", "Fires and storm clouds outlined, with the time to a fire or its spread.", ["Off", "Pie", "Ticks", "Seconds"]], 
				["col", "tr_fire_col", "Fire Color", "The fires' and clouds' tiles."], 
				["check", "tr_cloud_notify", "Storm Cloud Notification", "A chat line when storm clouds roll in."], 
				["check", "tr_double", "Highlight Double Fishing Spot", "The spot with jumping fish and the time it has left."], 
				["col", "tr_double_col", "Double Spot Color", "The double spot's tile."], 
				["check", "tr_double_notify", "Double Spot Notification", "A chat line when a double spot appears."], 
				["choice", "tr_wave", "Enable Wave Timer", "The time until a wave hits, on the masts and totem poles.", ["Off", "Pie", "Ticks", "Seconds"]], 
				["col", "tr_wave_col", "Wave Timer Color", "The timer while you are untethered."], 
				["col", "tr_tied_col", "Tethered Color", "The timer on the mast or totem you are tied to."], 
				["col", "tr_broken_col", "Broken Pole Color", "The timer on a broken mast or totem pole."], 
				["check", "tr_wave_notify", "Wave Incoming Notification", "A chat line when a wave closes in."], 
				["check", "tr_fish", "Show fish amount", "Your raw and cooked fish, and all of them."], 
				["check", "tr_damage", "Show damage", "The energy your fish take off Tempoross."], 
				["check", "tr_phase", "Show phases", "Which phase of Tempoross you are on."], 
				["check", "tr_vuln_notify", "Vulnerable Notification", "A chat line when Tempoross is vulnerable."], 
				["check", "tr_storm_notify", "Storm Intensity Notification", "A chat line when the storm passes the percentage below."], 
				["num", "tr_storm_pct", "Storm Intensity Percentage", "The storm's percentage for the notice (90: 90 %)."]]
		"mod_wintertodt":
			rows = [["check", "wt_overlay", "Show overlay", "The box with what you are doing and your roots' points."], 
				["col", "wt_damage_col", "Damage notification", "The colour of the Wintertodt's damage lines in chat."]]
		"mod_anti_drag":
			rows = [["num", "ad_delay_ms", "Drag delay (ms)", "How long to hold before an item drags, in milliseconds. 100 means 100 ms."], 
				["check", "ad_shift", "On shift only", "The delay applies only while Shift is held."], 
				["check", "ad_ctrl", "Disable on control pressed", "Holding Ctrl skips the delay."], 
					["check", "ad_bank_off", "Disable in bank", "No drag delay while the bank is open, so bank items drag at once."]]
		"mod_spec_counter":
			rows = [["check", "sc_notify", "Threshold notifications", "A chat line when a weapon's special attack count reaches its threshold."], 
				["check", "sc_drops", "Spec drops", "The weapon and the hit rise over your head when a special attack hits."], 
				["check", "sc_drop_miss", "Spec drop misses", "A spec drop for a special attack that misses, too."], 
				["col", "sc_drop_col", "Spec drop color", "Text color for spec drops."], 
				["check", "sc_infobox", "Infobox", "Adds an infobox counting special attacks."], 
				["check", "sc_drain", "Show defence drain infobox", "If infoboxes are on, a defence drain percentage infobox for the Dragon warhammer and Elder maul."], 
				["num", "sc_t_dwh", "Dragon warhammer", "Threshold for Dragon warhammer (0 to disable)."], 
				["num", "sc_t_elder", "Elder maul", "Threshold for Elder maul (0 to disable)."], 
				["num", "sc_t_arclight", "Arclight", "Threshold for Arclight (0 to disable)."], 
				["num", "sc_t_darklight", "Darklight", "Threshold for Darklight (0 to disable)."], 
				["num", "sc_t_emberlight", "Emberlight", "Threshold for Emberlight (0 to disable)."], 
				["num", "sc_t_bgs", "Bandos godsword", "Threshold for Bandos godsword (0 to disable)."], 
				["num", "sc_t_bulwark", "Dinh's bulwark", "Threshold for Dinh's bulwark (0 to disable)."], 
				["num", "sc_t_ayak", "Eye of Ayak", "Threshold for Eye of Ayak (0 to disable)."]]
		"mod_friend_notes":
			rows = [["check", "fn_icons", "Show icons", "Show icons on friend or ignore list."]]
		"mod_loot_tracker":
			rows = [["choice", "lt_price", "Price type", "Which price the totals use.", ["Grand Exchange", "High Alchemy"]], 
				["check", "lt_show_type", "Show price type", "Shows GE or HA next to the total."], 
				["check", "lt_chat", "Chat message for kills", "A chat line with the name, what the kill was worth and its items, and a boss's kill count."], 
				["text", "lt_sources", "Ignored loot sources", "Names separated by commas, such as: Goblin, Barrows. Right click a heading in the Loot Tracker to add one."], 
				["items", "lt_items", "Ignored items", "Search for items to ignore, or edit their comma-separated names. Right click an item in the Loot Tracker to add one."]]
		"mod_agility":
			rows = [["check", "ag_clickboxes", "Show clickboxes", "Box the next course interaction, including invisible gaps. Course entries only appear nearby."], 
				["check", "ag_lap_count", "Show lap count", "Enable/disable the lap counter."], 
				["num", "ag_lap_timeout", "Hide lap count", "Minutes without a lap until the lap counter hides."], 
				["check", "ag_laps_goal", "Show laps until goal", "Laps left until your next Agility level."], 
				["check", "ag_laps_hour", "Show laps per hour", "How many laps you can expect to complete per hour."], 
				["col", "ag_col", "Overlay color", "Color of the obstacle and shortcut outlines."], 
				["check", "ag_marks", "Highlight marks of grace", "Outline the tiles of marks of grace you can pick up."], 
				["col", "ag_mark_col", "Mark highlight color", "Color of highlighted marks of grace (the obstacles take it while one lies on the course)."], 
				["check", "ag_shortcuts", "Highlight agility shortcuts", "Outline agility shortcuts: orange when above your level."], 
				["check", "ag_arena_notify", "Agility Arena notifier", "A chat line when the ticket moves in the Agility Arena."], 
				["check", "ag_arena_timer", "Agility Arena timer", "An infobox with the time until the ticket moves."]]
		"mod_entity_hider":
			rows = [["check", "eh_others", "Hide others", "Other players are hidden (never in the Wilderness, a PvP area, or one you may fight)."], 
				["check", "eh_friends", "Hide friends", "Players on your friends list are hidden."], 
				["check", "eh_channel", "Hide chat-channel members", "Members of your chat-channel are hidden."], 
				["check", "eh_clan", "Hide clan chat members", "Members of your clan are hidden."], 
				["check", "eh_ignores", "Hide ignores", "Players on your ignore list are hidden."], 
				["check", "eh_self", "Hide local player", "Your own character is hidden."], 
				["check", "eh_npcs", "Hide NPCs", "Every npc is hidden (the ones below have their own setting)."], 
				["text", "eh_npc_names", "Hide NPCs by name", "Npc names separated by commas, such as: Goblin, Cow. Only these npcs are hidden."], 
				["check", "eh_pets", "Hide others' pets", "Other players' pets are hidden."], 
				["check", "eh_attackers", "Hide attackers", "Npcs attacking you are hidden (players never are)."], 
				["check", "eh_projectiles", "Hide projectiles", "Arrows, spells and other projectiles are hidden."], 
				["check", "eh_dead", "Hide dead NPCs", "Npcs are hidden once they die."], 
				["check", "eh_thralls", "Hide thralls", "Thralls are hidden."], 
				["check", "eh_random", "Hide others' random events", "Other players' random event npcs are hidden."]]
		"mod_ground_markers":
			rows = [["col", "gm_col", "Tile color", "The default color for marked tiles."], 
				["num", "gm_alpha", "Tile color opacity", "How solid the default color is: 0 (see-through) to 255 (solid)."], 
				["check", "gm_remember", "Remember color per tile", "Changing the tile color leaves the tiles already marked as they are. Off: every tile takes the tile color."], 
				["check", "gm_minimap", "Draw tiles on minimap", "Outline the marked tiles on the minimap."], 
				["check", "gm_share", "Show import/export/clear options", "Show the Import, Export, and Clear options on the world map orb's right-click menu."], 
				["num", "gm_border", "Border width", "Width of the marked tile border, 0 to 50."], 
				["num", "gm_fill", "Fill opacity", "Opacity of the tile fill color: 0 (see-through) to 255 (black)."]]
		"mod_better_teleport_menu":
			rows = [["check", "bt_numpad", "Alias Numpad keys", "Treat numpad keys as their number row variants."], 
				["check", "bt_alt_names", "Alternate names", "The portal nexus shows readable names: Canifis for Kharyrll, Graveyard of Shadows for Carrallanger."]]
		"mod_better_npc_highlight":
			var styles: = ["Tile", "True tile", "SW tile", "SW true tile", "Hull", "Area", "Outline", "Clickbox", "None"]
			rows = [["choice", "bn_tag_style", "Tag style", "The style an npc tagged with Shift + right click gets (None: no tagging).", styles], 
				["col", "bn_global_col", "Global color", "The colour of every style set to use the global colour."]]
			for s in BETTER_NPC:
				rows.append_array([["check", "bn_" + s[0], s[1] + " highlight", "Draw the " + s[1].to_lower() + " style."], 
					["text", "bn_%s_names" % s[0], s[1] + " names", "Npc names separated by commas; * matches anything (goblin*), :1 to :5 or :#ff0000 after a name picks its colour."], 
					["text", "bn_%s_ids" % s[0], s[1] + " IDs", "Npc ids separated by commas, with :1 to :5 or :#ff0000 for a colour."], 
					["check", "bn_%s_global" % s[0], s[1] + ": global color", "Use the global colour instead of the one below."], 
					["col", "bn_%s_col" % s[0], s[1] + " color", "The " + s[1].to_lower() + " colour."]])
				if s[3]:
					rows.append(["num", "bn_%s_width" % s[0], s[1] + " width", "The line width, 0 to 50."])
			rows.append_array([["check", "bn_slayer", "Slayer task highlight", "Your Slayer task's npcs in the task colour."], 
				["check", "bn_slayer_dep", "Deprioritize task", "Npcs on your lists keep their own style over the task's."], 
				["choice", "bn_task_style", "Slayer highlight style", "The style task npcs get.", styles], 
				["col", "bn_task_col", "Task color", "The colour of task npcs."]])
			for i in range(1, 6):
				rows.append(["col", "bn_preset_%d" % i, "Preset color %d" % i, "The colour a list entry ending in :%d gets." % i])
			rows.append_array([["check", "bn_ignore_dead", "Ignore dead NPCs", "Highlights go out when an npc dies."], 
				["text", "bn_dead_names", "Ignore dead: except names", "These names stay lit while they die."], 
				["text", "bn_dead_ids", "Ignore dead: except IDs", "These ids stay lit while they die."], 
				["choice", "bn_distance", "Render distance", "Only npcs this close are highlighted.", ["Short", "Medium", "No limit"]], 
				["check", "bn_pets", "Highlight pets", "Pets on your lists are highlighted too."], 
				["choice", "bn_respawn", "Respawn timer", "A listed npc's spawn tile and the time to its respawn, once it has been seen to respawn.", ["Off", "Ticks", "Seconds"]], 
				["col", "bn_respawn_col", "Respawn time color", "The timer's colour."], 
				["col", "bn_respawn_line", "Respawn tile color", "The spawn tile's colour."], 
				["num", "bn_respawn_width", "Respawn tile width", "The spawn tile's line width, 1 to 10."], 
				["text", "bn_display", "Display names", "Names (with *) of highlighted npcs that show their name over them."], 
				["choice", "bn_minimap", "Highlight minimap", "Highlighted npcs on the minimap: a coloured dot, their name, or both.", ["Off", "Dot", "Name", "Both"]], 
				["check", "bn_hide_tag", "Hide tag option", "Shift + right click no longer tags."]])
	return rows




static var _defaults: = {}

static func defaults() -> Dictionary:
	if not _defaults.is_empty():
		return _defaults
	var out: = {"lb_items": ""}
	for skill in preload("res://immersive_activity.gd").SKILLS:
		out["isk_" + skill.to_lower()] = skill != "Cooking"
	out.merge(EXTRA)
	out.merge(BETTER_NPC_EXTRA)
	for s in BETTER_NPC:
		out["bn_" + s[0]] = true
		out["bn_%s_names" % s[0]] = ""
		out["bn_%s_ids" % s[0]] = ""
		out["bn_%s_global" % s[0]] = s[2]
		out["bn_%s_col" % s[0]] = "#00ffff"
		out["bn_%s_width" % s[0]] = 2
	for m in LOOT:
		out[m[0]] = m[3]
	for m in LIST:
		out[m[0]] = m[3]
	for m in SAILING:
		out[m[0]] = m[3]
	for m in TIMERS:
		out[m[0]] = m[3]
	for m in GLOBES:
		out[m[0]] = m[3]
	for m in SKILLBARS:
		out[m[0]] = m[3]
	for m in RUNECRAFT:
		out[m[0]] = m[3]
	out.make_read_only()
	_defaults = out
	return out



static func auto_loot_blocked(main) -> bool:
	if main == null or not ("player" in main) or not ("in_overworld" in main) or not main.in_overworld or main.player == null:
		return false
	var p = main.player
	var at: Vector2 = p.pos
	return p.level == 0 and at.x >= 3037.0 and at.x < 3055.0 and - at.y >= 3372.0 and - at.y < 3386.0


static func on(side: Node, key: String) -> bool:
	if side == null:
		return true
	var v = side.settings.get(key)
	return bool(defaults().get(key, true) if v == null else v)
