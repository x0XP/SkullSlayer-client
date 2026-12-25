extends Node





const MAX: = 10 * 1024 * 1024
const DIR: = "user://logs"

var _counter: Counter



class Counter extends Logger:
	var limit: = MAX
	var written: = 0
	var full: = false

	func _log_message(message: String, _error: bool) -> void :
		_add(message.length())

	func _log_error(function: String, file: String, _line: int, code: String, rationale: String, _editor_notify: bool, _type: int, 
			_backtraces: Array[ScriptBacktrace]) -> void :
		_add(function.length() + file.length() + code.length() + rationale.length() + 32)

	func _add(n: int) -> void :
		written += n
		if written < limit or full:
			return
		full = true
		Engine.print_error_messages = false
		_last_line.call_deferred()

	func _last_line() -> void :
		print("log: %d MB written this session, nothing more is logged" % (limit / 1048576))
		Engine.print_to_stdout = false


func _init() -> void :
	if OS.has_feature("editor") or not (OS.has_feature("windows") or OS.has_feature("linux") or OS.has_feature("macos")):
		return
	_counter = Counter.new()
	OS.add_logger(_counter)
	remove_big(DIR, String(ProjectSettings.get_setting("debug/file_logging/log_path", "")).get_file())


func _exit_tree() -> void :
	if _counter != null:
		OS.remove_logger(_counter)



static func remove_big(dir: String, current: String, max_size: = MAX) -> void :
	for n in DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray():
		if not n.ends_with(".log") or n == current:
			continue
		var f: = FileAccess.open(dir.path_join(n), FileAccess.READ)
		if f == null:
			continue
		var size: = f.get_length()
		f.close()
		if size > max_size:
			print("log: removed %s (%d MB)" % [n, size / 1048576])
			DirAccess.remove_absolute(dir.path_join(n))
