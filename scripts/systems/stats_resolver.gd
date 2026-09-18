class_name StatsResolver
extends RefCounted

## Proyección pura del inventario hacia stats de jugador y perfiles de armas.
## No guarda estado, no emite señales y no modifica el snapshot ni el catálogo.

const REQUIRED_BASE_STATS := ["max_hp", "move_speed_px_s", "armor_flat", "pickup_radius_px"]
const SNAPSHOT_KEYS := ["run_id", "revision", "weapons", "passives"]
const MAX_WEAPONS := 5
const MAX_PASSIVES := 5

static func resolve(base_stats: Dictionary, inventory_snapshot: Dictionary, catalog: RefCounted) -> Dictionary:
	var base_validation := _validate_base_stats(base_stats)
	if not base_validation["ok"]:
		return base_validation
	var snapshot_validation := _validate_snapshot_shape(inventory_snapshot)
	if not snapshot_validation["ok"]:
		return snapshot_validation
	if catalog == null or not catalog.has_method("get_weapon") or not catalog.has_method("get_passive"):
		return _failure(&"INVALID_ARGUMENT", "catalog debe exponer get_weapon y get_passive.")

	var totals := {"move_speed_pct": 0.0, "armor_flat": 0, "attack_speed_pct": 0.0, "max_health_flat": 0, "pickup_radius_pct": 0.0}
	var seen: Dictionary = {}
	var weapons: Array = []
	for group in ["weapons", "passives"]:
		var limit: int = MAX_WEAPONS if group == "weapons" else MAX_PASSIVES
		if inventory_snapshot[group].size() > limit:
			return _failure(&"INVALID_DATA", "El snapshot excede el límite de " + group + ".")
		for entry in inventory_snapshot[group]:
			var entry_validation := _validate_entry(entry)
			if not entry_validation["ok"]:
				return entry_validation
			var item_id := StringName(str(entry["item_id"]))
			var id_key := str(item_id)
			if seen.has(id_key):
				return _failure(&"INVALID_DATA", "El snapshot repite un item_id.")
			seen[id_key] = true
			var getter_name := "get_weapon" if group == "weapons" else "get_passive"
			var definition: Variant = catalog.call(getter_name, item_id)
			if definition is not Dictionary:
				return _failure(&"UNKNOWN_ID", "El item_id no existe en el catálogo.")
			var definition_validation := _validate_definition(definition, group, entry["level"])
			if not definition_validation["ok"]:
				return definition_validation
			var level_row: Dictionary = definition["levels"][entry["level"] - 1]
			if group == "passives":
				totals[definition["effect_stat"]] += level_row["value"]
			else:
				weapons.append(_weapon_profile(definition, level_row, item_id, entry["level"]))

	weapons.sort_custom(_weapon_id_less)
	var stats := {
		"max_hp": base_stats["max_hp"] + totals["max_health_flat"],
		"move_speed_px_s": float(base_stats["move_speed_px_s"]) * (1.0 + totals["move_speed_pct"]),
		"armor_flat": base_stats["armor_flat"] + totals["armor_flat"],
		"pickup_radius_px": float(base_stats["pickup_radius_px"]) * (1.0 + totals["pickup_radius_pct"]),
		"attack_speed_multiplier": 1.0 + totals["attack_speed_pct"]
	}
	for profile in weapons:
		profile["effective_cooldown_s"] = profile["cooldown_s"] / stats["attack_speed_multiplier"]
	return _success({"run_id": inventory_snapshot["run_id"], "inventory_revision": inventory_snapshot["revision"], "stats": stats, "weapons": weapons})

static func _validate_base_stats(base_stats: Dictionary) -> Dictionary:
	if not base_stats.has_all(REQUIRED_BASE_STATS):
		return _failure(&"INVALID_ARGUMENT", "base_stats no tiene todos los campos requeridos.")
	if not _positive_integer(base_stats["max_hp"]) or not _non_negative_number(base_stats["move_speed_px_s"]) or not _non_negative_integer(base_stats["armor_flat"]) or not _non_negative_number(base_stats["pickup_radius_px"]):
		return _failure(&"INVALID_ARGUMENT", "base_stats contiene un valor fuera de rango.")
	return _success(null)

static func _validate_snapshot_shape(snapshot: Dictionary) -> Dictionary:
	if snapshot.size() != SNAPSHOT_KEYS.size() or not snapshot.has_all(SNAPSHOT_KEYS):
		return _failure(&"INVALID_DATA", "inventory_snapshot tiene un esquema incorrecto.")
	if snapshot["run_id"] is not String or snapshot["run_id"].is_empty() or not _non_negative_integer(snapshot["revision"]):
		return _failure(&"INVALID_DATA", "run_id o revision inválidos.")
	if snapshot["weapons"] is not Array or snapshot["passives"] is not Array:
		return _failure(&"INVALID_DATA", "Las listas de inventario son inválidas.")
	return _success(null)

static func _validate_entry(entry: Variant) -> Dictionary:
	if entry is not Dictionary or entry.size() != 2 or not entry.has_all(["item_id", "level"]):
		return _failure(&"INVALID_DATA", "Entrada equipada inválida.")
	if (entry["item_id"] is not StringName and entry["item_id"] is not String) or str(entry["item_id"]).is_empty() or not _positive_integer(entry["level"]):
		return _failure(&"INVALID_DATA", "item_id o nivel equipado inválido.")
	return _success(null)

static func _validate_definition(definition: Dictionary, group: String, level: int) -> Dictionary:
	var expected_category := "weapon" if group == "weapons" else "passive"
	if str(definition.get("category", "")) != expected_category or definition.get("levels", null) is not Array or level > definition["levels"].size():
		return _failure(&"INVALID_DATA", "La definición no coincide con el inventario.")
	var level_row: Variant = definition["levels"][level - 1]
	if level_row is not Dictionary or level_row.get("level", null) != level:
		return _failure(&"INVALID_DATA", "La fila de nivel no es válida.")
	if group == "passives":
		if not ["move_speed_pct", "armor_flat", "attack_speed_pct", "max_health_flat", "pickup_radius_pct"].has(str(definition.get("effect_stat", ""))) or not _non_negative_number(level_row.get("value", null)):
			return _failure(&"INVALID_DATA", "El pasivo no tiene un efecto válido.")
	else:
		for field in ["damage", "cooldown_s", "range_px", "projectile_speed_px_s", "max_targets"]:
			if not level_row.has(field):
				return _failure(&"INVALID_DATA", "El arma no tiene todos sus parámetros.")
		if not _non_negative_integer(level_row["damage"]) or not _positive_number(level_row["cooldown_s"]) or not _positive_number(level_row["range_px"]) or not _non_negative_number(level_row["projectile_speed_px_s"]) or not _positive_integer(level_row["max_targets"]):
			return _failure(&"INVALID_DATA", "El arma tiene un parámetro inválido.")
	return _success(null)

static func _weapon_profile(definition: Dictionary, level_row: Dictionary, item_id: StringName, level: int) -> Dictionary:
	return {"item_id": item_id, "level": level, "behavior_id": StringName(str(definition.get("behavior_id", ""))), "damage": level_row["damage"], "cooldown_s": float(level_row["cooldown_s"]), "effective_cooldown_s": 0.0, "range_px": float(level_row["range_px"]), "projectile_speed_px_s": float(level_row["projectile_speed_px_s"]), "max_targets": level_row["max_targets"]}

static func _weapon_id_less(left: Dictionary, right: Dictionary) -> bool:
	return str(left["item_id"]) < str(right["item_id"])

static func _non_negative_number(value: Variant) -> bool:
	return (value is int or value is float) and not is_nan(float(value)) and not is_inf(float(value)) and value >= 0

static func _positive_number(value: Variant) -> bool:
	return _non_negative_number(value) and value > 0

static func _non_negative_integer(value: Variant) -> bool:
	return _non_negative_number(value) and floor(float(value)) == float(value)

static func _positive_integer(value: Variant) -> bool:
	return _non_negative_integer(value) and value > 0

static func _success(value: Variant) -> Dictionary:
	return {"ok": true, "code": &"OK", "message": "", "value": value}

static func _failure(code: StringName, message: String) -> Dictionary:
	return {"ok": false, "code": code, "message": message, "value": null}
