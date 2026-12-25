

@tool
extends Resource
const TrunkParams: = preload("res://cosmo_tree_gen/resources/trunk_params.gd")
const BranchLevel: = preload("res://cosmo_tree_gen/resources/branch_level.gd")
const FoliageParams: = preload("res://cosmo_tree_gen/resources/foliage_params.gd")




@export var trunk_params: TrunkParams

@export var branch_levels: Array[BranchLevel]

@export var foliage_params: FoliageParams


@export var trunk_material: Material

@export var foliage_material: Material

@export var texel_density: float = 64.0


@export var combine_trunk_and_foliage: bool = true

@export var flat_shading: bool = false

@export var create_trunk: bool = true

@export var create_foliage: bool = true

@export_range(0.0, 1.0, 0.01) var lod_trunk_share: float = 0.33


func is_valid() -> bool:
	return trunk_params != null


func get_errors() -> PackedStringArray:
	var errors: PackedStringArray = []
	if trunk_params == null:
		errors.append("missing trunk_params")
	return errors
