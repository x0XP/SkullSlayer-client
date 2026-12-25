extends Node






signal welcome(msg: Dictionary)
signal door_sent(x: int, z: int, level: int)
signal profile(msg: Dictionary)
signal world(msg: Dictionary)
signal skydive(msg: Dictionary)
signal run_energy(msg: Dictionary)
signal stats(msg: Dictionary)
signal inv(msg: Dictionary)
signal gear(msg: Dictionary)
signal spellcatalog(msg: Dictionary)
signal maxhit(msg: Dictionary)
signal guideprices(msg: Dictionary)
signal emote_locks(msg: Dictionary)
signal stash_board(msg: Dictionary)
signal clue(msg: Dictionary)
signal scry(msg: Dictionary)
signal cardmenu(msg: Dictionary)
signal housebuild(msg: Dictionary)
signal nexus(msg: Dictionary)
signal players(msg: Dictionary)
signal geomancy(msg: Dictionary)
signal statspy(msg: Dictionary)
signal hs(msg: Dictionary)
signal support(msg: Dictionary)
signal supportwall(msg: Dictionary)
signal supportlink(msg: Dictionary)
signal supportnews(msg: Dictionary)
signal supportrankup(msg: Dictionary)
signal tip(msg: Dictionary)
signal gliderwarn(msg: Dictionary)
signal houseboard(msg: Dictionary)
signal fairy(msg: Dictionary)
signal ge(msg: Dictionary)
signal geprice(msg: Dictionary)
signal gesearch(msg: Dictionary)
signal deathinfo(msg: Dictionary)
signal istat(msg: Dictionary)
signal eq(msg: Dictionary)
signal fix(msg: Dictionary)
signal msg(msg: Dictionary)
signal pray(msg: Dictionary)
signal door(msg: Dictionary)
signal spec(msg: Dictionary)
signal res(msg: Dictionary)
signal cos(msg: Dictionary)
signal sh(msg: Dictionary)
signal path(msg: Dictionary)
signal marks(msg: Dictionary)
signal rt(msg: Dictionary)
signal jail(msg: Dictionary)
var jailed: = false
signal zal(msg: Dictionary)
signal act(msg: Dictionary)
signal snd(msg: Dictionary)
signal agi(msg: Dictionary)
signal cave(msg: Dictionary)
signal bank(msg: Dictionary)
signal dlg(msg: Dictionary)
signal make(msg: Dictionary)
signal quests(msg: Dictionary)
signal qguide(msg: Dictionary)
signal playerops(msg: Dictionary)
signal hint(msg: Dictionary)
signal fade(msg: Dictionary)
signal song(msg: Dictionary)
signal loc(msg: Dictionary)
signal pouch(msg: Dictionary)
signal charges(msg: Dictionary)
signal price(msg: Dictionary)
signal dark(msg: Dictionary)
signal buffs(msg: Dictionary)
signal farmtimers(msg: Dictionary)
signal lootsearch(msg: Dictionary)
signal loottable(msg: Dictionary)
signal bossbook(msg: Dictionary)
signal farm(msg: Dictionary)
signal shop(msg: Dictionary)
signal tool_store(msg: Dictionary)
signal bondcheckout(msg: Dictionary)
signal cosmetics(msg: Dictionary)
signal wardrobe(msg: Dictionary)
signal bondstore(msg: Dictionary)
signal slayer_rewards(msg: Dictionary)
signal slayer_task(msg: Dictionary)
signal toa_invocations(msg: Dictionary)
signal barracuda_select(msg: Dictionary)
signal colosseum_window(msg: Dictionary)
signal slayer_masters(msg: Dictionary)
signal my_traps(msg: Dictionary)
signal clue_help(msg: Dictionary)
signal hiscore(msg: Dictionary)
signal boss_timer(msg: Dictionary)
signal barrows(msg: Dictionary)
signal barrows_drain(msg: Dictionary)
signal barrows_puzzle(msg: Dictionary)
signal barrows_chest(msg: Dictionary)
signal doom_loot(msg: Dictionary)
signal huey_board(msg: Dictionary)
signal look(msg: Dictionary)
signal randev(msg: Dictionary)
signal bankpin(msg: Dictionary)
signal gprices(msg: Dictionary)
signal tele(msg: Dictionary)
signal dps(msg: Dictionary)
signal bosses(msg: Dictionary)
signal boss(msg: Dictionary)
signal bossinfo(msg: Dictionary)
signal lairroom(msg: Dictionary)
signal questdone(msg: Dictionary)
signal wcdistract(msg: Dictionary)
signal hrob(msg: Dictionary)
signal readtext(msg: Dictionary)
signal mapplayers(msg: Dictionary)
signal waypoint(msg: Dictionary)
signal xpoff(msg: Dictionary)
signal hotbar(msg: Dictionary)
signal ach(msg: Dictionary)
signal me(msg: Dictionary)
signal xmasgift
signal newplayer
signal skinbound(msg: Dictionary)
signal achdone(msg: Dictionary)
signal achp(msg: Dictionary)
signal error(msg: Dictionary)
signal pvpbot(msg: Dictionary)
signal npcworn(msg: Dictionary)
signal top(msg: Dictionary)
signal duel(msg: Dictionary)
signal ffa(msg: Dictionary)
signal arena(msg: Dictionary)
signal arenalist(msg: Dictionary)
signal arenatop(msg: Dictionary)
signal watch(msg: Dictionary)
signal wild(msg: Dictionary)
signal minigame(msg: Dictionary)
signal minigameshop(msg: Dictionary)
signal minigamemenu(msg: Dictionary)
signal loot(msg: Dictionary)
signal lootopen(msg: Dictionary)
signal helpcmds(msg: Dictionary)
signal lootlist(msg: Dictionary)
signal collog(msg: Dictionary)
signal collogopen(msg: Dictionary)
signal collognew(msg: Dictionary)
signal collogsum(msg: Dictionary)
signal isets(msg: Dictionary)
signal notes(msg: Dictionary)
signal boltpouch(msg: Dictionary)
signal esspouch(msg: Dictionary)
signal minigameloadout(msg: Dictionary)
signal sailing(msg: Dictionary)
signal boathit(msg: Dictionary)
signal sailinglog(msg: Dictionary)
signal skaltars(msg: Dictionary)
signal tdroom(msg: Dictionary)
signal tp(msg: Dictionary)
signal bahud(msg: Dictionary)
signal tplobby(msg: Dictionary)
signal tpperm(msg: Dictionary)
signal gotr(msg: Dictionary)
signal wbresult(msg: Dictionary)
signal wbdmg(msg: Dictionary)
signal gotrpts(msg: Dictionary)
signal wt(msg: Dictionary)
signal gwessence(msg: Dictionary)
signal courier(msg: Dictionary)
signal sailboard(msg: Dictionary)
signal spyglass(msg: Dictionary)
signal mermaid(msg: Dictionary)
signal boats(msg: Dictionary)
signal lootbag(msg: Dictionary)
signal took(msg: Dictionary)
signal ow(msg: Dictionary)
signal links(msg: Dictionary)
signal chat_msg(msg: Dictionary)
signal groups(msg: Dictionary)
signal clanboard(msg: Dictionary)
signal grindstone(msg: Dictionary)
signal party_chest(msg: Dictionary)
signal groupchat(msg: Dictionary)
signal namechange(msg: Dictionary)
signal friends(msg: Dictionary)
signal pm(msg: Dictionary)
signal pmnote(msg: Dictionary)
signal trade(msg: Dictionary)
signal logoutok(msg: Dictionary)
signal tradereq(msg: Dictionary)
signal joinreq(msg: Dictionary)
signal plist(msg: Dictionary)
signal botstat(msg: Dictionary)
signal slayertps(msg: Dictionary)
signal pview(msg: Dictionary)
signal tune(msg: Dictionary)
signal profiles(msg: Dictionary)
signal animpacks(msg: Dictionary)
signal wkindlist(msg: Dictionary)
signal tunedef(msg: Dictionary)
signal announce(msg: Dictionary)
signal live(msg: Dictionary)
signal anims(msg: Dictionary)
signal pong(msg: Dictionary)
signal colsnap(msg: Dictionary)
signal trace(msg: Dictionary)
signal diag(msg: Dictionary)
signal line_sent(line: String)
signal testlag(ms: int)
signal clog(msg: Dictionary)
signal qte(msg: Dictionary)
signal disconnected

const PORT: = 43700
var port: = PORT

var host: = "127.0.0.1"

var tcp: = StreamPeerTCP.new()



const TLS_PORT: = 43702
var tls: StreamPeerTLS = null
var tls_name: = ""
var use_ws: = false
var ws_url: = ""
var ws: = WebSocketPeer.new()
var player_name: = "Player"
var login_line: = ""
var pre_login: Array = []
var state: = "idle"
var buffer: = ""
var logged_in: = false
var packet_test_log: FileAccess = null
var packet_replay: Array[String] = []
var packet_replay_i: int = 0
var packet_replay_next_ms: int = 0



var test_lag_ms: = 0
var _lag_out: Array = []
var _lag_in: Array = []


func connect_to_server(name_to_use: String) -> void :
	_end_lag()
	player_name = name_to_use
	buffer = ""
	logged_in = false
	if use_ws:
		ws = WebSocketPeer.new()
		ws.inbound_buffer_size = 4 * 1024 * 1024
		ws.max_queued_packets = 16384
		ws.outbound_buffer_size = 1024 * 1024
		if ws.connect_to_url(ws_url) != OK:
			state = "closed"
			return
		state = "connecting"
		return
	tcp = StreamPeerTCP.new()
	tls = null
	tls_name = ""
	var to_host: = host
	var to_port: = port
	if host.begins_with("tls://"):
		var rest: = host.substr(6)
		tls_name = rest.get_slice(":", 0)
		to_host = tls_name
		to_port = int(rest.get_slice(":", 1)) if rest.contains(":") else (port if port != PORT else TLS_PORT)
	if tcp.connect_to_host(to_host, to_port) != OK:
		state = "closed"
		return
	state = "connecting"



func _peer() -> StreamPeer:
	return tls if tls != null else tcp


func _tls_options() -> TLSOptions:
	var ca_path: = OS.get_environment("SKULL_TLS_CA")
	if ca_path != "" and OS.is_debug_build():
		var ca: = X509Certificate.new()
		if ca.load(ca_path) == OK:
			return TLSOptions.client(ca)
		push_warning("SKULL_TLS_CA: could not read " + ca_path)
	return TLSOptions.client()


func _send_login() -> void :
	send_line("ver " + client_version())
	var baked: String = preload("res://updater.gd").build_version()
	var platform: = preload("res://updater.gd").platform_name()
	var build_details: = platform
	if platform == "windows":
		build_details += " opengl3" if RenderingServer.get_current_rendering_method() == "gl_compatibility" else " " + RenderingServer.get_current_rendering_driver_name()
		build_details += " " + preload("res://render_pick.gd").thread_report()
	if baked != "":
		send_line("buildinfo %s %s" % [baked, build_details])
	elif client_version() == "dev":
		send_line("buildinfo dev " + build_details)
	send_line("cap house_layout")
	send_line("cap house_nexus")
	send_line("cap house_board")
	send_line("cap players_window")
	send_line("cap ground_keep")
	send_line("cap house_build")
	send_line("cap card_menu")
	send_line("cap house_combat")
	send_line("cap house_dungeon")
	send_line("cap agility_courses")
	send_line("cap best_food")
	send_line("cap help_window")
	send_line("cap instance_window")
	var device: = device_id()
	if device != "":
		send_line(" ".join(PackedStringArray(["hwid", device]) + device_extra_ids()))
	for l in pre_login:
		send_line(str(l))
	send_line(login_line if login_line != "" else "login " + player_name)



static func client_version() -> String:
	var baked: String = preload("res://updater.gd").build_version()
	if baked != "":
		return baked
	var vf: = preload("res://updater.gd").install_dir().path_join("version.txt")
	if not OS.has_feature("editor") and FileAccess.file_exists(vf):
		var v: = FileAccess.get_file_as_string(vf).strip_edges()
		if v != "":
			return v
	return "dev"



func close() -> void :
	_end_lag()
	if state == "connected":
		send_line("bye")
	if use_ws:
		ws.poll()
		ws.close()
	else:
		if tls != null:
			tls.disconnect_from_stream()
		tcp.disconnect_from_host()
	state = "closed"
	logged_in = false



const FALL_REFUSED: = ["in", "swing", "dash", "jump", "block", "spec", "shieldbash", "weaponutility", "spell", "cast", "pray", "quick", "emote", 
	"inv", "eq", "eqop", "take", "useinv", "make", "skin", "cos", "bank", "npcop", "npcuse", "locop", "linkuse", "locuse", "talk", "door", "climb", 
	"shop", "gather", "fish", "cook", "fairygo", "callfollower", "home", "duel", "arena", "boss", "cave", "watch", "trade", "devtp"]
var falling: = false
var _fall_note: = -10000


const WINDOW_REFUSED: = ["npcop", "npcuse", "locop", "locuse", "linkuse", "talk", "fish", "playeruse", "tpop"]
var open_window: = Callable()
var _window_note: = -10000


var recent_sent: Array = []


func send_line(line: String) -> void :
	if not line.begins_with("in ") and not line.begins_with("state"):
		recent_sent.append(line)
		if recent_sent.size() > 12:
			recent_sent.pop_front()
	if falling:
		var word: = line.get_slice(" ", 0)
		if word in FALL_REFUSED:
			if word != "in" and word != "block" and Time.get_ticks_msec() - _fall_note >= 3000:
				_fall_note = Time.get_ticks_msec()
				self.msg.emit({"t": "msg", "kind": 0, "text": "You can't do that while falling."})
			return
	if open_window.is_valid():
		var w: = String(open_window.call())
		if w != "" and (line.get_slice(" ", 0) in WINDOW_REFUSED or line.begins_with("bank talk")):
			if Time.get_ticks_msec() - _window_note >= 2000:
				_window_note = Time.get_ticks_msec()
				self.msg.emit({"t": "msg", "kind": 0, "text": "Close the %s first." % w})
			return
	if state == "connected":
		_packet_test_record("OUT", line)
		if not line.begins_with("in ") and not line.begins_with("ping ") and not line.begins_with("spong "):
			line_sent.emit(line)
		if test_lag_ms > 0 or not _lag_out.is_empty():
			_lag_out.append([Time.get_ticks_usec() + test_lag_ms * 500, line])
		else:
			_write(line)


func _write(line: String) -> void :
	if use_ws:
		ws.send_text(line)
	else:
		_peer().put_data((line + "\n").to_utf8_buffer())



func _receive(line: String) -> void :
	_packet_test_record("IN", line)
	if test_lag_ms > 0 or not _lag_in.is_empty():
		_lag_in.append([Time.get_ticks_usec() + test_lag_ms * 500, line])
	else:
		_handle(line)


func _pump_lag() -> void :
	var now: = Time.get_ticks_usec()
	while not _lag_in.is_empty() and int(_lag_in[0][0]) <= now:
		_handle(str(_lag_in.pop_front()[1]))
	while not _lag_out.is_empty() and int(_lag_out[0][0]) <= now:
		_write(str(_lag_out.pop_front()[1]))



func _end_lag() -> void :
	var was: = test_lag_ms
	test_lag_ms = 0
	_lag_in.clear()
	if state == "connected":
		for l in _lag_out:
			_write(str(l[1]))
	_lag_out.clear()
	if was > 0:
		testlag.emit(0)


func send_input(east: float, north: float, server_yaw: float, jump_h: = 0.0, standing: = false, walking: = false, level: = -1) -> void :
	if logged_in:
		send_line(("in %.3f %.3f %.3f %.3f %d %d" % [east, north, server_yaw, jump_h, 1 if standing else 0, 1 if walking else 0]) + (" %d" % level if level >= 0 else ""))


func send_take(ground_id: int) -> void :
	if logged_in:
		send_line("take %d" % ground_id)


func _packet_replay_path() -> String:
	for args in [OS.get_cmdline_user_args(), OS.get_cmdline_args()]:
		var i: int = args.find("--packet-replay")
		if i >= 0 and i + 1 < args.size():
			return String(args[i + 1])
	return ""


func _start_packet_replay() -> void :
	var path: String = _packet_replay_path()
	if path == "" or not FileAccess.file_exists(path):
		return
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	while not f.eof_reached():
		var line: String = f.get_line().strip_edges()
		if line.begins_with("OUT "):
			line = line.substr(4).strip_edges()
		if line == "" or line == "bye":
			continue
		var verb: String = line.get_slice(" ", 0)
		if verb in ["ver", "buildinfo", "cap", "hwid", "login", "auth", "register", "reset", "resetmail"]:
			continue
		packet_replay.append(line)
	packet_replay_next_ms = Time.get_ticks_msec() + 1000
	print("packet replay loaded ", packet_replay.size(), " authenticated actions")


func _pump_packet_replay() -> void :
	if not logged_in or packet_replay_i >= packet_replay.size():
		return
	if Time.get_ticks_msec() < packet_replay_next_ms:
		return
	send_line(packet_replay[packet_replay_i])
	packet_replay_i += 1
	packet_replay_next_ms = Time.get_ticks_msec() + 100


func send_door(x: int, z: int, level: int) -> void :
	if logged_in:
		door_sent.emit(x, z, level)
		send_line("door %d %d %d" % [x, z, level])


func send_swing(server_yaw: float, step: = 0, jump: = false, request_id: = -1) -> void :
	if logged_in:
		send_line("swing %.3f %d %d 0 %d" % [server_yaw, step, 1 if jump else 0, request_id])



func send_pvp_target(slot: int) -> void :
	if logged_in:
		send_line("ptarget %d" % slot)




func send_bossinfo(key: int) -> void :
	if logged_in:
		send_line("bossinfo %d" % key)


func send_npc_target(key: int) -> void :
	if logged_in:
		send_line("ntarget %d" % key)


func send_power_swing(server_yaw: float, power: float, request_id: = -1) -> void :
	if logged_in:
		send_line("swing %.3f 0 0 %d %d" % [server_yaw, int(round(power * 100.0)), request_id])


func send_sprint(on: bool) -> void :
	if logged_in:
		send_line("sprint %d" % (1 if on else 0))


func send_block(on: bool) -> void :
	if logged_in:
		send_line("block %d" % (1 if on else 0))


func send_jump() -> void :
	if logged_in:
		send_line("jump")


func send_dash(server_yaw: float, back: = false) -> void :
	if logged_in:
		send_line("dash %.3f %d" % [server_yaw, 1 if back else 0])


func _process(_delta: float) -> void :
	if state == "idle" or state == "closed":
		return
	_pump_packet_replay()
	if use_ws:
		_process_ws()
		return
	tcp.poll()
	var status: = tcp.get_status()
	if status == StreamPeerTCP.STATUS_ERROR or status == StreamPeerTCP.STATUS_NONE:
		if state != "closed":
			state = "closed"
			logged_in = false
			disconnected.emit()
		return
	if status == StreamPeerTCP.STATUS_CONNECTED and state == "connecting":
		tcp.set_no_delay(true)
		if tls_name != "":
			tls = StreamPeerTLS.new()
			if tls.connect_to_stream(tcp, tls_name, _tls_options()) != OK:
				tls = null
				tcp.disconnect_from_host()
				return
			state = "handshaking"
		else:
			state = "connected"
			_send_login()
	if tls != null:
		tls.poll()
		var ts: = tls.get_status()
		if ts == StreamPeerTLS.STATUS_ERROR or ts == StreamPeerTLS.STATUS_ERROR_HOSTNAME_MISMATCH or ts == StreamPeerTLS.STATUS_DISCONNECTED:
			if ts != StreamPeerTLS.STATUS_DISCONNECTED:
				push_warning("TLS to %s failed (status %d): the certificate is not trusted for that name" % [tls_name, ts])
			tls = null
			tcp.disconnect_from_host()
			if state != "closed":
				state = "closed"
				logged_in = false
				disconnected.emit()
			return
		if ts == StreamPeerTLS.STATUS_CONNECTED and state == "handshaking":
			state = "connected"
			_send_login()
	if state != "connected":
		return
	_pump_lag()
	if state != "connected":
		return
	var available: = _peer().get_available_bytes()
	if available > 0:
		var res: = _peer().get_data(available)
		if res[0] == OK:
			buffer += (res[1] as PackedByteArray).get_string_from_utf8()


	if buffer.find("\n") < 0:
		return
	var lines: = buffer.split("\n")
	buffer = lines[lines.size() - 1]
	for i in lines.size() - 1:
		if state != "connected":
			break
		_receive(lines[i])


func _process_ws() -> void :
	ws.poll()
	var st: = ws.get_ready_state()
	if st == WebSocketPeer.STATE_CLOSED:
		if state != "closed":
			state = "closed"
			logged_in = false
			disconnected.emit()
		return
	if st == WebSocketPeer.STATE_OPEN and state == "connecting":
		state = "connected"
		_send_login()
	if state != "connected":
		return
	_pump_lag()
	while ws.get_available_packet_count() > 0:
		_receive(ws.get_packet().get_string_from_utf8())


var slow: = Callable()
var profile_decode: = false
var decode_stats: = {}


func _handle(line: String) -> void :
	if not slow.is_valid():
		_handle_line(line)
		return
	var began: = Time.get_ticks_usec()
	_handle_line(line)
	var ms: = float(Time.get_ticks_usec() - began) / 1000.0
	if ms >= 2.0:
		slow.call(line.get_slice("\"", 3), ms)
		preload("res://chunk_audit.gd").add("net " + line.get_slice("\"", 3), began)


func _packet_test_record(direction: String, line: String) -> void :
	if not (OS.get_cmdline_user_args().has("--packet-log") or OS.get_cmdline_args().has("--packet-log")) or not logged_in:
		return
	if packet_test_log == null:
		packet_test_log = FileAccess.open("user://packet-test.log", FileAccess.WRITE)
	if packet_test_log != null:
		packet_test_log.store_line("%s %s" % [direction, line])
		packet_test_log.flush()


func _handle_line(line: String) -> void :
	var decode_started: = Time.get_ticks_usec() if profile_decode else 0
	var parse_at: = Time.get_ticks_usec()
	var msg = JSON.parse_string(line)
	preload("res://chunk_audit.gd").add("decode", parse_at)
	if profile_decode:
		var elapsed: = Time.get_ticks_usec() - decode_started
		var kind: = str(msg.get("t", "")) if typeof(msg) == TYPE_DICTIONARY else "invalid"
		var previous: Vector3i = decode_stats.get(kind, Vector3i.ZERO)
		decode_stats[kind] = Vector3i(previous.x + 1, previous.y + elapsed, maxi(previous.z, elapsed))
	if typeof(msg) != TYPE_DICTIONARY:
		return
	match msg.get("t", ""):
		"namechange":
			namechange.emit(msg)
		"welcome":
			logged_in = true
			_start_packet_replay()
			welcome.emit(msg)
		"profile":
			profile.emit(msg)
		"s":
			world.emit(msg)
		"runenergy":
			run_energy.emit(msg)
		"stats":
			stats.emit(msg)
		"gear":
			gear.emit(msg)
		"spellcatalog":
			spellcatalog.emit(msg)
		"istat":
			istat.emit(msg)
		"guideprices":
			guideprices.emit(msg)
		"scry":
			scry.emit(msg)
		"cardmenu":
			cardmenu.emit(msg)
		"housebuild":
			housebuild.emit(msg)
		"nexus":
			nexus.emit(msg)
		"gliderwarn":
			gliderwarn.emit(msg)
		"houseboard":
			houseboard.emit(msg)
		"players":
			players.emit(msg)
		"statspy":
			statspy.emit(msg)
		"geomancy":
			geomancy.emit(msg)
		"hs":
			hs.emit(msg)
		"support":
			support.emit(msg)
		"supportwall":
			supportwall.emit(msg)
		"supportlink":
			supportlink.emit(msg)
		"supportnews":
			supportnews.emit(msg)
		"supportrankup":
			supportrankup.emit(msg)
		"tip":
			tip.emit(msg)
		"fairy":
			fairy.emit(msg)
		"bondstore":
			bondstore.emit(msg)
		"cosmetics":
			cosmetics.emit(msg)
		"wardrobe":
			wardrobe.emit(msg)
		"bondcheckout":
			bondcheckout.emit(msg)
		"clue":
			clue.emit(msg)
		"ge":
			ge.emit(msg)
		"geprice":
			geprice.emit(msg)
		"gesearch":
			gesearch.emit(msg)
		"deathinfo":
			deathinfo.emit(msg)
		"maxhit":
			maxhit.emit(msg)
		"pvpbot":
			pvpbot.emit(msg)
		"npcworn":
			npcworn.emit(msg)
		"pview":
			pview.emit(msg)
		"plist":
			plist.emit(msg)
		"botstat":
			botstat.emit(msg)
		"slayertps":
			slayertps.emit(msg)
		"testlag":
			test_lag_ms = clampi(int(msg.get("ms", 0)), 0, 1000)
			testlag.emit(int(msg.get("ms", 0)))
		"chat":
			chat_msg.emit(msg)
		"duel":
			duel.emit(msg)
		"ffa":
			ffa.emit(msg)
		"arena":
			arena.emit(msg)
		"watch":
			watch.emit(msg)
		"arenalist":
			arenalist.emit(msg)
		"arenatop":
			arenatop.emit(msg)
		"top", "board":
			top.emit(msg)
		"tune":
			tune.emit(msg)
		"profiles":
			profiles.emit(msg)
		"clog":
			clog.emit(msg)
		"pong":
			pong.emit(msg)
		"sping":
			send_line("spong %d" % int(msg.get("id", 0)))
		"trace":
			trace.emit(msg)
		"diag":
			diag.emit(msg)
		"tunedef":
			tunedef.emit(msg)
		"wkindlist":
			wkindlist.emit(msg)
		"animpacks":
			animpacks.emit(msg)
		"anims":
			anims.emit(msg)
		"live":
			live.emit(msg)
		"announce":
			announce.emit(msg)
		"inv":
			inv.emit(msg)
		"eq":
			eq.emit(msg)
		"fix":
			fix.emit(msg)
		"colsnap":
			colsnap.emit(msg)
		"ow":
			ow.emit(msg)
		"skydive":
			skydive.emit(msg)
		"wild":
			wild.emit(msg)
		"minigame":
			minigame.emit(msg)
		"toainv":
			toa_invocations.emit(msg)
		"btsel":
			barracuda_select.emit(msg)
		"colint":
			colosseum_window.emit(msg)
		"minigamemenu":
			minigamemenu.emit(msg)
		"loot":
			loot.emit(msg)
		"lootopen":
			lootopen.emit(msg)
		"helpcmds":
			helpcmds.emit(msg)
		"lootlist":
			lootlist.emit(msg)
		"collog":
			collog.emit(msg)
		"collogopen":
			collogopen.emit(msg)
		"collognew":
			collognew.emit(msg)
		"collogsum":
			collogsum.emit(msg)
		"isets":
			isets.emit(msg)
		"notes":
			notes.emit(msg)
		"boltpouch":
			boltpouch.emit(msg)
		"esspouch":
			esspouch.emit(msg)
		"minigameloadout":
			minigameloadout.emit(msg)
		"minigameshop":
			minigameshop.emit(msg)
		"sailing":
			sailing.emit(msg)
		"boathit":
			boathit.emit(msg)
		"sailinglog":
			sailinglog.emit(msg)
		"noticeboard":
			sailboard.emit(msg)
		"courier":
			courier.emit(msg)
		"skaltars":
			skaltars.emit(msg)
		"gwessence":
			gwessence.emit(msg)
		"gotr":
			gotr.emit(msg)
		"gotrpts":
			gotrpts.emit(msg)
		"wt":
			wt.emit(msg)
		"wbdmg":
			wbdmg.emit(msg)
		"wbresult":
			wbresult.emit(msg)
		"tp":
			tp.emit(msg)
		"bahud":
			bahud.emit(msg)
		"tplobby":
			tplobby.emit(msg)
		"tpperm":
			tpperm.emit(msg)
		"tdroom":
			tdroom.emit(msg)
		"spyglass":
			spyglass.emit(msg)
		"mermaid":
			mermaid.emit(msg)
		"boats":
			boats.emit(msg)
		"lootbag":
			lootbag.emit(msg)
		"took":
			took.emit(msg)
		"groups":
			groups.emit(msg)
		"clanboard":
			clanboard.emit(msg)
		"grindstone":
			grindstone.emit(msg)
		"partychest":
			party_chest.emit(msg)
		"groupchat":
			groupchat.emit(msg)
		"friends":
			friends.emit(msg)
		"pm":
			pm.emit(msg)
		"pmnote":
			pmnote.emit(msg)
		"trade":
			trade.emit(msg)
		"tradereq":
			tradereq.emit(msg)
		"joinreq", "joinreqdone":
			joinreq.emit(msg)
		"logoutok":
			logoutok.emit(msg)
		"links":
			links.emit(msg)
		"msg":
			self.msg.emit(msg)
		"pray":
			pray.emit(msg)
		"door":
			door.emit(msg)
		"spec":
			spec.emit(msg)
		"res":
			res.emit(msg)
		"rt":
			rt.emit(msg)
		"jail":
			jailed = not msg.has("off")
			jail.emit(msg)
		"zal":
			zal.emit(msg)
		"sh":
			sh.emit(msg)
		"marks":
			marks.emit(msg)
		"path":
			path.emit(msg)
		"cos":
			cos.emit(msg)
		"act":
			act.emit(msg)
		"snd":
			snd.emit(msg)
		"agi":
			agi.emit(msg)
		"cave":
			cave.emit(msg)
		"bank":
			bank.emit(msg)
		"dlg":
			dlg.emit(msg)
		"make":
			make.emit(msg)
		"quests":
			quests.emit(msg)
		"qguide":
			qguide.emit(msg)
		"hint":
			hint.emit(msg)
		"playerops":
			playerops.emit(msg)
		"fade":
			fade.emit(msg)
		"song":
			song.emit(msg)
		"loc":
			loc.emit(msg)
		"price":
			price.emit(msg)
		"pouch":
			pouch.emit(msg)
		"charges":
			charges.emit(msg)
		"dark":
			dark.emit(msg)
		"farm":
			farm.emit(msg)
		"farmtimers":
			farmtimers.emit(msg)
		"lootsearch":
			lootsearch.emit(msg)
		"loottable":
			loottable.emit(msg)
		"bossbook":
			bossbook.emit(msg)
		"tb":
			buffs.emit(msg)
		"shop":
			shop.emit(msg)
		"tools":
			tool_store.emit(msg)
		"slayerrw":
			slayer_rewards.emit(msg)
		"stashboard":
			stash_board.emit(msg)
		"emotelocks":
			emote_locks.emit(msg)
		"slayertask":
			slayer_task.emit(msg)
		"slayermasters":
			slayer_masters.emit(msg)
		"bchest":
			barrows_chest.emit(msg)
		"doomloot":
			doom_loot.emit(msg)
		"hueyboard":
			huey_board.emit(msg)
		"barrows":
			barrows.emit(msg)
		"bosstimer":
			boss_timer.emit(msg)
		"hiscore":
			hiscore.emit(msg)
		"cluehelp":
			clue_help.emit(msg)
		"mytraps":
			my_traps.emit(msg)
		"bdrain":
			barrows_drain.emit(msg)
		"bpuzzle":
			barrows_puzzle.emit(msg)
		"tele":
			tele.emit(msg)
		"look":
			look.emit(msg)
		"randev":
			randev.emit(msg)
		"bankpin":
			bankpin.emit(msg)
		"gprices":
			gprices.emit(msg)
		"dps":
			dps.emit(msg)
		"bosses":
			bosses.emit(msg)
		"boss":
			boss.emit(msg)
		"bossinfo":
			bossinfo.emit(msg)
		"lairroom":
			lairroom.emit(msg)
		"qte":
			qte.emit(msg)
		"questdone":
			questdone.emit(msg)
		"wcdistract":
			wcdistract.emit(msg)
		"hrob":
			hrob.emit(msg)
		"readtext":
			readtext.emit(msg)
		"mapplayers":
			mapplayers.emit(msg)
		"waypoint":
			waypoint.emit(msg)
		"xpoff":
			xpoff.emit(msg)
		"hotbar":
			hotbar.emit(msg)
		"ach":
			ach.emit(msg)
		"me":
			me.emit(msg)
		"achdone":
			achdone.emit(msg)
		"achp":
			achp.emit(msg)
		"newplayer":
			newplayer.emit()
		"xmasgift":
			xmasgift.emit()
		"skinbound":
			skinbound.emit(msg)
		"err":
			error.emit(msg)


func _exit_tree() -> void :
	if _board_thread != null and _board_thread.is_started():
		_board_thread.wait_to_finish()
	_end_lag()
	if state == "connected":
		send_line("bye")
		if use_ws:
			ws.close()
		if tls != null:
			tls.disconnect_from_stream()
		tcp.disconnect_from_host()




static func device_id() -> String:
	var raw: = "" if OS.has_feature("web") else OS.get_unique_id()
	return "" if raw == "" else ("skullslayer-device:" + raw).sha256_text().substr(0, 32)








static var _board_raw: = ""
static var _reg_raws: = {}
var _board_thread: Thread


func _ready() -> void :
	if OS.get_name() == "Windows" and _board_raw == "":
		_board_thread = Thread.new()
		_board_thread.start(_read_board_serial)


static func _read_board_serial() -> void :
	var out: Array = []
	if OS.execute("powershell", ["-NoProfile", "-NonInteractive", "-Command", "(Get-CimInstance Win32_BaseBoard).SerialNumber"], out) == 0 and out.size() > 0:
		_board_raw = str(out[0]).strip_edges()


static func _reg_value(key: String, value: String) -> String:
	var out: Array = []
	if OS.execute("reg", ["query", key, "/v", value], out) != 0 or out.is_empty():
		return ""
	for l in str(out[0]).split("\n"):
		var p: = l.strip_edges().split("REG_SZ", false, 1)
		if p.size() == 2 and p[0].strip_edges() == value:
			return p[1].strip_edges()
	return ""



static func _placeholder(raw: String) -> bool:
	var v: = raw.to_upper().replace("{", "").replace("}", "").replace("-", "").replace(" ", "").replace(".", "")
	if v.length() < 4 or v.count(v[0]) == v.length():
		return true
	for junk in ["03000200040005000006000700080009", "0123456789", "TOBEFILLED", "DEFAULTSTRING", "SYSTEMSERIAL", "BASEBOARDSERIAL", "NOTAPPLICABLE", "NOTSPECIFIED", "INVALID", "NONE", "N/A", "OEM", "SERIALNUMBER", "XXXXX"]:
		if v.contains(junk):
			return true
	return false


static func device_extra_ids() -> PackedStringArray:
	var ids: = PackedStringArray()
	if OS.get_name() != "Windows":
		return ids
	if _reg_raws.is_empty():
		_reg_raws = {
			"mg": _reg_value("HKLM\\SOFTWARE\\Microsoft\\Cryptography", "MachineGuid"), 
			"uuid": _reg_value("HKLM\\SYSTEM\\HardwareConfig", "LastConfig"), 
		}
	var raws: Dictionary = _reg_raws.duplicate()
	raws["board"] = _board_raw
	for kind in raws:
		var raw: String = raws[kind]
		if not _placeholder(raw):
			ids.append(kind + ":" + ("skullslayer-device:" + kind + ":" + raw.to_lower()).sha256_text().substr(0, 32))
	return ids
