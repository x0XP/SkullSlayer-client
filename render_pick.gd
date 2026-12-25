extends RefCounted


const VIEW_CFG: = "user://view.cfg"
static var config_path: = VIEW_CFG
const RESTART_COUNT: = "--render-restarts="
const MAX_RESTARTS: = 3
static var _explicit_restart: = false
static var _replacing: = false
const TRIED: = "--driver-tried"
const NAMES: = {"vulkan": "Vulkan", "d3d12": "DirectX 12", "opengl3": "OpenGL"}
const CHOICES: = ["vulkan", "d3d12"]
static var _driver_help: = ""


static func driver_supported(driver: String) -> bool:
	if driver == running(): return true
	if _driver_help == "":
		var output: Array = []
		if OS.execute(OS.get_executable_path(), PackedStringArray(["--help"]), output, true) != 0:
			return false
		var ansi: = RegEx.new()
		ansi.compile(char(27) + "\\[[0-9;]*m")
		for line in str(output[0]).split("\n") if not output.is_empty() else []:
			var plain: = ansi.sub(line, "", true).strip_edges()
			if plain.begins_with("--display-driver "): _driver_help = plain
	return ("\"" + driver + "\"") in _driver_help



static func available() -> bool:
	return OS.get_name() == "Windows" and not OS.has_feature("web") and DisplayServer.get_name() != "headless"



static func running() -> String:
	return RenderingServer.get_current_rendering_driver_name()



static func wanted() -> String:
	var driver: = _read("driver")
	return driver if driver in CHOICES else "vulkan"



static func failed() -> String:
	return _read("failed")


static func name_of(driver: String) -> String:
	return NAMES.get(driver, driver)


static func choose(driver: String) -> void :
	if driver not in CHOICES: return
	_explicit_restart = true
	_write("thread_strike", "")
	_write("driver", driver)
	_write("failed", "")
	_write("safe", "")



static func apply_at_start(tree: SceneTree) -> bool:
	if not OS.has_feature("editor") and OS.get_name() in ["Windows", "Linux", "macOS"] and DisplayServer.get_name() != "headless" and RenderingServer.get_current_rendering_method() == "gl_compatibility":
		if OS.get_cmdline_user_args().has("--manual-opengl"):
			return false

		OS.alert("OpenGL requires the dedicated crash launcher. Start normally for Vulkan.", "Skull Slayer")
		tree.quit(1)
		return true
	if not available():
		return false
	if not OS.has_feature("editor"):
		_prepare_version(preload("res://updater.gd").build_version())
	if restart_count(OS.get_cmdline_user_args()) >= MAX_RESTARTS:


		_write("failed", wanted())
		if running() in CHOICES:
			_write("driver", running())
		_write("starting", "")
		_write("thread_live", "")
		push_warning("Graphics recovery stopped automatic restarts; keeping the renderer that started.")
		return false
	if not OS.has_feature("editor"):
		_consume_failed_start(preload("res://updater.gd").build_version())
		_write("starting", "1")


	if OS.get_environment("SKULL_TESTCLIENT") != "1" and thread_wanted() != thread_running() and RenderingServer.get_current_rendering_method() != "gl_compatibility":
		if relaunch_thread(thread_wanted()):
			tree.quit()
			return true
	var want: = wanted()
	var now: = running()
	if want != "" and want != now and not driver_supported(want):
		_write("failed", want)
		return false
	if want == "" or want == now:
		if want == now and failed() != "":
			_write("failed", "")
		return false
	if OS.get_cmdline_user_args().has(TRIED):
		_write("failed", want)
		return false
	if failed() == want:
		return false
	if relaunch(want):
		tree.quit()
		return true
	return false


const STARTED_OK: = 15.0



static func _prepare_version(version: String) -> void :
	var reset: = _read("driver_policy") != "manual-gl-v1" or _read("driver_build") != version
	if not reset and _read("safe") == "" and _read("driver") in CHOICES:
		return
	_write("driver", "vulkan")
	_write("failed", "")
	_write("safe", "")
	_write("gl_trial", "")
	_write("starting", "")
	_clear_thread_run()
	_write("driver_build", version)
	_write("driver_policy", "manual-gl-v1")




static func _consume_failed_start(version: = "") -> bool:
	var pid: = int(_read("thread_pid"))
	var live: = _read("thread_live") == "1"
	var starting: = _read("starting") == "1"
	if pid > 0 and OS.is_process_running(pid):

		return false
	var fault: = false
	if live and thread_wanted() and pid > 0:
		fault = load("res://pc_crash.gd").graphics_fault(pid)
	var was_on: = thread_wanted()
	_recover_thread(version, fault, true)
	return (starting or live) and was_on and not thread_wanted()


static func _recover_thread(version: String, graphics_fault: bool, eligible: bool) -> void :
	var live: = _read("thread_live") == "1"
	if live or _read("starting") == "1":
		_write("starting", "")
		_write("thread_live", "")
		_write("thread_pid", "")
		if not thread_wanted():
			return
		if graphics_fault or _read("thread_strike") == "1":
			_write("thread", "off")
			_write("thread_note", "graphics" if graphics_fault else "exits")
			_write("thread_trial", version)
			_write("thread_strike", "")
		else:
			_write("thread_strike", "1")
	elif eligible and thread_guarded() and version != "" and version != _read("thread_trial") and _read("starting") != "1":

		_write("thread_trial", version)
		_write("thread_note", "")
		_write("thread_strike", "")
		_write("thread", "separate")


static func _clear_thread_run() -> void :
	_write("thread_live", "")
	_write("thread_pid", "")
	_write("thread_strike", "")


static func thread_report() -> String:
	if thread_running():
		return "on"
	return thread_reason()


static func thread_reason() -> String:
	if thread_guarded():
		var note: = _read("thread_note")
		return note if note in ["graphics", "exits"] else "legacy"
	return "off"










const THREAD_ON: = "--render-thread-on"

static func thread_wanted() -> bool:


	return _read("thread") == "separate"


static func thread_running() -> bool:

	return not RenderingServer.is_on_render_thread()


static func choose_thread(on: bool) -> void :
	_explicit_restart = true
	_write("thread", "separate" if on else "off")
	_write("thread_note", "")
	_write("thread_strike", "")



static func thread_guarded() -> bool:
	return _read("thread_note") in ["1", "exits", "graphics"] and not thread_wanted()



static func relaunch_thread(on: bool) -> bool:
	var args: = _engine_args_without(["--render-thread"])
	args.append_array(PackedStringArray(["--render-thread", "separate" if on else "safe", "--"]))
	for u in OS.get_cmdline_user_args():
		if u != THREAD_ON:
			args.append(u)
	if on:
		args.append(THREAD_ON)
	return _start_replacement(args)



static func started_ok() -> void :
	if available() and not OS.has_feature("editor") and running() in CHOICES:
		_write("starting", "")



static func mark_running() -> void :
	if available() and not OS.has_feature("editor") and running() in CHOICES:
		_write("thread_pid", str(OS.get_process_id()))
		_write("thread_live", "1" if thread_running() else "")



static func closed_ok() -> void :
	if _replacing:
		return
	if int(_read("thread_pid")) != OS.get_process_id():
		return
	started_ok()
	if available() and not OS.has_feature("editor") and running() in CHOICES:
		_clear_thread_run()



static func _engine_args_without(drop: Array) -> PackedStringArray:
	var engine: = Array(OS.get_cmdline_args())
	var cut: = engine.find("--")
	if cut >= 0:
		engine = engine.slice(0, cut)
	var out: = PackedStringArray()
	var i: = 0
	while i < engine.size():
		if str(engine[i]) in drop:
			i += 2
			continue
		out.append(str(engine[i]))
		i += 1


	var project_dir: = ProjectSettings.globalize_path("res://")
	if not out.has("--path") and FileAccess.file_exists(project_dir.path_join("project.godot")):
		out.append_array(PackedStringArray(["--path", project_dir]))


	var active: = {"--rendering-driver": running(), "--rendering-method": RenderingServer.get_current_rendering_method(), "--render-thread": "separate" if thread_running() else "safe"}
	for option in active:
		if not option in drop and not out.has(option):
			out.append_array(PackedStringArray([option, active[option]]))
	if available():
		if not out.has("--screen"):
			out.append_array(PackedStringArray(["--screen", str(DisplayServer.window_get_current_screen())]))
		if not out.has("--resolution"):
			var size: = DisplayServer.window_get_size()
			out.append_array(PackedStringArray(["--resolution", "%dx%d" % [size.x, size.y]]))
	return out



static func relaunch(driver: String) -> bool:
	if driver not in CHOICES: return false
	var args: = _engine_args_without(["--rendering-driver", "--rendering-method"])
	args.append_array(PackedStringArray(["--rendering-driver", driver, "--"]))
	for a in OS.get_cmdline_user_args():
		if a not in [TRIED, "--manual-opengl"]:
			args.append(a)
	args.append(TRIED)
	return _start_replacement(args)



static func restart_count(user_args: PackedStringArray) -> int:
	var count: = 0
	for arg in user_args:
		if arg.begins_with(RESTART_COUNT):
			count = maxi(count, int(arg.trim_prefix(RESTART_COUNT)))
	return count


static func replacement_args(args: PackedStringArray, explicit: bool) -> PackedStringArray:
	var result: = PackedStringArray()
	var cut: = args.find("--")
	if cut < 0:
		cut = args.size()
	var count: = 0
	for i in args.size():
		if i > cut and args[i].begins_with(RESTART_COUNT):
			count = maxi(count, int(args[i].trim_prefix(RESTART_COUNT)))
		else:
			result.append(args[i])
	if cut == args.size():
		result.append("--")
	result.append(RESTART_COUNT + str(1 if explicit else count + 1))
	return result


static func _start_replacement(args: PackedStringArray) -> bool:
	if _replacing:
		return true
	if not _explicit_restart and restart_count(OS.get_cmdline_user_args()) >= MAX_RESTARTS:
		push_warning("Graphics restart limit reached; keeping the current client.")
		return false

	_write("starting", "")
	_write("thread_live", "")
	var replacement: = replacement_args(args, _explicit_restart)
	_explicit_restart = false
	_replacing = OS.create_process(OS.get_executable_path(), replacement) > 0
	return _replacing


static func _read(key: String) -> String:
	var cf: = ConfigFile.new()
	if cf.load(config_path) != OK:
		return ""
	return str(cf.get_value("render", key, ""))


static func _write(key: String, value: String) -> void :
	var cf: = ConfigFile.new()
	cf.load(config_path)
	cf.set_value("render", key, value)
	cf.save(config_path)

