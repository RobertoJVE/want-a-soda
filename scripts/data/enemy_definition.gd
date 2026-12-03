class_name EnemyDefinition
extends Resource

@export var id: StringName
@export var display_name: String
@export var kind: StringName
@export var max_health: int
@export var contact_damage: int
@export var move_speed_px_s: float
@export var contact_cooldown_s: float
@export var xp_reward: int
@export_file("*.tscn") var scene_path: String
@export var behavior_id: StringName

func as_dictionary() -> Dictionary:
	return {"id": str(id), "display_name": display_name, "kind": str(kind), "max_health": max_health, "contact_damage": contact_damage, "move_speed_px_s": move_speed_px_s, "contact_cooldown_s": contact_cooldown_s, "xp_reward": xp_reward, "scene_path": scene_path, "behavior_id": str(behavior_id)}
