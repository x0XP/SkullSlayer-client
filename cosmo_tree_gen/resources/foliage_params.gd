

@tool
extends Resource


const MeshUtils: = preload("../core/mesh_utils.gd")

enum Type{

	NONE, 


	ICOSPHERES, 

	LEAVES, 
}


@export var type: Type = Type.ICOSPHERES:
	set(value):
		type = value
		notify_property_list_changed()
		emit_changed()




@export_range(0.0, 1.0) var icosphere_length_influence: float = 0.4:
	set(value):
		icosphere_length_influence = value
		emit_changed()

@export_range(0.1, 5.0, 0.01, "suffix:m", "or_greater") var icosphere_radius: float = 1.0:
	set(value):
		icosphere_radius = value
		emit_changed()

@export_range(0, 4, 1, "or_greater") var icosphere_subdivisions: int = 1:
	set(value):
		icosphere_subdivisions = value
		emit_changed()

@export_range(0.0, 0.6, 0.01, "or_greater") var icosphere_amplitude: float = 0.4:
	set(value):
		icosphere_amplitude = value
		emit_changed()

@export_range(0.1, 10.0, 0.1, "or_greater") var icosphere_frequency: float = 1.5:
	set(value):
		icosphere_frequency = value
		emit_changed()






@export_range(1, 50, 1, "or_greater") var leaf_count: int = 12:
	set(value):
		leaf_count = value
		emit_changed()

@export var leaf_tip: bool = false:
	set(value):
		leaf_tip = value
		emit_changed()


@export_range(0.05, 3.0, 0.01, "suffix:m", "or_greater") var leaf_size: float = 0.6:
	set(value):
		leaf_size = value
		emit_changed()


@export_range(0.0, 4.0, 0.01, "or_greater") var leaf_aspect: float = 0.0:
	set(value):
		leaf_aspect = value
		emit_changed()


@export var leaf_size_curve: Curve:
	set(value):
		if leaf_size_curve != null:
			leaf_size_curve.changed.disconnect(emit_changed)
		leaf_size_curve = value
		if leaf_size_curve != null:
			leaf_size_curve.changed.connect(emit_changed)
		emit_changed()


@export_range(0.0, 1.0) var leaf_length_influence: float = 0.0:
	set(value):
		leaf_length_influence = value
		emit_changed()

@export_range(0.0, 0.9) var leaf_size_variance: float = 0.3:
	set(value):
		leaf_size_variance = value
		emit_changed()

@export_range(0.0, 1.0) var leaf_start: float = 0.3:
	set(value):
		leaf_start = value
		emit_changed()

@export var leaf_position_offset: Vector3 = Vector3.ZERO:
	set(value):
		leaf_position_offset = value
		emit_changed()

@export_range(0.0, 90.0, 0.05, "degrees") var leaf_angle: float = 40.0:
	set(value):
		leaf_angle = value
		emit_changed()


@export_range(0.0, 1.0) var leaf_gravity: float = 0.0:
	set(value):
		leaf_gravity = value
		emit_changed()


@export var leaf_double: bool = true:
	set(value):
		leaf_double = value
		emit_changed()


@export_range(0.0, 1.0) var leaf_canopy_normals: float = 0.8:
	set(value):
		leaf_canopy_normals = value
		emit_changed()


@export_range(0.0, 1.0) var leaf_inner_ao: float = 0.35:
	set(value):
		leaf_inner_ao = value
		emit_changed()



func _validate_property(property: Dictionary) -> void :
	var prop_name: String = property.name
	var is_leaf: = prop_name.begins_with("leaf_")
	var is_icosphere: = prop_name.begins_with("icosphere_")
	if (
		(is_leaf and type != Type.LEAVES)
		or (is_icosphere and type != Type.ICOSPHERES)
	):
		property.usage = PROPERTY_USAGE_NO_EDITOR


func get_leaf_aspect(material: Material) -> float:
	if leaf_aspect > 0.0:
		return leaf_aspect

	var texture: = MeshUtils.get_albedo_texture(material)
	if texture == null or texture.get_height() == 0:
		return 1.0

	return float(texture.get_width()) / texture.get_height()
