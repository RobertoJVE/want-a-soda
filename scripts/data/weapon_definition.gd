class_name WeaponDefinition
extends Resource

@export var id: StringName
@export var display_name: String
@export var category: StringName = &"weapon"
@export var behavior_id: StringName
@export_file("*.tscn") var scene_path: String
@export var levels: Array[Dictionary] = []
@export var tags: Array[StringName] = []

func as_dictionary() -> Dictionary:
	var data := {"id": str(id), "display_name": display_name, "category": str(category), "behavior_id": str(behavior_id), "levels": levels.duplicate(true)}
	if not scene_path.is_empty():
		data["scene_path"] = scene_path
	if not tags.is_empty():
		var tag_values: Array = []
		for tag in tags:
			tag_values.append(str(tag))
		data["tags"] = tag_values
	return data
