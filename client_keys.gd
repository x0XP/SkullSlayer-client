extends RefCounted



signal cursor_toggled(free: bool)
signal pad_tab_selected

const Binds: = preload("res://binds.gd")

var main: Node3D
var _free_mouse_position: Vector2
var _windows: Array[Node] = []
var _web_lock_request: = 0
var _camera_had_mouse: = true


func _init(game: Node3D) -> void :
	main = game
	_free_mouse_position = main.get_viewport().get_mouse_position()




func track_window(window: Node, watch_hide: = false) -> void :
	if window == null or window in _windows:
		return
	_windows.append(window)
	if watch_hide:
		window.visibility_changed.connect(_visibility_changed.bind(window))


func _visibility_changed(window: Node) -> void :
	if not window.visible and window.is_inside_tree():
		restore_camera()



func note_mouse() -> void :
	var talking: bool = main.dialogue != null and main.dialogue.kind != ""
	if (main.menu == null or not main.menu.visible) and not talking and not window_open():
		_camera_had_mouse = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED




func restore_camera() -> void :
	if _camera_had_mouse and not window_open():
		capture_camera()



func capture_camera() -> void :
	_camera_had_mouse = true
	cursor_toggled.emit(false)
	if OS.has_feature("web"):

		_web_lock_request += 1
		_web_restore.call_deferred(_web_lock_request)
	elif _can_restore():
		set_mouse_free(false)


func _can_restore(explicit: = false) -> bool:
	if main.player == null or (main.menu != null and main.menu.visible):
		return false
	if window_open():
		return false
	if Engine.get_meta("ui_unlocked", false) or preload("res://pad_snap.gd").modal_shown(main.get_tree()) != null:
		return false
	if main.player.touch_play or (main.player.middle_mouse_camera and not explicit) or not main.get_window().has_focus():
		return false
	var focus: = main.get_viewport().gui_get_focus_owner()
	return not OS.has_feature("web") or not (focus is LineEdit or focus is TextEdit)


func _web_restore(request: int) -> void :
	if request == _web_lock_request and is_instance_valid(main) and main.is_inside_tree() and _can_restore():
		set_mouse_free(false)




func _web_check_lock(request: int) -> void :
	await main.get_tree().create_timer(0.2).timeout
	if request != _web_lock_request or not is_instance_valid(main) or not main.is_inside_tree():
		return
	if not _can_restore(true):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	cursor_toggled.emit(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED)


func window_open() -> bool:
	for window in _windows:
		if is_instance_valid(window) and (window.is_open() if window.has_method("is_open") else window.visible):
			return true
	return false



func set_mouse_free(free: bool) -> void :
	var viewport: = main.get_viewport()
	if OS.has_feature("web"):
		_web_lock_request += 1
		if not free:
			_web_check_lock(_web_lock_request)
	if free:
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			return
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var limit: = (viewport.get_visible_rect().size - Vector2.ONE).max(Vector2.ZERO)
		_free_mouse_position = _free_mouse_position.clamp(Vector2.ZERO, limit)
		viewport.warp_mouse(_free_mouse_position)
	elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_free_mouse_position = viewport.get_mouse_position()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED





var _tab_events: = {}


func before_gui(event: InputEvent) -> void :
	if not (event is InputEventKey and event.pressed) or not (event.keycode == KEY_TAB or Binds.is_event(event, "mouse")):
		return
	var f: = main.get_viewport().gui_get_focus_owner()
	var typing: = f is LineEdit or f is TextEdit
	for a in ["ui_focus_next", "ui_focus_prev"]:
		if not _tab_events.has(a):
			_tab_events[a] = InputMap.action_get_events(a)
		InputMap.action_erase_events(a)
		if typing or (main.menu != null and main.menu.visible):
			for ev in _tab_events[a]:
				InputMap.action_add_event(a, ev)
	if f != null and not typing:
		f.release_focus()

	if OS.has_feature("web") and not event.echo and not typing and not event.has_meta("pad_action") and Binds.is_event(event, "mouse") and _can_restore(true):
		_toggle_mouse()
		main.get_viewport().set_input_as_handled()


func _toggle_mouse() -> void :
	var free: = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if OS.has_feature("web") and not free and not _can_restore(true):
		return
	set_mouse_free(free)
	if free or not OS.has_feature("web"):
		cursor_toggled.emit(free)




func _press(event: InputEvent, echo: = false) -> bool:
	if not event.is_pressed() or (event.is_echo() and not echo):
		return false
	if event is InputEventMouseButton:
		return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or (main.player != null and main.player.middle_mouse_camera) or not event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
	return event is InputEventKey


func handle(event: InputEvent) -> void :
	if main.menu != null and main.menu.visible:
		return

	if event.is_pressed() and not event.is_echo() and main.net != null:
		for action in ["forward", "back", "left", "right", "attack"]:
			if Binds.is_event(event, action):
				main.net.send_line("escape")
				break
	if _press(event) and Binds.is_event(event, "camera_style") and main.player != null:
		main.esc_menu._put("camera_style", (main.player.cam_style + 1) % (3 if main.player.first_person_enabled else 2))
		return
	if _press(event) and main.director != null and not (main.get_viewport().gui_get_focus_owner() is LineEdit):
		if Binds.is_event(event, "hide_ui"):
			main.director.set_ui_hidden( not main.director.ui_hidden)
			return
		if main.director.ui_hidden and Binds.needs_ui(event):
			main.director.set_ui_hidden(false)
			if Binds.is_menu(event):
				return
	if _press(event) and main.spectate_ui != null and main.spectate_ui.key(event):
		return
	if _press(event) and main.duel_ui != null and main.duel_ui.spectating() and (Binds.is_event(event, "spec_prev") or Binds.is_event(event, "spec_next")):
		main.duel_ui.cycle_spec(1 if Binds.is_event(event, "spec_next") else -1)
		return
	if _press(event) and Binds.is_event(event, "mouse"):
		var loot = main.get("loot_ui")
		if loot != null and loot.is_open():
			return
		_toggle_mouse()
		return
	if _press(event, true) and main.skills_ui != null:
		if (Binds.is_event(event, "yes") or Binds.is_event(event, "no")) and main.duel_ui != null and main.duel_ui.asking():
			main.duel_ui.answer(Binds.is_event(event, "yes"))
			return
		if (Binds.is_event(event, "yes") or Binds.is_event(event, "no")) and main.join_requests != null and main.join_requests.asking():
			main.join_requests.answer(Binds.is_event(event, "yes"))
			return
		if Binds.is_event(event, "chat"):
			if main.online:
				main.chat.start_typing()
			return
		if Binds.is_event(event, "reply"):
			if main.online and not event.is_echo() and main.director != null and main.director.ui_hidden and main.social != null and main.social.last_from != "":
				main.director.set_ui_hidden(false)
			if main.online and not event.is_echo() and main.social != null and not main.social.reply():
				main.chat.add_message("Nobody has sent you a private message yet.")
			return
		if Binds.is_event(event, "practice"):
			if not main.is_admin:
				return
			main.dev.toggle()
			if not main.dev.is_open():
				restore_camera()
			return
		if Binds.is_event(event, "unstuck"):
			if main.online and main.ffa_ui != null and main.ffa_ui.active():
				main.ffa_ui.unstuck()
				return
		if Binds.is_event(event, "house_build"):
			var st = main.side.settings_tab if main.side != null else null
			var house: Dictionary = st.house if st != null else {}
			if bool(house.get("inside", false)) and bool(house.get("owner", false)) and bool(house.get("building", false)):
				main.net.send_line("housebuild menu")
				return
		if (Binds.is_event(event, "take") or Binds.is_event(event, "use") or Binds.is_event(event, "use_take")) and main.player != null and main.player.charge_down:
			main.player._cancel_charge()
		if Binds.is_event(event, "loot_window"):
			if not event.is_echo() and main.loot_ui != null and not (main.get_viewport().gui_get_focus_owner() is LineEdit):
				main.loot_ui.toggle()
			return
		if Binds.is_event(event, "take"):
			if main.ffa_ui != null and main.ffa_ui.active():
				main.ffa_ui.toggle_bar()
				return
			var dock: = main.get_tree().get_first_node_in_group("sailing_dock")
			if dock != null and dock.trim_first():
				return


			if main.aim != null and not main.aim.is_far() and not main.aim.target.is_empty() and String(main.aim.target.get("id", "")).begins_with("g") and main.aim.pick():
				return
			if main.online and main.ground != null:
				var gid: int = main.ground.nearest(main.player.pos)
				if gid >= 0:
					main.net.send_take(gid)
					main.world_act.take_sent[gid] = Time.get_ticks_msec()
			return
		if Binds.is_event(event, "use_take"):

			if main.online and (main.aim == null or main.aim.is_far() or not main.aim.pick()):
				main.world_act.take_nearest(true)
			return
		if Binds.is_event(event, "use"):
			if main.arena_ui != null and (main.arena_ui.can_open() or main.arena_ui.panel_open()):
				main.arena_ui.set_panel( not main.arena_ui.panel_open())
				return
			if main.duel_ui != null and (main.duel_ui.can_open() or main.duel_ui.panel_open()):
				main.duel_ui.set_panel( not main.duel_ui.panel_open())
				return

			var on_item: bool = main.aim != null and not main.aim.target.is_empty() and String(main.aim.target.get("id", "")).begins_with("g")
			if main.online and (main.aim == null or on_item or main.aim.is_far() or not main.aim.pick()):
				main.world_act.take_nearest(false)
			return
		if Binds.is_event(event, "mount"):
			if main.online and not event.is_echo():
				main.net.send_line("cosmetics mount")
			return
		if Binds.is_event(event, "home"):
			if main.online and main.ffa_ui != null and main.ffa_ui.active():
				main.ffa_ui.leave_key()
			elif main.online and main.in_overworld and main.overworld_ui != null:
				main.overworld_ui.home_key()
			elif main.online and main.arena_ui != null:
				main.arena_ui.leave_key()
			return
		if Binds.is_event(event, "fly"):
			if not event.is_echo() and main.online and main.is_admin and main.dev != null:
				main.dev.toggle_fly()
			return
		if Binds.is_event(event, "stow_test"):
			if not event.is_echo() and main.player != null and main.player.character != null:
				var said: = "Stow preview: admins only."
				if main.is_admin:
					var place: String = main.player.character.cycle_stow()
					said = "Stow preview: " + (place if place != "" else "in hand")
					if not main.player.character.has_attachment(3):
						said += " (no weapon model worn)"
				print(said)
				if main.chat != null:
					main.chat.add_message(said)
			return
		if Binds.is_event(event, "link"):
			if not event.is_echo() and main.online and main.link_mode != null:
				main.link_mode.key()
			return
		if Binds.is_event(event, "link_add") and main.online and main.link_mode != null and main.link_mode.on:
			main.link_mode.add()
			return
		if Binds.is_event(event, "link_drop") and main.online and main.link_mode != null and main.link_mode.on:
			if not event.is_echo():
				main.link_mode.drop()
			return
		if Binds.is_event(event, "link_free") and main.online and main.link_mode != null and main.link_mode.on:
			if not event.is_echo():
				main.link_mode.free_ahead()
			return
		if Binds.is_event(event, "link_block") and main.online and main.link_mode != null and main.link_mode.on:
			if not event.is_echo():
				main.link_mode.free_ahead(true)
			return
		if Binds.is_event(event, "loot_tracker") and main.loot_tracker != null:
			main.loot_tracker.toggle()
			main.get_viewport().set_input_as_handled()
			return
		if Binds.is_event(event, "bug_report") and main.online and main.bug_report != null:
			if main.bug_report.is_open():
				main.bug_report.close()
			else:
				main.bug_report.open()
			main.get_viewport().set_input_as_handled()
			return
		if Binds.is_event(event, "inv_setups") and main.loot_tracker != null and preload("res://mods.gd").on(main.side, "mod_inventory_setups"):
			main.loot_tracker.toggle("setups")
			main.get_viewport().set_input_as_handled()
			return
		if Binds.is_event(event, "xp_tracker") and main.loot_tracker != null and preload("res://mods.gd").on(main.side, "mod_xp_tracker"):
			main.loot_tracker.toggle("xp")
			main.get_viewport().set_input_as_handled()
			return
		if Binds.is_event(event, "bossing_info") and main.loot_tracker != null and preload("res://mods.gd").on(main.side, "mod_bossing_info"):
			main.loot_tracker.toggle("boss")
			main.get_viewport().set_input_as_handled()
			return
		if Binds.is_event(event, "bank_memory") and main.loot_tracker != null and preload("res://mods.gd").on(main.side, "mod_bank_memory"):
			main.loot_tracker.toggle("bank_memory")
			main.get_viewport().set_input_as_handled()
			return
		if Binds.is_event(event, "mark_tile") and preload("res://mods.gd").on(main.side, "mod_ground_markers"):
			if not event.is_echo():
				main.wiring.ground_markers.mark_aimed()
			main.get_viewport().set_input_as_handled()
			return
		if Binds.is_event(event, "item_find") and main.wiring.item_find != null and preload("res://mods.gd").on(main.side, "mod_item_find"):
			main.wiring.item_find.toggle()
			main.get_viewport().set_input_as_handled()
			return
		if Binds.is_event(event, "boss_guide") and main.wiring.boss_guide != null and preload("res://mods.gd").on(main.side, "mod_boss_guide"):
			main.wiring.boss_guide.toggle()
			main.get_viewport().set_input_as_handled()
			return
		for k in ["setup_filter", "setups_back", "setup_sections"]:
			if Binds.is_event(event, k) and main.loot_tracker != null and preload("res://mods.gd").on(main.side, "mod_inventory_setups"):
				var su = main.loot_tracker.setups
				match k:
					"setup_filter":
						su.toggle_filter()
					"setups_back":
						main.loot_tracker.open("setups")
						su.show_list()
					"setup_sections":
						su.toggle_sections()
				main.get_viewport().set_input_as_handled()
				return
		if Binds.is_event(event, "map"):
			if not event.is_echo() and main.world_map != null:
				main.world_map.toggle()
			return
		if Binds.is_menu(event):
			if main.world_act.use_slot >= 0:
				main.world_act.use_slot = -1
				return
			if main.link_mode != null and main.link_mode.cancel():
				return
			if main.side != null and main.side.armed_util >= 0:
				main.side.disarm_util()
				return
			if main.player != null and main.player.lock_key != null:
				if not event.is_echo():
					main.player.toggle_lock()
				return
			if event.has_meta(&"pad_back_only"):
				capture_camera()
				return
			if main.esc_menu != null and main.player != null:
				main.esc_menu.open()
			return
		if not event.is_echo():
			var tab: = Binds.tab_page(event)
			if tab != "":
				main.show_page(tab)
				if event.has_meta("pad_action"):
					pad_tab_selected.emit()
				return
	if _press(event) and Binds.is_event(event, "freecam") and main.player != null:
		main.player_mode = not main.player_mode
		main.player.set_free_camera( not main.player_mode)
		set_mouse_free(false)
		if not main.player_mode:
			main.yaw = main.cam.rotation.y
			main.pitch = main.cam.rotation.x
		return
	if main.player_mode:
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if (Binds.is_event(event, "zoom_in") or Binds.is_event(event, "zoom_out")) and event.pressed:
		main.freecam_speed = clampf(main.freecam_speed * (1.25 if Binds.is_event(event, "zoom_in") else 0.8), 0.25, 200.0)
		main.get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		main.yaw -= event.relative.x * main.player.sensitivity
		main.pitch = clamp(main.pitch - event.relative.y * main.player.sensitivity, -1.5, 1.5)
		main.cam.rotation = Vector3(main.pitch, main.yaw, 0)
