class_name PassiveDefinition
extends Resource

@export var id: StringName
@export var display_name: String
@export var category: StringName = &"passive"
@export var effect_stat: StringName
@export var levels: Array[Dictionary] = []

func as_dictionary() -> Dictionary:
	return {"id": str(id), "display_name": display_name, "category": str(category), "effect_stat": str(effect_stat), "levels": levels.duplicate(true)}
