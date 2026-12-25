extends RefCounted




const SLOW_FPS: = 24
const FPS_CAPS: = [0, 30, 60, 90, 120, 144, -1]

const CURSORS: = {
	Input.CURSOR_ARROW: ["cursor_arrow", Vector2(2, 2)], 
	Input.CURSOR_POINTING_HAND: ["cursor_hand", Vector2(8, 2)], 
	Input.CURSOR_IBEAM: ["cursor_beam", Vector2(5, 12)], 
	Input.CURSOR_MOVE: ["cursor_arrow", Vector2(2, 2)], 
	Input.CURSOR_DRAG: ["cursor_arrow", Vector2(2, 2)], 
	Input.CURSOR_CAN_DROP: ["cursor_arrow", Vector2(2, 2)], 
}
const Npcs: = preload("res://npcs.gd")
const Binds: = preload("res://binds.gd")
const UiFont: = preload("res://ui_font.gd")

var main: Node3D
var _windowed_rect: = Rect2i()
var lobby: Control
var _hs_layer: CanvasLayer
var _top_wait: = -1.0
var _welcomed: = false
var _slow_t: = 0.0
var _slow_hinted: = false


func _init(game: Node3D) -> void :
	main = game



func build_esc_menu() -> void :
	main.esc_menu = preload("res://esc_menu.gd").new()
	main.esc_menu.main = main
	main.esc_menu.side = main.side
	main.esc_menu.open_immersive_skilling = func():
		if main.immersive_skilling != null: main.immersive_skilling.show_panel()
	main.esc_menu.open_loot_tracker = func():
		if main.loot_tracker != null:
			main.loot_tracker.open()
	main.esc_menu.hotkeys = main.hotkeys
	main.esc_menu.duel_ui = main.duel_ui
	main.esc_menu.is_admin = func(): return main.is_admin
	main.add_child(main.esc_menu)
	main.esc_menu.logout_requested.connect(logout)
	main.esc_menu.support_requested.connect( func():
		if main.support_ui != null:
			main.support_ui.tab = 0
			main.support_ui.ask_open())
	main.esc_menu.hiscores_requested.connect( func():
		if main.hiscores_ui != null:
			main.hiscores_ui.ask_open())
	main.esc_menu.collection_log_requested.connect( func():
		if main.wiring.clog_ui != null:
			main.wiring.clog_ui.ask_open())
	main.esc_menu.achievements_requested.connect( func():
		if main.achievements != null:
			main.achievements.open())
	main.esc_menu.perks_requested.connect( func():
		if main.support_ui != null:
			main.support_ui.tab = 1
			main.support_ui.ask_open())
	main.esc_menu.store_requested.connect( func():
		main.net.send_line("cosmetics open support"))
	main.esc_menu.quit_requested.connect( func(): logout(true))
	main.esc_menu.closed.connect(overlay_closed)
	main.net.me.connect(main.esc_menu.on_me)

	main.welcome = preload("res://welcome.gd").new()
	main.add_child(main.welcome)
	main.welcome.closed.connect(overlay_closed)
	main.welcome.controls_requested.connect( func(): main.esc_menu.open("keybinds"))
	main.welcome.bug_requested.connect( func():
		if main.bug_report != null:
			main.bug_report.open())
	main.esc_menu.help_requested.connect( func(): main.welcome.open("help"))

	main.new_options = preload("res://new_options_ui.gd").new()
	main.new_options.main = main
	main.add_child(main.new_options)
	main.new_options.closed.connect(overlay_closed)

	main.xmas_win = preload("res://xmas_ui.gd").new()
	main.xmas_win.main = main
	main.add_child(main.xmas_win)
	main.xmas_win.closed.connect(overlay_closed)


func overlay_closed() -> void :
	main._restore_mouse()


func build_menu() -> void :
	main.menu = preload("res://main_menu.gd").new()
	main.add_child(main.menu)
	main.menu.play.connect( func(n: String, pw: String, code: String):
		main.player_name = n
		main.chat.set_player_name(n)
		_top_wait = -1.0
		main.net.close()
		main.net.pre_login = ["lobby"]

		if main.menu.resetting:
			main.net.login_line = "reset %s %s %s" % [n, code, pw]
		else:
			main.net.login_line = ("register %s %s %s" % [n, pw, code]) if code != "" else (("auth %s %s" % [n, pw]) if pw != "" else "")
		main.net.connect_to_server(n))
	main.menu.mail_requested.connect( func(n: String):
		main.net.close()
		main.net.pre_login = []
		main.net.login_line = "resetmail " + n
		main.net.connect_to_server(n))
	main.net.top.connect( func(m: Dictionary):
		if _top_wait >= 0.0:
			_top_wait = -1.0
			main.net.close()
		main.menu.show_top(m)
		if m.has("online") and lobby != null:
			lobby.set_online(int(m["online"])))
	main.menu.quit_requested.connect( func(): main.get_tree().quit())
	main.menu.settings_requested.connect( func(): main.esc_menu.open_from_menu())
	main.net.welcome.connect( func(_m): close_menu())
	_build_lobby()
	open_menu()


func _build_lobby() -> void :
	lobby = preload("res://lobby_ui.gd").new()
	main.menu.add_child(lobby)
	main.menu.move_child(lobby, 1)
	main.net.profile.connect(on_profile)
	main.net.look.connect(lobby.on_look)
	lobby.command.connect( func(l: String): main.net.send_line(l))
	lobby.enter_requested.connect(_lobby_enter)
	lobby.logout_requested.connect( func():
		main.net.close()
		open_menu())
	lobby.tab_requested.connect(_lobby_tab)
	main.achievements.closed.connect( func(): main.achievements.layer = 112)



func on_profile(m: Dictionary) -> void :
	main.menu.waiting = false
	main.player_name = str(m.get("name", main.player_name))
	main.menu.remember_name(main.player_name)
	main.chat.set_player_name(main.player_name)
	lobby.npcs = main.npcs
	lobby.items_ui = main.items_ui
	main.menu.set_lobby(true)
	lobby.open(m)
	_preload_area(m)
	if OS.get_cmdline_user_args().has("--menuplay"):
		_lobby_enter("")


var preload_note: = ""
var _preload_from: = 0
var _preload_left: = 0





func _preload_area(m: Dictionary) -> void :
	preload_note = ""
	var at: Array = m.get("at", [])
	if at.size() < 3:
		return
	main.player.level = int(at[2])
	main.player.pos = Vector2(float(at[0]) + 0.5, - (float(at[1]) + 0.5))
	main.player._apply_transform()
	main.player._update_camera()
	_preload_from = Time.get_ticks_msec()
	_preload_left = main.squares_left(64.0)
	preload_note = "the lobby preloaded %d,%d" % [int(at[0]), int(at[1])]
	print("[loading] lobby: preloading the squares round %d,%d (%d to build)" % [int(at[0]), int(at[1]), _preload_left])



func preload_status() -> String:
	if preload_note == "":
		return "no lobby preload"
	var left: int = main.squares_left(64.0)
	return "%s for %d ms, %d of %d squares built by PLAY" % [preload_note, Time.get_ticks_msec() - _preload_from, maxi(_preload_left - left, 0), _preload_left]



func _lobby_enter(_mode: String) -> void :
	if main.menu.waiting:
		return
	_hs_over_menu(false)
	main.menu.begin_wait()
	if preload_note != "":
		preload_note = preload_status()
	main.net.send_line("enter")


func _lobby_tab(tab: String) -> void :
	match tab:
		"lobby":
			lobby.set_tab(tab)
		"achievements":
			main.achievements.layer = 125
			main.achievements.open()
		"hiscores":
			_hs_over_menu(true)
			main.hiscores_ui.ask_open()
		"settings":
			main.esc_menu.open_from_menu()



func _hs_over_menu(on: bool) -> void :
	if main.hiscores_ui == null or main.player_card == null:
		return
	if on and _hs_layer == null:
		_hs_layer = CanvasLayer.new()
		_hs_layer.layer = 125
		main.add_child(_hs_layer)
		main.hiscores_ui.reparent(_hs_layer, false)
		main.player_card.reparent(_hs_layer, false)
		main.hiscores_ui.closed.connect(_hs_over_menu.bind(false), CONNECT_ONE_SHOT)
	elif not on and _hs_layer != null:
		main.hiscores_ui.close()
		main.player_card.close()
		main.hiscores_ui.reparent(main.hud_layer, false)
		main.player_card.reparent(main.hud_layer, false)
		_hs_layer.queue_free()
		_hs_layer = null



func open_menu(message: = "") -> void :
	if main.menu == null:
		return
	main.player.process_mode = Node.PROCESS_MODE_DISABLED
	if main.director != null and main.director.ui_hidden:
		main.director.set_ui_hidden(false)
	if main.devwin != null:
		main.devwin.close()
	if main.esc_menu != null:
		main.esc_menu.close()
	if main.welcome != null:
		main.welcome.close()
	if main.achievements != null:
		main.achievements.close()
	lobby.close()
	main.menu.open(message)
	request_top()


func close_menu() -> void :
	if main.menu == null or not main.menu.visible:
		return
	main.menu.close()
	lobby.close()
	main.player.process_mode = Node.PROCESS_MODE_INHERIT
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	main.keys.capture_camera()



func request_top() -> void :
	if main.menu != null and main.menu.in_lobby:
		main.net.send_line("top")
		return
	if main.menu == null or main.menu.waiting or main.online or _top_wait >= 0.0:
		return
	main.net.close()
	main.net.pre_login = []
	main.net.login_line = "top"
	_top_wait = 0.0
	main.net.connect_to_server(main.player_name)



func menu_tick(delta: float) -> void :
	if _top_wait >= 0.0:
		_top_wait += delta
		if main.net.state == "closed" or _top_wait > 5.0:
			_top_wait = -1.0
			main.net.close()
			if main.menu != null:
				main.menu.top_failed()
	if main.menu == null or not main.menu.visible or not main.menu.waiting:
		return
	var t: float = main.menu.tick(delta)
	if main.net.state == "closed" or t > 8.0:
		main.net.close()
		main.menu.failed("Could not reach the server. Is it running?")


func on_welcome(msg: Dictionary) -> void :
	main.player_name = String(msg.get("name", main.player_name))
	if main.menu != null:
		main.menu.remember_name(main.player_name)
	if msg.has("now"):
		main.gfx.clock_offset = float(msg["now"]) / 1000.0 - Time.get_unix_time_from_system()
	main.player.retaliation.cancel()
	main.player.stop_loops()
	main.online = true
	if main.chat != null:
		main.chat._started = Time.get_ticks_msec()
	sync_auto_loot()
	sync_hide_wings()
	sync_alch_warn()
	sync_drop_warn()
	main.duel_ui.reset()
	main.world_act.reset()
	if main.loot_tracker != null:
		main.loot_tracker.reset_login()
		if main.loot_tracker.is_open():
			main.loot_tracker.open()
	if main.item_prices != null:
		main.item_prices.reset_login()
	main.is_admin = bool(msg.get("admin", false))
	main.items_ui.shift_drops = false
	main.in_overworld = false
	main.orbs.overworld = false
	main.devwin.set_access(main.is_admin, main.in_overworld)
	if not main.is_admin:
		main.devwin.close()
	main.chat.set_open( not main.player.touch_play)
	main.npcs.set_own_rank(int(msg.get("rank", 0)))
	if main.esc_menu != null:
		main.esc_menu.login_ms = Time.get_ticks_msec()
		main.esc_menu.prepare()
	main.npcs.my_slot = int(msg["slot"])
	main.player.level = int(msg.get("level", 0))
	main.player.pos = Vector2(float(msg["x"]) + 0.5, - (float(msg["y"]) + 0.5))
	main.player._apply_transform()
	print("online as %s at tile %d,%d (slot %d)" % [msg["name"], msg["x"], msg["y"], msg["slot"]])
	main.player.auto_attack = main.auto_attack
	if main.menu != null and not _welcomed and main.test_cmds.is_empty() and not OS.is_debug_build():
		_welcomed = true
		var options: bool = main.new_options.should_show()
		if main.welcome.should_show():
			main.welcome.call_deferred("open")
			if options:
				main.welcome.closed.connect(main.new_options.open, CONNECT_ONE_SHOT)
		elif options:
			main.new_options.call_deferred("open")
		_mouse_menu_tip(str(msg.get("name", main.player_name)))
		_lock_on_tip(str(msg.get("name", main.player_name)))
	if main.test_cmds.size() > 0:
		main.hooks.run_test_cmds()




func _mouse_menu_tip(account: String) -> void :
	var cf: = ConfigFile.new()
	cf.load("user://welcome.cfg")
	var who: = account.to_lower()
	if bool(cf.get_value("mouse_menu_tip", who, false)):
		return
	cf.set_value("mouse_menu_tip", who, true)
	cf.save("user://welcome.cfg")
	var free: = Binds.key_name("mouse")
	var use: = "%s / %s" % [Binds.key_name("take"), Binds.key_name("use")]
	main.notify.toast("NEW: INTERACTION MENUS", "Press %s to open menus" % free, [
		"While the camera is locked only a faint glow marks what has a menu, so movement and fights are never interrupted.", 
		"%s uses the nearest thing. Press %s to free the mouse and point at things for their menu." % [use, free], 
		"Press %s again, or click the game, to lock the camera back." % free], 8.0, 1.0)



func _lock_on_tip(account: String) -> void :
	var cf: = ConfigFile.new()
	cf.load("user://welcome.cfg")
	var who: = account.to_lower()
	if bool(cf.get_value("lock_on_tip", who, false)):
		return
	cf.set_value("lock_on_tip", who, true)
	cf.save("user://welcome.cfg")
	main.notify.toast("NEW", "Press %s to turn on lock-on target." % Binds.key_name("lock_on"), [], 6.0, 1.0)



func on_duel(m: Dictionary) -> void :
	match str(m.get("state", "")):
		"found":
			main.hotkeys.set_fight_style(str(m.get("style", "classic")))
		"over", "idle":
			main.hotkeys.set_fight_style("")
			if str(m.get("state", "")) == "over":
				main.player._clear_lock()
				main.player.auto_lock_target = null
				main.player.retaliation.cancel()
				main.player.retaliation.pending_kind = ""
	main.duel_ui.on_duel(m)



func logout(quit_game: = false) -> void :
	if main.online and main.net != null and main.net.state == "connected":
		_after_logout = "quit" if quit_game else "menu"
		main.net.send_line("logoutask")
		return
	_do_logout(quit_game)


var _after_logout: = ""
var _alive_at: = -99999



func note_input(event: InputEvent) -> void :
	if not (event is InputEventKey or event is InputEventMouseMotion or event is InputEventMouseButton):
		return
	var now: = Time.get_ticks_msec()
	if now - _alive_at < 10000 or not main.online or main.net == null or main.net.state != "connected":
		return
	_alive_at = now
	main.net.send_line("alive")


func on_logout_ok() -> void :
	main.player.retaliation.cancel()
	var quit_game: = _after_logout == "quit"
	if _after_logout == "":
		return
	_after_logout = ""
	_do_logout(quit_game)


func _do_logout(quit_game: = false) -> void :
	if main.menu != null and not quit_game:
		main.net.close()
		main.online = false
		main.net.disconnected.emit()
		main.duel_ui.reset()
		main.ffa_ui.reset()
		if main.current_page != "":
			main.show_page("")
		open_menu()
		return
	if main.net != null:
		main.net.send_line("bye")
	main.get_tree().quit()


func on_ow(msg: Dictionary) -> void :
	main.player.retaliation.cancel()
	main.in_overworld = int(msg.get("on", 0)) == 1
	main.orbs.overworld = main.in_overworld
	main.items_ui.shift_drops = main.in_overworld
	if main.overworld_ui == null and main.hud_layer != null:
		main.overworld_ui = preload("res://overworld_ui.gd").new()
		main.hud_layer.add_child(main.overworld_ui)
		main.overworld_ui.command.connect( func(l: String): main.net.send_line(l))
	if main.overworld_ui != null:
		main.overworld_ui.set_on(main.in_overworld)
	if main.devwin != null:
		main.devwin.set_access(main.is_admin, main.in_overworld)




func watch_overworld_fps(delta: float) -> void :
	if not main.in_overworld or main.gfx == null:
		_slow_t = 0.0
		return
	_slow_t = _slow_t + delta if Engine.get_frames_per_second() < SLOW_FPS else 0.0
	if _slow_t < 8.0:
		return
	_slow_t = 0.0
	var vd: = float(main.gfx.p.get("view_distance", 60.0))
	if main.gfx.quality > 0 and not _slow_hinted:
		_slow_hinted = true
		main.chat.add_message("The world is running slowly here. Settings > Graphics > Low makes it much lighter.", 1)
	elif main.gfx.quality == 0 and vd > 50.0:
		main.gfx.set_param("view_distance", maxf(50.0, vd - 10.0))
		main.chat.add_message("Low frame rate: view distance lowered to %d tiles (Settings > Graphics)." % int(maxf(50.0, vd - 10.0)), 1)



static func set_cursor(golden: bool) -> void :
	for shape in CURSORS:
		var img: Image = Image.load_from_file(preload("res://asset_path.gd").of("res://assets/menu/%s.png" % CURSORS[shape][0])) if golden else null
		Input.set_custom_mouse_cursor(img, shape, CURSORS[shape][1])



func sync_auto_loot() -> void :
	if main.online and main.net != null and main.side != null:
		var enabled: = bool(main.side.settings.get("mod_auto_loot", false))
		var items: = str(main.side.settings.get("al_items", "")).replace("\n", " ").replace("\r", " ").left(262144)
		main.net.send_line("autoloot %d %s" % [1 if enabled else 0, items])



func sync_hide_wings() -> void :
	if main.online and main.net != null and main.side != null:
		main.net.send_line("winghide %d" % (1 if bool(main.side.settings.get("hide_wings", false)) else 0))



func sync_drop_warn() -> void :
	if main.online and main.net != null and main.side != null:
		main.net.send_line("dropwarn %d %d" % [1 if bool(main.side.settings.get("drop_warn", true)) else 0, maxi(0, int(main.side.settings.get("drop_warn_gp", 50000)))])



func sync_alch_warn() -> void :
	if main.online and main.net != null and main.side != null:
		main.net.send_line("alchwarn %d %d" % [1 if bool(main.side.settings.get("alch_warn", true)) else 0, maxi(0, int(main.side.settings.get("alch_warn_gp", 20000)))])


func apply_setting(key: String, value: Variant) -> void :
	if key == "hide_wings":
		sync_hide_wings()
	if key in ["drop_warn", "drop_warn_gp"]:
		sync_drop_warn()
	if key in ["alch_warn", "alch_warn_gp"]:
		sync_alch_warn()
	if key in ["mod_auto_loot", "al_items"]:
		sync_auto_loot()
	if key == "cos_all" or preload("res://cosmetic_view.gd").KEYS.has(key):
		preload("res://cosmetic_view.gd").set_key(key, bool(value))
		if main.npcs != null:
			main.npcs.cosmetics_changed()
	match key:
		"middle_mouse_camera":
			if main.player != null:
				main.player.middle_mouse_camera = bool(value)
		"sens":
			if main.player != null:
				main.player.sensitivity = 0.0028 * lerpf(0.4, 2.2, float(value))
		"fov":
			main.cam.fov = lerpf(55.0, 100.0, float(value))
		"sfx":
			main.sfx.volume = float(value)
		"ambience":
			main.sfx.ambience = float(value)
		"music":
			main.music.set_volume(float(value))
		"music_mute":
			main.music.set_muted(bool(value))
		"music_auto":
			main.music.set_auto(bool(value))
		"music_shuffle":
			main.music.set_shuffle(bool(value))
		"lock_cam":
			if main.player != null:
				main.player.lock_turn = 0.0 if float(value) <= 0.0 else lerpf(1.0, 12.0, float(value))
		"lock_face":
			if main.player != null:
				main.player.lock_face = bool(value)
		"lock_mode":
			if main.player != null:
				main.player.lock_mode = int(value)
		"lock_nearest":
			if main.player != null:
				main.player.lock_nearest = bool(value)
		"lock_priority":
			if main.player != null:
				main.player.lock_players_first = int(value) == 0
		"auto_retaliate":
			main.player.retaliation.enabled = bool(value)
			if not bool(value):
				main.player.retaliation.cancel()
		"hold_fire":
			if main.player != null:
				main.player.hold_fire = bool(value)
		"cam_collision":
			if main.player != null:
				main.player.cam_collide_on = bool(value)
		"first_person":
			if main.player != null:
				main.player.first_person_enabled = bool(value)
		"camera_style":
			if main.player != null:
				main.player.cam_style = clampi(int(value), 0, 2)
				if int(value) != main.player.cam_style:
					main.esc_menu._put("camera_style", main.player.cam_style)
		"camera_offset":
			if main.player != null:
				main.player.cam_shoulder_offset = clampf(float(value), 0.0, 1.0)
		"shake":
			if main.player != null:
				main.player.shake_scale = float(value)
		"hub_names":
			preload("res://hub.gd").show_people_names = bool(value)
		"chat_rank_fx":
			preload("res://supporter_ranks.gd").set_chat_mode(int(value))
			preload("res://rank_fx.gd").set_animated(main.get_tree(), true)
			if main.chat != null:
				main.chat.set_rank_fx_mode(int(value))
		"tag_rank_fx":
			preload("res://supporter_ranks.gd").tag_mode = clampi(int(value), 0, 2)
			if main.chat != null:
				main.chat.set_rank_fx_tag_mode(int(value))
			if main.npcs != null:
				main.npcs._redraw_tags()
		_ when key.begins_with("chat_ink_"):
			if main.chat != null:
				main.chat.set_ink(key, str(value))
		"chat_style", "chat_bg":
			if main.chat != null:
				main.chat.set_look(int(main.side.settings.get("chat_style", 0)), float(main.side.settings.get("chat_bg", 0.4)))

			preload("res://polished_ui.gd").set_glass(int(main.side.settings.get("chat_style", 0)) == 1, 
				float(main.side.settings.get("chat_bg", 0.4)), main.get_tree().root)
			main.side.relayout()
			main.side._refresh("auto_retaliate")
			if main.tabs != null:
				main.tabs.set_current(main.tabs.current)
		"ui_opacity":
			main.hud.ui_alpha = clampf(float(value), 0.2, 1.0)
			main.hud.apply_ui_alpha()
		"hit_flash":
			if main.impact != null:
				main.impact.no_flash = not bool(value)
		"bright":
			main.gfx.set_param("brightness", lerpf(0.4, 1.6, float(value)))
		"warn_open":
			preload("res://fx.gd").warn_open = float(value) * 2.0
		"warn_cave":
			preload("res://fx.gd").warn_cave = float(value) * 2.0
		"roofs":
			main.roof_mode = int(value)
		"text_size":
			UiFont.large = int(value) == 1
			main.get_viewport().size_changed.emit()
		"smooth_text":
			preload("res://pixel_aa.gd").set_smooth(bool(value))
			main.get_viewport().size_changed.emit()
		"hud_size":
			preload("res://ui_scale.gd").set_size(int(value))
			main.get_viewport().size_changed.emit()
		"sidebar_layout":
			preload("res://tabs.gd").split_rows = int(value) == 1
			if main.tabs != null:
				main.hud.relayout()
		"hide_closed_tabs":
			preload("res://tabs.gd").hide_closed = bool(value)
			if main.tabs != null:
				main.tabs.set_current(main.tabs.current)
			if not bool(value) and main.online and main.current_page == "" and main.player != null and not main.player.touch_play:
				main.show_page(main.start_page if main.start_page != "" else "inventory")
		"key_hints":
			preload("res://hint_strip.gd").enabled = bool(value)
		"cursor":
			set_cursor(int(value) == 0)
		"crosshair":
			if main.aim != null:
				main.aim.dot_on = bool(value)
		"hotbar":
			if main.hotbar != null:
				main.hotbar.set_enabled(bool(value))
		"hotbar_layout", "hotbar_cols", "hotbar_rows":
			if main.hotbar != null:
				main.hotbar.apply_layout()
		"aim_hints":
			if main.aim != null:
				main.aim.hint_enabled = bool(value)
		"gq":
			if main.forced_quality < 0:
				main.gfx.apply_preset(int(value))
		"atmos":
			main.gfx.set_atmosphere(main.forced_atmos if main.forced_atmos >= 0 else int(value))
			if main.side.settings.get("weather_auto", false):
				main.side.settings["weather_auto"] = false
				main.side._refresh("weather_auto")
				main.side._save_settings()
		"weather_fx":
			main.gfx.weather_fx = bool(value)
		"enhanced_fx":
			main.npcs.nex_fx.gfx = main.gfx
			main.npcs.nex_fx.switch(bool(value))
		"weather_auto":
			if main.forced_atmos < 0:
				main.gfx.set_auto_weather(bool(value))
		"g_aa", "g_shadow", "g_ao", "g_bloom", "g_haze", "g_mist", "g_veg", "g_trees", "g_water", "g_view", "g_scale":
			main.gfx.set_override(key.substr(2), int(value))
		"g_hidpi":
			main.gfx.web_sharp = bool(value)
			main.gfx.apply()
		"fps_cap":
			var cap: int = FPS_CAPS[clampi(int(value), 0, FPS_CAPS.size() - 1)]
			Engine.max_fps = maxi(cap, 0)


			var disable_vsync: = cap < 0 or OS.has_feature("android")
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if disable_vsync else DisplayServer.VSYNC_ADAPTIVE)
		"master":
			AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(value), 0.0001)))
		"mute_all":
			AudioServer.set_bus_mute(0, bool(value))
		"tag_size":
			Npcs.tag_size = lerpf(0.4, 2.0, float(value))
		"tag_mode":
			Npcs.tag_mode = int(value)
		"npc_timers":
			Npcs.npc_timers = bool(value)
		"target_mode":
			Npcs.target_mode = int(value)
			if main.npcs != null:
				main.npcs.refresh_bars()
		"hp_bar_style":
			if Npcs.osrs_bars != (int(value) == 1):
				Npcs.osrs_bars = int(value) == 1
				if main.npcs != null:
					main.npcs.rebuild_bars()
		"npc_levels":
			Npcs.npc_levels_all = int(value) == 1
			if main.npcs != null:
				main.npcs._redraw_tags()
		"fullscreen":
			_set_fullscreen(bool(value))


func _set_fullscreen(on: bool) -> void :
	if OS.has_feature("android"):
		main.get_tree().root.mode = Window.MODE_FULLSCREEN
		return
	if OS.has_feature("web"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
		return
	var window: = main.get_tree().root
	if window.mode == Window.MODE_WINDOWED:
		_windowed_rect = Rect2i(window.position, window.size)
	window.mode = Window.MODE_FULLSCREEN if on else Window.MODE_WINDOWED
	if not on:
		window.borderless = false
		call_deferred("_restore_windowed")


func _restore_windowed() -> void :
	if not is_instance_valid(main) or not main.is_inside_tree():
		return
	var window: = main.get_tree().root
	if window.mode != Window.MODE_WINDOWED:
		return
	var area: = DisplayServer.screen_get_usable_rect(window.current_screen)
	var bounds: = windowed_bounds(area, _windowed_rect)
	window.size = bounds.size
	window.position = bounds.position
	_windowed_rect = bounds




static func windowed_bounds(area: Rect2i, previous: Rect2i) -> Rect2i:
	if area.size.x <= 0 or area.size.y <= 0:
		return previous if previous.has_area() else Rect2i(0, 0, 1280, 720)
	var padding: = Vector2i(16, 32).min(area.size / 4)
	var room: = area.size - padding * 2
	var keep: = previous.has_area() and previous.size.x <= room.x and previous.size.y <= room.y
	var size: = previous.size if keep else Vector2i(Vector2(area.size) * 0.8).clamp(Vector2i.ONE, room)
	var pos: = previous.position if keep else area.position + (area.size - size) / 2
	pos = pos.clamp(area.position + padding, area.end - padding - size)
	return Rect2i(pos, size)
