class_name DataCatalog
extends RefCounted

## Índices de definiciones validadas. El JSON solo se usa como entrada de prueba.
## Una carga fallida conserva íntegro el catálogo anterior.

const WeaponDefinitionScript = preload("res://scripts/data/weapon_definition.gd")
const PassiveDefinitionScript = preload("res://scripts/data/passive_definition.gd")
const EnemyDefinitionScript = preload("res://scripts/data/enemy_definition.gd")

var _weapons: Dictionary = {}
var _passives: Dictionary = {}
var _enemies: Dictionary = {}
var _items_sorted: Array = []

func load_and_validate() -> Dictionary:
	var data := {"weapons": [], "passives": [], "enemies": []}
	var scripts := {"weapons": WeaponDefinitionScript, "passives": PassiveDefinitionScript, "enemies": EnemyDefinitionScript}
	for group in ["weapons", "passives", "enemies"]:
		var folder := "res://data/" + group
		var directory := DirAccess.open(folder)
		if directory == null:
			return _io_failure(folder, "No existe la carpeta de Resources.")
		for file_name in directory.get_files():
			if not file_name.ends_with(".tres"):
				continue
			var path := folder + "/" + file_name
			var resource: Variant = ResourceLoader.load(path)
			if resource == null or not is_instance_of(resource, scripts[group]):
				return _io_failure(path, "No se pudo cargar la definición esperada.")
			var definition: Dictionary = resource.call("as_dictionary")
			if definition.has("scene_path") and not ResourceLoader.exists(definition["scene_path"]):
				return _failure(path, "scene_path", definition["scene_path"], "La escena no existe.")
			data[group].append(definition)
	return load_from_dict(data, "res://data/")

func load_from_dict(data: Dictionary, source_name: String) -> Dictionary:
	var errors: Array = []
	var next_weapons: Dictionary = {}
	var next_passives: Dictionary = {}
	var next_enemies: Dictionary = {}
	var seen_ids: Dictionary = {}
	if source_name.is_empty():
		return _failure("<sin fuente>", "source_name", source_name, "Debe indicar la fuente de los datos.")
	_check_keys(data, ["weapons", "passives", "enemies"], ["weapons", "passives"], source_name, "$", errors)
	for group in ["weapons", "passives", "enemies"]:
		if not data.has(group):
			continue
		var entries: Variant = data[group]
		if entries is not Array:
			_add_error(errors, source_name, group, entries, "Debe ser un Array.")
			continue
		for index in range(entries.size()):
			var path := "%s[%d]" % [group, index]
			var entry: Variant = entries[index]
			if entry is not Dictionary:
				_add_error(errors, source_name, path, entry, "Debe ser un Dictionary.")
				continue
			_validate_definition(entry, group, source_name, path, errors)
			if not _valid_id(entry.get("id", null)):
				continue
			var id := str(entry["id"])
			if seen_ids.has(id):
				_add_error(errors, source_name, path + ".id", id, "ID duplicado; ya aparece en " + seen_ids[id] + ".")
				continue
			seen_ids[id] = path
			match group:
				"weapons":
					next_weapons[id] = entry.duplicate(true)
				"passives":
					next_passives[id] = entry.duplicate(true)
				"enemies":
					next_enemies[id] = entry.duplicate(true)
	if seen_ids.is_empty():
		_add_error(errors, source_name, "$", data, "El catálogo no puede estar vacío.")
	if not errors.is_empty():
		return {"ok": false, "code": &"INVALID_DATA", "message": "%s: %s — %s" % [errors[0]["source"], errors[0]["path"], errors[0]["rule"]], "value": errors}
	var next_sorted: Array = []
	for id in next_weapons:
		next_sorted.append(id)
	for id in next_passives:
		next_sorted.append(id)
	next_sorted.sort()
	_weapons = next_weapons
	_passives = next_passives
	_enemies = next_enemies
	_items_sorted = next_sorted
	return {"ok": true, "code": &"OK", "message": "", "value": {"items": _items_sorted.size(), "enemies": _enemies.size()}}

func get_weapon(id: StringName) -> Variant:
	return _copy_or_null(_weapons, id)

func get_passive(id: StringName) -> Variant:
	return _copy_or_null(_passives, id)

func get_enemy(id: StringName) -> Variant:
	return _copy_or_null(_enemies, id)

func list_items_sorted() -> Array:
	var result: Array = []
	for id in _items_sorted:
		var definition: Dictionary = _weapons.get(id, _passives.get(id, {}))
		result.append(definition.duplicate(true))
	return result

func _copy_or_null(index: Dictionary, id: StringName) -> Variant:
	var key := str(id)
	if not index.has(key):
		return null
	return index[key].duplicate(true)

func _validate_definition(entry: Dictionary, group: String, source: String, path: String, errors: Array) -> void:
	var required: Array
	var allowed: Array
	match group:
		"weapons":
			required = ["id", "display_name", "category", "behavior_id", "levels"]
			allowed = required + ["scene_path", "tags"]
		"passives":
			required = ["id", "display_name", "category", "effect_stat", "levels"]
			allowed = required
		"enemies":
			required = ["id", "display_name", "kind", "max_health", "contact_damage", "move_speed_px_s", "contact_cooldown_s", "xp_reward", "scene_path", "behavior_id"]
			allowed = required
	_check_keys(entry, allowed, required, source, path, errors)
	if entry.has("id") and not _valid_id(entry["id"]):
		_add_error(errors, source, path + ".id", entry["id"], "ID ASCII snake_case obligatorio.")
	if entry.has("display_name") and (entry["display_name"] is not String or str(entry["display_name"]).length() < 1 or str(entry["display_name"]).length() > 80):
		_add_error(errors, source, path + ".display_name", entry["display_name"], "Nombre de 1 a 80 caracteres.")
	if group == "weapons":
		_check_enum(entry, "category", ["weapon"], source, path, errors)
		_check_enum(entry, "behavior_id", ["projectile", "chain", "melee", "area"], source, path, errors)
		if entry.has("scene_path"):
			_check_scene_path(entry["scene_path"], source, path + ".scene_path", errors)
		if entry.has("tags") and entry["tags"] is not Array:
			_add_error(errors, source, path + ".tags", entry["tags"], "Debe ser un Array.")
		elif entry.has("tags"):
			for tag in entry["tags"]:
				if not _valid_id(tag):
					_add_error(errors, source, path + ".tags", tag, "Cada etiqueta debe ser un ID ASCII snake_case.")
	elif group == "passives":
		_check_enum(entry, "category", ["passive"], source, path, errors)
		_check_enum(entry, "effect_stat", ["move_speed_pct", "armor_flat", "attack_speed_pct", "max_health_flat", "pickup_radius_pct"], source, path, errors)
	else:
		_check_enum(entry, "kind", ["basic", "medium", "miniboss", "final_boss"], source, path, errors)
		_check_enum(entry, "behavior_id", ["chase", "charge", "radial_boss"], source, path, errors)
		if entry.has("scene_path"):
			_check_scene_path(entry["scene_path"], source, path + ".scene_path", errors)
		for field in ["max_health", "contact_damage", "xp_reward"]:
			if entry.has(field) and (not _is_integer(entry[field]) or (field == "max_health" and entry[field] <= 0) or (field != "max_health" and entry[field] < 0)):
				_add_error(errors, source, path + "." + field, entry[field], "Entero fuera de rango.")
		if entry.has("kind") and entry.has("xp_reward") and _is_integer(entry["xp_reward"]):
			var rewards := {"basic": 1, "medium": 5, "miniboss": 20, "final_boss": 0}
			if rewards.has(str(entry["kind"])) and entry["xp_reward"] != rewards[str(entry["kind"])]:
				_add_error(errors, source, path + ".xp_reward", entry["xp_reward"], "XP incompatible con kind.")
		for field in ["move_speed_px_s", "contact_cooldown_s"]:
			if entry.has(field) and (not _is_number(entry[field]) or (field == "contact_cooldown_s" and entry[field] <= 0) or (field != "contact_cooldown_s" and entry[field] < 0)):
				_add_error(errors, source, path + "." + field, entry[field], "Número finito fuera de rango.")
	if group != "enemies":
		_validate_levels(entry, group, source, path, errors)

func _validate_levels(entry: Dictionary, group: String, source: String, path: String, errors: Array) -> void:
	if not entry.has("levels"):
		return
	var levels: Variant = entry["levels"]
	if levels is not Array or levels.is_empty() or levels.size() > 5:
		_add_error(errors, source, path + ".levels", levels, "Debe contener entre 1 y 5 niveles.")
		return
	for index in range(levels.size()):
		var level_path := "%s.levels[%d]" % [path, index]
		var row: Variant = levels[index]
		if row is not Dictionary:
			_add_error(errors, source, level_path, row, "Debe ser un Dictionary.")
			continue
		var required := ["level", "value"] if group == "passives" else ["level", "damage", "cooldown_s", "range_px", "projectile_speed_px_s", "max_targets"]
		_check_keys(row, required, required, source, level_path, errors)
		if row.has("level") and (not _is_integer(row["level"]) or row["level"] != index + 1):
			_add_error(errors, source, level_path + ".level", row["level"], "Los niveles deben ser contiguos desde 1.")
		if group == "passives":
			if row.has("value"):
				var value: Variant = row["value"]
				var stat := str(entry.get("effect_stat", ""))
				if not _is_number(value) or value < 0 or (stat.ends_with("_pct") and value > 2.0) or (not stat.ends_with("_pct") and not _is_integer(value)):
					_add_error(errors, source, level_path + ".value", value, "Efecto finito fuera de rango.")
		else:
			for field in ["damage", "cooldown_s", "range_px", "projectile_speed_px_s", "max_targets"]:
				if not row.has(field):
					continue
				var value: Variant = row[field]
				var valid := _is_number(value)
				if field == "damage" or field == "max_targets":
					valid = _is_integer(value)
				if valid:
					match field:
						"damage", "projectile_speed_px_s": valid = value >= 0
						"cooldown_s", "range_px": valid = value > 0
						"max_targets": valid = value >= 1 and value <= 8
				if not valid:
					_add_error(errors, source, level_path + "." + field, value, "Parámetro de arma fuera de rango.")

func _check_keys(entry: Dictionary, allowed: Array, required: Array, source: String, path: String, errors: Array) -> void:
	for key in required:
		if not entry.has(key):
			_add_error(errors, source, path + "." + key, null, "Campo obligatorio ausente.")
	for key in entry:
		if not allowed.has(key):
			_add_error(errors, source, path + "." + str(key), entry[key], "Campo desconocido.")

func _check_enum(entry: Dictionary, key: String, allowed: Array, source: String, path: String, errors: Array) -> void:
	if entry.has(key) and (not _is_text(entry[key]) or not allowed.has(str(entry[key]))):
		_add_error(errors, source, path + "." + key, entry[key], "Valor fuera del enum permitido.")

func _check_scene_path(value: Variant, source: String, path: String, errors: Array) -> void:
	if value is not String or not value.begins_with("res://") or not value.ends_with(".tscn"):
		_add_error(errors, source, path, value, "Debe ser una ruta res:// a una escena .tscn.")

func _valid_id(value: Variant) -> bool:
	if not _is_text(value):
		return false
	var text_id := str(value)
	if text_id.is_empty() or text_id.begins_with("_") or text_id.ends_with("_") or text_id.contains("__"):
		return false
	for character in text_id:
		if not ((character >= "a" and character <= "z") or (character >= "0" and character <= "9") or character == "_"):
			return false
	return text_id[0] >= "a" and text_id[0] <= "z"

func _is_text(value: Variant) -> bool:
	return value is String or value is StringName

func _is_number(value: Variant) -> bool:
	return (value is int or value is float) and not is_nan(float(value)) and not is_inf(float(value))

func _is_integer(value: Variant) -> bool:
	return _is_number(value) and floor(float(value)) == float(value)

func _add_error(errors: Array, source: String, path: String, value: Variant, rule: String) -> void:
	errors.append({"source": source, "path": path, "value": value, "rule": rule})

func _failure(source: String, path: String, value: Variant, rule: String) -> Dictionary:
	var error := {"source": source, "path": path, "value": value, "rule": rule}
	return {"ok": false, "code": &"INVALID_DATA", "message": "%s: %s — %s" % [source, path, rule], "value": [error]}

func _io_failure(source: String, rule: String) -> Dictionary:
	var error := {"source": source, "path": "$", "value": null, "rule": rule}
	return {"ok": false, "code": &"IO_ERROR", "message": "%s: %s" % [source, rule], "value": [error]}
