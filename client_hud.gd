extends RefCounted




const US: = preload("res://ui_scale.gd")
const UiFont: = preload("res://ui_font.gd")
const Binds: = preload("res://binds.gd")

const SPELL_HOME: = Vector2(24, 110)
const TARGET_HOME: = Vector2(8, 30)
const SPELL_BOX: = Vector2(260, 60)
const SPELL_CELL: = 40.0
const SPELL_GRID_Y: = 64.0
const SPELL_SIZE: = Vector2(260, 126)
const SPELL_GRID: = 6
const SPELL_EDGE: = Color(0.45, 0.72, 1.0)
const SPELL_BAD: = Color(1.0, 0.4, 0.3)

var main: Node3D
var _target: Control
var spell_box: Control
var _spell_frame: StyleBoxFlat
var _spell_icon: TextureRect
var _spell_name: Label
var _spell_note: Label
var _grid_cells: Array = []
var _powered: = false
var _grid_hint: Label


func _init(game: Node3D) -> void :
	main = game



func _update_target() -> void :
	var key: Variant = main.player.lock_key if main.player != null else null
	var n: Dictionary = main.npcs.npcs.get(key, {}) if key != null and main.npcs != null else {}
	if n.is_empty() or main.npcs.target_mode != main.npcs.TARGET_FRAME or int(n["id"]) >= main.npcs.PVP_TYPE_BASE:
		if _target.visible:
			_target.hide_target()
		return
	var id: = int(n["id"])

	var shown_hp: int = 0 if n.has("meter") and int(n["meter"].x) == 0 else int(n["hp"])
	_target.show_target(id, str(main.npcs.names.get(id, "")), int(main.npcs.levels.get(key, 1)), main.npcs.my_level, shown_hp, int(n["maxhp"]))


func build() -> void :
	var layer: = CanvasLayer.new()
	main.hud_layer = layer
	main.add_child(layer)
	preload("res://ui_front.gd").watch(layer)
	main.flash = preload("res://tint_rect.gd").new()
	main.flash.color = Color(1, 0, 0, 0)
	main.flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	main.flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(main.flash)
	main.death_label = Label.new()
	main.death_label.text = "Oh dear, you are dead!"
	UiFont.hud(main.death_label, 48, Color(1.0, 0.1, 0.1))
	main.death_label.set_anchors_preset(Control.PRESET_CENTER)
	main.death_label.position = Vector2(480, 300)
	main.death_label.visible = false
	layer.add_child(main.death_label)
	_target = preload("res://target_frame.gd").new()
	_target.position = TARGET_HOME
	_target.visible = false
	layer.add_child(_target)
	_build_spell_box(layer)


func _build_spell_box(layer: CanvasLayer) -> void :
	spell_box = Control.new()
	spell_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spell_box.size = SPELL_SIZE
	spell_box.visible = false
	layer.add_child(spell_box)
	var back: = Panel.new()
	_spell_frame = StyleBoxFlat.new()
	_spell_frame.bg_color = Color(0.04, 0.07, 0.16, 0.88)
	_spell_frame.set_border_width_all(2)
	_spell_frame.border_color = SPELL_EDGE
	_spell_frame.set_corner_radius_all(4)
	_spell_frame.shadow_color = Color(SPELL_EDGE, 0.45)
	_spell_frame.shadow_size = 6
	back.add_theme_stylebox_override("panel", _spell_frame)
	back.size = SPELL_BOX
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spell_box.add_child(back)
	_spell_icon = TextureRect.new()
	_spell_icon.position = Vector2(6, (SPELL_BOX.y - 36.0) / 2.0)
	_spell_icon.size = Vector2(36, 36)
	_spell_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_spell_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_spell_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spell_box.add_child(_spell_icon)
	_spell_name = Label.new()
	_spell_name.position = Vector2(50, 2)
	UiFont.hud(_spell_name, 24, Color(1.0, 0.95, 0.75))
	spell_box.add_child(_spell_name)
	_spell_note = Label.new()
	_spell_note.position = Vector2(50, 28)
	UiFont.hud(_spell_note, 16, Color(0.75, 0.85, 0.95))
	spell_box.add_child(_spell_note)
	_build_spell_grid()




func _build_spell_grid() -> void :
	var spells: Array = preload("res://side_panels.gd").SPELLS
	var icons: Dictionary = preload("res://side_panels.gd").STD2_ICON
	var best: Array = []
	for sp in spells:
		if int(sp[5]) >= 0 or icons.has(int(sp[0])):
			best.append(sp)
	best.sort_custom( func(a, b): return int(a[2]) > int(b[2]))
	for i in mini(SPELL_GRID, best.size()):
		var id: = int(best[i][0])
		var cell: = Panel.new()
		cell.position = Vector2(i * (SPELL_CELL + 4.0), SPELL_GRID_Y)
		cell.size = Vector2(SPELL_CELL, SPELL_CELL)
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.tooltip_text = "%s (level %d)" % [best[i][1], int(best[i][2])]
		var frame: = StyleBoxFlat.new()
		frame.bg_color = Color(0.04, 0.07, 0.16, 0.88)
		frame.set_border_width_all(2)
		frame.set_corner_radius_all(4)
		cell.add_theme_stylebox_override("panel", frame)
		spell_box.add_child(cell)
		var icon: = TextureRect.new()
		icon.position = Vector2(4, 4)
		icon.size = Vector2(SPELL_CELL - 8.0, SPELL_CELL - 8.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon)
		cell.gui_input.connect( func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and main.net != null:
				main.net.send_line("spell %d" % id))
		_grid_cells.append({"id": id, "frame": frame, "icon": icon})
	_grid_hint = Label.new()
	_grid_hint.position = Vector2(0, SPELL_GRID_Y + SPELL_CELL + 2.0)
	UiFont.hud(_grid_hint, 16, Color(0.75, 0.85, 0.95))
	_grid_hint.text = "%s: free the mouse to pick a spell" % preload("res://binds.gd").key_name("i:mouse")
	if _text_w(_grid_hint, 16) > SPELL_SIZE.x:
		_grid_hint.text = "%s: free the mouse" % preload("res://binds.gd").key_name("i:mouse")
	spell_box.add_child(_grid_hint)



func _refresh_spell_grid(chosen: int) -> void :
	var spells: Array = preload("res://side_panels.gd").SPELLS
	var lvl: = 99
	if main.side != null and main.side.bases.size() > 6:
		lvl = int(main.side.bases[6])
	for c in _grid_cells:
		var id: int = c["id"]
		(c["icon"] as TextureRect).texture = main.side.spell_texture(id) if main.side != null else null
		(c["icon"] as TextureRect).self_modulate = Color(1, 1, 1, 0.35) if lvl < int(spells[id][2]) else Color.WHITE
		var frame: StyleBoxFlat = c["frame"]
		frame.border_color = SPELL_EDGE if id == chosen else Color(0.25, 0.3, 0.4, 0.8)
		frame.shadow_color = Color(SPELL_EDGE, 0.45) if id == chosen else Color(0, 0, 0, 0)
		frame.shadow_size = 5 if id == chosen else 0



func _text_w(l: Label, px: int) -> float:
	var f: = UiFont.get_font("b12") if px <= 16 else UiFont.get_scaled("b12")
	return f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x




func _fit_spell_text() -> void :
	var room: = SPELL_BOX.x - 54.0
	var two: = _text_w(_spell_note, 16) > room
	var small: = two or _text_w(_spell_name, 24) > room
	UiFont.hud(_spell_name, 16 if small else 24, _spell_name.get_theme_color("font_color"))

	var name_h: = 16.0 if small else 24.0
	var gap: = 3.0 if small and not two else 2.0
	var note_h: = 30.0 if two else 16.0
	var top: = floorf((SPELL_BOX.y - (name_h + gap + note_h)) / 2.0)
	_spell_name.position = Vector2(50, top)
	_spell_note.position = Vector2(50, top + name_h + gap)
	_spell_note.add_theme_constant_override("line_spacing", -1 if two else 0)

	var note: = _spell_note.text
	_spell_note.text = ""
	_spell_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if two else TextServer.AUTOWRAP_OFF
	_spell_note.size = Vector2(room, note_h)
	_spell_note.text = note



func on_gear(msg: Dictionary) -> void :
	if spell_box == null:
		return
	var id: = int(msg.get("spell", -1))
	var spells: Array = preload("res://side_panels.gd").SPELLS
	spell_box.visible = id >= 0 and id < spells.size()
	if not spell_box.visible:
		return
	_refresh_spell_grid(id)
	_powered = spells[id].size() > 6 and int(spells[id][6]) == 3
	for c in _grid_cells:
		(c["icon"] as Control).get_parent().visible = not _powered
	_spell_icon.texture = main.side.spell_texture(id) if main.side != null else null
	_spell_icon.modulate = Color(1.0, 0.55, 0.5) if spells[id].size() > 6 and int(spells[id][6]) == 2 else Color.WHITE
	_spell_name.text = str(spells[id][1])
	var why: = str(msg.get("castwhy", ""))
	var casts: = int(msg.get("casts", 0))
	var short: = str(msg.get("short", ""))
	var bad: = why != "" or casts == 0
	if why != "":
		_spell_note.text = why
	elif casts == 0:
		_spell_note.text = ("Out of %ss" % short) if short != "" else "Out of runes"
	elif casts < 0:
		_spell_note.text = "Unlimited casts"
	else:
		_spell_note.text = "%d cast%s" % [casts, "" if casts == 1 else "s"]
	_fit_spell_text()
	_spell_note.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35) if bad else Color(0.75, 0.85, 0.95))
	_spell_icon.self_modulate = Color(1, 1, 1, 0.4) if bad else Color.WHITE
	_spell_frame.border_color = SPELL_BAD if bad else SPELL_EDGE
	_spell_frame.shadow_color = Color(_spell_frame.border_color, 0.45)





var ui_alpha: = 1.0


func apply_ui_alpha() -> void :
	for n in [main.tabs, main.side, main.skills_ui, main.items_ui, main.orbs, main.hotbar, main.xp_globes]:
		if n != null and is_instance_valid(n):
			(n as CanvasItem).modulate.a = ui_alpha
	if main.chat != null:
		main.chat.set_buttons_alpha(ui_alpha)
	for n in main.get_tree().get_nodes_in_group("ui_solid"):
		(n as CanvasItem).modulate.a = 1.0 / ui_alpha


var _relayout_pass: = 0


func relayout() -> void :
	if _relayout_pass == 0:
		preload("res://ui_layout.gd").take_moved()
	var full: Vector2 = main.get_viewport().get_visible_rect().size
	if main.loot_tracker != null:
		main.loot_tracker.place(full)
	var vp: Vector2 = preload("res://tabs.gd").game_view(full)
	US.s = US.fit(vp)
	preload("res://ui_style.gd").osrs_popups(full.y)
	main.tabs.layout(vp, main.current_page != "")
	main.skills_ui.relayout()
	main.items_ui.relayout()
	main.side.relayout()
	main.chat.place(vp)
	if main.bank_ui != null:
		main.bank_ui.place(vp)
	if main.deposit_ui != null:
		main.deposit_ui.place(vp)
	if main.slayer_masters != null:
		main.slayer_masters.place(vp)
	if main.toa_invocations != null:
		main.toa_invocations.place(vp)
	if main.barracuda_trials != null:
		main.barracuda_trials.place(vp)
	if main.colosseum_ui != null:
		main.colosseum_ui.place(vp)
	main.orbs.place(vp)
	if main.hotkeys != null:
		main.hotkeys._place_bar()
	if main.hotbar != null:
		main.hotbar.place(vp)
	if main.queue_ui != null:
		main.queue_ui.place(vp)
	place_dash(vp)
	apply_ui_alpha()
	follow_resize(full, [main.bank_ui, main.deposit_ui, main.slayer_masters, main.toa_invocations, main.barracuda_trials, 
		main.colosseum_ui, main.hotbar, main.chat, main.orbs, main.loot_tracker, main.ffa_ui, main.queue_ui])

	if _relayout_pass < 2 and preload("res://ui_layout.gd").take_moved():
		_relayout_pass += 1
		relayout()
		_relayout_pass -= 1






func follow_resize(full: Vector2, done: Array) -> void :
	if main.hud_layer == null:
		return
	for w in main.hud_layer.get_children():
		if not (w is Control) or not w.visible or done.has(w):
			continue
		if w.has_method("place") and w.get_method_argument_count("place") == 1:
			w.place(full)
		elif w.has_method("_place") and w.get_method_argument_count("_place") == 0:
			w._place()


func place_dash(vp: Vector2) -> void :
	if main.slayer_task != null:
		main.slayer_task.position = preload("res://ui_layout.gd").pos("slayer_task", preload("res://slayer_task_ui.gd").home(vp), main.slayer_task.box_size(), vp)
	var k: float = US.screen()
	if _target != null:
		_target.scale = Vector2.ONE * k
		_target.position = preload("res://ui_layout.gd").pos("target", TARGET_HOME * k, _target.size * k, vp)
	if main.hint_label != null:
		main.hint_label.scale = Vector2.ONE * k
		main.hint_label.position = (Vector2(8, 26) * k).round()
	if spell_box != null:
		if main.farm_timers != null:
			main.farm_timers.position = preload("res://ui_layout.gd").pos("farm_timers", preload("res://farm_timers_ui.gd").home(vp), main.farm_timers.box_size(), vp)
		if main.xp_globes != null:
			main.xp_globes.position = preload("res://ui_layout.gd").pos("xp_globes", preload("res://xp_globes_ui.gd").home(vp), main.xp_globes.box_size(), vp)
		if main.buff_timers != null:
			main.buff_timers.position = preload("res://ui_layout.gd").pos("buff_timers", preload("res://buff_timers_ui.gd").home(vp), main.buff_timers.box_size(), vp)
		if main.clue_helper != null:
			main.clue_helper.position = preload("res://ui_layout.gd").pos("clue_helper", preload("res://clue_helper.gd").home(vp), main.clue_helper.box_size(), vp)
		if main.infoboxes != null:
			main.infoboxes.position = preload("res://ui_layout.gd").pos("infoboxes", preload("res://infoboxes.gd").home(vp), main.infoboxes.box_size(), vp)
		if main.boss_timers != null:
			main.boss_timers.position = preload("res://ui_layout.gd").pos("boss_timers", preload("res://boss_timers.gd").home(vp), main.boss_timers.box_size(), vp)
		var agility = main.get_node_or_null("AgilityPlugin")
		if agility != null and agility.lap_box().visible:
			agility.lap_box().position = preload("res://ui_layout.gd").pos("agility_laps", preload("res://agility_plugin.gd").home(vp), agility.box_size(), vp)
		var bossing = main.hud_layer.get_node_or_null("BossingInfoBox")
		if bossing != null:
			bossing.position = preload("res://ui_layout.gd").pos("bossing_info", preload("res://bossing_info_ui.gd").Overlay.home(vp), bossing.box_size(), vp)
		if main.barrows_plugin != null:
			main.barrows_plugin.position = preload("res://ui_layout.gd").pos("barrows", preload("res://barrows_plugin.gd").home(vp), main.barrows_plugin.box_size(), vp)
		if main.boosts != null:
			main.boosts.position = preload("res://ui_layout.gd").pos("boosts", preload("res://boosts_ui.gd").home(vp), main.boosts.box_size(), vp)
		if main.quest_step != null:
			main.quest_step.position = preload("res://ui_layout.gd").pos("quest_step", preload("res://quest_step_ui.gd").home(vp), main.quest_step.box_size(), vp)
		if main.courier_step != null:
			main.courier_step.position = preload("res://ui_layout.gd").pos("courier_step", preload("res://courier_step_ui.gd").home_below(vp), main.courier_step.box_size(), vp)
		if main.sailing_helper != null:
			main.sailing_helper.position = preload("res://ui_layout.gd").pos("sailing_helper", preload("res://sailing_helper_ui.gd").home_below(vp), main.sailing_helper.box_size(), vp)
		spell_box.position = preload("res://ui_layout.gd").pos("spell", SPELL_HOME, SPELL_SIZE, vp)
	if main.ffa_ui != null:
		main.ffa_ui.place(vp)
	if main.queue_ui != null:
		main.queue_ui.place(vp)
	if main.td_room != null:
		main.td_room.position = preload("res://ui_layout.gd").pos("td_room", preload("res://td_multiway_ui.gd").home(vp), main.td_room.box_size(), vp)
	if main.tempoross_ui != null:
		main.tempoross_ui.position = preload("res://ui_layout.gd").pos("tempoross", preload("res://tempoross_ui.gd").home(vp), main.tempoross_ui.box_size(), vp)
	if main.ba_hud != null:
		main.ba_hud.position = preload("res://ui_layout.gd").pos("ba_hud", preload("res://ba_hud.gd").home(vp), main.ba_hud.box_size(), vp)
	if main.tempoross_lobby != null:
		main.tempoross_lobby.position = preload("res://ui_layout.gd").pos("tempoross_lobby", preload("res://tempoross_lobby_ui.gd").home(vp), main.tempoross_lobby.box_size(), vp)
	if main.gotr_ui != null:
		main.gotr_ui.position = preload("res://ui_layout.gd").pos("gotr", preload("res://gotr_ui.gd").home(vp), main.gotr_ui.box_size(), vp)
	if main.wb_damage != null:
		main.wb_damage.position = preload("res://ui_layout.gd").pos("wb_damage", preload("res://world_boss_dmg_ui.gd").home(vp), main.wb_damage.box_size(), vp)
	if main.wintertodt_ui != null:
		main.wintertodt_ui.position = preload("res://ui_layout.gd").pos("wintertodt", preload("res://wintertodt_ui.gd").home(vp), main.wintertodt_ui.box_size(), vp)
	if main.gw_essence != null:
		main.gw_essence.position = preload("res://ui_layout.gd").pos("gw_essence", preload("res://godwars_essence_ui.gd").home(vp), main.gw_essence.box_size(), vp)
	if main.skotizo_altars != null:
		main.skotizo_altars.position = preload("res://ui_layout.gd").pos("skotizo_altars", preload("res://skotizo_altars_ui.gd").home(vp), main.skotizo_altars.box_size(), vp)
	place_ping_graph(vp)
	place_cave_label(vp)



func place_ping_graph(vp: = Vector2.ZERO) -> void :
	if main.ping_graph == null:
		return
	var view: Vector2 = vp if vp != Vector2.ZERO else preload("res://tabs.gd").game_view(main.get_viewport().get_visible_rect().size)
	main.ping_graph.position = preload("res://ui_layout.gd").pos("ping_graph", preload("res://ping_graph_ui.gd").home(view), main.ping_graph.box_size(), view)



func cave_label_home(vp: Vector2) -> Vector2:
	return Vector2((vp.x - main.cave_label.size.x) * 0.5, 6.0)



func place_cave_label(vp: = Vector2.ZERO) -> void :
	if main.cave_label == null:
		return
	var view: Vector2 = vp if vp != Vector2.ZERO else preload("res://tabs.gd").game_view(main.get_viewport().get_visible_rect().size)
	main.cave_label.position = preload("res://ui_layout.gd").pos("cave_wave", cave_label_home(view), main.cave_label.size, view)



func ui_groups() -> Dictionary:
	var vp: Vector2 = preload("res://tabs.gd").game_view(main.get_viewport().get_visible_rect().size)
	var tabs_script: = preload("res://tabs.gd")
	var g: = {
		"slayer_task": {"label": "Slayer task", "home": preload("res://slayer_task_ui.gd").home(vp), "size": main.slayer_task.box_size() if main.slayer_task != null else Vector2(245, 80)}, 
		"panel": {"label": "Panels (inventory, skills, prayer ...)", "home": tabs_script.panel_home(vp), "size": tabs_script.PANEL * US.s}, 
		"tabs": {"label": "Tabs", "home": tabs_script.strip_home(vp), "size": tabs_script.strip_size()}, 
		"xp_drops": {"label": "XP drops", "home": main.skills_ui.drops_home(vp), "size": main.skills_ui.drops_size()}, 
		"chat": {"label": "Chat", "home": main.chat.home(vp), "size": main.chat.block_size()}, 
		"orbs": {"label": "Minimap", "home": main.orbs.home(vp), "size": main.orbs.BLOCK * US.s}, 
		"spell": {"label": "Selected spell", "home": SPELL_HOME, "size": SPELL_SIZE}, 
		"quest_step": {"label": "Quest step", "home": preload("res://quest_step_ui.gd").home(vp), "size": main.quest_step.box_size() if main.quest_step != null else Vector2(245, 136)}, 
		"farm_timers": {"label": "Farming timers", "home": preload("res://farm_timers_ui.gd").home(vp), "size": main.farm_timers.box_size() if main.farm_timers != null else Vector2(245, 188)}, 
		"xp_globes": {"label": "XP Globes", "home": preload("res://xp_globes_ui.gd").home(vp), "size": main.xp_globes.box_size() if main.xp_globes != null else Vector2(344, 38)}, 
		"buff_timers": {"label": "Timers & Buffs", "home": preload("res://buff_timers_ui.gd").home(vp), "size": main.buff_timers.box_size() if main.buff_timers != null else Vector2(245, 226)}, 
		"clue_helper": {"label": "Clue scroll", "home": preload("res://clue_helper.gd").home(vp), "size": main.clue_helper.box_size() if main.clue_helper != null else Vector2(245, 140)}, 
		"infoboxes": {"label": "Infoboxes", "home": preload("res://infoboxes.gd").home(vp), "size": main.infoboxes.box_size() if main.infoboxes != null else Vector2(370, 72)}, 
		"boss_timers": {"label": "Boss timers", "home": preload("res://boss_timers.gd").home(vp), "size": main.boss_timers.box_size() if main.boss_timers != null else Vector2(200, 116)}, 
		"agility_laps": {"label": "Agility laps", "home": preload("res://agility_plugin.gd").home(vp), "size": main.get_node_or_null("AgilityPlugin").box_size() if main.get_node_or_null("AgilityPlugin") != null else Vector2(150, 62)}, 
		"bossing_info": {"label": "Bossing Info", "home": preload("res://bossing_info_ui.gd").Overlay.home(vp), "size": main.hud_layer.get_node("BossingInfoBox").box_size() if main.hud_layer.get_node_or_null("BossingInfoBox") != null else Vector2(170, 120)}, 
		"barrows": {"label": "Barrows", "home": preload("res://barrows_plugin.gd").home(vp), "size": main.barrows_plugin.box_size() if main.barrows_plugin != null else Vector2(150, 152)}, 
		"boosts": {"label": "Boosts", "home": preload("res://boosts_ui.gd").home(vp), "size": main.boosts.box_size() if main.boosts != null else Vector2(200, 152)}, 
		"courier_step": {"label": "Courier task", "home": preload("res://courier_step_ui.gd").home_below(vp), "size": main.courier_step.box_size() if main.courier_step != null else Vector2(245, 136)}, 
		"sailing_helper": {"label": "Sailing helper", "home": preload("res://sailing_helper_ui.gd").home_below(vp), "size": main.sailing_helper.box_size() if main.sailing_helper != null else Vector2(245, 168)}, 
		"target": {"label": "Target frame", "home": TARGET_HOME * US.screen(), "size": _target.size * US.screen()}, 
	}
	var loot = main.get("loot_ui")
	if loot != null:
		loot.spot(vp)
		g["win_loot"] = {"label": "Loot window", "home": loot.home(vp), "size": loot.box_size(vp)}
	if main.ui_unlock != null:
		g["padlock"] = {"label": "", "home": main.ui_unlock.pad_home(), "size": main.ui_unlock.pad_size()}
	if tabs_script.split_rows:
		g.erase("panel")
		g.erase("tabs")
		g["side_dock"] = {"label": "Inventory and tabs", "home": tabs_script.strip_home(vp), "size": tabs_script.strip_size()}
	if main.ping_graph != null and preload("res://mods.gd").on(main.side, "mod_ping_graph"):
		g["ping_graph"] = {"label": "Ping Grapher", "home": preload("res://ping_graph_ui.gd").home(vp), "size": main.ping_graph.box_size()}
	if main.queue_ui != null and main.queue_ui.showing():
		g["queue"] = {"label": "Queue and party box", "home": main.queue_ui.home(vp), "size": main.queue_ui.box_size()}
	if main.td_room != null and main.td_room.visible:
		g["td_room"] = {"label": "Tormented demons room", "home": preload("res://td_multiway_ui.gd").home(vp), "size": main.td_room.box_size()}
	if main.tempoross_ui != null and main.tempoross_ui.visible:
		g["tempoross"] = {"label": "Tempoross", "home": preload("res://tempoross_ui.gd").home(vp), "size": main.tempoross_ui.box_size()}
	if main.ba_hud != null and main.ba_hud.visible:
		g["ba_hud"] = {"label": "Barbarian Assault role", "home": preload("res://ba_hud.gd").home(vp), "size": main.ba_hud.box_size()}
	if main.tempoross_lobby != null and main.tempoross_lobby.visible:
		g["tempoross_lobby"] = {"label": "Tempoross departures", "home": preload("res://tempoross_lobby_ui.gd").home(vp), "size": main.tempoross_lobby.box_size()}
	if main.gotr_ui != null and main.gotr_ui.visible:
		g["gotr"] = {"label": "Guardians of the Rift", "home": preload("res://gotr_ui.gd").home(vp), "size": main.gotr_ui.box_size()}
	if main.wb_damage != null and main.wb_damage.visible:
		g["wb_damage"] = {"label": "World boss damage", "home": preload("res://world_boss_dmg_ui.gd").home(vp), "size": main.wb_damage.box_size()}
	if main.wintertodt_ui != null and main.wintertodt_ui.visible:
		g["wintertodt"] = {"label": "Wintertodt", "home": preload("res://wintertodt_ui.gd").home(vp), "size": main.wintertodt_ui.box_size()}
	if main.gw_essence != null and main.gw_essence.visible:
		g["gw_essence"] = {"label": "God Wars essence", "home": preload("res://godwars_essence_ui.gd").home(vp), "size": main.gw_essence.box_size()}
	if main.skotizo_altars != null and main.skotizo_altars.visible:
		g["skotizo_altars"] = {"label": "Skotizo's altars", "home": preload("res://skotizo_altars_ui.gd").home(vp), "size": main.skotizo_altars.box_size()}
	if main.cave_label != null and main.cave_label.visible:
		g["cave_wave"] = {"label": "Fight Caves wave", "home": cave_label_home(vp), "size": main.cave_label.size}
	if main.ffa_ui != null and main.ffa_ui.active():
		g["ffa"] = {"label": "Free for all scoreboard", "home": main.ffa_ui.home(vp), "size": main.ffa_ui.board_size()}
	if main.hotbar != null and main.hotbar.showing():
		g["hotbar_slots"] = {"label": "Hotbar", "home": main.hotbar.home(vp), "size": main.hotbar.size_px()}
	if main.hotkeys != null and main.hotkeys.has_bar():
		g["hotbar"] = {"label": "Hotkeys", "home": main.hotkeys.bar_home(vp), "size": main.hotkeys.bar_size()}
	return g


func update() -> void :
	if main.hud_layer == null:
		return
	_update_target()
	if main.orbs != null:
		main.orbs.set_orb("hp", main.hp, main.max_hp)
	if main.tabs != null and main.side != null:
		var prayer: = int(main.side.levels[5]) if main.side.levels.size() > 5 else 0
		var max_prayer: = int(main.side.bases[5]) if main.side.bases.size() > 5 else 1
		main.tabs.update_meters(main.hp, main.max_hp, prayer, max_prayer)
	main.death_label.visible = main.player != null and main.player.dead
	if _grid_hint != null:
		_grid_hint.visible = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not _powered



func level_colour(diff: int) -> String:
	if diff >= 10: return "#ff0000"
	if diff >= 7: return "#ff3000"
	if diff >= 4: return "#ff7000"
	if diff >= 1: return "#ffb000"
	if diff == 0: return "#ffff00"
	if diff >= -3: return "#c0ff00"
	if diff >= -6: return "#80ff00"
	if diff >= -9: return "#40ff00"
	return "#00ff00"




func _prompt(bb: String) -> void :
	if bb == _prompt_last:
		return
	_prompt_last = bb
	main.action_text.text = ""
	main.action_text.append_text(bb)


func _update_action_text(gid: int) -> void :
	var info: Dictionary = main.npcs.nearest_info(main.player.pos, 2.5)

	if main.world_act.use_slot >= 0:
		var ut: Array = main.interact.targets(main.player.pos, main.player.level)
		var on: = "[color=#ffffff]walk here[/color]"
		if not ut.is_empty():
			on = "[color=%s]%s[/color]" % ["#ffff00" if ut[0]["kind"] == "npc" else "#00ffff", ut[0]["name"]]
		var used: int = int(main.items_ui.inv_items[main.world_act.use_slot][0]) if main.world_act.use_slot < main.items_ui.inv_items.size() else -1
		_prompt("[color=#ffffff]Use[/color] [color=#%s]%s[/color] [color=#ffffff]->[/color] %s" % [main.items_ui.name_colour(used, Color("ff9040")).to_html(false), 
			main.world_act.use_name, on])
	elif main.aim != null and not main.aim.target.is_empty():
		var at: Dictionary = main.aim.target
		_prompt("[color=#ffffff]%s[/color] [color=#%s]%s[/color]" % [at["ops"][main.aim.sel][0], 
			(at["colour"] as Color).to_html(false), at["name"]])
	elif gid >= 0:
		_prompt("[color=#ffffff]Take[/color] [color=#ff9040]%s[/color]" % main.ground.describe(gid))
	elif not main.world_act.next_obstacle().is_empty():
		var nx: Dictionary = main.world_act.next_obstacle()
		_prompt("[color=#ffffff]%s[/color] [color=#00ffff]%s[/color]" % [nx["ops"][0][1], preload("res://ui_style.gd").tags_bb(nx["name"])])
	elif main.world_act.closest_kind() == "climb":
		var cl: Dictionary = main.world_act.nearest_climb()
		var several: bool = main.world_act.climb_choices(cl).size() > 1
		var first: = "Climb" if several else ("Climb-up" if cl["up"] else "Climb-down")
		_prompt("[color=#ffffff]%s[/color] [color=#00ffff]%s[/color]" % [first, cl["name"]])
	elif main.world_act.closest_kind() == "bank":
		_prompt("[color=#ffffff]Bank[/color] [color=#00ffff]%s[/color]" % main.world_act.nearest_bank()["name"])
	elif main.world_act.closest_kind() == "npc":
		var tk: Dictionary = main.world_act.generic_npc()
		_prompt("[color=#ffffff]%s[/color] [color=#ffff00]%s[/color]" % [tk["ops"][0][1], tk["name"]])
	elif main.world_act.closest_kind() == "door":
		var dd: Dictionary = main.doors[main.world_act.nearest_door()]
		_prompt("[color=#ffffff]%s[/color] [color=#00ffff]Door[/color]" % ("Close" if dd["open"] else "Open"))
	elif main.world_act.closest_kind() == "resource":
		var rr: Dictionary = main.resources[main.world_act.nearest_resource()]
		_prompt("[color=#ffffff]%s[/color] [color=#00ffff]%s[/color]" % [rr["verb"], rr["name"]])
	elif main.world_act.closest_kind() == "range":
		_prompt("[color=#ffffff]Cook[/color] [color=#00ffff]%s[/color]" % main.ranges[main.world_act.nearest_range()])
	elif main.world_act.closest_kind() == "cave":
		_prompt("[color=#ffffff]%s[/color] [color=#00ffff]Cave entrance[/color]" % main.world_act.cave_door())
	elif main.world_act.closest_kind() == "loc":
		var gl: Dictionary = main.world_act.generic_loc()
		_prompt("[color=#ffffff]%s[/color] [color=#00ffff]%s[/color]" % [gl["ops"][0][1], preload("res://ui_style.gd").tags_bb(gl["name"])])
	elif main.world_act.closest_kind() == "fish":
		var spot_info: Dictionary = main.npcs.nearest_named(main.player.pos, main.RESOURCE_REACH, "ishing spot")
		var spot_verb: = "Lure" if String(spot_info["name"]).begins_with("Rod") else "Net"
		_prompt("[color=#ffffff]%s[/color] [color=#ffff00]%s[/color]" % [spot_verb, preload("res://ui_style.gd").tags_bb(spot_info["name"])])
	elif not info.is_empty():
		var verb: = "Attack" if info["attackable"] else "Examine"
		var lv_text: = ""
		if info["attackable"]:
			var mine: int = main.side.combat_level_of(main.side.bases) if main.side != null else 3
			lv_text = " [color=%s](level-%d)[/color]" % [level_colour(int(info["level"]) - mine), int(info["level"])]
		_prompt("[color=#ffffff]%s[/color] [color=#ffff00]%s[/color]%s" % [verb, preload("res://ui_style.gd").tags_bb(info["name"]), lv_text])
	else:
		_prompt("[color=#ffffff]Walk here[/color]")



func use_text() -> String:
	_update_action_text(main.ground.nearest(main.player.pos))
	var t: String = main.action_text.get_parsed_text()
	return "" if t == "Walk here" or t.begins_with("Attack ") or t.begins_with("Examine ") else t


var _prompt_at: = 0
var _prompt_last: = ""


func update_loot_prompt() -> void :
	var now_ms: = Time.get_ticks_msec()
	if now_ms - _prompt_at < 60:
		return
	_prompt_at = now_ms
	var gid: int = main.ground.nearest(main.player.pos)
	if main.action_text.visible:
		_update_action_text(gid)
