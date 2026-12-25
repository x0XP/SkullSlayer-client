extends Node3D

const OsrsCharacter: = preload("res://character.gd")




const ASSET_DIR: = "res://assets"
const US: = preload("res://ui_scale.gd")
const FX: = preload("res://fx.gd")
const WorldFx: = preload("res://world_fx.gd")
const HubRing: = preload("res://hub_ring.gd")
const ChunkAudit: = preload("res://chunk_audit.gd")
const SfxScript: = preload("res://sfx.gd")

var cam: Camera3D
var yaw: = 0.0
var pitch: = -0.6
var shot_path: = ""
var frames: = 0
var looking: = false
var freecam_speed: = 20.0
var shot_frame: = 20


var ws_url: = ""
var arena_only: = false





func _load_levels() -> Dictionary:
	var replaced: = {}
	var d: = DirAccess.open("res://levels")
	if d == null:
		return replaced
	for id in d.get_directories():
		var gp: = "res://levels/%s/%s.grid" % [id, id]
		if not FileAccess.file_exists(gp):
			continue
		var m: Node3D = preload("res://custom_map.gd").new()
		m.dir = "res://levels/" + id
		m.grid = id + ".grid"
		add_child(m)
		m.setup(player)
		wb_levels.append(m)
		var f: = FileAccess.open(gp, FileAccess.READ)
		for i in 30:
			var p: = f.get_line().split(" ", false)
			if p.size() == 2 and p[0] == "replaces":
				replaced[p[1]] = m
	return replaced



func _hub_spawn() -> String:
	var f: = FileAccess.open("res://hub_layout.txt", FileAccess.READ)
	if f != null:
		for raw in f.get_as_text().split("""
"""):
			var p: = raw.get_slice("#", 0).strip_edges().split(" ", false)
			if p.size() >= 3 and p[0] == "spawn":
				return "%s,%s" % [p[1], p[2]]
	return "684.5,684.5"




func _launch_args() -> PackedStringArray:
	if not OS.has_feature("web"):
		var given: = OS.get_cmdline_user_args()
		if studio != null:
			given = PackedStringArray(["--name", "MattDev", "--host", "127.0.0.1", "--port", str(studio.PORT)])
		var out_args: = PackedStringArray(given)
		if not given.has("--start"):
			out_args.append_array(PackedStringArray(["--start", _hub_spawn()]))
		if not given.has("--arena"):
			out_args.append("--arena")
		if not given.has("--name") and not given.has("--nomenu"):
			out_args.append("--menu")
		return out_args
	var out: = PackedStringArray()
	var q = JavaScriptBridge.eval("new URLSearchParams(window.location.search).toString()")
	for pair in str(q).split("&", false):
		var kv: = pair.split("=", true, 1)
		var key: = String(kv[0]).replace("+", " ").uri_decode()
		var val: = String(kv[1]).replace("+", " ").uri_decode() if kv.size() > 1 else ""
		out.append("--" + key)
		if val != "":
			out.append(val)
	var host = JavaScriptBridge.eval("window.location.host")
	var secure = JavaScriptBridge.eval("window.location.protocol === 'https:'")
	if not out.has("--ws"):
		out.append_array(PackedStringArray(["--ws", ("wss://" if secure else "ws://") + str(host) + "/ws"]))
	if not out.has("--start"):
		out.append_array(PackedStringArray(["--start", _hub_spawn()]))
	if not out.has("--arena"):
		out.append("--arena")
	if not out.has("--name"):
		out.append("--menu")
		out.append_array(PackedStringArray(["--name", "Guest%d" % (randi() % 9000 + 1000)]))
	return out


var studio: Variant


func _ready() -> void :
	if OS.has_feature("editor") and OS.has_feature("windows") and (
			OS.get_environment("SKULL_STUDIO_EDITOR") == ProjectSettings.globalize_path("res://")
			or (EngineDebugger.is_active() and OS.get_cmdline_user_args().is_empty())
			or OS.get_cmdline_user_args().has("--dev-studio")):
		studio = load("res://addons/dev_studio/session.gd").new()
		add_child(studio)
		studio.start(self)
	if studio == null and preload("res://render_pick.gd").apply_at_start(get_tree()):
		set_process(false)
		set_process_unhandled_input(false)
		return
	get_tree().create_timer(preload("res://render_pick.gd").STARTED_OK).timeout.connect(preload("res://render_pick.gd").started_ok)
	preload("res://render_pick.gd").mark_running()
	tree_exiting.connect(preload("res://render_pick.gd").closed_ok)
	var pc_crash: Node = preload("res://pc_crash.gd").new()
	pc_crash.main = self
	add_child(pc_crash)
	preload("res://pixel_aa.gd").install(get_tree())
	if not OS.has_feature("web") and not OS.has_feature("android"):
		get_window().min_size = Vector2i(1024, 600)
	preload("res://ui_style.gd").osrs_popups(get_viewport().get_visible_rect().size.y)


	if OS.get_environment("OSRS_CACHE") == "" and not OS.get_cmdline_user_args().has("--legacycache"):
		OS.set_environment("OSRS_CACHE", "live")
	var cam_pos: = Vector3(3236.0, 22.0, -3203.0)
	var look_at_pos: = Vector3(3221.0, 0.0, -3218.0)
	var args: = _launch_args()
	for i in args.size():
		match args[i]:
			"--menu":
				menu_mode = true
			"--arena":
				arena_only = true
			"--ws":
				ws_url = args[i + 1]
			"--shot":
				shot_path = args[i + 1]
			"--cam":
				cam_pos = _vec(args[i + 1])
			"--look":
				look_at_pos = _vec(args[i + 1])
			"--camdist":
				cam_dist = float(args[i + 1])
			"--press":
				press_keys = args[i + 1].split(",")
			"--openskills":
				start_page = "skills"
			"--page":
				start_page = args[i + 1]
			"--autoattack":
				auto_attack = true
			"--offline":
				go_online = false
				is_admin = true
			"--name":
				player_name = args[i + 1]
			"--port":
				server_port = int(args[i + 1])
			"--host":
				server_host = args[i + 1]
			"--walk":
				var w: = args[i + 1].split(",")
				autowalk = Vector3(float(w[0]), float(w[1]), float(w[2]))
			"--yaw":
				autowalk_yaw = deg_to_rad(float(args[i + 1]))
			"--level":
				start_level = int(args[i + 1])
			"--roofs":
				roof_mode = int(args[i + 1])
			"--start":
				var s: = args[i + 1].split(",")
				start_east = float(s[0])
				start_north = float(s[1])
			"--shotframe":
				shot_frame = int(args[i + 1])
			"--shotseq":
				shot_seq = args[i + 1].split(",")
			"--depleteres":
				test_res = args[i + 1].split(";")
			"--pace":
				pace = true
			"--timeline":
				timeline = args[i + 1].split(";")
			"--opendoors":
				test_doors = args[i + 1].split(";")
			"--send":
				test_cmds = args[i + 1].split(";")
			"--chatclosed":
				chat_closed_test = true
			"--texpack":
				forced_texpack = args[i + 1]
			"--atmos":
				forced_atmos = int(args[i + 1])
			"--quality":
				forced_quality = ["low", "medium", "high", "ultra"].find(args[i + 1].to_lower())
			"--anim":
				test_anim = args[i + 1]
			"--animsheet":
				sheet_anims = args[i + 1].split(",")
			"--animfrac":
				sheet_frac = float(args[i + 1])
	if start_page == "" and not OS.has_feature("android"):


		start_page = "inventory"


	sfx = SfxScript.new()
	add_child(sfx)
	music = preload("res://music.gd").new()
	music.silent = shot_path != "" or OS.get_cmdline_user_args().has("--nomusic")
	add_child(music)

	gfx = preload("res://render_quality.gd").new()
	gfx.persist = forced_quality < 0 and forced_atmos < 0 and not OS.get_cmdline_user_args().has("--perf")
	var first_run: = not FileAccess.file_exists(gfx.CONFIG_PATH)
	gfx.setup(self, get_viewport())
	if not gfx.persist and gfx.auto_weather:
		gfx.set_atmosphere(gfx.atmosphere)
	env = gfx.env
	WorldFx.gfx = gfx
	gfx.changed.connect(_on_gfx_changed)
	if forced_quality >= 0:
		gfx.apply_preset(forced_quality)
	elif OS.has_feature("android") and gfx.persist and (first_run or (gfx.phone_lite() and not FileAccess.file_exists(gfx.LITE_DONE))):
		gfx.phone_start(gfx.phone_lite())
	elif OS.has_feature("web") and first_run:
		gfx.apply_preset(0)
	elif first_run and _weak_machine():
		gfx.apply_preset(0)
	if forced_atmos >= 0:
		gfx.set_atmosphere(forced_atmos)
	if forced_texpack != "":
		gfx.p["tex_pack"] = forced_texpack

	cam = Camera3D.new()
	cam.near = 0.2
	cam.far = 800.0
	cam.current = true
	add_child(cam)
	cam.position = cam_pos
	cam.look_at(look_at_pos)
	gfx.attach_camera(cam)
	rain = preload("res://rain.gd").new()
	add_child(rain)
	rain.setup(gfx, cam, sfx)
	var water_sound: Node = preload("res://water_ambience.gd").new()
	add_child(water_sound)
	water_sound.setup(self)
	var hub_wind: Node = preload("res://hub_ambience.gd").new()
	add_child(hub_wind)
	hub_wind.setup(self)
	lights = preload("res://lights.gd").new()
	add_child(lights)
	lights.setup(gfx, cam)
	if OS.get_cmdline_user_args().has("--perf"):
		var probe: = preload("res://perf_probe.gd").new()
		probe.gfx = gfx
		probe.main_node = self
		add_child(probe)
	yaw = cam.rotation.y
	pitch = cam.rotation.x


	hooks = load("res://test_hooks.gd").new(self) if not preload("res://updater.gd").is_release() and ResourceLoader.exists("res://test_hooks.gd") else preload("res://hooks_off.gd").new()
	hud = preload("res://client_hud.gd").new(self)
	wilderness_hud = preload("res://wilderness_hud.gd").new(self)
	world_act = preload("res://world_interact.gd").new(self)
	world_act.studio_fast_boot = studio != null or (OS.has_feature("editor") and get_tree().has_meta("studio_fast_boot_test"))
	tree_chop = preload("res://tree_chop.gd").new(self)
	session = preload("res://client_session.gd").new(self)
	wiring = preload("res://client_wiring.gd").new(self)
	cave_look = preload("res://client_underground.gd").new(self)
	keys = preload("res://client_keys.gd").new(self)
	feedback = preload("res://combat_feedback.gd").new(self)
	_load_assets()
	_spawn_player()
	_spawn_net()
	if player != null:
		player.add_child(preload("res://flight_controls.gd").new())


var env: Environment
var gfx
var sfx: Node
var music: Node
var _music_timer: = 0.0
var forced_quality: = -1
var rain: Node3D
var arena: Node3D
var skull_arena: Node3D
var hub_map: Node3D
var wb_levels: Array = []
var hub: Node3D
var duel_ui: Control
var portal_activity: Control
var spectate_ui: Control
var queue_ui: Control
var house_place: Node
var ffa_ui: Control
var arena_ui: Control
var lag: Node
var combat_log: Control
var impact: Node
var hotkeys: Node
var hotbar: Control
var _worn_seen: = ""
var _pray_on: = {}
var _pray_seen: = false
var volley: Node3D
var lights: Node3D
var forced_atmos: = -1
var shot_seq: Array = []
var forced_texpack: = ""
var chat_closed_test: = false
var orbs: Control
var side: Control
var social
var name_change_ui: Control
var dev: PanelContainer
var devwin: Node
var server_port: = 0
var menu_mode: = false
var menu: CanvasLayer
var esc_menu: CanvasLayer
var notify: Control
var qte_ui: Control
var achievements: CanvasLayer
var sailing_board: CanvasLayer
var sailing_log: CanvasLayer
var sailing_mermaid: CanvasLayer
var world_map: CanvasLayer
var welcome: CanvasLayer
var xmas_win: CanvasLayer
var new_options: CanvasLayer
var is_admin: = false
var hint_label: Control
var director: Node
var crowd: Node3D
var player: Node3D
var player_mode: = true
var autowalk: = Vector3.ZERO
var autowalk_yaw: = 0.0
var start_level: = 0
var start_east: = 3236.5
var start_north: = 3221.5
var log_timer: = 0.0
var net: Node
var npcs: Node3D
var online: = false
var send_timer: = 0.0
var col_timer: = 0.0
var player_name: = "Traveller"
var duel_label: Label
var server_host: = ""
var go_online: = true
var auto_attack: = false
var press_keys: Array = []
var test_cmds: Array = []
var keys
var wiring
var cave_look
var session
var world_act
var tree_chop
var hud
var wilderness_hud
var hooks
var feedback
var test_doors: Array = []
var timeline: Array = []
var pace: = false
var last_frame_usec: = 0
var test_res: Array = []
var cam_dist: = -1.0
var test_anim: = ""
var sheet_anims: Array = []
var sheet_frac: = 0.4


func _spawn_player() -> void :
	player = preload("res://player.gd").new()
	add_child(player)
	if not player.setup(cam, preload("res://asset_path.gd").of("res://assets/col_50_50.json"), 
			preload("res://asset_path.gd").of("res://assets/char_man.json"), start_east, start_north):
		player.queue_free()
		player = null
		player_mode = false
		return
	for k in pack_squares:
		for lv in (pack_squares[k] as Dictionary):
			player.regions[Vector3i(k.x, k.y, lv)] = pack_squares[k][lv]
	player.level = start_level
	player._apply_transform()
	player.cam_yaw = autowalk_yaw
	if cam_dist > 0.0:
		player.cam_distance = cam_dist
	player.auto_attack = false
	if test_anim != "":
		player.gather_anim = test_anim
	if sheet_anims.size() > 0:
		hooks.anim_sheet()
	if autowalk != Vector3.ZERO:
		player.use_synthetic = true
		player.synthetic_input = Vector2(autowalk.x, autowalk.y)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if shot_path != "":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _spawn_net() -> void :
	if player == null or not go_online:
		return
	US.s = US.fit(get_viewport().get_visible_rect().size)
	npcs = preload("res://npcs.gd").new()
	npcs.load_ops()
	npcs.player = player
	add_child(npcs)
	net = preload("res://net.gd").new()
	net.song.connect(music.scene)
	if ws_url != "":
		net.use_ws = true
		net.ws_url = ws_url
	add_child(net)
	wiring.wire_server_messages()
	wiring.wire_player_and_combat()
	wiring.wire_items_and_chat()
	wiring.wire_duel_and_diagnostics()
	wiring.wire_windows()
	wiring.wire_orbs()
	wiring.wire_side_panel()
	wiring.wire_world_labels()
	wiring.wire_side_actions()
	wiring.wire_cameras_and_crowd()
	wiring.wire_hotkeys_and_places()
	wiring.wire_dev_tools()
	wiring.wire_hud_finish()






func _on_world(msg: Dictionary) -> void :
	lag.on_snapshot(msg)
	npcs.on_world(msg)
	player.travel_sprint = bool(msg.get("travelSprint", 0))
	player.travel_sprint_rate = maxf(0.0, float(msg.get("sprintRate", 10.0)))
	player.race_speed = float(msg.get("raceSpeed", -1.0))
	player.mount_speed = float(msg.get("mountx", 1.0))
	player.mount_sprint = float(msg.get("mountsx", 1.0))
	var me: Array = msg["me"]
	if msg.has("lv") and int(msg["lv"]) != player.level:
		player.accept_floor(int(msg["lv"]))
	if player.watching:
		player.pos = Vector2(float(me[0]), - float(me[1]))
	hp = int(me[3])
	max_hp = int(me[4])

	var prayer_frac: = 1.0
	if side != null and side.levels.size() > 5:
		prayer_frac = float(side.levels[5]) / maxf(float(side.bases[5]), 1.0)
	npcs.own_bar( not player.peaceful and not player.watching, hp, max_hp, prayer_frac)
	var was_dead: bool = player.dead
	player.dead = int(me[5]) == 5
	if me.size() > 7:
		player.server_stamina(float(me[6]), float(me[7]))
		if orbs != null:
			orbs.set_orb("run", ceili(float(me[6])), 100)
	if me.size() > 8:
		player.server_eating(float(me[8]))
	if player.dead and not was_dead:
		sfx.player_dies()
	hud.update()


func _on_fix(msg: Dictionary) -> void :
	if int(msg.get("deck", 0)) == 1:
		player.deck_fix(Vector2(float(msg["x"]), - float(msg["y"])))
		return
	if player.deck_boat != null:
		player.leave_deck()
	var jump: float = player.pos.distance_to(Vector2(float(msg["x"]), - float(msg["y"])))
	lag.on_fix(jump)
	player.note_fix(Vector2(float(msg["x"]), float(msg["y"])), jump)
	if int(msg.get("drop", 0)) == 1:

		var ex: = float(msg["x"])
		var ny: = float(msg["y"])
		var from_abs: float = float(msg.get("feet", player.height_at(ex, ny) + player.jump_h))
		player.begin_floor_drop(ex, ny, int(msg.get("lv", player.level)), from_abs)
	if (jump > 8.0 or int(msg.get("lv", player.level)) != player.level) and player.click_walk != null:


		player.click_walk.cancel()
	player.level = int(msg.get("lv", player.level))
	player.cross_lift = 0.0
	player.cross_lift_to = 0.0


	var fix_at: = Vector2(float(msg["x"]), - float(msg["y"]))
	if Geometry2D.get_closest_point_to_segment(fix_at, player.cross_from, player.cross_to).distance_to(fix_at) > 2.0:
		player.cross_left = 0.0
	if jump > 20.0:
		npcs.clear_corpses()
	player.pos = Vector2(float(msg["x"]), - float(msg["y"]))
	if jump > 20.0:
		player.stand_on_ground()

	var key: = Vector2i(floori(float(msg["x"]) / 64.0), floori(float(msg["y"]) / 64.0))
	if _landing_job != "" and _landing_job == "pack_%d_%d" % [key.x, key.y]:
		_finish_landing(true)
	if jump > 64.0 and world_pack != null and world_pack.has(key) and not region_nodes.has(key)\
	and not _region_file_exists("region_%d_%d.glb" % [key.x, key.y]) and not _stream_jobs.has("pack_%d_%d" % [key.x, key.y]):
		if OS.has_feature("web") and not OS.has_feature("nothreads"):
			_web_far_arrival(key)
		else:
			_pack_done(key, world_pack.build_square(key), world_pack.collision(key))
	player._apply_transform()
	if msg.has("look"):
		var to: Array = msg["look"]
		player.look_to(float(to[0]), float(to[1]))


var in_overworld: = false



static func _weak_machine() -> bool:
	var gpu: = RenderingServer.get_video_adapter_name().to_lower()
	for w in ["intel", "radeon(tm) graphics", "radeon graphics", "vega", "llvmpipe", "microsoft basic", "swiftshader", "mali", "adreno"]:
		if gpu.contains(w):
			return true
	return OS.get_processor_count() <= 4


var overworld_ui: Control




var hp: = 10
var max_hp: = 10
var skills_ui: Control
var items_ui: Control
var dps_ui: Control
var equip_stats: Control
var tabs: Control
var current_page: = ""
var start_page: = ""
var hud_layer: CanvasLayer
var ground: Node3D
var chat: Control
var action_text: RichTextLabel
var flash: ColorRect
var death_label: Label
var ui_unlock: Control




func show_page(page: String) -> void :
	if player == null:
		return
	if page == current_page and page != "":



		if not preload("res://tabs.gd").hide_closed and not player.touch_play:
			return
		page = ""
	current_page = page
	skills_ui.set_open(page == "skills")
	items_ui.inv_panel.visible = page == "inventory"
	items_ui.eq_panel.visible = page == "equipment"
	items_ui.close_menu()
	items_ui.close_loot()
	side.show_page(page if side.has_page(page) else "")
	tabs.visible = true
	tabs.layout(preload("res://tabs.gd").game_view(get_viewport().get_visible_rect().size), page != "")
	tabs.set_current(page)
	if page == "":
		keys.capture_camera()
	else:
		keys.set_mouse_free(true)



var interact: Node
var boss_ui: Control
var tip_card: Control
var loot_ui: Control
var shop_ui: Control
var tool_store: Control
var party_chest: Control
var hiscores_ui: Control
var player_card: Control
var support_ui: Control
var cosmetics_ui: Control
var wardrobe_ui: Control
var trade_ui: Control
var slayer_rewards: Control
var toa_invocations: Control
var barracuda_trials: Control
var colosseum_ui: Control
var slayer_masters: Control
var barrows_chest: Control
var doom_loot: Control
var huey_board: Control
var tele_ui: Control
var resource_timers: Node3D
var farm_timers: Control
var sailing_marks: Node3D
var immersive_skilling: Node3D
var xp_globes: Control
var buff_timers: Control
var infoboxes: Control
var ping_graph: Control
var boosts: Control
var clue_helper: Control
var boss_timers: Control
var barrows_plugin: Control
var slayer_plugin: Node3D
var item_prices: Node
var implings: Node3D
var hunter_traps: Node3D
var slayer_task: Control
var sailing_helper: Control
var skotizo_altars: Control
var td_room: Control
var tempoross_ui: Control
var ba_hud: Control
var tempoross_lobby: Control
var gotr_ui: Control
var wb_damage: Control
var wintertodt_ui: Control
var gw_essence: Control
var courier_step: Control
var quest_step: Control
var _dlg_last_pos: = Vector2.ZERO
var quest_helper: Node3D
var makeover_ui: Control
var random_event_ui: Control
var bank_pin_ui: Control
var aim: Control
var link_mode: Node3D
var quest_ui: Control


var climbs: = {}


var choice: Control
var dialogue: Control
var join_requests: Control
const TALK_REACH: = 2.8
var bank_ui: Control
var deposit_ui: Control
var banks: Array = []


var _dev_sounds: Array = []



func _dev_info() -> Dictionary:
	if player == null or player.character == null:
		return {}
	var ch = player.character
	var own: = {"attack": player.attack_anim, "alt": player.alternate_anim, "stand": player.stand_anim, "walk": player.walk_anim, "run": player.run_anim, "block": player.block_anim, "spec": player.spec_anim}
	for i in player.combo_anims.size():
		own["a%d" % i] = str(player.combo_anims[i])
	if player.combo_anims.is_empty():
		own["a0"] = player.attack_anim
	var worn: Array = []
	if items_ui != null:
		for w in items_ui.worn_items:
			if int(w[0]) > 0:
				worn.append(int(w[0]))
	if _dev_sounds.is_empty():
		_dev_sounds = sfx.sound_list()
	return {"cls": player.weapon_class, "kind": player.weapon_kind, "wid": player.weapon_id, "pcls": player.prof_class, "swing": player.swing_seconds, "reach": player.swing_reach, "weapon": player.weapon_name, "anims": own, "names": ch.anims.keys(), 
		"worn": worn, "pos": Vector2(player.pos.x, - player.pos.y), "sounds": _dev_sounds, "own_sounds": player.swing_sounds, 
		"playsound": func(ref: String): sfx.play_ui(sfx.ref_of(ref)), 
		"last_sound": str(sfx.last_ui), "heard": npcs.last_other_sound if npcs != null else "", 
		"length": func(n: String): return ch.anim_length(n), 
		"busy": func(): return ch.is_busy(), 
		"stop": func(): ch.release(), 
		"play": func(n: String, rate: float):
			if ch.has_anim(n):
				ch.release()
				ch.current_is_emote = true
				ch.play_once(n, rate)}



func hs_closed() -> void :
	if menu != null and menu.visible:
		return
	_restore_mouse()


func _restore_mouse() -> void :
	keys.restore_camera()


const RESOURCE_REACH: = 2.0
const CAVE_BOX: = Rect2(2368, 5056, 64, 64)
const VOLCANIC_BOX: = Rect2(2368, 5056, 192, 128)
var cave_label: Label
var loot_tracker: Control
var bug_report: Control




func _vec(s: String) -> Vector3:
	var p: = s.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))


const START_REGION: = Vector2i(50, 50)
const LOAD_RADIUS: = 1
const KEEP_RADIUS: = 2
var region_nodes: = {}
var upper_nodes: = {}
var roof_mode: = 0
var _stream_timer: = 0.0




func _load_assets() -> void :
	var rf: = FileAccess.open("res://assets/ranges.json", FileAccess.READ)
	if rf != null:
		ranges = JSON.parse_string(rf.get_as_text())
	var bf: = FileAccess.open("res://assets/banks.json", FileAccess.READ)
	if bf != null:
		banks = JSON.parse_string(bf.get_as_text())
	var cf: = FileAccess.open("res://assets/climbs.json", FileAccess.READ)
	if cf != null:
		climbs = JSON.parse_string(cf.get_as_text())
	var mf: = FileAccess.open("res://assets/res_meta.json", FileAccess.READ)
	if mf != null:
		res_meta = JSON.parse_string(mf.get_as_text())

	world_pack = preload("res://world_pack.gd").new()
	world_lod = preload("res://world_lod.gd").new()
	if world_pack.load_pack():
		res_meta.merge(world_pack.res)
	var first: = Vector2i(floori(start_east / 64.0), floori(start_north / 64.0))
	var f: = "region_%d_%d.glb" % [first.x, first.y]
	if _region_file_exists(f):
		_attach_glb(_parse_glb(f), f)
	elif world_pack.has(first):
		_pack_done(first, world_pack.build_square(first), world_pack.collision(first))


	var span: = LOAD_RADIUS if (shot_path != "" or OS.has_feature("nothreads")) else 0
	for dx in range( - span, span + 1):
		for dy in range( - span, span + 1):
			var v: = first + Vector2i(dx, dy)
			var names: Array = []
			if v != first and not _region_file_exists("region_%d_%d.glb" % [v.x, v.y]) and world_pack.has(v):
				_pack_done(v, world_pack.build_square(v), world_pack.collision(v))
				continue
			if v != first:
				names.append("region_%d_%d.glb" % [v.x, v.y])
			for lv in range(1, 4):
				names.append("region_%d_%d_l%d.glb" % [v.x, v.y, lv])
			for n in names:
				if _region_file_exists(n):
					_attach_glb(_parse_glb(n), n)




func _update_levels() -> void :
	if player == null:
		return
	var lv: int = player.level
	if player.cross_via != Vector2.INF and player.cross_lift_to > 0.0:
		lv += 1
	var under: bool = player.under_roof()
	if player.sky != null:
		lv = 3
		under = false
	var first_person: bool = player.first_person_active()

	var underground: bool = VOLCANIC_BOX.has_point(Vector2(player.pos.x, - player.pos.y)) or cave_look.in_dungeon()\
	or (world_pack != null and world_pack.chambers_scene != null)
	if npcs != null:
		npcs.floors_above = not underground and (roof_mode == 2 or (roof_mode == 0 and ( not under or first_person)))
	for k in upper_nodes:
		var show: bool = k.z <= lv
		if not show and not underground:
			match roof_mode:
				0: show = true
				2: show = true
		(upper_nodes[k] as Node3D).visible = show
	_update_roof_cut(under and roof_mode == 0 and not underground and not first_person)


var _roof_cut_on: = false
var _roof_cut_tile: = Vector3i(-1, -1, -1)



func _update_roof_cut(on: bool) -> void :
	var tile: = Vector3i(floori(player.pos.x), floori( - player.pos.y), player.level)
	if on == _roof_cut_on and ( not on or tile == _roof_cut_tile):
		return
	_roof_cut_on = on
	_roof_cut_tile = tile
	if on:
		WorldFx.roof_cut_set(player.covered_area(tile.x, tile.y), tile.x, tile.y, player.position.y + 1.7, tile.z)
	else:
		WorldFx.roof_cut_off()


func _player_region() -> Vector2i:
	if player == null:
		return START_REGION
	return Vector2i(floori(player.pos.x / 64.0), floori( - player.pos.y / 64.0))



var STREAM_THREADS: = clampi(_cores() / 2, 1, 3)




static func _cores() -> int:
	if OS.has_feature("web") and not OS.has_feature("nothreads"):
		return maxi(int(JavaScriptBridge.eval("navigator.hardwareConcurrency || 2")), OS.get_processor_count())
	return OS.get_processor_count()
const PACK_KEEP: = 32.0
const FLOOR_RANGE: = 72.0

var _stream_jobs: = {}
var _file_exists: = {}
var _rebuild: = {}
var _rebuilding: = {}
var _trees_on = null


func _region_file_exists(file: String) -> bool:
	if not _file_exists.has(file):


		var sq: = file.trim_prefix("region_").get_basename().split("_")
		var packed: bool = world_pack != null and sq.size() >= 2 and world_pack.has(Vector2i(int(sq[0]), int(sq[1])))
		_file_exists[file] = not packed and FileAccess.file_exists(preload("res://asset_path.gd").of(ASSET_DIR + "/" + file))
	return _file_exists[file]



static func _region_distance(key: Vector2i, x: float, n: float) -> float:
	var dx: = maxf(maxf(key.x * 64.0 - x, x - (key.x * 64.0 + 64.0)), 0.0)
	var dn: = maxf(maxf(key.y * 64.0 - n, n - (key.y * 64.0 + 64.0)), 0.0)
	return Vector2(dx, dn).length()




func _stream_regions(delta: float) -> void :
	_forget_tiles(delta)
	_stream_timer += delta
	if _stream_timer < 0.15 or (shot_path != "" and not online):
		return
	_stream_timer = 0.0

	if _landing_job != "" and Time.get_ticks_msec() >= _landing_expires and not _stream_jobs[_landing_job].is_alive():
		_finish_landing(false)
	if player == null:
		return
	var vd: = float(gfx.p.get("view_distance", 130.0)) if gfx != null else 130.0
	var q: = clampi(int(gfx.quality), 0, 3) if gfx != null else 1
	var need: float = vd * 0.9 + (float(gfx.fog_lift) * float(SKY_REACH[q]) if gfx != null else 0.0)
	var high: bool = player.sky != null and float(player.sky.alt) > float(SKY_FULL_BELOW[q])
	var px: float = player.pos.x
	var pn: float = - player.pos.y
	if world_act != null:
		world_act.gate_far(px, pn, vd * 1.25 + 20.0 if float(gfx.p.get("far_gate", 1.0)) > 0.0 else 1000000000.0, vd)
	for key in region_nodes.keys():
		if _warm.has(key):
			continue
		if world_pack.chambers_scene != null and world_pack.chambers_scene.owns(key):
			continue
		if _region_distance(key, px, pn) > (minf(need, FULL_RANGE) + PACK_KEEP if pack_squares.has(key) else need + 70.0):
			_unload_region(key)
	_drop_far(px, pn, need)
	if world_act != null and world_act.scene_waiting != null:
		return
	_rebuild_for_trees(px, pn)
	if _stream_jobs.size() >= STREAM_THREADS:
		return
	var here: = _player_region()
	var look: = Vector2.ZERO
	var camera: = get_viewport().get_camera_3d()
	if camera != null:
		var f: = - camera.global_transform.basis.z
		look = Vector2(f.x, - f.z).normalized()
	var wanted: Array = []
	for dx in range(-4, 5):
		for dy in range(-4, 5):
			var key: = here + Vector2i(dx, dy)
			var d: = _region_distance(key, px, pn)
			if d > need:
				continue
			var file: = "region_%d_%d.glb" % [key.x, key.y]
			if not _region_file_exists(file) and world_pack.has(key):
				if d > FULL_RANGE or high:
					continue
				file = "pack_%d_%d" % [key.x, key.y]
			elif not _region_file_exists(file):
				continue
			if region_nodes.has(key) or _stream_jobs.has(file):
				continue
			var centre: = Vector2(key.x * 64.0 + 32.0 - px, key.y * 64.0 + 32.0 - pn)
			var ahead: = maxf(look.dot(centre.normalized()), 0.0) if centre.length() > 1.0 else 1.0
			wanted.append([d - 45.0 * ahead, file])
	wanted.sort_custom( func(a, b): return a[0] < b[0])
	for w in wanted:
		if _stream_jobs.size() >= STREAM_THREADS:
			break
		if String(w[1]).begins_with("pack_"):
			_start_pack(w[1])
		else:
			_start_stream(w[1])
		if OS.has_feature("nothreads"):
			break
	if _stream_jobs.size() >= STREAM_THREADS or not wanted.is_empty():
		return
	_stream_far(px, pn, need)
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var key: = here + Vector2i(dx, dy)
			if not region_nodes.has(key) or _region_distance(key, px, pn) > FLOOR_RANGE:
				continue
			for lv in range(1, 4):
				var ufile: = "region_%d_%d_l%d.glb" % [key.x, key.y, lv]
				if upper_nodes.has(Vector3i(key.x, key.y, lv)) or _stream_jobs.has(ufile) or not _region_file_exists(ufile):
					continue
				if _stream_jobs.size() < STREAM_THREADS:
					_start_stream(ufile)






func _rebuild_for_trees(px: float, pn: float) -> void :
	var on: bool = preload("res://proc_trees.gd").enabled
	if on and _trees_on == false:
		for key in pack_squares:
			_rebuild[key] = true
	_trees_on = on
	if _rebuild.is_empty() or _stream_jobs.size() >= STREAM_THREADS or not _rebuilding.is_empty():
		return
	var best = null
	for key in _rebuild.keys():
		if not region_nodes.has(key) or not pack_squares.has(key):
			_rebuild.erase(key)
		elif best == null or _region_distance(key, px, pn) < _region_distance(best, px, pn):
			best = key
	if best == null:
		return
	_rebuild.erase(best)
	var job: = "pack_%d_%d" % [best.x, best.y]
	if not _stream_jobs.has(job):
		_rebuilding[best] = true
		_start_pack(job)




func squares_left(near: float) -> int:
	if player == null or world_pack == null:
		return 0
	var px: float = player.pos.x
	var pn: float = - player.pos.y
	var here: = _player_region()
	var n: = 0
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			var key: = here + Vector2i(dx, dy)
			if region_nodes.has(key) or _region_distance(key, px, pn) > near:
				continue
			if _region_file_exists("region_%d_%d.glb" % [key.x, key.y]) or world_pack.has(key):
				n += 1
	return n


func _start_stream(file: String) -> void :
	if OS.has_feature("nothreads"):
		_stream_done(_parse_glb(file), file)
		return
	var t: = Thread.new()
	_stream_jobs[file] = t
	t.start(_stream_worker.bind(file))


func _stream_worker(file: String) -> Node:
	var t0: = Time.get_ticks_msec()
	var node: = _parse_glb(file)
	call_deferred("_stream_done", node, file, Time.get_ticks_msec() - t0)
	return node


func _stream_done(node, file: String, parse_ms: = 0) -> void :
	if _stream_closing: return
	if lag != null:
		lag.note("map square added")
	var t: Thread = _stream_jobs.get(file)
	if t != null:
		t.wait_to_finish()
	_stream_jobs.erase(file)
	var t0: = Time.get_ticks_msec()
	_attach_glb(node, file)
	if OS.get_environment("STREAM_DEBUG") != "":
		print("stream ", file, " parse ", parse_ms, " ms, attach ", Time.get_ticks_msec() - t0, " ms")
	_stream_timer = 1.0


var _prof: = {}
var world_pack
var world_lod
const FULL_RANGE: = 170.0
var far_nodes: = {}
var _far_material: StandardMaterial3D





func _stream_far(px: float, pn: float, need: float) -> void :
	if need <= FULL_RANGE or world_pack == null or not world_pack.ok:
		return
	var r: = ceili(need / 64.0) + 1
	var here: = _player_region()
	var todo: Array = []
	for dx in range( - r, r + 1):
		for dy in range( - r, r + 1):
			var key: = here + Vector2i(dx, dy)
			var job: = "far_%d_%d" % [key.x, key.y]
			if not world_pack.has(key) or region_nodes.has(key) or far_nodes.has(key) or _stream_jobs.has(job) or _far_taken.has(job):
				continue
			var d: = _region_distance(key, px, pn)
			if d <= need:
				todo.append([d, key, job])
	todo.sort_custom( func(a, b): return a[0] < b[0])
	var i: = 0
	while i < todo.size():
		if _stream_jobs.size() >= STREAM_THREADS:
			break
		if OS.has_feature("nothreads"):
			_far_done(todo[i][1], _far_build(todo[i][1]), "")
			break
		var keys: Array = []
		var job: String = todo[i][2]
		while i < todo.size() and keys.size() < FAR_BATCH:
			keys.append(todo[i][1])
			_far_taken[todo[i][2]] = true
			i += 1
		var th: = Thread.new()
		_stream_jobs[job] = th
		th.start( func():
			var built: Array = []
			for k in keys:
				built.append([k, _far_build(k)])
			call_deferred("_far_batch_done", built, job)
			return built)


const FAR_BATCH: = 6
const FAR_PER_FRAME: = [1, 1, 2, 3]
const FAR_BUDGET_USEC: = 3000
const SKY_REACH: = [0.8, 1.1, 1.4, 1.6]
const SKY_FULL_BELOW: = [100.0, 150.0, 190.0, 230.0]

var _pack_queue: Array = []
var _far_queue: Array = []
const GROW_IN: = 1.4
var _far_taken: = {}


func _far_build(key: Vector2i) -> MeshInstance3D:
	var m: MeshInstance3D = world_lod.mesh(key) if world_lod != null else null
	return m if m != null else world_pack.far_mesh(key)



func _far_proxy(mesh: MeshInstance3D, at_once: = false) -> void :
	if _far_material == null:
		_far_material = _vertex_color_material()
		_far_material.metallic_specular = 0.2
	if at_once:
		mesh.material_override = _far_material
		return
	var pf: StandardMaterial3D = _far_material.duplicate()
	pf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
	pf.albedo_color = Color(1, 1, 1, 0)
	mesh.material_override = pf
	var tw: = mesh.create_tween()
	tw.tween_property(pf, "albedo_color:a", 1.0, 1.5)
	tw.tween_callback(mesh.set.bind("material_override", _far_material))


func _far_batch_done(built: Array, job: String) -> void :
	if _stream_closing: return
	var t: Thread = _stream_jobs.get(job)
	if t != null:
		var tj: = Time.get_ticks_usec()
		t.wait_to_finish()
		ChunkAudit.add("far_join", tj)
	_stream_jobs.erase(job)
	_far_queue.append_array(built)



func _far_drain() -> void :
	if not _pack_queue.is_empty():


		var pending: Array = _pack_queue[0]
		if pending.size() > 7:
			var materials: Array = pending[7]
			var started: = Time.get_ticks_usec()
			while not materials.is_empty():
				var id: int = materials.pop_back()
				_texture_material( - id - 1 if id < 0 else id, id < 0)
				if Time.get_ticks_usec() - started >= 2000:
					return
		var a: Array = _pack_queue.pop_front()
		_pack_done(a[0], a[1], a[2], a[3], a[4], a[5])
		return
	if _far_queue.is_empty():
		return
	var q: = clampi(int(gfx.quality), 0, 3) if gfx != null else 1
	var t0: = Time.get_ticks_usec()
	for i in int(FAR_PER_FRAME[q]):
		if _far_queue.is_empty() or (i > 0 and Time.get_ticks_usec() - t0 > FAR_BUDGET_USEC):
			return
		var b: Array = _far_queue.pop_front()
		_far_taken.erase("far_%d_%d" % [b[0].x, b[0].y])
		_far_done(b[0], b[1], "")


func _far_done(key: Vector2i, mesh: MeshInstance3D, job: String) -> void :
	var t: Thread = _stream_jobs.get(job)
	if t != null:
		t.wait_to_finish()
	_stream_jobs.erase(job)
	if mesh == null:
		return
	if region_nodes.has(key) or far_nodes.has(key):
		mesh.queue_free()
		return
	var under: bool = HubRing.shown.has(key)
	if mesh.has_meta("proxy"):
		_far_proxy(mesh, under)
	elif mesh.has_meta("lod_img"):
		var lm: = mesh.material_override as StandardMaterial3D
		if lm == null:
			lm = world_lod.material(mesh.get_meta("lod_img"))
			mesh.material_override = lm
		mesh.remove_meta("lod_img")
		if under:
			lm.albedo_color.a = 1.0
			lm.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		else:
			world_lod.fade_in(self, lm)
		if mesh.has_meta("proxy_child"):
			_far_proxy(mesh.get_meta("proxy_child"), under)
			mesh.remove_meta("proxy_child")
	else:
		if _far_material == null:
			_far_material = _vertex_color_material()
			_far_material.metallic_specular = 0.2
		mesh.material_override = _far_material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position = Vector3(key.x * 64, 0, - key.y * 64)
	add_child(mesh)
	far_nodes[key] = mesh
	chunk_note("far", key)
	_stream_timer = 1.0


func _drop_far(px: float, pn: float, need: float) -> void :
	for key in far_nodes.keys():
		if region_nodes.has(key) or _region_distance(key, px, pn) > need + 70.0 or need <= FULL_RANGE:
			(far_nodes[key] as Node).queue_free()
			far_nodes.erase(key)
var pack_squares: = {}



var _stream_closing: = false

func _exit_tree() -> void :
	_stream_closing = true


	WorldFx.flags_for = Callable()
	WorldFx.roofs_for = Callable()
	preload("res://overhead_text.gd").emojis_on = Callable()
	for job in _stream_jobs.keys():
		var t: Thread = _stream_jobs[job]
		if t != null and t.is_started():


			var result = t.wait_to_finish()
			if job.begins_with("pack_") and result is Array:
				_free_pending_roots(result[1].values())
			elif job.begins_with("far_") and result is Array:
				for row in result: _free_pending_roots([row[1]])
			elif result is Node:
				_free_pending_roots([result])
	_stream_jobs.clear()
	for args in _pack_queue: _free_pending_roots(args[1].values())
	_pack_queue.clear()
	for row in _far_queue: _free_pending_roots([row[1]])
	_far_queue.clear()
	_free_pending_roots(_free_queue)
	_free_queue.clear()
	for resource in resources.values():
		_free_pending_roots(resource.get("d", []))

	preload("res://world/wb_builder.gd").forget_glb()
	preload("res://world/wb_assets.gd").clear_cache()


func _free_pending_roots(nodes: Array) -> void :
	for node in nodes:
		if is_instance_valid(node) and not node.is_inside_tree():
			node.free()





var _landing_job: = ""
var _landing_expires: = 0

func prepare_landing(to: Vector2, duration: float) -> void :


	if _landing_job != "" or _stream_closing or world_pack == null or OS.has_feature("nothreads") or RenderingServer.is_on_render_thread():
		return
	if player.pos.distance_to(to) <= 64.0 or _stream_jobs.size() >= STREAM_THREADS or world_pack.chambers_scene != null:
		return
	var key: = Vector2i(floori(to.x / 64.0), floori( - to.y / 64.0))
	var job: = "pack_%d_%d" % [key.x, key.y]
	if region_nodes.has(key) or _stream_jobs.has(job) or not world_pack.has(key) or _region_file_exists("region_%d_%d.glb" % [key.x, key.y]):
		return
	_landing_job = job
	_landing_expires = Time.get_ticks_msec() + int(duration * 1000.0) + 2000
	_start_pack(job, true)


func _finish_landing(publish: bool) -> void :
	var job: = _landing_job
	_landing_job = ""
	var thread: Thread = _stream_jobs[job]
	var result = thread.wait_to_finish()
	_stream_jobs.erase(job)
	if not result is Array:
		return
	if not publish or result[6] != world_pack.chambers_scene:
		_free_pending_roots(result[1].values())
		return
	_pack_done(result[0], result[1], result[2], job, result[4], result[5])


func _start_pack(job: String, landing: = false) -> void :
	var p: = job.split("_")
	var key: = Vector2i(int(p[1]), int(p[2]))
	if gfx != null:
		_tex_pack = str(gfx.p.get("tex_pack", "tex_ai"))
		world_pack.merge_objects = bool(gfx.p.get("merge_objects", true))
		world_pack.batch_map = bool(gfx.p.get("batch_map", true))
	if OS.has_feature("nothreads"):
		_pack_done(key, world_pack.build_square(key), world_pack.collision(key))
		return
	var t: = Thread.new()
	_stream_jobs[job] = t
	if t.start(_pack_worker.bind(key, job, _tex_pack, landing)) != OK:
		_stream_jobs.erase(job)
		if landing:
			_landing_job = ""




func start_scene_squares() -> void :
	var sc = world_pack.chambers_scene if world_pack != null else null
	if sc == null:
		return
	var mine: = Vector2i(floori(player.pos.x / 64.0), floori( - player.pos.y / 64.0))
	var order: Array = sc.keys.duplicate()
	order.sort_custom( func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a - mine).length_squared() < Vector2(b - mine).length_squared())
	for key in order:
		var job: = "pack_%d_%d" % [key.x, key.y]
		if not region_nodes.has(key) and not _stream_jobs.has(job) and world_pack.has(key):
			_start_pack(job)
	raid_cover(true)



func raid_cover(into: bool) -> void :
	if player == null or player.sky != null or not test_cmds.is_empty() or shot_path != "":
		return
	for c in get_children():
		if c.get_script() == preload("res://loading_screen.gd") and not c.active:
			c.arrive(Vector2i.ZERO, "", true, into)


func _pack_worker(key: Vector2i, job: String, tex_pack: String, landing: = false) -> Array:
	var t0: = Time.get_ticks_msec()
	var scene = world_pack.chambers_scene
	var roots: Dictionary = world_pack.build_square(key)
	var t1: = Time.get_ticks_msec()
	preload("res://scene_visibility.gd").prepare_world(roots)
	var t2: = Time.get_ticks_msec()
	var materials: = _predecode_textures(roots, tex_pack)
	var t3: = Time.get_ticks_msec()
	var col: Dictionary = world_pack.collision(key)
	var t4: = Time.get_ticks_msec()
	if roots.has(0) and col.has(0):
		for c in (roots[0] as Node).get_children():
			if String(c.name).begins_with("terrain_"):
				WorldFx.prepare_props(key, c, col[0])
	if OS.has_feature("web"):
		call_deferred("_web_square_stages", key, "build %d, prepare %d, textures %d, collision %d, props %d ms" % [t1 - t0, t2 - t1, t3 - t2, t4 - t3, Time.get_ticks_msec() - t4])
	var result: = [key, roots, col, job, Time.get_ticks_msec() - t0, OS.get_thread_caller_id(), scene]
	if not materials.is_empty():
		result.append(materials)
	if not landing:
		call_deferred("_pack_ready", result)
	return result





func _web_far_arrival(key: Vector2i) -> void :
	_start_pack("pack_%d_%d" % [key.x, key.y])
	if player.sky != null or not test_cmds.is_empty() or shot_path != "":
		return
	for c in get_children():
		if c.get_script() == preload("res://loading_screen.gd") and not c.active:
			c.arrive(key)



func _web_square_stages(key: Vector2i, stages: String) -> void :
	print("[square] ", key, " worker stages: ", stages)


var _warm: = {}





func warm_sky(keys: Array) -> void :
	if world_pack == null or not world_pack.ok:
		return
	for k in keys:
		var key: Vector2i = k
		var job: = "pack_%d_%d" % [key.x, key.y]
		if region_nodes.has(key) or _warm.has(key) or _stream_jobs.has(job) or not world_pack.has(key):
			continue
		_warm[key] = -1
		_start_pack(job)


func _warm_step() -> void :
	if _warm.is_empty():
		return
	var cam: = get_viewport().get_camera_3d()
	for key in _warm.keys():
		var n: = int(_warm[key])
		if n < 0:
			if not region_nodes.has(key):
				continue
			n = 6
		var node: Node3D = region_nodes[key]
		if n == 0 or cam == null:
			_warm.erase(key)
			_unload_region(key)
			continue
		var at: = cam.global_position - cam.global_transform.basis.z * 10.0
		node.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.0002), at)
		_warm[key] = n - 1





const REVEAL_KINDS: = ["terrain", "terrtex", "objects", "objtex"]
const REVEAL_PER_FRAME: = 40
const REVEAL_VERTS: = 250000
var _reveal: Array = []


func _reveal_step() -> void :
	var n: = 0
	var verts: = 0
	while not _reveal.is_empty() and n < REVEAL_PER_FRAME and (n == 0 or verts < REVEAL_VERTS):
		var mi = _reveal.pop_front()
		if is_instance_valid(mi):
			(mi as MeshInstance3D).visible = true
			n += 1
			var m: = (mi as MeshInstance3D).mesh
			if m is ArrayMesh:
				for si in m.get_surface_count():
					verts += (m as ArrayMesh).surface_get_array_len(si)



func _pack_ready(args: Array) -> void :
	if _stream_closing: return
	if args.size() > 6 and world_pack != null and args[6] != world_pack.chambers_scene:
		_rebuilding.erase(args[0])
		for node in (args[1] as Dictionary).values():
			(node as Node).queue_free()
		var job: String = args[3]
		var thread: Thread = _stream_jobs.get(job)
		if thread == null or thread.get_id() == str(args[5]):
			if thread != null and thread.is_started(): thread.wait_to_finish()
			_stream_jobs.erase(job)
		return
	_pack_queue.append(args)




func _pack_done(key: Vector2i, roots: Dictionary, col: Dictionary, job: = "", build_ms: = 0, build_thread: = -1) -> void :
	if job == "":
		preload("res://scene_visibility.gd").prepare_world(roots, true)
	var t: Thread = _stream_jobs.get(job)
	if t != null:
		t.wait_to_finish()
	_stream_jobs.erase(job)
	var rebuilt: = _rebuilding.has(key) and region_nodes.has(key) and not roots.is_empty()
	_rebuilding.erase(key)
	if rebuilt:
		_unload_region(key)
	if region_nodes.has(key) or roots.is_empty():
		for r in roots.values():
			(r as Node).queue_free()
		return
	if lag != null:
		lag.note("map square added")
	var t0: = Time.get_ticks_msec()
	_attach_cats = {}
	for lv in roots:
		_attach_glb(roots[lv], ("region_%d_%d.glb" % [key.x, key.y]) if lv == 0 else ("region_%d_%d_l%d.glb" % [key.x, key.y, lv]), not _warm.has(key))
	if player != null:
		for lv in col:
			player.regions[Vector3i(key.x, key.y, lv)] = col[lv]
			player.reapply_tiles(Vector3i(key.x, key.y, lv))
	pack_squares[key] = col
	if roots.has(0) and not _warm.has(key) and not rebuilt:
		for mi in (roots[0] as Node).find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).visible and String(mi.name).get_slice("_", 0) in REVEAL_KINDS:
				(mi as MeshInstance3D).visible = false
				_reveal.append(mi)

	var grow: bool = player != null and player.sky != null and region_nodes.get(key) is Node3D
	if grow:
		var rn: Node3D = region_nodes[key]
		rn.scale = Vector3(1.0, 0.02, 1.0)
		create_tween().tween_property(rn, "scale:y", 1.0, GROW_IN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if far_nodes.has(key):
		var fn: MeshInstance3D = far_nodes[key]
		far_nodes.erase(key)
		var fm = fn.material_override
		if grow and fm is StandardMaterial3D and fm != _far_material:
			(fm as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
			var tw: = create_tween()
			tw.tween_property(fm, "albedo_color:a", 0.0, GROW_IN)
			tw.tween_callback(fn.queue_free)
		else:
			fn.queue_free()
	if OS.get_environment("STREAM_DEBUG") != "" or OS.has_feature("web"):
		print("[square] ", key, " build ", build_ms, " ms (", "a worker" if build_thread != OS.get_main_thread_id() else "the page's thread", "), attach ", Time.get_ticks_msec() - t0, " ms on the page's thread", 
			"; jobs %d of %d: %s" % [_stream_jobs.size(), STREAM_THREADS, ", ".join(_stream_jobs.keys())] if OS.has_feature("web") else "")
		if OS.has_feature("web"):
			load("res://web_diag.gd").note("square %s attach %d ms" % [str(key), Time.get_ticks_msec() - t0])
			print("[attach] ", key, " ", " ".join(_attach_cats.keys().map( func(k): return "%s %.1f" % [k, _attach_cats[k] / 1000.0])))
	chunk_note("load", key, "build %d ms on thread %d, attach %d ms on thread %d (%s)" % [build_ms, build_thread, Time.get_ticks_msec() - t0, 
		OS.get_thread_caller_id(), " ".join(_attach_cats.keys().map( func(k): return "%s %.1f" % [k, _attach_cats[k] / 1000.0]))])
	_stream_timer = 1.0



var chunk_events = null


func chunk_note(what: String, key: Vector2i, detail: = "") -> void :
	if chunk_events != null:
		chunk_events.append([Time.get_ticks_msec(), what, key, detail])


var _free_queue: Array = []
const FREE_BUDGET_USEC: = 2000




func _free_gradually(node: Node) -> void :
	var parent: = node.get_parent()
	if parent == null:
		node.queue_free()
		return
	for c in node.get_children():
		node.remove_child(c)
		_free_queue.append(c)
	parent.remove_child(node)
	node.queue_free()


func _drain_free_queue() -> void :
	var t0: = Time.get_ticks_usec()
	while not _free_queue.is_empty() and Time.get_ticks_usec() - t0 < FREE_BUDGET_USEC:
		var n = _free_queue.pop_back()
		if is_instance_valid(n):
			(n as Node).free()



func _tiles_in_use() -> Dictionary:
	var keep: = {}
	for k in region_nodes:
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				keep[k + Vector2i(dx, dy)] = true
	return keep




const TILES_EVERY: = 2.0

static var TILES_IDLE_MSEC: = 3000 if OS.has_feature("android") or OS.has_feature("web") else 20000
static var MODELS_KEPT: = 1500 if OS.has_feature("android") or OS.has_feature("web") else 8000
var _tiles_timer: = 0.0


func _forget_tiles(delta: float) -> void :
	_tiles_timer += delta
	if _tiles_timer < TILES_EVERY or world_pack == null:
		return
	_tiles_timer = 0.0
	if _stream_jobs.is_empty():
		preload("res://instanced.gd").forget_if_over(world_pack.lib, MODELS_KEPT)
	if world_pack._tiles.size() > 40:
		world_pack.forget_tiles(_tiles_in_use(), TILES_IDLE_MSEC)


func _unload_region(key: Vector2i) -> void :
	var t_unload: = Time.get_ticks_msec()
	var node: Node = region_nodes[key]
	region_nodes.erase(key)
	if OS.has_feature("web"):
		preload("res://aim_pick.gd")._tri.clear()
	if pack_squares.has(key):
		if player != null:
			for lv in (pack_squares[key] as Dictionary):
				player.regions.erase(Vector3i(key.x, key.y, lv))
		pack_squares.erase(key)
		var keep: = _tiles_in_use()
		if pack_squares.is_empty():
			world_pack.forget_tiles(keep, -1)
			preload("res://instanced.gd").forget(world_pack.lib, {})
		else:
			world_pack.forget_tiles(keep)
			preload("res://instanced.gd").forget_if_over(world_pack.lib, MODELS_KEPT)
	for lv in range(1, 4):
		var uk: = Vector3i(key.x, key.y, lv)
		if upper_nodes.has(uk):
			lights.remove_region(upper_nodes[uk])
			_free_gradually(upper_nodes[uk])
			upper_nodes.erase(uk)
	for k in doors.keys():
		var p: Vector2 = doors[k]["pos"]
		if Vector2i(floori(p.x / 64.0), floori(p.y / 64.0)) == key:
			doors.erase(k)
	for k in dynlocs.keys():
		var dpos: Vector2 = dynlocs[k]["pos"]
		if Vector2i(floori(dpos.x / 64.0), floori(dpos.y / 64.0)) == key:
			dynlocs.erase(k)
	for k in resources.keys():
		var rp: Vector2 = resources[k]["pos"]
		if Vector2i(floori(rp.x / 64.0), floori(rp.y / 64.0)) == key:
			for sm in resources[k].get("d", []):
				if is_instance_valid(sm) and not (sm as Node).is_inside_tree():
					(sm as Node).free()
			resources.erase(k)
			resources_revision += 1
	WorldFx.remove_region(key)
	lights.remove_region(node)
	_free_gradually(node)
	chunk_note("unload", key, "%d ms on thread %d" % [Time.get_ticks_msec() - t_unload, OS.get_thread_caller_id()])
	print("unloaded region ", key)


func _parse_glb(f: String) -> Node:
	var doc: = GLTFDocument.new()
	var state: = GLTFState.new()
	var err: = doc.append_from_file(preload("res://asset_path.gd").of(ASSET_DIR + "/" + f), state)
	if err != OK:
		push_error("failed to load " + f)
		return null
	var scene: = doc.generate_scene(state)

	var loc_path: = preload("res://asset_path.gd").of(ASSET_DIR + "/" + f.get_basename() + ".loc")
	if scene != null and FileAccess.file_exists(loc_path):
		preload("res://instanced.gd").add_to(scene, loc_path, preload("res://asset_path.gd").of(ASSET_DIR))
	return scene


var _attach_cats: = {}


func _attach_glb(node: Node, f: String, with_occlusion: = true) -> void :
	if node == null:
		return
	var t_attach: = Time.get_ticks_usec()

	var parts: = f.get_basename().split("_")
	if (parts.size() == 3 or parts.size() == 4) and parts[0] == "region":
		(node as Node3D).position = Vector3(int(parts[1]) * 64, 0, - int(parts[2]) * 64)
		if parts.size() == 4:
			var ulv: = int(String(parts[3]).substr(1))
			upper_nodes[Vector3i(int(parts[1]), int(parts[2]), ulv)] = node
			node.set_meta("floor", ulv)
			for um in node.find_children("*", "MeshInstance3D", true, false):
				(um as MeshInstance3D).layers = 1 | (1 << (9 + ulv))
		else:
			region_nodes[Vector2i(int(parts[1]), int(parts[2]))] = node


	var stumps: Array = []
	for sm in node.find_children("resd_*", "MeshInstance3D", true, false):
		sm.set_meta("stump_parent", sm.get_parent())
		sm.get_parent().remove_child(sm)
		stumps.append(sm)
	if OS.has_feature("web") and node.has_meta("map_batch"):


		var ids: Dictionary = node.get_meta("map_batch")
		for pm in node.find_children("*", "MeshInstance3D", true, false):
			var pn: = String(pm.name)
			if ids.has(pn.substr(0, pn.rfind("_"))):
				pm.set_meta("batch_layers", (pm as MeshInstance3D).layers)
				(pm as MeshInstance3D).layers = 0
	add_child(node)
	var t_added: = Time.get_ticks_usec()
	var cat_us: = {}
	var t_part: = Time.get_ticks_usec()
	if node.has_meta("lights") and lights != null:
		lights.add_region(node as Node3D, node.get_meta("lights"))
	cat_us["lights"] = Time.get_ticks_usec() - t_part
	var obj_range: = _object_range() if parts[0] == "region" else 0.0
	if obj_range > 0.0:
		preload("res://sea_scenery.gd").draw_range = obj_range
	var web_batch: Dictionary = node.get_meta("map_batch", {}) if OS.has_feature("web") else {}
	for mi in node.find_children("*", "MeshInstance3D", true, false) + stumps:
		var t_loop: = Time.get_ticks_usec()
		var mesh_name: = String((mi as MeshInstance3D).name)
		if _is_map_object(mesh_name) or parts.size() == 4:
			(mi as MeshInstance3D).visibility_range_end = obj_range
			if parts[0] == "region" and (mi as MeshInstance3D).mesh != null:



				var ab: = (mi as MeshInstance3D).mesh.get_aabb()
				var at: = (mi as Node3D).position
				(mi as MeshInstance3D).custom_aabb = AABB(Vector3( - at.x, ab.position.y, -64.0 - at.z), Vector3(64.0, maxf(ab.size.y, 1.0), 64.0))
		var tex_material: Material = null
		if mesh_name.begins_with("terrtex_") or mesh_name.begins_with("objtex_"):

			var tid_part: = int(mesh_name.split("_")[1])
			if tid_part == -4001:
				tex_material = preload("res://lava.gd").make_surface()
			elif tid_part < -2000:
				tex_material = preload("res://lava.gd").make_smoke( - tid_part - 2000)
			elif tid_part < -1000:
				tex_material = preload("res://lava.gd").make_glow( - tid_part - 1000)
			elif tid_part < 0:
				tex_material = WorldFx.translucent_material( - tid_part)
			else:
				tex_material = _texture_material(tid_part, mesh_name.begins_with("terrtex_"))
		elif mesh_name.begins_with("resa_") or mesh_name.begins_with("resd_"):

			var rp: = mesh_name.split("_")
			if rp.size() >= 5:
				if String(rp[4]).begins_with("t"):
					tex_material = _part_material(int(String(rp[4]).substr(1)))
				var rkey: = "%s,%s,0" % [rp[1], rp[2]]
				if not resources.has(rkey):
					var meta: Dictionary = res_meta.get(str(rp[3]), {"n": "Tree", "v": "Chop down"})
					resources[rkey] = {"a": [], "d": [], "pos": Vector2(float(rp[1]) + 0.5, float(rp[2]) + 0.5), 
						"name": meta["n"], "verb": meta["v"], "depleted": false, "id": int(rp[3])}
					resources_revision += 1
				var is_dep: bool = rp[0] == "resd"
				resources[rkey]["d" if is_dep else "a"].append(mi)

				if loc_gone.has("%s,%s,0,%s" % [rp[1], rp[2], rp[3]]):
					resources[rkey]["gone"] = true
				(mi as MeshInstance3D).visible = not is_dep and not resources[rkey].get("gone", false)
		elif mesh_name.begins_with("locd_"):

			var dp: = mesh_name.split("_")
			if dp.size() >= 6:
				if String(dp[5]).begins_with("t"):
					tex_material = _part_material(int(String(dp[5]).substr(1)))
				var dkey: = "%s,%s,%s,%s" % [dp[1], dp[2], dp[3], dp[4]]
				if not dynlocs.has(dkey):
					dynlocs[dkey] = {"m": [], "pos": Vector2(float(dp[1]) + 0.5, float(dp[2]) + 0.5)}
				dynlocs[dkey]["m"].append(mi)
				(mi as MeshInstance3D).visible = not loc_gone.has(dkey)
				if (mi as MeshInstance3D).has_meta("loc_origin") and world_act != null:
					if not dynlocs[dkey].has("anim"):
						dynlocs[dkey]["anim"] = world_act.animate_static(mi as MeshInstance3D, int(dp[4]))
					elif dynlocs[dkey]["anim"]:
						(mi as MeshInstance3D).visible = false
		elif mesh_name.begins_with("mapbatch_") or mesh_name.begins_with("treebatch_"):


			var bp: = mesh_name.get_slice("_", 1)
			if bp.begins_with("t"):
				tex_material = _part_material(int(bp.substr(1)))
		elif mesh_name.begins_with("doorc_") or mesh_name.begins_with("dooro_"):

			var p: = mesh_name.split("_")
			if p.size() >= 5:
				if String(p[4]).begins_with("t"):
					tex_material = _part_material(int(String(p[4]).substr(1)))
				var key: = "%s,%s,%s" % [p[1], p[2], p[3]]
				if not doors.has(key):
					doors[key] = {"c": [], "o": [], "pos": Vector2(float(p[1]) + 0.5, float(p[2]) + 0.5), "open": door_open.has(key)}
				var open_pose: bool = p[0] == "dooro"
				doors[key]["o" if open_pose else "c"].append(mi)
				(mi as MeshInstance3D).visible = not loc_gone.has("door:" + key) and (open_pose == bool(doors[key]["open"]))

		(mi as MeshInstance3D).material_override = tex_material if tex_material != null else WorldFx.object_material()
		if mesh_name.begins_with("terrtex_") and tex_material != null and WorldFx.is_water_material(tex_material):
			WorldFx.add_water_bed(mi as MeshInstance3D)

		if mesh_name.begins_with("terrain_"):
			(mi as MeshInstance3D).material_override = WorldFx.terrain_material()
			if parts.size() == 3 and int(parts[2]) < 70:
				WorldFx.add_region(Vector2i(int(parts[1]), int(parts[2])), mi)
		elif mesh_name.begins_with("treebatch_"):
			WorldFx.make_tree(mi, WorldFx.texture_of(tex_material))
			if mesh_name == "treebatch_t34":

				(mi as MeshInstance3D).material_override = WorldFx.sparkle_tree_material((mi as MeshInstance3D).material_override)
		elif mesh_name.begins_with("resa_"):
			var tp: = mesh_name.split("_")
			if tp.size() >= 5 and str(res_meta.get(str(tp[3]), {}).get("v", "")) == "Chop down":
				var leaf: Texture2D = WorldFx.texture_of(tex_material)
				var t_tree: = Time.get_ticks_usec()

				WorldFx.make_tree(mi, leaf, web_batch.has(mesh_name.substr(0, mesh_name.rfind("_"))))
				cat_us["tree"] = int(cat_us.get("tree", 0)) + Time.get_ticks_usec() - t_tree
				cat_us["trees_n"] = int(cat_us.get("trees_n", 0)) + 1000
		if parts.size() == 4 and parts[0] == "region" and (mi as MeshInstance3D).material_override is ShaderMaterial:
			(mi as MeshInstance3D).material_override = WorldFx.roof_variant((mi as MeshInstance3D).material_override, int(String(parts[3]).substr(1)))
		cat_us[mesh_name.get_slice("_", 0)] = int(cat_us.get(mesh_name.get_slice("_", 0), 0)) + Time.get_ticks_usec() - t_loop
	t_part = Time.get_ticks_usec()
	if node.has_meta("map_batch"):

		var batch: = preload("res://map_batch.gd").new()
		batch.name = "MapBatch"
		node.add_child(batch)
		batch.setup(node as Node3D, node.get_meta("map_batch"), gfx, stumps)
		for bk in batch.cost:
			cat_us[bk] = int(cat_us.get(bk, 0)) + int(batch.cost[bk])
	cat_us["batch"] = Time.get_ticks_usec() - t_part
	t_part = Time.get_ticks_usec()
	if with_occlusion:
		preload("res://scene_visibility.gd").attach_world(node as Node3D)
	cat_us["visibility"] = Time.get_ticks_usec() - t_part
	for ck in cat_us:
		_attach_cats[ck] = int(_attach_cats.get(ck, 0)) + int(cat_us[ck])
	_attach_cats["add_child"] = int(_attach_cats.get("add_child", 0)) + t_added - t_attach
	_prof["attach"] = maxi(int(_prof.get("attach", 0)), Time.get_ticks_usec() - t_attach)
	if OS.get_environment("STREAM_DEBUG") != "":
		print("loaded ", f)


var ranges: = {}
var dynlocs: = {}
var loc_gone: = {}
var resources: = {}
var resources_revision: = 0
var res_meta: = {}
var doors: = {}
var door_open: = {}
var _tex_materials: = {}
var _tex_meta: = {}
var _anim_materials: Array = []



const OBJECT_WATER_DEPTH: = 1.5

func _tex_path(tid: int, tex_pack: = "") -> String:
	var path: = preload("res://asset_path.gd").of("res://assets/tex/%d.png" % tid)


	var hd_path: = preload("res://asset_path.gd").of("res://assets/%s/%d.png" % [tex_pack if tex_pack != "" else str(_tex_pack), tid])
	if FileAccess.file_exists(hd_path):
		path = hd_path
	return path





var _tex_pre: = {}
var _tex_pre_lock: = Mutex.new()
var _tex_pre_seen: = {}
var _tex_pack: = "tex_ai"


func _predecode_textures(roots: Dictionary, tex_pack: String) -> Array:
	var materials: = {}
	var web: = OS.has_feature("web")
	var tids: = {}
	for r in roots.values():
		for mi in (r as Node).find_children("*", "MeshInstance3D", true, false):
			var nm: = String(mi.name)
			var p: = nm.split("_")
			if (nm.begins_with("terrtex_") or nm.begins_with("objtex_")) and p.size() >= 2 and int(p[1]) >= 0:
				var tid: = int(p[1])
				tids[tid] = true
				if web:
					materials[ - tid - 1 if nm.begins_with("terrtex_") else tid] = true
			elif (nm.begins_with("resa_") or nm.begins_with("resd_")) and p.size() >= 5 and String(p[4]).begins_with("t"):
				tids[int(String(p[4]).substr(1))] = true
			elif nm.begins_with("locd_") and p.size() >= 6 and String(p[5]).begins_with("t"):
				tids[int(String(p[5]).substr(1))] = true
	for tid in tids:
		var path: = _tex_path(tid, tex_pack)
		_tex_pre_lock.lock()
		var done: = _tex_pre_seen.has(path)
		_tex_pre_seen[path] = true
		_tex_pre_lock.unlock()
		if done or not FileAccess.file_exists(path):
			continue
		var img: = Image.load_from_file(path)
		if img == null or img.is_empty():
			continue
		img.generate_mipmaps()
		var tex: = ImageTexture.create_from_image(img)
		_tex_pre_lock.lock()
		_tex_pre[path] = [img, tex]
		_tex_pre_lock.unlock()
	return materials.keys()





func _part_material(key: int) -> Material:
	if key == -4001:
		return preload("res://lava.gd").make_surface()
	if key < -2000:
		return preload("res://lava.gd").make_smoke( - key - 2000)
	if key < -1000:
		return preload("res://lava.gd").make_glow( - key - 1000)
	if key < 0:
		return WorldFx.translucent_material( - key)
	return _texture_material(key)


func _texture_material(tid: int, opaque: = false) -> Material:
	var cache_key: = - tid - 1 if opaque else tid
	if _tex_materials.has(cache_key):
		return _tex_materials[cache_key]
	_tex_pack = str(gfx.p.get("tex_pack", "tex_ai"))
	var path: = _tex_path(tid)
	var m: StandardMaterial3D = null
	_tex_pre_lock.lock()
	var pre: Array = _tex_pre.get(path, [])
	_tex_pre.erase(path)
	_tex_pre_lock.unlock()
	if not pre.is_empty() or FileAccess.file_exists(path):
		var img: Image = pre[0] if not pre.is_empty() else Image.load_from_file(path)
		if pre.is_empty():
			img.generate_mipmaps()
		m = StandardMaterial3D.new()
		m.albedo_texture = pre[1] if not pre.is_empty() else ImageTexture.create_from_image(img)
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.9
		m.metallic_specular = 0.35
		m.cull_mode = BaseMaterial3D.CULL_DISABLED


		var cutout: = not opaque and img.detect_alpha() != Image.ALPHA_NONE
		if cutout:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.5

			m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
			m.alpha_antialiasing_edge = 0.3
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

		if _tex_meta.is_empty():
			var mf: = FileAccess.open("res://assets/tex/meta.json", FileAccess.READ)
			if mf != null:
				_tex_meta = JSON.parse_string(mf.get_as_text())
		var info = _tex_meta.get(str(tid))
		if preload("res://lava.gd").is_lava_image(img):

			var lava_material: Material = preload("res://lava.gd").make(m.albedo_texture)
			_tex_materials[cache_key] = lava_material
			return lava_material
		var animated: bool = info != null and int(info["speed"]) > 0


		if int(gfx.p["water"]) >= 1 and (_is_live_water(tid) or opaque and animated and _is_water_image(img)):



			var scroll: = Vector2.ZERO
			if animated:
				var amount: = float(info["speed"]) * 0.05
				scroll = [Vector2(0, - amount), Vector2(amount, 0), Vector2(0, amount), Vector2( - amount, 0)][(int(info["dir"]) - 1) % 4]
			var water: Material = WorldFx.water_material(m.albedo_texture, scroll, 0.0 if opaque else OBJECT_WATER_DEPTH, img)
			_tex_materials[cache_key] = water
			return water
		if animated:
			_anim_materials.append([m, int(info["dir"]), int(info["speed"])])
			if _is_water_image(img):
				_make_water(m)
		else:

			var surface: Material = WorldFx.surface_material(m.albedo_texture, cutout)
			_tex_materials[cache_key] = surface
			return surface
	_tex_materials[cache_key] = m
	return m



func _is_live_water(tid: int) -> bool:
	return WorldFx.is_water_id(tid)



func _is_water_image(img: Image) -> bool:
	var r: = 0.0
	var g: = 0.0
	var b: = 0.0
	var n: = 0
	for x in range(4, img.get_width(), 16):
		for y in range(4, img.get_height(), 16):
			var c: = img.get_pixel(x, y)
			if c.a < 0.2:
				continue
			r += c.r
			g += c.g
			b += c.b
			n += 1
	return n > 0 and b > r * 1.2 and b >= g


var _water_normals: ImageTexture




func _make_water(m: StandardMaterial3D) -> void :
	if _water_normals == null:
		var noise: = FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 0.05
		noise.fractal_octaves = 3
		var img: = noise.get_seamless_image(128, 128)
		img.bump_map_to_normal_map(5.0)
		img.generate_mipmaps()
		_water_normals = ImageTexture.create_from_image(img)
	m.roughness = 0.14
	m.metallic_specular = 0.85
	m.albedo_color = Color(0.86, 0.94, 1.0)
	m.normal_enabled = true
	m.normal_texture = _water_normals
	m.normal_scale = 0.45
	m.rim_enabled = false



func _on_gfx_changed() -> void :
	WorldFx.refresh()
	_apply_object_range()







const WEB_RANGE_BOX: = 45.0

func _object_range() -> float:
	if gfx == null:
		return 0.0
	return maxf(60.0, float(gfx.p["view_distance"]) * float(gfx.p.get("object_range", 0.75))) + (WEB_RANGE_BOX if OS.has_feature("web") else 0.0)


func _apply_object_range() -> void :
	var r: = _object_range()
	preload("res://sea_scenery.gd").draw_range = r
	for root in region_nodes.values() + upper_nodes.values():
		var upper: bool = (root as Node).has_meta("floor")
		for mi in (root as Node).find_children("*", "MeshInstance3D", true, false):
			if upper or _is_map_object(String(mi.name)):
				(mi as MeshInstance3D).visibility_range_end = r
		for mm in (root as Node).find_children("sea_effect_*", "MultiMeshInstance3D", true, false):
			(mm as MultiMeshInstance3D).visibility_range_end = r


static func _is_map_object(mesh_name: String) -> bool:
	return not (mesh_name.begins_with("terr") or mesh_name == "waterbed")


var _trans_materials: = {}



func _translucent_material(alpha_bucket: int) -> Material:
	if _trans_materials.has(alpha_bucket):
		return _trans_materials[alpha_bucket]
	var m: = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_color = Color(1, 1, 1, 1.0 - alpha_bucket / 255.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = 1
	_trans_materials[alpha_bucket] = m
	return m


func _vertex_color_material() -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.93
	m.metallic_specular = 0.35
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


var _web_stats_t: = 0.0
var web_diag: Node



func _web_stats(delta: float) -> void :
	if web_diag == null:
		web_diag = load("res://web_diag.gd").new()
		web_diag.main = self
		add_child(web_diag)
		var web_lights: Node = load("res://web_quality.gd").new()
		web_lights.main = self
		add_child(web_lights)
	_web_stats_t += delta
	if _web_stats_t < 5.0:
		return
	_web_stats_t = 0.0
	var at: = Vector2i(int(floor(player.pos.x)), int(floor( - player.pos.y))) if player != null else Vector2i.ZERO
	print("[draws] %d fps  draws %d  objects %d  tris %dk  nodes %d  at %d,%d" % [Engine.get_frames_per_second(), 
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), 
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), at.x, at.y])


func _process(delta: float) -> void :
	keys.note_mouse()
	session.menu_tick(delta)
	if player != null:
		player.held = dialogue != null and dialogue.holds_player(player.pos)
	if OS.has_feature("web"):
		_web_stats(delta)
	_music_timer += delta
	if _music_timer >= 0.5 and music != null:
		_music_timer = 0.0
		music.update(cave_look.music_ctx())
	if duel_ui != null and hub != null and player != null:
		duel_ui.near = online and hub.near("duel", player.pos.x, - player.pos.y, 5.0)
		portal_activity.near = online and hub.near("duel", player.pos.x, - player.pos.y, portal_activity.REACH)
		arena_ui.near = online and hub.near("bosses", player.pos.x, - player.pos.y, 5.0)
		player.peaceful = online and player.level == 0 and hub.contains(player.pos.x, - player.pos.y)
		player.low_hop = (boss_ui == null or not boss_ui.in_fight) and not (player.level == 0 and player.pos.x >= 3584.0 and player.pos.x < 3648.0 and - player.pos.y >= 9472.0 and - player.pos.y < 9536.0)
		if items_ui != null: items_ui.hub_drops = player.peaceful
		player.training_dummy_near = player.peaceful and hub.near_combat_dummy(player.pos.x, - player.pos.y)
		npcs.set_crowns(player.peaceful)
		npcs.force_tags = duel_ui.in_match or (ffa_ui != null and ffa_ui.active())
		npcs.set_overworld(in_overworld)
	if pace:

		var spent: = Time.get_ticks_usec() - last_frame_usec
		if spent < 33333:
			OS.delay_usec(33333 - spent)
		last_frame_usec = Time.get_ticks_usec()
	frames += 1
	hooks.run_timeline(delta)
	gfx.tick(delta)
	if player != null:
		if not WorldFx.flags_for.is_valid():

			WorldFx.flags_for = func(region: Vector2i) -> PackedInt32Array:
				var key: = Vector3i(region.x, region.y, 0)
				return player.regions[key]["flags"] if player.regions.has(key) else PackedInt32Array()
			WorldFx.roofs_for = func(region: Vector2i) -> PackedByteArray:
				var key: = Vector3i(region.x, region.y, 0)
				return player.regions[key]["roof"] if player.regions.has(key) else PackedByteArray()
		var tp: = Time.get_ticks_usec()
		WorldFx.step(self, player.position, not gfx.cave and not gfx.dungeon)
		_prof["worldfx"] = maxi(int(_prof.get("worldfx", 0)), Time.get_ticks_usec() - tp)
		_prof["props_queued"] = WorldFx._prop_queue.size()
		_prof["smooth_queued"] = WorldFx._smooth_queue.size()
	if frames == 150 and test_res.size() > 0:
		var rl: = []
		for k in test_res:
			rl.append([k, false])
		world_act.on_res({"list": rl})
	if frames == 150 and test_doors.size() > 0:
		var list: = []
		for k in test_doors:
			list.append([k, true])
		world_act.on_door({"doors": list, "flags": []})
	var ts: = Time.get_ticks_usec()
	_stream_regions(delta)
	ChunkAudit.add("stream", ts)
	var tw: = Time.get_ticks_usec()
	_warm_step()
	ChunkAudit.add("warm", tw)
	tw = Time.get_ticks_usec()
	_far_drain()
	ChunkAudit.add("far_drain", tw)
	tw = Time.get_ticks_usec()
	_reveal_step()
	ChunkAudit.add("reveal", tw)
	tw = Time.get_ticks_usec()
	_drain_free_queue()
	ChunkAudit.add("free", tw)
	session.watch_overworld_fps(delta)
	_prof["stream"] = maxi(int(_prof.get("stream", 0)), Time.get_ticks_usec() - ts)
	if player != null:
		cave_look.update_cave_look()
		_update_levels()
		if bank_ui != null and bank_ui.is_open() and not bank_ui.cargo_mode and player.pos.distance_to(bank_ui.opened_at()) > 5.0:
			bank_ui.close()
		if deposit_ui != null and deposit_ui.is_open() and player.pos.distance_to(deposit_ui.opened_at()) > 5.0:
			deposit_ui.close()
		if shop_ui != null and shop_ui.is_open() and player.pos.distance_to(shop_ui.opened_at()) > 5.0:
			shop_ui.close()
		if tool_store != null and tool_store.is_open() and player.pos.distance_to(tool_store.opened_at()) > 5.0:
			tool_store.close()
		if party_chest != null and party_chest.is_open() and player.pos.distance_to(party_chest.opened_at()) > 5.0:
			party_chest.close()
		if dialogue != null and dialogue.is_open() and player.pos.distance_to(dialogue.opened_at) > 3.5:
			if player.pos.distance_to(_dlg_last_pos) > 3.0:
				dialogue.opened_at = player.pos
			else:
				net.send_line("dlgcancel")
				dialogue.close_now()
		_dlg_last_pos = player.pos
	var tsec: = Time.get_ticks_msec() / 1000.0
	for a in _anim_materials:
		var amount: float = tsec * float(a[2]) * 0.05
		var mat: StandardMaterial3D = a[0]
		match int(a[1]):
			1: mat.uv1_offset = Vector3(0, - amount, 0)
			2: mat.uv1_offset = Vector3(amount, 0, 0)
			3: mat.uv1_offset = Vector3(0, amount, 0)
			4: mat.uv1_offset = Vector3( - amount, 0, 0)
	if press_keys.size() > 0 and frames == 150:
		for k in press_keys:
			var ev: = InputEventKey.new()
			ev.keycode = OS.find_keycode_from_string(k)
			ev.physical_keycode = ev.keycode
			ev.pressed = true
			Input.parse_input_event(ev)
			print("pressed ", k)
	if online and player != null and ground != null:
		hud.update_loot_prompt()
	if online and player != null:
		send_timer += delta
		if player.show_colliders:
			col_timer += delta
			if col_timer >= 0.25:
				col_timer = 0.0
				net.send_line("colsnap")
		if send_timer >= 1.0 / 30.0 and not player.watching and player.sky == null:
			send_timer = minf(send_timer - 1.0 / 30.0, 1.0 / 30.0)
			var pose: Array = player.net_pose()
			net.send_input(pose[0], pose[1], pose[2], player.jump_h, player.perch > 0.0 and not player.airborne, player.requested_walking(), player.level)
	if player != null and player_mode:
		log_timer += delta
		if autowalk != Vector3.ZERO and frames * delta > autowalk.z:
			player.synthetic_input = Vector2.ZERO
		if autowalk != Vector3.ZERO and log_timer >= 0.5:
			log_timer = 0.0
			print("pos east=%.2f north=%.2f height=%.2f" % [player.pos.x, - player.pos.y, player.position.y])
	if shot_path != "" and shot_seq.size() > 0:
		if str(frames) in shot_seq:
			get_viewport().get_texture().get_image().save_png("%s_%d.png" % [shot_path.get_basename(), frames])
			if str(frames) == shot_seq[shot_seq.size() - 1]:
				get_tree().quit()
		return
	if shot_path != "":
		if frames == shot_frame:
			var img: = get_viewport().get_texture().get_image()
			img.save_png(shot_path)
			print("saved ", shot_path, "  fps ", Engine.get_frames_per_second(), "  quality ", gfx.QUALITY_NAMES[gfx.quality], "  ", lights.debug_state())
			get_tree().quit()
		return
	if player_mode:
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or get_viewport().gui_get_focus_owner() != null:
		return
	var speed: = freecam_speed * (3.0 if preload("res://binds.gd").down("sprint") else 1.0)
	var dir: = Vector3.ZERO
	if Input.is_key_pressed(KEY_W): dir -= cam.global_transform.basis.z
	if Input.is_key_pressed(KEY_S): dir += cam.global_transform.basis.z
	if Input.is_key_pressed(KEY_A): dir -= cam.global_transform.basis.x
	if Input.is_key_pressed(KEY_D): dir += cam.global_transform.basis.x
	if Input.is_key_pressed(KEY_E): dir += Vector3.UP
	if Input.is_key_pressed(KEY_Q): dir += Vector3.DOWN
	cam.position += dir * speed * delta




func _notification(what: int) -> void :
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(event: InputEvent) -> void :
	if session != null:
		session.note_input(event)
	if keys != null:
		keys.before_gui(event)


func _unhandled_input(event: InputEvent) -> void :
	keys.handle(event)





