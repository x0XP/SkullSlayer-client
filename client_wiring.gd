extends RefCounted




const US: = preload("res://ui_scale.gd")
const FX: = preload("res://fx.gd")
const CosView: = preload("res://cosmetic_view.gd")

var main: Node3D
var _sailing: Node3D
var _ge_win: Control
var _guide_win: Control
var item_find: Control
var ground_markers: Node3D
var boss_guide: Control
var clog_ui: Control


func _init(game: Node3D) -> void :
	main = game



func wire_server_messages() -> void :
	var minigames: = preload("res://minigame_ui.gd").new()
	minigames.main = main
	main.add_child(minigames)
	minigames.command.connect(main.net.send_line)
	main.net.minigame.connect(minigames.on_status)
	main.net.minigameshop.connect(minigames.on_shop)
	main.net.minigamemenu.connect(minigames.on_menu)
	main.net.disconnected.connect(minigames.disconnect_game)
	var sailing: = preload("res://sailing_dock.gd").new()
	_sailing = sailing
	main.add_child(sailing)
	sailing.add_to_group("sailing_dock")
	sailing.setup(main.player)
	sailing.command.connect(main.net.send_line)
	main.net.sailing.connect(sailing.on_sailing)
	main.net.boathit.connect(sailing.on_boathit)
	main.net.sailing.connect(main.npcs.on_sailing)
	var boat_sound: = preload("res://sailing_audio.gd").new()
	boat_sound.main = main
	main.add_child(boat_sound)
	main.net.sailing.connect(boat_sound.on_sailing)
	main.net.disconnected.connect( func(): boat_sound.on_sailing({"on": 0}))
	main.net.boats.connect(sailing.on_boats)
	main.net.boats.connect(main.npcs.on_boats)
	main.sailing_log = preload("res://sailing_log.gd").new()
	main.add_child(main.sailing_log)
	main.sailing_log.command.connect(main.net.send_line)
	main.sailing_log.closed.connect(main.session.overlay_closed)
	main.net.sailinglog.connect(main.sailing_log.on_log)
	main.net.disconnected.connect(main.sailing_log.close)
	main.sailing_board = preload("res://sailing_board_ui.gd").new()
	main.add_child(main.sailing_board)
	main.sailing_board.command.connect(main.net.send_line)
	main.sailing_board.closed.connect(main.session.overlay_closed)
	main.net.sailboard.connect(main.sailing_board.on_board)
	main.net.disconnected.connect(main.sailing_board.close)
	main.sailing_mermaid = preload("res://sailing_mermaid.gd").new()
	main.sailing_mermaid.main = main
	main.add_child(main.sailing_mermaid)
	main.sailing_mermaid.command.connect(main.net.send_line)
	main.sailing_mermaid.closed.connect(main.session.overlay_closed)
	main.net.mermaid.connect(main.sailing_mermaid.on_mermaid)
	main.net.disconnected.connect(main.sailing_mermaid.close)
	var spyglass: = preload("res://sailing_spyglass.gd").new()
	spyglass.cam = main.cam
	spyglass.player = main.player
	main.add_child(spyglass)
	spyglass.command.connect(main.net.send_line)
	main.net.spyglass.connect(spyglass.on_view)
	main.net.disconnected.connect(spyglass.stop)
	main.net.disconnected.connect( func():
		main.player.swimming = false
		main.player.world_swimming_enabled = false
		sailing.on_sailing({"on": 0})
		sailing.on_boats({"b": []})
		main.npcs.on_boats({"b": []})
		main.npcs.on_sailing({"on": 0}))
	main.net.welcome.connect(main.session.on_welcome)
	var loading: = preload("res://loading_screen.gd").new()
	loading.main = main
	main.add_child(loading)
	if loading.needs_prepare() and main.test_cmds.is_empty() and main.shot_path == "":
		loading.prepare.call_deferred()
	main.net.welcome.connect( func(_m):
		if (main.menu != null or OS.has_feature("web")) and main.test_cmds.is_empty() and main.shot_path == "":
			loading.start())
	main.net.welcome.connect( func(_m): main.side.forget_style())
	main.net.pvpbot.connect(main.npcs.on_pvpbot)
	main.net.npcworn.connect(main.npcs.on_npcworn)
	main.net.pview.connect(main.npcs.on_pview)
	main.net.tune.connect( func(m):
		main.player.tune = m.get("g", {})
		main.player.tune_w = m.get("w", {})
		main.player.apply_rise(main.player.tu("rise", 4.0, "terrain"))
		main.devwin.on_rise(main.player.tu("rise", 4.0, "terrain"))
		main.dev.on_tune(main.player.tune)
		main.devwin.on_weapon_tune(main.player.tune_w)
		main.devwin.on_tune_name(str(m.get("name", "")))
		main.combat_log.set_preset(str(m.get("name", ""))))
	main.net.welcome.connect( func(_m):
		main.net.send_line("tuneget")
		main.net.send_line("profiles")
		if main.is_admin:
			main.net.send_line("tunedefs")
			main.net.send_line("animget")
			main.net.send_line("weaponkinds list")
			main.net.send_line("animpacks"))
	main.net.animpacks.connect( func(m): main.devwin.on_animpacks(m))
	main.net.wkindlist.connect( func(m):
		main.devwin.on_kinds(m)
		main.dev.on_kinds(m))
	main.net.tunedef.connect( func(m): main.devwin.on_defaults(m.get("g", {})))
	main.net.live.connect( func(m): main.dev.on_live(m.get("v", {})))
	main.net.announce.connect( func(m):
		main.notify.announce(str(m.get("text", ""))))
	main.net.profiles.connect( func(m):
		main.player.profiles = m.get("g", {})
		main.player.profiles_e = m.get("e", {})
		main.player.elden_clips = m.get("ec", {})
		main.player.load_clip_marks()
		main.devwin.combat.on_profiles(main.player.profiles, main.player.profiles_e))
	main.net.anims.connect( func(m):
		main.player.swaps = m.get("g", {})
		main.devwin.on_anims(m.get("g", {})))
	main.net.welcome.connect( func(_m): main.net.send_line("pvplist"))
	main.net.welcome.connect( func(_m): main.net.send_line("plist"))
	main.net.world.connect(main._on_world)
	main.net.fix.connect(main._on_fix)
	main.net.colsnap.connect( func(m): main.player.on_colsnap(m))
	main.net.ow.connect(main.session.on_ow)
	main.net.wild.connect( func(m): main.wilderness_hud.on_wild(m))
	main.net.lootbag.connect( func(m): main.items_ui.on_lootbag(m))
	var why: = ["", -99999]
	main.net.error.connect( func(m):
		why[0] = str(m.get("msg", ""))
		why[1] = Time.get_ticks_msec()
		print("server error: ", m.get("msg", "?"))
		if main.menu != null and main.menu.visible and main.menu.waiting:
			main.net.close()
			main.menu.failed(str(m.get("msg", "The server refused the login."))))
	main.net.disconnected.connect( func():
		var lost: bool = main.online
		main.online = false
		print("disconnected from server")
		if lost and main.menu != null and main.session._top_wait < 0.0 and not main.menu.waiting:
			main.session.open_menu(why[0] if why[0] != "" and Time.get_ticks_msec() - why[1] < 3000 else "The connection to the server was lost."))



func wire_player_and_combat() -> void :
	main.player.npcs_ref = main.npcs
	main.player.auto_lock_changed.connect( func(text): main.chat.add_message(text))
	main.player.pvp_target_changed.connect( func(slot):
		if main.online:
			main.net.send_pvp_target(slot))
	main.player.npc_target_changed.connect( func(key):
		if main.online:
			main.net.send_npc_target(key))
	main.player.swing_requested.connect( func(server_yaw, step, jump):
		if main.online:
			if main.player.swing_heavy:
				main.net.send_power_swing(server_yaw, main.player.swing_power, main.player.swing_request_id)
			else:
				main.net.send_swing(server_yaw, step, jump, main.player.swing_request_id)
		var weapon: int = main.items_ui.skin_base(int(main.items_ui.worn_items[3][0])) if main.items_ui != null and main.items_ui.worn_items.size() > 3 else -1
		if main.player.spec_armed and main.player.spec_anim != "" and main.player.character.has_anim(main.player.spec_anim):
			var seq_id: int = int(main.player.character.anim_seq_info(main.player.spec_anim)[0])
			if str(main.player.swing_sounds[2]) != "" or main.sfx.tables.get("seq", {}).has(seq_id):
				return
		if main.player.combat_mode == 2 and not main.player.spec_armed and not main.sfx.weapon_casts(weapon):
			return
		var swapped: = str(main.player.swing_sounds[1 if (step == 2 or jump) else 0])
		if swapped != "":
			main.sfx.play_ui(main.sfx.ref_of(swapped), -2.0)
		else:
			main.sfx.player_swing(weapon, step, jump))
	main.npcs.hit_landed.connect(main.feedback.on_hit_landed)
	main.npcs.hit_landed.connect( func(dmg, at):
		if preload("res://weapon_skin_fx.gd").skin_of(main.player) != "":
			preload("res://weapon_skin_fx.gd").hit(main.player.get_parent(), at, dmg))
	main.npcs.me_hit.connect(main.feedback.on_me_hit)
	main.npcs.me_dodged.connect(main.feedback.on_me_dodged)
	main.npcs.sfx = main.sfx
	main.npcs.tree_chop = main.tree_chop
	main.impact = preload("res://impact.gd").new()
	main.impact.player = main.player
	main.impact.sfx = main.sfx
	main.add_child(main.impact)
	main.npcs.impact = main.impact
	main.npcs.me_blocked.connect(main.feedback.on_me_blocked)
	main.npcs.me_guard_broken.connect( func():
		main.player.guard_broken()
		main.sfx.play_ui("c_guardbreak")
		FX.damage_number(main.npcs, main.player.position + Vector3(0, 2.1, 0), "Guard broken!", Color(1.0, 0.55, 0.3)))
	main.player.block_changed.connect( func(on): if main.online: main.net.send_block(on))
	main.player.sprint_changed.connect( func(on): if main.online: main.net.send_sprint(on))
	main.player.jump_requested.connect( func(): if main.online: main.net.send_jump())
	main.player.deck_jump_off.connect( func(d: Vector2): if main.online: main.net.send_line("say /sail jumpoff %.3f %.3f" % [d.x, d.y]))
	main.player.dash_requested.connect( func(server_yaw, back):
		if main.online: main.net.send_dash(server_yaw, back)
		main.sfx.play_ui("c_roll" if main.player.roll_u >= 0.0 else "c_dash", -1.0))
	main.npcs.my_anim.connect( func(a): main.player.play_oneshot(a))
	main.player.special_used.connect( func():
		if preload("res://weapon_skin_fx.gd").skin_of(main.player) != "":
			var sy: float = main.player.get_meta("skin_arc_yaw", main.player.facing)
			preload("res://weapon_skin_fx.gd").infernal_arc(main.player, sy, 1.6, deg_to_rad(110.0), 1, 0.0, 0.16)
			preload("res://weapon_skin_fx.gd").infernal_arc(main.player, sy, 1.6, deg_to_rad(110.0), 2, 0.18, 0.18)
		if str(main.player.swing_sounds[2]) != "":
			main.sfx.play_ui(main.sfx.ref_of(str(main.player.swing_sounds[2])), -1.0)
		elif main.items_ui != null and main.items_ui.worn_items.size() > 3:
			var info: Array = main.player.character.anim_seq_info(main.player.spec_anim)
			if not main.sfx.play_seq(int(info[0]), main.player.global_position, info[1], main.player.character.speed, float(info[2]) if info.size() > 3 else 0.0, float(info[3]) if info.size() > 3 else 0.0):
				main.sfx.special(main.items_ui.skin_base(int(main.items_ui.worn_items[3][0]))))



func wire_items_and_chat() -> void :
	main.hud.build()
	main.skills_ui = preload("res://skills_ui.gd").new()
	main.hud_layer.add_child(main.skills_ui)
	main.net.stats.connect(main.skills_ui.on_stats)
	main.net.xpoff.connect(main.skills_ui.guide.on_xpoff)
	main.skills_ui.guide.xp_request.connect( func(skill, off): main.net.send_line("xpoff" if skill < 0 else "xpoff %d %d" % [skill, off]))
	main.skills_ui.levelup.connect( func(icon, first, second): main.chat.show_levelup(icon, first, second))
	main.items_ui = preload("res://items_ui.gd").new()
	main.hud_layer.add_child(main.items_ui)
	main.items_ui.running_now = main.player.running_for_inventory
	main.net.inv.connect(main.items_ui.on_inv)
	main.net.eq.connect(main.items_ui.on_eq)
	main.items_ui.item_stats = preload("res://item_stats.gd").new()
	main.items_ui.item_stats.main = main
	main.net.istat.connect(main.items_ui.item_stats.on_istat)
	main.net.eq.connect( func(_m): main.player.on_worn(main.items_ui.visual_worn(), main.items_ui.meta))
	main.net.cos.connect(main.items_ui.on_cos)
	main.items_ui.cos_changed.connect( func(): main.player.on_worn(main.items_ui.visual_worn(), main.items_ui.meta))
	main.items_ui.cos_equip.connect( func(slot): main.net.send_line("cos equip %d" % slot))
	main.items_ui.skin_asked.connect( func(slot, worn): main.net.send_line("skin %d %d" % [slot, 1 if worn else 0]))
	main.items_ui.cos_remove.connect( func(slot): main.net.send_line("cos remove %d" % slot))
	main.items_ui.hide_head_asked.connect( func(on): main.net.send_line("cos head %d" % (1 if on else 0)))
	main.net.eq.connect( func(_m):

		var now: = str(main.items_ui.worn_items)
		if main._worn_seen != "" and now != main._worn_seen:
			main.sfx.play_ui(main.sfx.id_of("default_equipment"), -6.0)
		main._worn_seen = now)
	main.npcs.item_meta = main.items_ui.meta
	main.net.gear.connect(main.player.set_gear)
	main.items_ui.use_item.connect( func(slot, op): main.net.send_line("inv %d %d" % [slot, op]))
	main.items_ui.over_world = func(at: Vector2) -> bool: return preload("res://over_world.gd").at(main, at)
	main.items_ui.loot_supply.connect( func(op, id, qty): main.net.send_line("toasupply %d %d %d" % [op, id, qty]))
	main.items_ui.loot_bank.connect( func(id, qty):
		if qty == -1:
			main.chat.prompt("Enter amount:", func(t: String):
				var n: int = main.trade_ui._amount(t)
				if n > 0:
					main.net.send_line("bank loot %d %d" % [id, n]), 12)
		else:
			main.net.send_line("bank loot %d %d" % [id, qty]))
	main.items_ui.destroy_asked.connect(_ask_destroy)
	main.items_ui.swap_slots.connect( func(a, b): main.net.send_line("invswap %d %d" % [a, b]))
	main.items_ui.remove_worn.connect( func(slot): main.net.send_line("eq %d" % slot))
	main.items_ui.worn_rub.connect( func(slot): main.net.send_line("eqop %d" % slot))
	main.items_ui.worn_option.connect( func(slot, op): main.net.send_line("eqop %d %d" % [slot, op]))
	main.ground = preload("res://ground.gd").new()
	main.ground.player = main.player
	main.ground.world_pack = main.world_pack
	main.ground.items_ui = main.items_ui
	main.add_child(main.ground)
	_sailing.bind_visuals(main.npcs, main.ground)
	main.net.world.connect(main.ground.on_world)
	main.loot_ui = preload("res://loot_ui.gd").new()
	main.loot_ui.main = main
	main.hud_layer.add_child(main.loot_ui)
	main.net.world.connect(main.loot_ui.on_world)
	main.npcs.me_hit.connect(main.loot_ui.on_me_hit)
	main.net.pong.connect(main.loot_ui.on_pong)
	main.net.took.connect(main.loot_ui.on_took)
	main.items_ui.use_item.connect(main.loot_ui.on_use_item)
	main.chat = preload("res://chat.gd").new()
	main.chat.movement_player = main.player
	main.hud_layer.add_child(main.chat)
	main.chat.place(main.get_viewport().get_visible_rect().size)
	main.net.chat_msg.connect( func(m: Dictionary):
		var said: String = preload("res://chat_commands.gd").text_for(m, main.side)
		var mine: bool = str(m.get("name", "")).to_lower() == str(main.chat.player_name).to_lower()
		main.chat.add_chat(str(m.get("name", "?")), int(m.get("rank", 0)) if mine else CosView.rank_of(int(m.get("rank", 0))), preload("res://overhead_text.gd").clean(said), str(m.get("tag", "")), 
			str(m.get("title", "")) if mine else CosView.title_of(str(m.get("title", ""))), str(m.get("channel", "Public")), int(m.get("nc", 0)) if mine else CosView.nc_of(int(m.get("nc", 0))))
		if main.chat.shows("Public", str(m.get("name", ""))) > 0:
			main.npcs.say(int(m.get("slot", -1)), str(m.get("text", ""))))
	main.chat.load_filters()
	var called_at: = [-10000]
	main.chat.mentioned.connect( func(_who):
		if Time.get_ticks_msec() - called_at[0] > 3000:
			called_at[0] = Time.get_ticks_msec()
			main.sfx.play_ui(preload("res://ge_ui.gd").SND_UP))
	var bug_win: Control = preload("res://bug_report_ui.gd").new()
	bug_win.main = main
	main.hud_layer.add_child(bug_win)
	main.bug_report = bug_win
	main.chat.said.connect( func(t: String):
		if t.strip_edges().to_lower() == "/bug":
			bug_win.open()
		elif t.strip_edges().to_lower() == "/dps":
			if main.dps_ui != null:
				main.dps_ui.open()
		elif OS.has_feature("web") and t.strip_edges().to_lower() == "/webdiag" and main.web_diag != null:
			main.web_diag.toggle()
		else:
			main.net.send_line("say " + t))
	main.chat.emojis_on = func(): return preload("res://mods.gd").on(main.side, "mod_emojis")
	preload("res://overhead_text.gd").emojis_on = main.chat.emojis_on
	var emoji_mouse: = [false]
	main.chat.emoji_list.shown_changed.connect( func(on: bool):
		if on:
			emoji_mouse[0] = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
			main.keys.set_mouse_free(true)
		elif emoji_mouse[0]:
			emoji_mouse[0] = false
			if main.get_window().has_focus():
				main.session.overlay_closed())
	main.chat.group_said.connect( func(channel: String, text: String): main.net.send_line(channel.to_lower() + " say " + text))
	main.net.groupchat.connect( func(m: Dictionary):
		var mine: bool = str(m.get("name", "")).to_lower() == str(main.chat.player_name).to_lower()
		main.chat.add_chat(str(m.get("name", "?")), int(m.get("rank", 0)) if mine else CosView.rank_of(int(m.get("rank", 0))), preload("res://overhead_text.gd").clean(preload("res://chat_commands.gd").text_for(m, main.side)), "", str(m.get("group", "")), str(m.get("channel", "Channel"))))

	main.social = preload("res://social_ui.gd").new(null)
	main.social.send = main.net.send_line
	main.social.ask = main.chat.prompt
	main.social.menu = func(opts: Array): main.items_ui._open_menu(opts)
	main.chat.menu = func(opts: Array): main.items_ui._open_menu(opts)
	main.chat.is_friend = func(who: String) -> bool:
		return main.social.friends.any( func(f): return main.chat._norm(str(f[0])) == main.chat._norm(who))
	main.net.friends.connect( func(m: Dictionary):
		main.social.on_friends(m)
		main.chat.set_private_status(int(m.get("pc", 0))))
	main.net.pm.connect( func(m: Dictionary):
		if str(m.get("dir", "from")) == "from":
			main.social.last_from = str(m.get("name", ""))
		main.chat.add_private(str(m.get("dir", "from")), str(m.get("name", "?")), CosView.rank_of(int(m.get("rank", 0))), preload("res://overhead_text.gd").clean(preload("res://chat_commands.gd").text_for(m, main.side))))
	main.net.pmnote.connect( func(m: Dictionary): main.chat.add_pm_note(str(m.get("text", ""))))
	main.chat.pm_status.connect( func(w: String): main.net.send_line("pmstatus " + w))
	main.chat.rank_fx_clicked.connect( func(mode: int):
		var side = main.side
		for key in ["chat_rank_fx", "tag_rank_fx"]:
			side.settings[key] = mode
			side._refresh(key)
			side.setting_changed.emit(key, mode)
		side._save_settings())






func one_window(keep: Object) -> void :
	for w in [main.bank_ui, main.deposit_ui, main.shop_ui, main.tool_store, main.party_chest, _ge_win, _guide_win, main.name_change_ui]:
		if w != null and w != keep and w.is_open():
			w.close()


func _ask_destroy(slot: int, item_name: String) -> void :
	if main.choice == null:
		return
	main.choice.open(main.chat, "Destroy %s? You can't get it back." % item_name, ["Yes, destroy it", "No, keep it"], 
		func(i: int) -> void :
			var held: int = int(main.items_ui.inv_items[slot][0])
			if i == 0 and held > 0 and main.items_ui.item_name(held) == item_name:
				main.net.send_line("inv %d 7" % slot))


func wire_duel_and_diagnostics() -> void :
	main.tip_card = preload("res://tip_card.gd").new()
	main.hud_layer.add_child(main.tip_card)
	main.tip_card.command.connect( func(line): main.net.send_line(line))
	main.tip_card.blocked = func():
		return (main.welcome != null and main.welcome.is_open()) or (main.menu != null and main.menu.visible) or (main.boss_ui != null and main.boss_ui.bar != null and main.boss_ui.bar.visible)
	main.tip_card.open_requested.connect( func(what: String):
		if what == "ranks" and main.support_ui != null:
			main.support_ui.tab = 0
			main.support_ui.ask_open())
	main.net.tip.connect(main.tip_card.on_tip)
	main.notify = preload("res://notify.gd").new()
	main.hud_layer.add_child(main.notify)
	main.notify.blocked = func(): return (main.welcome != null and main.welcome.is_open()) or (main.menu != null and main.menu.visible)
	main.net.newplayer.connect( func():

		if main.welcome != null and main.test_cmds.is_empty() and not OS.is_debug_build():
			main.welcome.call_deferred("open", "new"))
	main.net.xmasgift.connect( func():
		if main.xmas_win != null and main.test_cmds.is_empty():
			main.xmas_win.request())
	main.net.skinbound.connect(main.notify.on_skinbound)
	main.net.ach.connect(main.notify.on_ach)
	main.duel_ui = preload("res://duel_ui.gd").new()
	main.duel_ui.notify = main.notify
	main.hud_layer.add_child(main.duel_ui)
	main.duel_ui.command.connect( func(l: String): main.net.send_line(l))
	main.duel_ui.items_ui = main.items_ui
	main.duel_ui.npcs = main.npcs
	main.lag = preload("res://lag_diag.gd").new()
	main.add_child(main.lag)
	main.lag.attach_overlay(main.hud_layer)
	main.lag.command.connect( func(l: String): main.net.send_line(l))
	main.net.pong.connect(main.lag.on_pong)
	main.net.slow = main.lag.cost
	main.net.open_window = func() -> String:
		var ui = main.items_ui
		if ui == null:
			return ""
		if ui.bank_open:
			return "bank"
		if main.name_change_ui != null and main.name_change_ui.is_open():
			return "name changer"
		if main.deposit_ui != null and main.deposit_ui.is_open():
			return "deposit box"
		if ui.shop_open:
			return "shop"
		if ui.trade_open:
			return "trade window"
		if ui.ge_open:
			return "Grand Exchange"
		if ui.price_open:
			return "Guide Prices"
		return ""
	main.npcs.slow = main.lag.cost
	main.net.trace.connect(main.lag.on_trace)
	main.net.diag.connect(main.lag.on_diag)
	main.net.line_sent.connect(main.lag.on_sent)

	main.net.welcome.connect( func(m):
		main.lag.my_slot = int(m.get("slot", -1))
		main.lag.resend())
	main.combat_log = preload("res://combat_log.gd").new()
	main.hud_layer.add_child(main.combat_log)
	main.combat_log.command.connect( func(l: String): main.net.send_line(l))
	main.net.clog.connect(main.combat_log.on_clog)
	main.net.welcome.connect( func(_m): main.combat_log.resend())
	main.net.duel.connect(main.session.on_duel)
	main.net.welcome.connect( func(m): main.duel_ui.my_name = str(m.get("name", "")))
	main.net.plist.connect(main.duel_ui.on_players)
	main.duel_ui.panel_toggled.connect( func(on: bool):
		if on:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			main.keys.restore_camera())
	main.queue_ui = preload("res://queue_ui.gd").new()
	main.hud_layer.add_child(main.queue_ui)
	main.queue_ui.command.connect( func(l: String): main.net.send_line(l))
	main.queue_ui.ladder_name = main.duel_ui._ladder_name
	main.queue_ui.in_match = func(): return main.duel_ui.in_match
	main.queue_ui.ffa_active = func(): return main.ffa_ui != null and main.ffa_ui.active()
	main.duel_ui.queue_ui = main.queue_ui
	main.net.welcome.connect( func(m): main.queue_ui.my_name = str(m.get("name", "")))
	main.portal_activity = preload("res://portal_activity.gd").new()
	main.hud_layer.add_child(main.portal_activity)
	main.portal_activity.command.connect( func(l: String): main.net.send_line(l))
	main.portal_activity.panel_open = main.duel_ui.panel_open
	main.net.duel.connect(main.portal_activity.on_duel)
	main.ffa_ui = preload("res://ffa_ui.gd").new()
	main.ffa_ui.notify = main.notify
	main.ffa_ui.items_ui = main.items_ui
	main.hud_layer.add_child(main.ffa_ui)
	main.ffa_ui.command.connect( func(l: String): main.net.send_line(l))
	main.ffa_ui.kits = main.duel_ui.kits
	main.net.ffa.connect(main.ffa_ui.on_ffa)
	main.npcs.ffa_pickups = preload("res://ffa_pickups.gd").new()
	main.npcs.ffa_pickups.npcs = main.npcs
	main.npcs.ffa_pickups.sfx = main.sfx
	main.npcs.ffa_pickups.items_ui = main.items_ui
	main.npcs.add_child(main.npcs.ffa_pickups)
	main.net.ffa.connect(main.npcs.ffa_pickups.on_ffa)
	main.net.ffa.connect( func(m):
		var st: = str(m.get("state", ""))
		if st == "in":
			main.duel_ui.ffa_joined()
			main.hotkeys.set_fight_style(str(m.get("style", "classic")))
		elif st == "out":
			main.hotkeys.set_fight_style(""))
	main.net.welcome.connect( func(m):
		main.hotkeys.set_fight_style("")
		main.ffa_ui.reset()
		main.ffa_ui.my_name = str(m.get("name", "")))
	main.ffa_ui.mouse_wanted.connect( func(on: bool):
		if on:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			main.keys.restore_camera())
	main.arena_ui = preload("res://boss_arena_ui.gd").new()
	main.arena_ui.notify = main.notify
	main.hud_layer.add_child(main.arena_ui)
	main.arena_ui.npcs = main.npcs
	main.arena_ui.items_ui = main.items_ui
	main.arena_ui.command.connect( func(l: String): main.net.send_line(l))
	main.arena_ui.party_answered.connect(main.duel_ui.dismiss_party_invite)
	main.net.arena.connect(main.arena_ui.on_arena)
	main.net.arenalist.connect(main.arena_ui.on_list)
	main.net.duel.connect(main.arena_ui.on_party)
	main.net.arenatop.connect(main.arena_ui.on_top)
	main.arena_ui.panel_toggled.connect( func(on: bool):
		if on:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			main.keys.restore_camera())
	main.spectate_ui = preload("res://spectate_ui.gd").new()
	main.spectate_ui.main = main
	main.hud_layer.add_child(main.spectate_ui)
	main.spectate_ui.command.connect( func(l: String): main.net.send_line(l))
	main.net.watch.connect(main.spectate_ui.on_watch)
	main.net.watch.connect(main.arena_ui.on_watch)
	main.net.watch.connect(main.duel_ui.on_watch)
	main.net.welcome.connect( func(_m): main.spectate_ui.on_watch({"state": "off"}))



func wire_windows() -> void :
	main.bank_ui = preload("res://bank_ui.gd").new()
	main.bank_ui.items_ui = main.items_ui
	main.hud_layer.add_child(main.bank_ui)
	main.bank_ui.place(main.get_viewport().get_visible_rect().size)
	main.bank_ui.command.connect( func(line): main.net.send_line(line))
	main.bank_ui.confirm = func(title: String, options: Array, on_pick: Callable) -> void :
		if main.choice != null:
			main.choice.open(main.chat, title, options, on_pick)
	main.bank_ui.closed.connect( func():
		main.items_ui.bank_open = false
		main._restore_mouse())
	main.deposit_ui = preload("res://deposit_ui.gd").new()
	main.deposit_ui.items_ui = main.items_ui
	main.hud_layer.add_child(main.deposit_ui)
	main.deposit_ui.place(main.get_viewport().get_visible_rect().size)
	main.deposit_ui.command.connect( func(line): main.net.send_line(line))
	main.deposit_ui.closed.connect( func(): main._restore_mouse())
	main.net.bank.connect( func(msg):
		if int(msg.get("box", 0)) == 1:
			main.bank_ui.on_bank({"open": 0})
			main.items_ui.bank_open = false
			main.deposit_ui.on_box(msg)
			if main.deposit_ui.is_open():
				one_window(main.deposit_ui)
			if main.deposit_ui.is_open() and main.deposit_ui.opened_at() == Vector2.ZERO:
				main.deposit_ui._open_at = main.player.pos
			return
		main.deposit_ui.on_box({"open": 0})
		main.bank_ui.on_bank(msg)
		main.items_ui.bank_open = main.bank_ui.is_open()
		if main.bank_ui.is_open():
			one_window(main.bank_ui)
		if main.bank_ui.is_open() and main.bank_ui.opened_at() == Vector2.ZERO:
			main.bank_ui._open_at = main.player.pos)
	main.items_ui.bank_deposit.connect(main.bank_ui.deposit_slot)
	main.shop_ui = preload("res://shop_ui.gd").new()
	main.shop_ui.items_ui = main.items_ui
	main.shop_ui.ask = main.chat.prompt
	main.hud_layer.add_child(main.shop_ui)
	main.shop_ui.place(main.get_viewport().get_visible_rect().size)
	main.shop_ui.command.connect( func(line): main.net.send_line(line))
	main.shop_ui.message.connect( func(t): main.chat.add_message(t))
	main.shop_ui.closed.connect( func():
		main.items_ui.shop_open = false
		main._restore_mouse())
	main.net.shop.connect( func(msg):
		main.shop_ui.on_shop(msg)
		main.items_ui.shop_open = main.shop_ui.is_open()
		if main.shop_ui.is_open():
			one_window(main.shop_ui)
		if main.shop_ui.is_open() and main.shop_ui._open_at == Vector2.ZERO:
			main.shop_ui._open_at = main.player.pos)
	main.items_ui.shop_sell.connect(main.shop_ui.sell_menu)

	main.tool_store = preload("res://tool_store_ui.gd").new()
	main.tool_store.items_ui = main.items_ui
	main.tool_store.ask = main.chat.prompt
	main.hud_layer.add_child(main.tool_store)
	main.tool_store.place(main.get_viewport().get_visible_rect().size)
	main.tool_store.command.connect( func(line): main.net.send_line(line))
	main.tool_store.closed.connect( func():
		main.items_ui.shop_open = main.shop_ui.is_open()
		main._restore_mouse())
	main.net.tool_store.connect( func(msg):
		main.tool_store.on_tools(msg)
		if main.tool_store.is_open():
			one_window(main.tool_store)
		main.items_ui.shop_open = main.shop_ui.is_open() or main.tool_store.is_open()
		if main.tool_store.is_open() and main.tool_store._open_at == Vector2.ZERO:
			main.tool_store._open_at = main.player.pos)
	main.items_ui.shop_sell.connect(main.tool_store.sell_menu)

	main.party_chest = preload("res://party_chest_ui.gd").new()
	main.party_chest.items_ui = main.items_ui
	main.party_chest.ask = main.chat.prompt
	main.hud_layer.add_child(main.party_chest)
	main.party_chest.place(main.get_viewport().get_visible_rect().size)
	main.party_chest.command.connect( func(line): main.net.send_line(line))
	main.party_chest.closed.connect( func():
		main.items_ui.shop_open = main.shop_ui.is_open() or main.tool_store.is_open()
		main._restore_mouse())
	main.net.party_chest.connect( func(msg):
		main.party_chest.on_chest(msg)
		if main.party_chest.is_open():
			one_window(main.party_chest)
		main.items_ui.shop_open = main.shop_ui.is_open() or main.tool_store.is_open() or main.party_chest.is_open()
		if main.party_chest.is_open() and main.party_chest._open_at == Vector2.ZERO:
			main.party_chest._open_at = main.player.pos)
	main.items_ui.shop_sell.connect(main.party_chest.sell_menu)

	main.trade_ui = preload("res://trade_ui.gd").new()
	main.trade_ui.items_ui = main.items_ui
	main.trade_ui.ask = main.chat.prompt
	main.trade_ui.menu = func(opts: Array): main.items_ui._open_menu(opts)
	main.hud_layer.add_child(main.trade_ui)
	main.trade_ui.place(main.get_viewport().get_visible_rect().size)
	main.trade_ui.command.connect( func(line): main.net.send_line(line))
	main.trade_ui.ended.connect( func(): main.net.trade.emit({"stage": 0}))
	main.net.disconnected.connect( func():
		if main.trade_ui.is_open():
			main.net.trade.emit({"stage": 0}))
	main.net.trade.connect( func(msg):
		var was: bool = main.trade_ui.is_open()
		main.trade_ui.on_trade(msg)
		main.items_ui.trade_open = main.trade_ui.is_open()
		var held: = {}
		if main.trade_ui.is_open():
			var flat: Array = msg.get("mine", [])
			for i in range(0, flat.size() - 1, 2):
				held[int(flat[i])] = int(flat[i + 1])
		main.items_ui.set_trade_held(held)
		if main.trade_ui.is_open() and not was and main.current_page != "inventory":
			main.show_page("inventory")
		elif was and not main.trade_ui.is_open():
			main._restore_mouse())
	main.items_ui.trade_offer.connect( func(slot: int, qty: int):
		if qty == -1:
			main.chat.prompt("Enter amount:", func(t: String):
				var n: int = main.trade_ui._amount(t)
				if n > 0:
					main.net.send_line("trade offer %d %d" % [slot, n]), 12)
		else:
			main.net.send_line("trade offer %d %d" % [slot, qty]))
	main.net.tradereq.connect( func(m: Dictionary): main.chat.add_trade_request(str(m.get("name", ""))))
	main.chat.trade_clicked.connect( func(who: String): main.net.send_line("trade req " + who))
	main.slayer_rewards = preload("res://slayer_rewards_ui.gd").new()
	main.slayer_rewards.items_ui = main.items_ui
	main.hud_layer.add_child(main.slayer_rewards)
	main.slayer_rewards.place(main.get_viewport().get_visible_rect().size)
	main.slayer_rewards.command.connect( func(line): main.net.send_line(line))
	main.slayer_rewards.closed.connect( func(): main._restore_mouse())
	main.net.slayer_rewards.connect(main.slayer_rewards.on_rewards)
	main.toa_invocations = preload("res://toa_invocations_ui.gd").new()
	main.hud_layer.add_child(main.toa_invocations)
	main.toa_invocations.place(main.get_viewport().get_visible_rect().size)
	main.toa_invocations.command.connect( func(line): main.net.send_line(line))
	main.toa_invocations.closed.connect( func(): main._restore_mouse())
	main.net.toa_invocations.connect(main.toa_invocations.on_board)
	main.barracuda_trials = preload("res://barracuda_trials_ui.gd").new()
	main.hud_layer.add_child(main.barracuda_trials)
	main.barracuda_trials.place(main.get_viewport().get_visible_rect().size)
	main.barracuda_trials.command.connect( func(line): main.net.send_line(line))
	main.barracuda_trials.closed.connect( func(): main._restore_mouse())
	main.net.barracuda_select.connect(main.barracuda_trials.on_select)
	main.colosseum_ui = preload("res://colosseum_ui.gd").new()
	main.colosseum_ui.items_ui = main.items_ui
	main.hud_layer.add_child(main.colosseum_ui)
	main.colosseum_ui.place(main.get_viewport().get_visible_rect().size)
	main.colosseum_ui.command.connect( func(line): main.net.send_line(line))
	main.colosseum_ui.closed.connect( func(): main._restore_mouse())
	main.net.colosseum_window.connect(main.colosseum_ui.on_window)
	main.slayer_masters = preload("res://slayer_masters_ui.gd").new()
	main.hud_layer.add_child(main.slayer_masters)
	main.slayer_masters.command.connect( func(line): main.net.send_line(line))
	main.slayer_masters.closed.connect(main._restore_mouse)
	main.net.slayer_masters.connect(main.slayer_masters.on_masters)
	main.net.disconnected.connect(main.slayer_masters.close)
	main.net.logoutok.connect( func(_msg): main.slayer_masters.close())
	main.net.slayer_task.connect( func(msg):
		if main.slayer_masters.is_open():
			main.slayer_masters.data["task"] = msg.get("name", "")
			main.slayer_masters.data["left"] = msg.get("left", 0)
			main.slayer_masters._refresh())
	main.barrows_chest = preload("res://barrows_chest_ui.gd").new()
	main.barrows_chest.items_ui = main.items_ui
	main.hud_layer.add_child(main.barrows_chest)
	main.barrows_chest.place(main.get_viewport().get_visible_rect().size)
	main.barrows_chest.command.connect( func(line): main.net.send_line(line))
	main.barrows_chest.closed.connect( func(): main._restore_mouse())
	main.net.barrows_chest.connect(main.barrows_chest.on_chest)
	main.doom_loot = preload("res://doom_loot_ui.gd").new()
	main.doom_loot.items_ui = main.items_ui
	main.doom_loot.ask = main.chat.prompt
	main.hud_layer.add_child(main.doom_loot)
	main.doom_loot.command.connect( func(line): main.net.send_line(line))
	main.doom_loot.closed.connect( func(): main._restore_mouse())
	main.net.doom_loot.connect(main.doom_loot.on_loot)
	main.huey_board = preload("res://hueycoatl_board_ui.gd").new()
	main.hud_layer.add_child(main.huey_board)
	main.huey_board.place(main.get_viewport().get_visible_rect().size)
	main.huey_board.closed.connect( func(): main._restore_mouse())
	main.net.huey_board.connect(main.huey_board.on_board)
	main.tele_ui = preload("res://tele_ui.gd").new()
	main.tele_ui.keys.main = main
	main.hud_layer.add_child(main.tele_ui)
	main.tele_ui.place(main.get_viewport().get_visible_rect().size)
	main.tele_ui.command.connect( func(line): main.net.send_line(line))
	main.tele_ui.closed.connect(main._restore_mouse)
	main.net.tele.connect(main.tele_ui.on_tele)
	main.makeover_ui = preload("res://makeover_ui.gd").new()
	main.makeover_ui.player = main.player
	main.makeover_ui.defer_preview = main.world_act.studio_fast_boot
	main.hud_layer.add_child(main.makeover_ui)
	main.makeover_ui.place(main.get_viewport().get_visible_rect().size)
	main.makeover_ui.command.connect( func(line): main.net.send_line(line))
	main.makeover_ui.closed.connect(main._restore_mouse)
	main.net.look.connect(main.makeover_ui.on_look)
	main.random_event_ui = preload("res://random_event_ui.gd").new()
	main.hud_layer.add_child(main.random_event_ui)
	main.random_event_ui.command.connect( func(line): main.net.send_line(line))
	main.random_event_ui.closed.connect(main._restore_mouse)
	main.net.randev.connect(main.random_event_ui.on_randev)
	main.bank_pin_ui = preload("res://bank_pin_ui.gd").new()
	main.hud_layer.add_child(main.bank_pin_ui)
	main.bank_pin_ui.command.connect( func(line): main.net.send_line(line))
	main.bank_pin_ui.closed.connect(main._restore_mouse)
	main.net.bankpin.connect(main.bank_pin_ui.on_bankpin)
	main.boss_ui = preload("res://boss_ui.gd").new()
	main.boss_ui.npcs = main.npcs
	main.boss_ui.items_ui = main.items_ui
	main.hud_layer.add_child(main.boss_ui)
	main.boss_ui.place(main.get_viewport().get_visible_rect().size)
	main.net.bosses.connect( func(m): if main.devwin != null and main.devwin.combat != null: main.devwin.combat.on_bosses(m.get("list", [])))
	main.net.boss.connect(main.boss_ui.on_boss)
	main.boss_ui.net = main.net
	main.net.bossinfo.connect(main.boss_ui.on_bossinfo)
	main.net.lairroom.connect(main.player.set_lair_room)
	main.dialogue = preload("res://dialogue_ui.gd").new()
	main.dialogue.items_ui = main.items_ui
	main.dialogue.player = main.player
	main.hud_layer.add_child(main.dialogue)
	main.net.dlg.connect( func(m): main.dialogue.on_dlg(main.chat, m, main.player.pos))
	main.dialogue.text_reply.connect( func(value): main.net.send_line("dlgtext " + value))
	main.dialogue.reply.connect( func(sub): main.net.send_line("dlg %d" % sub))
	main.dialogue.cancelled.connect( func(): main.net.send_line("dlgcancel"))
	main.dialogue.closed.connect(main._restore_mouse)
	main.join_requests = preload("res://join_request_ui.gd").new()
	main.hud_layer.add_child(main.join_requests)
	main.join_requests.answered.connect( func(id, yes): main.net.send_line("joinans %d %d" % [id, 1 if yes else 0]))
	main.net.joinreq.connect( func(m: Dictionary):
		if m.get("t", "") == "joinreq":
			main.join_requests.ask(m)
		else:
			main.join_requests.drop(int(m.get("id", 0))))
	main.interact = preload("res://interact.gd").new()
	main.interact.npcs = main.npcs
	main.add_child(main.interact)
	main.interact.load_assets()
	main.banks.append_array(preload("res://world_interact.gd").level_banks(main.interact.defs))
	_sailing.bind_interactions(main.interact)
	main.aim = preload("res://aim_pick.gd").new()
	main.aim.main = main
	main.hud_layer.add_child(main.aim)
	main.net.playerops.connect(main.aim.on_player_ops)
	main.link_mode = preload("res://link_mode.gd").new()
	main.link_mode.main = main
	main.add_child(main.link_mode)
	main.net.links.connect(main.link_mode.on_links)
	main.items_ui.use_armed.connect(main.world_act.arm_use)
	main.achievements = preload("res://achievements_ui.gd").new()
	main.add_child(main.achievements)
	main.achievements.refresh_requested.connect( func():
		main.achievements.player_name = main.player_name
		main.net.send_line("ach"))
	main.achievements.closed.connect(main.session.overlay_closed)
	main.net.ach.connect(main.achievements.on_ach)
	main.achievements.wardrobe_requested.connect( func(): main.net.send_line("wardrobe open chat ach"))
	main.qte_ui = preload("res://qte_ui.gd").new()
	main.qte_ui.net = main.net
	main.qte_ui.player = main.player
	main.hud_layer.add_child(main.qte_ui)
	main.net.qte.connect(main.qte_ui.on_qte)
	main.net.achdone.connect( func(m):
		var up: bool = main.notify.on_done(m)
		main.chat.add_message("Achievement unlocked: %s (+%d points)" % [String(m["n"]), int(m["pts"])], 1)
		if up:
			main.chat.add_message("You reached the %s rank." % String(m["rank"]), 1))
	main.quest_ui = preload("res://quest_ui.gd").new()
	main.hud_layer.add_child(main.quest_ui)
	main.net.readtext.connect(main.quest_ui.open_text)
	main.net.questdone.connect( func(m):
		main.quest_ui.on_done(m)
		main.chat.add_message("Congratulations! You have completed the %s quest!" % String(m["n"]), 1))
	main.choice = preload("res://choice_dialog.gd").new()
	main.hud_layer.add_child(main.choice)
	main.choice.chosen.connect(main.world_act.on_climb_chosen)
	main.choice.closed.connect(main._restore_mouse)
	var make_dlg = preload("res://make_dialog.gd").new()
	main.hud_layer.add_child(make_dlg)
	main.keys.track_window(make_dlg, true)
	var make_grid = preload("res://make_grid.gd").new()
	main.hud_layer.add_child(make_grid)
	main.keys.track_window(make_grid, true)
	main.net.make.connect( func(m):
		var title: = String(m.get("title", "What would you like to make?"))
		var icon: = func(id): return main.items_ui.icon_for(id, 1)
		var pick: = func(i, q):
			main.net.send_line("make %d %d" % [i, q])
			main._restore_mouse()
		if int(m.get("grid", 0)) != 0:
			make_grid.open(title, m.get("items", []), icon, pick)
		else:
			make_dlg.open(main.chat, title, m.get("items", []), icon, pick))
	main.items_ui.use_on_item = main.world_act.use_on_item
	if main.chat_closed_test:
		main.get_tree().create_timer(3.0).timeout.connect( func(): main.chat.set_open(false))
	main.net.msg.connect( func(m):
		var text: = str(m.get("text", ""))
		if text.begins_with("<col=ffb000>Tip:</col>") and not bool(main.side.settings.get("chat_tips", true)):
			return
		if main.wintertodt_ui != null:
			main.wintertodt_ui.on_msg(text)
			text = main.wintertodt_ui.recolor(text)
		main.chat.add_message(text, int(m.get("kind", 0)))
		if text.begins_with("You eat"):
			main.sfx.play_ui(main.sfx.EAT, -3.0)
		elif text.begins_with("You drink"):
			main.sfx.play_ui(main.sfx.DRINK, -3.0)
		if main.director != null and text.begins_with("Wave ") and text.ends_with("incoming!"):
			main.director.on_wave())
	main.items_ui.examine.connect( func(t): main.chat.add_message(t))
	main.item_prices = preload("res://item_prices.gd").new()
	main.item_prices.main = main
	main.add_child(main.item_prices)
	main.items_ui.prices = main.item_prices
	main.net.price.connect(main.item_prices.on_price)
	main.items_ui.examine.connect( func(_t):
		var ex: Array = main.items_ui.last_examined
		main.item_prices.examined(int(ex[0]), int(ex[1]), main.items_ui.item_name(int(ex[0]))))



func wire_orbs() -> void :
	main.orbs = preload("res://orbs.gd").new()
	main.orbs.player = main.player
	main.orbs.npcs = main.npcs
	main.orbs.ground = main.ground
	main.orbs.main_cam = main.cam
	main.hud_layer.add_child(main.orbs)
	main.keys.cursor_toggled.connect(main.orbs.show_cursor_mode)
	main.wilderness_hud.build()
	main.orbs.place(main.get_viewport().get_visible_rect().size)
	main.orbs.run_toggled.connect( func(w): main.player.walk_mode = w)
	main.net.run_energy.connect( func(m):
		main.player.server_run_energy(int(m.get("value", 10000)), bool(m.get("active", 0)))
		main.orbs.set_walk_mode(main.player.walk_mode))
	main.orbs.xp_toggled.connect( func(v):
		main.skills_ui.show_drops = v
		main.side.settings["xp_drops_on"] = v
		main.side._save_settings())
	main.net.stats.connect( func(m): main.orbs.set_orb("prayer", int(m["lv"][5]), int(m["base"][5])))
	main.net.buffs.connect(main.orbs.on_buffs)
	main.world_map = preload("res://world_map_ui.gd").new()
	main.add_child(main.world_map)
	main.world_map.where = func(): return Vector2(main.player.global_position.x, - main.player.global_position.z) if main.in_overworld and main.player != null else Vector2(-1, -1)
	main.world_map.can_teleport = func(): return main.online and main.is_admin
	main.world_map.teleport = func(x, y): main.net.send_line("maptp %d %d 0" % [x, y])
	main.world_map.closed.connect(main.session.overlay_closed)
	main.world_map.ask_players = func(): main.net.send_line("mapplayers")
	main.net.mapplayers.connect(main.world_map.on_players)
	main.orbs.world_map_clicked.connect(main.world_map.toggle)
	main.orbs.plugins_clicked.connect( func():
		if main.loot_tracker != null:
			main.loot_tracker.toggle("plugins"))
	main.orbs.loot_clicked.connect( func():
		if main.loot_tracker != null:
			main.loot_tracker.toggle("loot"))


func _show_boss_button() -> void :
	main.orbs.set_boss_button(preload("res://mods.gd").on(main.side, "mod_boss_guide") and bool(main.side.settings.get("bg_button", true)))



func wire_side_panel() -> void :
	main.side = preload("res://side_panels.gd").new()
	main.skills_ui.side = main.side
	main.ground.side = main.side
	main.bank_ui.side = main.side
	main.bank_pin_ui.side = main.side
	preload("res://anti_drag.gd").side = main.side
	main.hud_layer.add_child(main.side)
	main.net.emote_locks.connect(main.side.on_emote_locks)
	main.social.side = main.side
	main.social.build()
	main.net.welcome.connect( func(m):
		preload("res://friend_notes.gd").account = str(m.get("name", ""))
		main.social.refresh())
	main.net.namechange.connect( func(m: Dictionary):
		if m.get("changed", false):
			preload("res://friend_notes.gd").rename_account(str(m["name"])))
	main.side.setting_changed.connect( func(k, _v):
		if k == "mod_friend_notes" or k == "fn_icons":
			main.social.refresh())
	var xp_on: bool = bool(main.side.settings.get("xp_drops_on", false))
	main.orbs.set_show_xp(xp_on)
	main.skills_ui.show_drops = xp_on
	main.side.groups_ui.send = main.net.send_line
	main.side.groups_ui.ask = main.chat.prompt
	main.side.groups_ui.menu = func(opts: Array): main.items_ui._open_menu(opts)
	main.side.prayer_menu = func(opts: Array): main.items_ui._open_menu(opts)
	main.side.groups_ui.chat = func(channel: String): main.chat.select_channel(channel);main.chat.start_typing()
	main.net.groups.connect(main.side.groups_ui.on_state)
	main.net.groups.connect(main.npcs.on_clan_state)
	main.net.disconnected.connect( func(): main.npcs.on_clan_state({}))
	main.net.disconnected.connect( func(): main.side.groups_ui.on_state({}))
	main.net.gear.connect(main.side.on_gear)
	main.net.sailing.connect(main.side.on_sailing)
	main.net.disconnected.connect( func(): main.side.on_sailing({"on": 0}))
	main.side.sailing_command.connect(main.net.send_line)
	main.net.spellcatalog.connect(main.side.on_spell_catalog)
	main.net.gear.connect(main.hud.on_gear)
	main.dps_ui = preload("res://dps_ui.gd").new()
	main.dps_ui.main = main
	main.hud_layer.add_child(main.dps_ui)
	main.keys.track_window(main.dps_ui, true)
	main.net.bosses.connect(main.dps_ui.on_bosses)
	main.net.dps.connect(main.dps_ui.on_result)
	main.orbs.dps_clicked.connect(main.dps_ui.open)
	main.net.disconnected.connect(main.dps_ui.close)
	main.side.setting_changed.connect(main.dps_ui.on_setting)
	main.equip_stats = preload("res://equip_stats_ui.gd").new()
	main.equip_stats.main = main
	main.hud_layer.add_child(main.equip_stats)
	main.items_ui.stats_requested.connect(main.equip_stats.open)
	main.net.gear.connect( func(_m): main.equip_stats.refresh())
	main.net.maxhit.connect(main.equip_stats.on_maxhit)
	main.loot_tracker = preload("res://loot_tracker_ui.gd").new()
	main.loot_tracker.main = main
	main.hud_layer.add_child(main.loot_tracker)
	main.net.loot.connect(main.loot_tracker.on_loot)
	main.net.lootlist.connect(main.loot_tracker.on_list)
	main.net.lootopen.connect( func(_m): main.loot_tracker.open())
	clog_ui = preload("res://collection_log_ui.gd").new()
	clog_ui.items_ui = main.items_ui
	main.hud_layer.add_child(clog_ui)
	main.keys.track_window(clog_ui, true)
	clog_ui.command.connect( func(line): main.net.send_line(line))
	clog_ui.closed.connect( func(): main._restore_mouse())
	main.net.collog.connect(clog_ui.on_clog)
	item_find = preload("res://item_find_ui.gd").new()
	item_find.items_ui = main.items_ui
	main.hud_layer.add_child(item_find)
	main.keys.track_window(item_find, true)
	item_find.closed.connect( func(): main._restore_mouse())
	main.net.disconnected.connect(item_find.close)
	main.side.setting_changed.connect(item_find.on_setting)
	boss_guide = preload("res://boss_guide_ui.gd").new()
	boss_guide.items_ui = main.items_ui
	boss_guide.prices = main.item_prices
	boss_guide.side = main.side
	boss_guide.ask = main.net.send_line
	main.hud_layer.add_child(boss_guide)
	main.keys.track_window(boss_guide, true)
	boss_guide.closed.connect( func(): main._restore_mouse())
	main.net.bossbook.connect(boss_guide.on_book)
	main.net.disconnected.connect(boss_guide.close)
	main.side.setting_changed.connect(boss_guide.on_setting)
	main.side.setting_changed.connect( func(k, _v):
		if k == "mod_boss_guide" or k == "bg_button":
			_show_boss_button())
	main.orbs.boss_clicked.connect(boss_guide.toggle)
	_show_boss_button()
	main.item_prices.changed.connect(boss_guide.on_prices)
	main.net.collogopen.connect( func(_m): clog_ui.ask_open())
	main.net.collogsum.connect(main.side.on_clog_sum)
	main.net.collognew.connect(_clog_new)
	main.side.collection_log_requested.connect(clog_ui.ask_open)
	main.side.summary_opened.connect( func(): main.net.send_line("clogget sum"))
	main.side.xp_total = func() -> int:
		var s: Object = main.get("skills_ui")
		if s == null or not bool(s.get("have_stats")):
			return -1
		var t: = 0
		for v in s.get("xps"):
			t += int(v)
		return t
	main.net.profile.connect( func(m):
		if m.has("played"):
			main.side.played_secs = int(m["played"])
			main.side.played_at = Time.get_ticks_msec())
	main.net.isets.connect(main.loot_tracker.setups.on_sets)
	main.net.boltpouch.connect(main.loot_tracker.setups.on_bolts)
	main.loot_tracker.setups.add_overlays(main.items_ui)
	var xp_tracker: Control = preload("res://xp_tracker_ui.gd").new()
	xp_tracker.main = main
	xp_tracker.icon = func(skill): return main.skills_ui._tex("skill_%s.png" % main.skills_ui.FILE_NAMES[skill])
	main.loot_tracker.add_tab("xp", xp_tracker, "side_icons_50", "XP Tracker", "mod_xp_tracker")
	main.net.welcome.connect(xp_tracker.on_welcome)
	main.net.stats.connect(xp_tracker.on_stats)
	main.net.disconnected.connect(xp_tracker.on_logout)
	var bossing: Control = preload("res://bossing_info_ui.gd").new()
	bossing.main = main
	main.loot_tracker.add_tab("boss", bossing, "side_icons_31", "Bossing Info", "mod_bossing_info")
	bossing.box = bossing.Overlay.new()
	bossing.box.ui = bossing
	bossing.box.name = "BossingInfoBox"
	main.hud_layer.add_child(bossing.box)
	main.net.welcome.connect(bossing.on_welcome)
	main.net.loot.connect(bossing.on_loot)
	main.net.msg.connect( func(m): bossing.on_msg(str(m.get("text", ""))))
	main.net.disconnected.connect(bossing.on_logout)
	var bank_memory: Control = preload("res://bank_memory_ui.gd").new()
	bank_memory.main = main
	main.loot_tracker.add_tab("bank_memory", bank_memory, "mapfunction_5", "Bank Memory", "mod_bank_memory")
	main.items_ui.bank_memory = bank_memory
	var notes: Control = preload("res://notes_ui.gd").new()
	notes.main = main
	main.loot_tracker.add_tab("notes", notes, "friend_note", "Notes", "mod_notes")
	main.net.notes.connect(notes.on_notes)
	main.net.disconnected.connect(notes.on_logout)
	main.net.welcome.connect(bank_memory.on_welcome)
	main.bank_ui.closed.connect( func(): bank_memory.on_bank_closed(main.bank_ui.bank_items, main.bank_ui.cargo_mode))
	main.social.lookup = func(who: String):
		if main.player_card != null:
			main.player_card.lookup(who)
	var guide_prices: Control = preload("res://guide_prices_ui.gd").new()
	guide_prices.main = main
	main.hud_layer.add_child(guide_prices)
	main.keys.track_window(guide_prices, true)
	_guide_win = guide_prices
	main.items_ui.guide_requested.connect( func():
		guide_prices.open()
		one_window(guide_prices))
	main.net.gprices.connect( func(_m):
		guide_prices.open()
		one_window(guide_prices))

	main.items_ui.price_add.connect(guide_prices.add_slot)
	main.net.guideprices.connect(guide_prices.on_prices)
	main.net.inv.connect( func(_m): guide_prices.on_inv())
	var fairy_ring: Control = preload("res://fairy_ring_ui.gd").new()
	fairy_ring.main = main
	main.hud_layer.add_child(fairy_ring)
	main.keys.track_window(fairy_ring, true)
	main.net.fairy.connect(fairy_ring.on_fairy)
	var clue_ui: Control = preload("res://clue_ui.gd").new()
	clue_ui.main = main
	main.hud_layer.add_child(clue_ui)
	main.keys.track_window(clue_ui, true)
	main.net.clue.connect(clue_ui.on_clue)
	var stash_board: Control = preload("res://stash_board_ui.gd").new()
	stash_board.items_ui = main.items_ui
	main.hud_layer.add_child(stash_board)
	main.keys.track_window(stash_board, true)
	main.net.stash_board.connect(stash_board.on_board)
	var ge: Control = preload("res://ge_ui.gd").new()
	ge.main = main
	main.hud_layer.add_child(ge)
	_ge_win = ge
	main.net.ge.connect( func(m):
		ge.on_ge(m)
		if ge.is_open():
			one_window(ge))
	main.net.geprice.connect(ge.on_price)
	main.net.gesearch.connect(ge.on_search)
	main.items_ui.ge_offer.connect(ge.offer_slot)
	ge.closed.connect(main._restore_mouse)

	var scry_tint: = ColorRect.new()
	scry_tint.color = Color8(50, 0, 100, 255 - 150)
	scry_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	scry_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scry_tint.visible = false
	main.hud_layer.add_child(scry_tint)
	main.net.scry.connect( func(m): scry_tint.visible = bool(m.get("on", false)))
	var card_menu: Control = preload("res://card_menu_ui.gd").new()
	card_menu.main = main
	main.hud_layer.add_child(card_menu)
	main.net.cardmenu.connect(card_menu.on_menu)
	main.house_place = preload("res://house_place.gd").new()
	main.house_place.main = main
	main.add_child(main.house_place)
	var build_win: Control = preload("res://build_ui.gd").new()
	build_win.main = main
	main.hud_layer.add_child(build_win)
	main.net.housebuild.connect(build_win.on_build)

	main.net.loc.connect( func(msg: Dictionary):
		var off: bool = msg.get("house_left", false) or (msg.has("house_options") and not bool((msg["house_options"] as Dictionary).get("building", false)))
		if off:
			main.house_place.stop()
			if build_win.visible:
				build_win.close())
	var nexus: Control = preload("res://nexus_ui.gd").new()
	nexus.main = main
	main.hud_layer.add_child(nexus)
	main.net.nexus.connect(nexus.on_nexus)
	var clan_board: Control = preload("res://clan_board_ui.gd").new()
	clan_board.main = main
	main.hud_layer.add_child(clan_board)
	main.keys.track_window(clan_board, true)
	main.net.clanboard.connect(clan_board.on_board)
	var grindstone: Control = preload("res://grindstone_ui.gd").new()
	grindstone.main = main
	main.hud_layer.add_child(grindstone)
	main.keys.track_window(grindstone, true)
	main.net.grindstone.connect(grindstone.on_message)
	var glider_warn: Control = preload("res://glider_warning_ui.gd").new()
	glider_warn.main = main
	main.hud_layer.add_child(glider_warn)
	main.net.gliderwarn.connect(glider_warn.on_warn)
	if OS.has_feature("android"):
		var crash_win: Control = preload("res://crash_report_ui.gd").new()
		crash_win.main = main
		main.hud_layer.add_child(crash_win)
		main.net.welcome.connect( func(_m): crash_win.check.call_deferred())
		var slow: Node = preload("res://slow_report.gd").new()
		slow.main = main
		slow.window = crash_win
		main.add_child(slow)
		main.net.welcome.connect( func(_m):
			if main.side.lite_told:
				main.side.lite_told = false
				main.chat.add_message("This phone has 4 GB of memory or less, so the graphics were set to Lite: Low, a 40 % render scale and no falling rain or snow. Esc > Settings > Graphics to change it."))
	var house_board: Control = preload("res://house_board_ui.gd").new()
	house_board.main = main
	main.hud_layer.add_child(house_board)
	main.keys.track_window(house_board, true)
	main.net.houseboard.connect(house_board.on_board)
	var players_win: Control = preload("res://players_ui.gd").new()
	players_win.main = main
	main.hud_layer.add_child(players_win)
	main.net.players.connect(players_win.on_players)
	var wb_results: Control = preload("res://world_boss_results_ui.gd").new()
	wb_results.main = main
	main.hud_layer.add_child(wb_results)
	main.net.wbresult.connect(wb_results.on_wbresult)
	main.net.welcome.connect( func(m): wb_results.my_name = str(m.get("name", "")))
	var stat_spy: Control = preload("res://stat_spy_ui.gd").new()
	stat_spy.main = main
	main.hud_layer.add_child(stat_spy)
	main.net.statspy.connect(stat_spy.on_statspy)
	var geomancy_win: Control = preload("res://geomancy_ui.gd").new()
	geomancy_win.main = main
	main.hud_layer.add_child(geomancy_win)
	main.net.geomancy.connect(geomancy_win.on_geomancy)
	main.hiscores_ui = preload("res://hiscores_ui.gd").new()
	main.hiscores_ui.main = main
	main.hud_layer.add_child(main.hiscores_ui)
	main.hiscores_ui.command.connect( func(line): main.net.send_line(line))
	main.hiscores_ui.closed.connect(main.hs_closed)
	main.player_card = preload("res://player_card_ui.gd").new()
	main.player_card.main = main
	main.hud_layer.add_child(main.player_card)
	main.player_card.closed.connect(main.hs_closed)
	main.net.hiscore.connect(main.player_card.on_hiscore)
	main.hiscores_ui.lookup = func(who: String): main.player_card.lookup(who)
	main.net.hs.connect( func(m: Dictionary):
		main.hiscores_ui.my_name = str(main.get("player_name")) if main.get("player_name") != null else main.hiscores_ui.my_name
		main.hiscores_ui.on_hs(m))
	main.support_ui = preload("res://support_ui.gd").new()
	main.support_ui.main = main
	main.hud_layer.add_child(main.support_ui)
	main.support_ui.command.connect( func(line): main.net.send_line(line))
	main.support_ui.closed.connect( func(): main._restore_mouse())
	main.net.support.connect(main.support_ui.on_support)
	main.net.ach.connect(main.support_ui.on_ach)
	main.net.supportwall.connect(main.support_ui.on_wall)
	main.net.supportlink.connect(main.support_ui.on_link)
	main.net.bondstore.connect(main.support_ui.on_bondstore)
	main.net.bondcheckout.connect(main.support_ui.on_checkout)
	main.support_ui.wardrobe_requested.connect( func(): main.net.send_line("wardrobe open chat support"))
	main.cosmetics_ui = preload("res://cosmetics_ui.gd").new()
	main.cosmetics_ui.main = main
	main.hud_layer.add_child(main.cosmetics_ui)
	main.cosmetics_ui.command.connect( func(line): main.net.send_line(line))
	main.cosmetics_ui.closed.connect( func(): main._restore_mouse())
	main.net.cosmetics.connect(main.cosmetics_ui.on_cosmetics)
	main.cosmetics_ui.back_requested.connect( func(): main.support_ui.ask_open())
	main.cosmetics_ui.tokens_requested.connect( func():
		main.support_ui.tab = main.support_ui.STORE_TAB
		main.support_ui.ask_open()
		main.net.send_line("bondstore open"))
	main.wardrobe_ui = preload("res://wardrobe_ui.gd").new()
	main.wardrobe_ui.main = main
	main.hud_layer.add_child(main.wardrobe_ui)
	main.wardrobe_ui.command.connect( func(line): main.net.send_line(line))
	main.wardrobe_ui.closed.connect( func(): main._restore_mouse())
	main.net.wardrobe.connect(main.wardrobe_ui.on_wardrobe)
	main.wardrobe_ui.back_requested.connect( func():
		var from: = str(main.wardrobe_ui.data.get("from", ""))
		if from == "support":
			main.support_ui.tab = 1
			main.support_ui.ask_open()
		elif from == "store":
			main.net.send_line("cosmetics open support")
		elif from == "ach":
			main.achievements.open())
	main.wardrobe_ui.store_requested.connect( func(id):
		main.cosmetics_ui.open_on = id
		main.net.send_line("cosmetics open support"))
	main.wardrobe_ui.achievements_requested.connect( func(): main.achievements.open())
	main.wardrobe_ui.ranks_requested.connect( func():
		main.support_ui.tab = 0
		main.support_ui.ask_open())
	main.wardrobe_ui.equipment_requested.connect( func():
		if main.current_page != "equipment":
			main.show_page("equipment")
		main.items_ui.cosmetic_view = true
		main.items_ui._refresh_worn())
	main.items_ui.wardrobe_requested.connect( func(): main.net.send_line("wardrobe open gear eq"))
	main.cosmetics_ui.wardrobe_requested.connect( func():
		var t: String = main.cosmetics_ui.slot_key()
		main.net.send_line("wardrobe open %s store" % ("chat" if t == "title" else t)))
	main.net.supportnews.connect( func(m: Dictionary):
		if CosView.shows("ranks") or str(m.get("name", "")).to_lower() == main.chat.player_name.to_lower():
			main.chat.add_supporter_news(str(m.get("name", "?")), str(m.get("rank", "")), int(m.get("badge", 0)))
		else:
			main.chat.add_message("%s is now a %s supporter!" % [str(m.get("name", "?")), str(m.get("rank", ""))]))
	main.net.supportrankup.connect( func(m: Dictionary):
		if main.notify != null:
			main.notify.banner("Rank up: %s" % str(m.get("name", "")), "Thank you for supporting SkullSlayer!", 4.0, preload("res://supporter_ranks.gd").colour(str(m.get("rank", "")))))
	var death_items: Control = preload("res://death_items_ui.gd").new()
	death_items.main = main
	main.hud_layer.add_child(death_items)
	main.items_ui.death_requested.connect(death_items.open)
	main.items_ui.follower_requested.connect( func(): main.net.send_line("callfollower"))

	main.items_ui.pet_options = func() -> Array:
		var out: Array = []
		var key: int = 8000000 + int(main.lag.my_slot)
		if main.npcs == null or int(main.lag.my_slot) < 0 or not main.npcs.npcs.has(key):
			return out
		var id: int = int(main.npcs.npcs[key]["id"])
		var raw = main.npcs.ops.get(str(id))
		if raw is Array:
			for i in (raw as Array).size():
				if String(raw[i] if raw[i] != null else "") in ["Metamorphosis", "Dig"]:
					out.append([i + 1, String(raw[i]), String(main.npcs.names.get(id, "Follower"))])
		return out
	main.items_ui.pet_op.connect( func(op: int): main.net.send_line("npcop %d %d" % [8000000 + int(main.lag.my_slot), op]))
	main.net.deathinfo.connect(death_items.on_deathinfo)
	main.net.inv.connect( func(_m): death_items.refresh())
	main.net.eq.connect( func(_m): death_items.refresh())
	var lms_loadout: = preload("res://lms_loadout_ui.gd").new()
	lms_loadout.main = main
	main.hud_layer.add_child(lms_loadout)
	lms_loadout.command.connect(main.net.send_line)
	main.net.minigameloadout.connect(lms_loadout.on_loadout)
	var gather_sounds: = preload("res://gather_sounds.gd").new()
	gather_sounds.main = main
	main.add_child(gather_sounds)
	main.net.istat.connect( func(_m): main.equip_stats.refresh())
	main.net.eq.connect( func(_m): main.equip_stats.refresh())
	main.net.stats.connect(main.side.on_stats)
	main.net.stats.connect( func(_m): main.npcs.set_my_level(main.side.combat_level_of(main.side.bases)))
	main.net.pray.connect(main.side.on_pray)
	main.net.pray.connect( func(m):
		var on: = {}
		for i in m.get("active", []):
			on[int(i)] = true

		if main._pray_seen:
			var names: Array = preload("res://side_panels.gd").PRAYERS
			var off: = false
			for i in main._pray_on:
				if not on.has(i):
					off = true
			for i in on:
				if not main._pray_on.has(i) and int(i) < names.size():
					main.sfx.prayer(str(names[int(i)][0]), true)
			if off:
				main.sfx.prayer("", false)
		main._pray_seen = true
		main._pray_on = on
		var frame: = -1
		for pair in [[14, 0], [13, 1], [12, 2], [15, 3], [17, 4], [16, 5]]:
			if on.has(pair[0]):
				frame = pair[1]
				break
		FX.overhead(main.player, frame, FX.HEAD_PRAYER))



func wire_world_labels() -> void :
	main.net.door.connect(main.world_act.on_door)
	main.net.res.connect(main.world_act.on_res)
	main.resource_timers = preload("res://resource_timers.gd").new(main)
	main.add_child(main.resource_timers)
	main.net.rt.connect(main.resource_timers.on_rt)
	main.implings = preload("res://implings.gd").new()
	main.implings.main = main
	main.add_child(main.implings)
	var highlights: Node = preload("res://highlights.gd").of(main, main.npcs)
	main.orbs.npc_colour = highlights.dot_colour
	main.orbs.npc_name = highlights.dot_name
	main.hunter_traps = preload("res://hunter_traps.gd").new()
	main.hunter_traps.main = main
	main.add_child(main.hunter_traps)
	main.net.loc.connect(main.hunter_traps.on_loc)
	main.net.my_traps.connect(main.hunter_traps.on_mine)
	main.net.disconnected.connect(main.hunter_traps.clear)
	main.net.disconnected.connect(main.resource_timers.clear)
	var compost = preload("res://did_i_compost.gd").new(main)
	main.add_child(compost)
	main.net.farm.connect(compost.on_farm)
	main.net.disconnected.connect(compost.clear)
	var thieving = preload("res://house_thieving.gd").new(main)
	main.add_child(thieving)
	main.hud_layer.add_child(thieving.panel())
	main.orbs.targets.append(thieving.arrow)
	main.net.hrob.connect(thieving.on_hrob)
	main.net.wcdistract.connect(thieving.on_distract)
	main.net.msg.connect(thieving.on_msg)
	main.items_ui.thieving = thieving
	main.net.disconnected.connect(thieving.clear)
	main.net.act.connect( func(m):
		main.player.gather_anim = str(m.get("anim", ""))
		main.player.gather_srv = main.player.gather_anim
		if m.has("fx"):
			main.player.face_point(float(m["fx"]), float(m["fy"])))
	main.net.snd.connect( func(m):

		var id: = int(m.get("id", -1))
		if thieving.mute(id):
			return
		var delay: = float(m.get("delay", 0)) / 1000.0
		if delay > 0.0:
			main.get_tree().create_timer(delay).timeout.connect( func(): main.sfx.play_ui(id))
		else:
			main.sfx.play_ui(id))
	main.net.agi.connect( func(m):
		var agility = main.get_node_or_null("AgilityPlugin")
		if agility != null and agility.on_agi(m):
			return
		if m.has("next"):
			main.world_act.agility_next = (m["next"] as Array).map( func(t): return [int(t[0]), int(t[1]), int(t[2])])
		main.player.start_cross(m)
		if OS.has_feature("windows") and int(m.get("snap", 0)) == 1 and main.player.cross_left > 0.0:
			main.prepare_landing(main.player.cross_to, main.player.cross_total))
	main.net.cave.connect(main.cave_look.on_cave)
	main.cave_label = Label.new()
	main.cave_label.add_theme_font_override("font", preload("res://ui_font.gd").get_font("b12"))
	main.cave_label.add_theme_font_size_override("font_size", 16)
	main.cave_label.add_theme_color_override("font_color", Color(1, 0.6, 0.1))
	main.cave_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	main.cave_label.add_theme_constant_override("outline_size", 4)
	main.cave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.cave_label.visible = false
	main.hud_layer.add_child(main.cave_label)
	main.duel_label = Label.new()
	main.duel_label.add_theme_font_override("font", preload("res://ui_font.gd").get_font("b12"))
	main.duel_label.add_theme_font_size_override("font_size", 22)
	main.duel_label.add_theme_color_override("font_color", Color(1, 0.82, 0.2))
	main.duel_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	main.duel_label.add_theme_constant_override("outline_size", 5)
	main.duel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.duel_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	main.duel_label.position.y = 40
	main.duel_label.size = Vector2(500, 30)
	main.duel_label.visible = false
	main.duel_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.hud_layer.add_child(main.duel_label)
	main.npcs.knockout.connect(main.feedback.on_knockout)
	main.npcs.camera_shake.connect( func(axis, jitter, amplitude, frequency, secs):
		if main.director != null: main.director.native_shake(axis, jitter, amplitude, frequency, secs))
	main.npcs.ground_shake.connect( func(a, t): if main.director != null: main.director.shake(a, t))
	main.npcs.loc_fired.connect( func(key, dir): if main.world_act != null: main.world_act.loc_fire(key, dir))




func apply_own_name(n: String) -> void :
	main.player_name = n
	main.menu.remember_name(n)
	main.chat.set_player_name(n)
	main.duel_ui.my_name = n
	main.queue_ui.my_name = n
	if main.ffa_ui != null:
		main.ffa_ui.my_name = n
	main.achievements.player_name = n
	main.hiscores_ui.my_name = n
	main.net.player_name = n



func wire_side_actions() -> void :
	main.name_change_ui = preload("res://name_change_ui.gd").new()
	main.hud_layer.add_child(main.name_change_ui)
	main.name_change_ui.command.connect(main.net.send_line)
	main.side.name_change_requested.connect(main.name_change_ui.open)
	main.net.namechange.connect( func(m: Dictionary):
		if main.name_change_ui.requested:
			one_window(main.name_change_ui)
		main.name_change_ui.on_state(m)
		if m.get("changed", false):
			apply_own_name(String(m["name"])))
	main.net.disconnected.connect(main.name_change_ui.close)
	main.net.quests.connect(main.side.on_quests)
	main.net.ach.connect(main.side.on_ach)
	main.net.achp.connect(main.side.on_achp)
	main.net.achp.connect(main.achievements.on_achp)
	main.side.achievements_requested.connect(main.achievements.open)
	main.net.loc.connect(main.world_act.on_loc)
	main.net.loc.connect(main.side.settings_tab.on_loc)
	main.side.house_command.connect( func(line): main.net.send_line("say /house " + line))
	main.side.advanced_settings.connect( func(page): main.esc_menu.open_settings(page))
	main.net.farm.connect(main.world_act.on_farm)
	main.farm_timers = preload("res://farm_timers_ui.gd").new()
	main.farm_timers.side = main.side
	main.farm_timers.icon = func(id): return main.items_ui.icon_for(id, 1)
	main.hud_layer.add_child(main.farm_timers)
	main.net.farmtimers.connect(main.farm_timers.on_timers)
	main.farm_timers.refresh_wanted.connect( func(): main.net.send_line("farmtimers"))
	main.xp_globes = preload("res://xp_globes_ui.gd").new()
	main.xp_globes.side = main.side
	main.xp_globes.icon = func(skill): return main.skills_ui._tex("skill_%s.png" % main.skills_ui.FILE_NAMES[skill])
	main.hud_layer.add_child(main.xp_globes)
	main.skills_ui.xp_gained.connect(main.xp_globes.on_xp)
	main.immersive_skilling = preload("res://immersive_skilling.gd").new(main)
	main.add_child(main.immersive_skilling)
	main.net.inv.connect(main.immersive_skilling.on_inv)
	main.net.make.connect(main.immersive_skilling.cooking.on_make)
	main.net.eq.connect(main.immersive_skilling.on_gear)
	main.net.act.connect(main.immersive_skilling.on_act)
	main.net.res.connect(main.immersive_skilling.on_res)
	main.net.line_sent.connect(main.immersive_skilling.on_line)
	main.net.welcome.connect(main.immersive_skilling.reset)
	main.net.disconnected.connect(main.immersive_skilling.reset)
	main.skills_ui.xp_gained.connect(main.immersive_skilling.on_xp)
	main.buff_timers = preload("res://buff_timers_ui.gd").new()
	main.buff_timers.side = main.side
	main.buff_timers.icon = func(id): return main.items_ui.icon_for(id, 1)
	main.buff_timers.spell_icon = func(id): return main.side.spell_texture(id)
	main.hud_layer.add_child(main.buff_timers)
	main.net.buffs.connect(main.buff_timers.on_buffs)
	var extras: Control = preload("res://inventory_extras.gd").new()
	extras.items_ui = main.items_ui
	extras.side = main.side
	extras.size = main.items_ui.inv_panel.size
	main.items_ui.inv_panel.add_child(extras)
	main.items_ui.extras = extras
	var pouch: Control = preload("res://rune_pouch.gd").new()
	pouch.items_ui = main.items_ui
	pouch.side = main.side
	main.items_ui.inv_panel.add_child(pouch)
	main.items_ui.pouch = pouch
	main.net.pouch.connect(pouch.on_pouch)
	var charges: Control = preload("res://item_charges.gd").new()
	charges.items_ui = main.items_ui
	charges.side = main.side
	charges.chat = main.chat
	main.items_ui.inv_panel.add_child(charges)
	main.net.charges.connect(charges.on_charges)
	var worn_charges: Control = preload("res://item_charges.gd").new()
	worn_charges.items_ui = main.items_ui
	worn_charges.side = main.side
	worn_charges.worn = true
	worn_charges.shared = charges
	main.items_ui.eq_panel.add_child(worn_charges)
	main.side.setting_changed.connect( func(k, _v):
		if str(k).begins_with("itag_") or k == "mod_inventory_tags":
			extras.refresh())
	var hitsplats: = func(k, _v):
		if k == "mod_hitsplat_clarity" or str(k).begins_with("hc_"):
			const Clarity: = preload("res://hitsplat_clarity.gd")
			Clarity.apply(main.side)
			FX.splat_mod = Clarity if preload("res://mods.gd").on(main.side, "mod_hitsplat_clarity") else null
	hitsplats.call("mod_hitsplat_clarity", null)
	main.side.setting_changed.connect(hitsplats)
	main.infoboxes = preload("res://infoboxes.gd").new()
	main.hud_layer.add_child(main.infoboxes)
	worn_charges.infoboxes = main.infoboxes
	main.boosts = preload("res://boosts_ui.gd").new()
	main.boosts.side = main.side
	main.boosts.chat = main.chat
	main.boosts.infoboxes = main.infoboxes
	main.hud_layer.add_child(main.boosts)
	main.net.buffs.connect(main.boosts.on_buffs)
	main.net.stats.connect(main.boosts.on_stats)
	main.ping_graph = preload("res://ping_graph_ui.gd").new()
	main.ping_graph.side = main.side
	main.hud_layer.add_child(main.ping_graph)
	main.ping_graph.command.connect( func(l: String): main.net.send_line(l))
	main.ping_graph.resized_box.connect(main.hud.place_ping_graph)
	main.net.pong.connect(main.ping_graph.on_pong)
	main.net.world.connect(main.ping_graph.on_world)
	main.net.welcome.connect(main.ping_graph.start)
	main.net.disconnected.connect(main.ping_graph.clear)
	main.slayer_task = preload("res://slayer_task_ui.gd").new()
	main.slayer_task.side = main.side
	main.hud_layer.add_child(main.slayer_task)
	main.net.slayer_task.connect(main.slayer_task.on_task)
	main.boss_timers = preload("res://boss_timers.gd").new()
	main.boss_timers.side = main.side
	main.boss_timers.icon = func(id): return main.items_ui.icon_for(id, 1)
	main.boss_timers.infoboxes = main.infoboxes
	main.hud_layer.add_child(main.boss_timers)
	main.net.boss_timer.connect(main.boss_timers.on_timer)
	main.net.disconnected.connect(main.boss_timers.clear)
	var spec_counter: Node = preload("res://spec_counter.gd").new()
	spec_counter.main = main
	spec_counter.side = main.side
	spec_counter.chat = main.chat
	spec_counter.icon = func(id): return main.items_ui.icon_for(id, 1)
	spec_counter.infoboxes = main.infoboxes
	main.hud_layer.add_child(spec_counter)
	main.net.spec.connect(spec_counter.on_spec)
	main.npcs.my_spec_hit.connect(spec_counter.on_spec_hit)
	main.npcs.npc_died.connect(spec_counter.on_npc_died)
	main.npcs.npc_changed.connect(spec_counter.on_npc_changed)
	main.net.disconnected.connect(spec_counter.reset)
	main.side.setting_changed.connect(spec_counter.on_setting)
	main.net.msg.connect( func(m): spec_counter.on_msg(str(m.get("text", ""))))
	var kicker: Node = preload("res://door_kicker.gd").new()
	kicker.main = main
	main.hud_layer.add_child(kicker)
	main.net.door_sent.connect(kicker.on_door)
	main.barrows_plugin = preload("res://barrows_plugin.gd").new()
	main.barrows_plugin.main = main
	main.hud_layer.add_child(main.barrows_plugin)
	main.net.barrows.connect(main.barrows_plugin.on_barrows)
	main.net.barrows_drain.connect(main.barrows_plugin.on_drain)
	main.net.barrows_puzzle.connect( func(m): main.barrows_plugin.on_puzzle.call_deferred(m))
	main.net.barrows_chest.connect(main.barrows_plugin.on_chest)
	main.orbs.marks.append(main.barrows_plugin.minimap_marks)
	var runecraft: Node3D = preload("res://runecraft_plugin.gd").new()
	runecraft.main = main
	main.add_child(runecraft)
	main.net.esspouch.connect(runecraft.on_esspouch)
	main.orbs.marks.append(runecraft.minimap_marks)
	var prison: Control = preload("res://jail_ui.gd").new()
	main.hud_layer.add_child(prison)
	main.net.jail.connect( func(msg: Dictionary):
		prison.on_jail(msg)
		if main.net.jailed and main.overworld_ui != null:
			main.overworld_ui.set_on(false))
	main.net.disconnected.connect( func():
		main.net.jailed = false
		prison.clear())
	var zalcano: Control = preload("res://zalcano_ui.gd").new()
	zalcano.side = main.side
	main.hud_layer.add_child(zalcano)
	main.net.zal.connect(zalcano.on_zal)
	main.net.disconnected.connect(zalcano.clear)
	main.side.setting_changed.connect(zalcano.on_setting)
	var hider: Node = preload("res://entity_hider.gd").new()
	hider.main = main
	main.add_child(hider)
	main.net.world.connect(hider.on_world)
	main.net.pview.connect(hider.on_pview)
	main.net.wild.connect( func(_m): hider.refresh())
	main.net.friends.connect( func(_m): hider.refresh())
	main.net.groups.connect( func(_m): hider.refresh())
	main.net.disconnected.connect(hider.clear)
	main.npcs.npc_added.connect(hider.on_npc)
	main.npcs.npc_changed.connect(hider.on_npc_changed)
	main.npcs.npc_died.connect(hider.on_npc_died)
	main.side.setting_changed.connect(hider.on_setting)
	main.slayer_plugin = preload("res://slayer_plugin.gd").new()
	main.slayer_plugin.main = main
	main.add_child(main.slayer_plugin)
	main.net.slayer_task.connect(main.slayer_plugin.on_task)
	main.slayer_task.plugin = main.slayer_plugin
	var npc_hl: Node = preload("res://better_npc_highlight.gd").new()
	npc_hl.main = main
	main.add_child(npc_hl)
	main.npcs.npc_added.connect(npc_hl.on_npc)
	main.npcs.npc_changed.connect(npc_hl.on_npc_changed)
	main.npcs.npc_died.connect(npc_hl.on_npc_died)
	main.net.slayer_task.connect(npc_hl.on_task)
	main.net.disconnected.connect(npc_hl.clear)
	main.side.setting_changed.connect(npc_hl.on_setting)
	ground_markers = preload("res://ground_markers.gd").new()
	ground_markers.main = main
	main.add_child(ground_markers)
	main.side.setting_changed.connect(ground_markers.on_setting)
	main.orbs.world_map_menu.connect(ground_markers.orb_menu)
	main.orbs.outlines.append(ground_markers.minimap_tiles)
	for layer in [[main.items_ui.inv_panel, false], [main.items_ui.eq_panel, true]]:
		var count: = preload("res://slayer_plugin.gd").ItemCount.new()
		count.plugin = main.slayer_plugin
		count.items_ui = main.items_ui
		count.worn = layer[1]
		layer[0].add_child(count)
	main.net.disconnected.connect( func(): main.slayer_task.on_task({}))
	main.side.quest_clicked.connect(main.quest_ui.open_journal)
	main.side.quest_menu.connect( func(q: String):
		if not main.is_admin:
			return
		var opts: Array = []
		for t in preload("res://dev_menu.gd").QUEST_TOOLS:
			var action: = str(t[1])
			opts.append([str(t[0]), q, func(): main.net.send_line("devquest %s %s" % [action, q])])
		main.items_ui._open_menu(opts))
	_wire_quest_helper()
	main.side.style_chosen.connect( func(t, a, k, i): main.net.send_line("style %d %d %d %d %d" % [t, a, k, i, int(main.side.gear_info.get("wid", 0))]))
	main.side.spell_chosen.connect( func(i): main.net.send_line("spell %d" % i))
	main.side.autocast_chosen.connect( func(i, defensive): main.net.send_line("spell %d %d" % [i, 1 if defensive else 0]))
	main.side.freeze_scale_cb = func(): return main.player.tu("freeze", 0.25, "magic")
	main.side.rune_count_cb = func(obj): return main.items_ui.inv_items.reduce( func(n, it): return n + (int(it[1]) if int(it[0]) == obj else 0), 0)
	main.side.util_cast.connect( func(id, slot): main.net.send_line("cast %d %d" % [id, slot]))
	main.side.item_at = func(p): return main.items_ui.item_at_global(p)
	main.side.inventory_requested.connect( func():
		if main.current_page != "inventory":
			main.show_page("inventory"))
	main.side.spellbook_requested.connect( func():
		if main.current_page == "inventory":
			main.show_page("magic"))
	main.side.spec_pressed.connect( func(): main.net.send_line("spec"))
	main.side.accept_aid_toggled.connect( func(on): main.net.send_line("weaponutility aid " + ("on" if on else "off")))
	main.side.set_effect_toggled.connect( func(on): main.net.send_line("weaponutility frostweaver " + ("on" if on else "off")))
	main.side.shield_bash_pressed.connect( func(): main.net.send_line("shieldbash"))
	main.player.spec_toggle_requested.connect( func(): main.net.send_line("spec 1"))
	main.player.spec_disarm_requested.connect( func(): main.net.send_line("spec"))
	main.player.power_swing_requested.connect( func(yaw, power):
		if main.online:
			main.net.send_power_swing(yaw, power, main.player.swing_request_id))
	main.orbs.spec_clicked.connect( func(): main.net.send_line("spec"))
	main.net.spec.connect( func(m):
		main.side.on_spec(m)
		if not m.has("energy"):
			return
		main.orbs.set_orb("spec", int(m["energy"]), 100)
		main.orbs.set_spec_armed(bool(m["armed"]))
		main.orbs.set_spec_free(bool(m.get("free", false)))
		main.orbs.set_souls(int(m.get("souls", -1)), main.items_ui.icon_for(28338, 1))
		main.player.spec_energy = int(m["energy"])
		main.player.spec_free = bool(m.get("free", false))
		main.player.spec_queued = bool(m["armed"])
		main.player.spec_armed = main.player.spec_queued and main.player.spec_cost > 0 and not main.player.spec_instant)
	main.side.emote_requested.connect( func(slot, loops):
		main.net.send_line("emote slot %d%s" % [slot, " loop" if loops else ""]))
	main.side.pray_toggled.connect( func(i): main.net.send_line("pray %d" % i))
	main.side.setting_changed.connect(main.session.apply_setting)
	main.player.camera_style_changed.connect( func(style): main.esc_menu._put("camera_style", style))
	main.side.apply_all_settings()
	main.side.set_music_tracks(main.music.track_names())
	main.side.music_picked.connect(main.music.play_manual)
	main.side.music_skipped.connect(main.music.skip)
	main.music.track_changed.connect( func(n):
		main.side.on_music(n, main.music.area)
		main.net.send_line("musicplay %d" % int((main.music.files.get(n, {}) as Dictionary).get("midi", -1)))
		print("music: %s (%s)" % [n if n != "" else "silence", main.music.area]))
	main.side.on_music(main.music.now, main.music.area)
	main.side.message.connect( func(t): main.chat.add_message(t))
	main.side.logout_requested.connect( func(): main.session.logout())
	main.net.logoutok.connect( func(_m): main.session.on_logout_ok())




func _wire_quest_helper() -> void :
	main.quest_helper = preload("res://quest_helper.gd").new()
	main.quest_helper.main = main
	main.quest_helper.side = main.side
	main.quest_helper.npcs = main.npcs
	main.quest_helper.player = main.player
	main.add_child(main.quest_helper)
	main.orbs.quest_helper = main.quest_helper
	var agility: = preload("res://agility_plugin.gd").new()
	agility.name = "AgilityPlugin"
	agility.main = main
	agility.side = main.side
	main.add_child(agility)
	main.net.world.connect(agility.on_world)
	main.net.hint.connect(agility.on_hint)
	main.skills_ui.xp_gained.connect(agility.on_xp)
	var hint: = preload("res://hint_arrow.gd").new()
	hint.npcs = main.npcs
	hint.player = main.player
	main.add_child(hint)
	main.orbs.hint_arrow = hint
	main.net.hint.connect(hint.on_hint)
	main.net.welcome.connect( func(_m): hint.on_hint({"off": 1}))
	main.clue_helper = preload("res://clue_helper.gd").new()
	main.clue_helper.main = main
	var clue_arrow: = preload("res://hint_arrow.gd").new()
	clue_arrow.npcs = main.npcs
	clue_arrow.player = main.player
	main.add_child(clue_arrow)
	main.clue_helper.arrow = clue_arrow
	main.orbs.targets.append(clue_arrow)
	main.hud_layer.add_child(main.clue_helper)
	main.net.clue_help.connect(main.clue_helper.on_help)
	main.net.disconnected.connect(main.clue_helper.clear)
	var screen_fade: = preload("res://screen_fade.gd").new()
	main.add_child(screen_fade)
	main.net.fade.connect(screen_fade.on_fade)
	var darkness: = preload("res://darkness.gd").new()
	main.add_child(darkness)
	main.net.dark.connect(darkness.on_dark)
	main.net.msg.connect(main.npcs.nex_fx.on_msg)
	main.net.stats.connect(main.npcs.nex_fx.on_stats)
	main.world_map.pin = main.quest_helper.map_pin
	main.world_map.clue_pin = main.clue_helper.map_pins
	var waypoint: = preload("res://waypoint.gd").new()
	waypoint.player = main.player
	waypoint.send = func(line): main.net.send_line(line)
	waypoint.shown = func(): return main.online and main.in_overworld
	main.add_child(waypoint)
	main.net.waypoint.connect(waypoint.on_route)
	main.net.disconnected.connect(waypoint.clear)
	main.orbs.targets.append(waypoint)
	main.orbs.lines.append(waypoint.minimap_line)
	main.world_map.waypoint = waypoint
	main.quest_step = preload("res://quest_step_ui.gd").new()
	main.quest_step.side = main.side
	main.quest_step.main = main
	main.hud_layer.add_child(main.quest_step)
	main.courier_step = preload("res://courier_step_ui.gd").new()
	main.courier_step.side = main.side
	main.courier_step.player = main.player
	main.hud_layer.add_child(main.courier_step)
	main.net.courier.connect(main.courier_step.on_courier)
	main.net.welcome.connect( func(_m): main.courier_step.on_courier({"off": 1}))
	main.skotizo_altars = preload("res://skotizo_altars_ui.gd").new()
	main.hud_layer.add_child(main.skotizo_altars)
	main.net.skaltars.connect(main.skotizo_altars.on_altars)
	main.net.disconnected.connect( func(): main.skotizo_altars.on_altars({"off": 1}))
	main.tempoross_ui = preload("res://tempoross_ui.gd").new()
	main.hud_layer.add_child(main.tempoross_ui)
	main.net.tp.connect(main.tempoross_ui.on_tp)
	main.net.disconnected.connect( func(): main.tempoross_ui.on_tp({"off": 1}))
	var tempoross_helper = preload("res://tempoross_helper.gd").new(main)
	main.add_child(tempoross_helper)
	main.net.tp.connect(tempoross_helper.on_tp)
	main.net.tpperm.connect(tempoross_helper.on_perm)
	main.net.disconnected.connect(tempoross_helper.clear)
	main.ba_hud = preload("res://ba_hud.gd").new()
	main.hud_layer.add_child(main.ba_hud)
	main.net.bahud.connect(main.ba_hud.on_bahud)
	main.net.disconnected.connect( func(): main.ba_hud.on_bahud({"on": 0}))
	main.tempoross_lobby = preload("res://tempoross_lobby_ui.gd").new()
	main.hud_layer.add_child(main.tempoross_lobby)
	main.net.tplobby.connect(main.tempoross_lobby.on_lobby)
	main.net.disconnected.connect( func(): main.tempoross_lobby.on_lobby({"off": 1}))
	main.gotr_ui = preload("res://gotr_ui.gd").new()
	main.hud_layer.add_child(main.gotr_ui)
	main.net.gotr.connect(main.gotr_ui.on_gotr)
	main.net.disconnected.connect( func(): main.gotr_ui.on_gotr({"off": 1}))
	var gotr_helper = preload("res://gotr_helper.gd").new(main)
	main.add_child(gotr_helper)
	main.hud_layer.add_child(gotr_helper.panel())
	main.net.gotr.connect(gotr_helper.on_gotr)
	main.net.gotrpts.connect(gotr_helper.on_points)
	main.net.disconnected.connect(gotr_helper.clear)
	main.wintertodt_ui = preload("res://wintertodt_ui.gd").new()
	main.hud_layer.add_child(main.wintertodt_ui)
	main.net.wt.connect(main.wintertodt_ui.on_wt)
	main.wintertodt_ui.side = main.side
	main.net.inv.connect( func(_m): main.wintertodt_ui.on_pack(main.items_ui.inv_items))
	main.net.disconnected.connect( func(): main.wintertodt_ui.on_wt({"off": 1}))
	main.wb_damage = preload("res://world_boss_dmg_ui.gd").new()
	main.hud_layer.add_child(main.wb_damage)
	main.net.wbdmg.connect(main.wb_damage.on_wbdmg)
	main.net.disconnected.connect( func(): main.wb_damage.on_wbdmg({"off": 1}))
	main.gw_essence = preload("res://godwars_essence_ui.gd").new()
	main.hud_layer.add_child(main.gw_essence)
	main.net.gwessence.connect(main.gw_essence.on_essence)
	main.td_room = preload("res://td_multiway_ui.gd").new()
	main.hud_layer.add_child(main.td_room)
	main.net.tdroom.connect(main.td_room.on_room)
	main.net.disconnected.connect( func(): main.td_room.on_room({"off": 1}))
	main.net.disconnected.connect( func(): main.gw_essence.on_essence({"off": 1}))
	main.sailing_helper = preload("res://sailing_helper_ui.gd").new()
	main.sailing_helper.side = main.side
	main.sailing_helper.chat = main.chat
	main.sailing_helper.player = main.player
	main.hud_layer.add_child(main.sailing_helper)
	main.net.sailing.connect(main.sailing_helper.on_sailing_state)
	main.sailing_marks = preload("res://sailing_marks.gd").new(main)
	main.add_child(main.sailing_marks)
	main.net.sh.connect(main.sailing_marks.on_sh)
	main.net.marks.connect(main.sailing_marks.on_marks)
	main.net.path.connect(main.sailing_marks.on_path)
	main.net.welcome.connect( func(_m): main.sailing_marks.clear())
	main.net.welcome.connect( func(_m): main.player.clear_instance_tiles())
	main.net.disconnected.connect(main.sailing_marks.clear)
	main.quest_ui.side = main.side
	main.side.helper_view.items_ui = main.items_ui
	main.quest_ui.track_requested.connect( func(quest):
		main.net.send_line("questtrack " + (quest if quest != "" else "off"))
		if quest != "":
			main.side.show_page("quests")
			main.side._quest_view("helper"))
	main.side.helper_view.stop_requested.connect( func(): main.net.send_line("questtrack off"))
	main.net.qguide.connect( func(m):
		main.quest_ui.tracked_quest = String(m.get("quest", ""))
		main.quest_helper.on_guide(m)
		main.quest_step.on_guide(m)
		main.side.helper_view.on_guide(m))
	main.side.setting_changed.connect( func(key, _value):
		if key == "mod_quest_helper":
			main.side._quest_view(main.side.quest_view))
	main.side._quest_view(main.side.quest_view)


func wire_cameras_and_crowd() -> void :
	if main.player != null:
		main.director = preload("res://camera_director.gd").new()
		main.director.cam = main.cam
		main.director.player = main.player
		main.director.npcs = main.npcs
		main.director.hud = main.hud_layer
		main.add_child(main.director)
		main.npcs.hit_landed.connect(main.director.on_hit)
		main.npcs.me_hit.connect(main.director.on_me_hit)
		main.crowd = preload("res://crowd.gd").new()
		main.add_child(main.crowd)
		main.crowd.setup(main.player, main.hud_layer)
		main.director.crowd = main.crowd
		main.player.crowd_ref = main.crowd
		main.volley = preload("res://volley.gd").new()
		main.add_child(main.volley)
		main.volley.setup(main.player, main.crowd, main.sfx)
		main.crowd.hurt_cb = func(dmg):
			if main.online:
				main.net.send_line("devhurt %d" % dmg)
		main.crowd.swing_result.connect( func(kills, at): main.director.on_hit(10 + kills * 4, at))
		main.crowd.wave_started.connect( func(w, ws, n):
			main.chat.add_message("Wave %d of %d: %d incoming!" % [w, ws, n], 1)
			main.director.on_wave())
		main.crowd.finished.connect( func(slain, total, reason):
			main.chat.add_message({"clear": "The crowd is defeated! %d of %d fell.", "time": "Time is up: %d of %d fell.", "death": "You died: %d of %d fell."}.get(reason, "%d of %d") % [slain, total], 1))
		main.crowd.message.connect( func(text): main.chat.add_message(text, 1))



func wire_hotkeys_and_places() -> void :
	main.hotkeys = preload("res://hotkeys.gd").new()
	main.add_child(main.hotkeys)
	main.hotkeys.setup(main.net, main.items_ui, main.hud_layer)
	main.hotkeys.player = main.player
	main.hotkeys.side = main.side
	main.hotbar = preload("res://hotbar.gd").new()
	main.hud_layer.add_child(main.hotbar)
	main.hotbar.setup(main)
	main.net.hotbar.connect(main.hotbar.on_saved)
	main.net.inv.connect(main.hotbar.on_inventory)
	main.side.drag_to_hotbar.connect(main.hotbar.begin_drag)
	main.side.keeps_armed = main.hotbar.holds
	main.net.welcome.connect( func(_m): main.net.send_line("hotbar"))
	main.net.welcome.connect( func(_m): main.net.send_line("helpcmds"))
	main.net.helpcmds.connect( func(m):
		main.welcome.set_commands(m.get("cmds", []))
		if bool(m.get("open", false)):
			main.welcome.open("help", "Commands"))
	main.hotbar.set_enabled(bool(main.side.settings.get("hotbar", true)))
	main.ui_unlock = preload("res://ui_unlock.gd").new()
	main.ui_unlock.groups_cb = main.hud.ui_groups
	main.ui_unlock.relayout_cb = main.hud.relayout
	main.hud_layer.add_child(main.ui_unlock)
	main.hud.place_dash(main.get_viewport().get_visible_rect().size)
	if main.player != null:
		main.arena = preload("res://pvp_arena.gd").new()
		main.add_child(main.arena)
		main.arena.setup(main.player)
		var replaced: Dictionary = main._load_levels()
		if replaced.has("arena/skullslayer_arena.txt"):
			main.skull_arena = replaced["arena/skullslayer_arena.txt"]
		else:
			main.skull_arena = preload("res://custom_map.gd").new()
			main.add_child(main.skull_arena)
			main.skull_arena.setup(main.player, true)
		if replaced.has("hub/floating_bastion.txt"):
			main.hub_map = replaced["hub/floating_bastion.txt"]
		else:
			main.hub_map = preload("res://custom_map.gd").new()
			main.hub_map.dir = "res://assets/original/hub"
			main.hub_map.grid = "floating_bastion.txt"
			main.add_child(main.hub_map)
			main.hub_map.setup(main.player)
		main.hub = preload("res://hub.gd").new()
		main.add_child(main.hub)
		main.hub.setup(main.player)
		main.orbs.hub = main.hub
		var below: = preload("res://sky_world.gd").new()
		below.gfx = main.gfx
		below.player = main.player
		below.hub = main.hub
		below.hub_map = main.hub_map
		below.world_lod = main.world_lod
		main.add_child(below)
		below.setup()
		var dive: = preload("res://skydive.gd").new()
		dive.player = main.player
		dive.net = main.net
		dive.hub = main.hub
		dive.hub_map = main.hub_map
		dive.gfx = main.gfx
		dive.sky_world = below
		dive.warm = main.warm_sky
		dive.make_glider = func() -> Node3D: return dive.glider_node(main.world_pack, main.world_act._dress)
		if main.npcs != null:
			main.npcs.make_glider = dive.make_glider
		main.add_child(dive)



func wire_dev_tools() -> void :
	main.dev = preload("res://dev_menu.gd").new()
	main.dev.items_ui = main.items_ui
	main.dev.gfx = main.gfx
	main.dev.director = main.director
	main.dev.crowd = main.crowd
	main.dev.hotkeys = main.hotkeys
	main.dev.quests_cb = func() -> Array: return main.side.quest_data.keys() if main.side != null else []
	main.dev.weapon_class_cb = func(): return main.player.weapon_class if main.player != null else "unarmed"
	main.dev.coords_cb = func(): return main.orbs.coords_text()
	main.dev.coords_show_cb = func(on: bool): main.orbs.set_show_coords(on)
	main.devwin = preload("res://dev_tools.gd").new()
	main.devwin.info_cb = main._dev_info
	main.devwin.items_cb = func() -> Dictionary: return {"worn": main.items_ui.worn_items, "inv": main.items_ui.inv_items, "meta": main.items_ui.meta}
	if main.arena_ui != null:
		main.duel_ui.devwin = main.devwin
	main.devwin.clog = main.combat_log
	main.devwin.impact = main.impact
	main.devwin.hitbox_cb = func(on: bool): main.player.show_hitbox = on
	main.devwin.colliders_cb = func(on: bool): main.player.show_colliders = on
	main.devwin.lag = main.lag
	main.add_child(main.devwin)
	main.dev.window = main.devwin
	main.devwin.setup(main.dev, main.world_act.studio_fast_boot)
	main.dev.command.connect( func(l): main.net.send_line(l))
	main.net.plist.connect(main.dev.on_players)
	main.net.botstat.connect(main.dev.on_botstat)
	main.net.slayertps.connect(main.dev.on_slayertps)
	main.net.testlag.connect(main.devwin.on_testlag)
	main.dev.fly_toggled.connect( func(on): main.player.fly_mode = on)
	main.dev.fly_speed_changed.connect( func(v): main.player.fly_speed = v)



func wire_hud_finish() -> void :
	main.tabs = preload("res://tabs.gd").new()
	main.hud_layer.add_child(main.tabs)
	main.tabs.page_selected.connect(main.show_page)
	main.net.sailing.connect( func(m): main.tabs.set_sailing(int(m.get("on", 0)) == 1))
	main.net.disconnected.connect( func(): main.tabs.set_sailing(false))
	main.net.gear.connect( func(m): main.tabs.set_spellbook(int(m.get("spellbook", 0))))
	main.hud_layer.move_child(main.ui_unlock, main.hud_layer.get_child_count() - 1)

	main.hud.relayout()
	main.get_viewport().size_changed.connect(main.hud.relayout)
	US.on_change = main.hud.relayout
	main.hint_label = preload("res://hint_strip.gd").new()
	main.hud_layer.add_child(main.hint_label)
	main.action_text = RichTextLabel.new()
	main.action_text.bbcode_enabled = true
	main.action_text.fit_content = false
	main.action_text.scroll_active = false
	main.action_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	main.action_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.action_text.position = Vector2(6, 2)
	main.action_text.size = Vector2(420, 24)
	main.action_text.add_theme_font_override("normal_font", preload("res://ui_font.gd").get_font("b12"))
	main.action_text.add_theme_font_size_override("normal_font_size", 16)
	main.action_text.add_theme_constant_override("shadow_offset_x", 1)
	main.action_text.add_theme_constant_override("shadow_offset_y", 1)
	main.action_text.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	main.action_text.visible = false
	main.hud_layer.add_child(main.action_text)
	main.chat.set_player_name(main.player_name)
	if OS.has_feature("android") or OS.get_environment("SKULL_TOUCH") == "1":
		var touch: = preload("res://touch_controls.gd").new()
		main.add_child(touch)
		touch.setup(main)
	var pad: = preload("res://gamepad.gd").new()
	main.add_child(pad)
	pad.controller_active.connect(main.chat.show_controller_pace)
	pad.setup(main)
	main.npcs.attack_landed.connect(pad.on_attack_landed)
	for window in [main.bank_ui, main.deposit_ui, main.shop_ui, main.tool_store, main.party_chest, _ge_win, 
			main.trade_ui, main.slayer_rewards, main.toa_invocations, main.barracuda_trials, main.colosseum_ui, 
			main.slayer_masters, main.barrows_chest, main.doom_loot, main.huey_board, main.tele_ui, main.makeover_ui, 
			main.random_event_ui, main.bank_pin_ui, main.dialogue, main.choice, main.support_ui, main.hiscores_ui, 
			main.player_card, main.loot_ui, main.cosmetics_ui, main.wardrobe_ui, main.sailing_mermaid, main.esc_menu, main.welcome, 
			main.new_options, main.xmas_win, main.achievements, main.world_map, main.sailing_log, main.sailing_board, 
			main.devwin, main.dev, main.quest_ui, pad.quick_menu, pad.quick_chat]:
		main.keys.track_window(window)
	main.keys.track_window(main.name_change_ui, true)
	main.keys.track_window(main.skills_ui.guide, true)
	for panel in [main.duel_ui._panel, main.arena_ui._root, main.ffa_ui._bar]:
		main.keys.track_window(panel)
	main.keys.cursor_toggled.connect(pad.cursor_changed)
	main.keys.pad_tab_selected.connect(pad.focus_tab)
	if FileAccess.file_exists("res://phone_probe.txt") or OS.get_environment("SKULL_PROBE") != "":
		var probe: = preload("res://phone_probe.gd").new()
		main.add_child(probe)
		probe.setup(main)
	if main.start_page != "":
		main.net.stats.connect( func(_m): if main.current_page == "": main.show_page(main.start_page))
	if main.server_host == "" and not OS.has_feature("editor"):

		var sf: = preload("res://updater.gd").install_dir().path_join("server.txt")
		if FileAccess.file_exists(sf):
			main.server_host = FileAccess.get_file_as_string(sf).strip_edges()
	if main.server_host != "":
		main.net.host = main.server_host
	if main.server_port > 0:
		main.net.port = main.server_port
	main.session.build_esc_menu()
	if main.menu_mode:
		main.session.build_menu()
	elif main.studio != null:
		main.studio.connect_when_ready()
	else:
		main.net.connect_to_server(main.player_name)



func _clog_new(m: Dictionary) -> void :
	var item: = String(m.get("n", ""))
	main.side.on_clog_sum(m)
	if bool(main.side.settings.get("clog_chat", true)):
		main.chat.add_message("New item collected: <col=ef1020>%s</col>" % item)
	if bool(main.side.settings.get("clog_popup", true)) and main.notify != null:
		var icon: Texture2D = main.items_ui.icon_for(int(m.get("id", 0)), 1) if main.items_ui != null else null
		main.notify.toast("COLLECTION LOG", item, ["New item collected"], 4.5, 0.0, icon)
	if clog_ui != null:
		clog_ui.on_new(m)
