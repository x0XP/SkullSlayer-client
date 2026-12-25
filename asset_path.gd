extends RefCounted





static var packed: = false


static func of(path: String) -> String:
	if path.begins_with("res://") and (packed or OS.has_feature("android")):
		return path
	return ProjectSettings.globalize_path(path)
