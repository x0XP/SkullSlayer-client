

@tool
extends Resource
const BranchLevel: = preload("res://cosmo_tree_gen/resources/branch_level.gd")





@export_range(1, 6, 1, "or_greater") var quality: int = 1:
	set(value):
		quality = value
		emit_changed()

@export_range(1, 6, 1, "or_greater") var amount: int = 1:
	set(value):
		amount = value
		emit_changed()


@export_range(0.0, 4.0, 0.01, "or_greater") var spread: float = 1.0:
	set(value):
		spread = value
		emit_changed()


@export_range(0.1, 25.0, 0.1, "suffix:m", "or_greater") var height: float = 4.5:
	set(value):
		height = value
		emit_changed()

@export_range(0.0, 2.0, 0.01, "suffix:m", "or_greater") var radius_bottom: float = 0.35:
	set(value):
		radius_bottom = value
		emit_changed()

@export_range(0.0, 0.5, 0.01, "suffix:m", "or_greater") var radius_top: float = 0.1:
	set(value):
		radius_top = value
		emit_changed()


@export_range(0.0, 2.0, 0.01, "suffix:m", "or_greater") var lean: float = 0.6:
	set(value):
		lean = value
		emit_changed()

@export_range(0.0, 2.0, 0.01, "suffix:m", "or_greater") var wobble: float = 0.15:
	set(value):
		wobble = value
		emit_changed()


@export_range(0.0, 3.0, 0.01, "or_greater") var flare: float = 0.0:
	set(value):
		flare = value
		emit_changed()

@export_range(0.01, 1.0, 0.01) var flare_height: float = 0.15:
	set(value):
		flare_height = value
		emit_changed()

@export_range(0.0, 1.0, 0.01) var flare_lobes: float = 0.6:
	set(value):
		flare_lobes = value
		emit_changed()

@export_range(0.0, 2.0, 0.01, "suffix:m", "or_greater") var sink_depth: float = 0.0:
	set(value):
		sink_depth = value
		emit_changed()



@export var roots: BranchLevel:
	set(value):
		if roots != null:
			roots.changed.disconnect(emit_changed)
		roots = value
		if roots != null:
			roots.changed.connect(emit_changed)
		emit_changed()


func get_lean_vec(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle)) * lean


func get_base_offset(angle: float) -> Vector3:
	if amount < 2:
		return Vector3.ZERO
	return Vector3(cos(angle), 0.0, sin(angle)) * spread * radius_bottom / sin(PI / amount)
