class_name InventorySystem
extends RefCounted

## Estado de build por partida. Las definiciones permanecen en DataCatalog.
## Cada operación valida una copia completa antes de confirmar un solo cambio.

signal inventory_changed(run_id: String, revision: int, snapshot: Dictionary)

const MAX_WEAPONS := 5
const MAX_PASSIVES := 5
const STARTER_WEAPON := &"shotgun"

var _catalog: RefCounted
var _state: Dictionary = {"run_id": "", "revision": 0, "weapons": [], "passives": []}

func _init(catalog: RefCounted) -> void:
	_catalog = catalog

func reset(run_id: String) -> Dictionary:
	if run_id.is_empty():
		return _failure(&"INVALID_ARGUMENT", "run_id no puede estar vacío.")
	var candidate := {"run_id": run_id, "revision": _state["revision"], "weapons": [{"item_id": STARTER_WEAPON, "level": 1}], "passives": []}
	var validation := _validate_state(candidate)
	if not validation["ok"]:
		return validation
	return _commit(candidate)

func try_add(item_id: StringName) -> Dictionary:
	if not _active():
		return _failure(&"INVALID_STATE", "No hay partida activa.")
	if str(item_id).is_empty():
		return _failure(&"INVALID_ARGUMENT", "item_id no puede estar vacío.")
	if _find_item(_state, item_id)["index"] >= 0:
		return _failure(&"ALREADY_OWNED", "El objeto ya está equipado.")
	var definition := _definition(item_id)
	if definition.is_empty():
		return _failure(&"UNKNOWN_ID", "El objeto no existe en el catálogo.")
	var candidate: Dictionary = snapshot()
	var group: String = definition["group"]
	candidate[group].append({"item_id": item_id, "level": 1})
	var validation := _validate_state(candidate)
	if not validation["ok"]:
		return validation
	return _commit(candidate)

func try_upgrade(item_id: StringName) -> Dictionary:
	if not _active():
		return _failure(&"INVALID_STATE", "No hay partida activa.")
	if str(item_id).is_empty():
		return _failure(&"INVALID_ARGUMENT", "item_id no puede estar vacío.")
	var location := _find_item(_state, item_id)
	if location["index"] < 0:
		return _failure(&"UNKNOWN_ID", "El objeto no está equipado.")
	var definition := _definition(item_id)
	if definition.is_empty():
		return _failure(&"INVALID_STATE", "La definición equipada ya no existe.")
	var current_level: int = _state[location["group"]][location["index"]]["level"]
	if current_level >= definition["data"]["levels"].size():
		return _failure(&"MAX_LEVEL", "El objeto alcanzó su nivel máximo.")
	var candidate: Dictionary = snapshot()
	candidate[location["group"]][location["index"]]["level"] = current_level + 1
	var validation := _validate_state(candidate)
	if not validation["ok"]:
		return validation
	return _commit(candidate)

func try_replace(old_id: StringName, new_id: StringName) -> Dictionary:
	if not _active():
		return _failure(&"INVALID_STATE", "No hay partida activa.")
	if str(old_id).is_empty() or str(new_id).is_empty():
		return _failure(&"INVALID_ARGUMENT", "Los IDs no pueden estar vacíos.")
	var location := _find_item(_state, old_id)
	if location["index"] < 0:
		return _failure(&"UNKNOWN_ID", "El objeto anterior no está equipado.")
	if _find_item(_state, new_id)["index"] >= 0:
		return _failure(&"ALREADY_OWNED", "El objeto nuevo ya está equipado.")
	var definition := _definition(new_id)
	if definition.is_empty():
		return _failure(&"UNKNOWN_ID", "El objeto nuevo no existe en el catálogo.")
	var candidate: Dictionary = snapshot()
	candidate[location["group"]].remove_at(location["index"])
	candidate[definition["group"]].append({"item_id": new_id, "level": 1})
	var validation := _validate_state(candidate)
	if not validation["ok"]:
		return validation
	return _commit(candidate)

func snapshot() -> Dictionary:
	return _state.duplicate(true)

func restore(previous: Dictionary) -> Dictionary:
	if not _active():
		return _failure(&"INVALID_STATE", "No hay partida activa.")
	if not previous.has("run_id") or previous["run_id"] != _state["run_id"]:
		return _failure(&"INVALID_ARGUMENT", "El snapshot pertenece a otra partida.")
	var candidate: Dictionary = previous.duplicate(true)
	var validation := _validate_state(candidate)
	if not validation["ok"]:
		return validation
	return _commit(candidate)

func _active() -> bool:
	return not str(_state["run_id"]).is_empty()

func _definition(item_id: StringName) -> Dictionary:
	var weapon: Variant = _catalog.call("get_weapon", item_id)
	if weapon is Dictionary:
		return {"group": "weapons", "data": weapon}
	var passive: Variant = _catalog.call("get_passive", item_id)
	if passive is Dictionary:
		return {"group": "passives", "data": passive}
	return {}

func _find_item(state: Dictionary, item_id: StringName) -> Dictionary:
	for group in ["weapons", "passives"]:
		for index in range(state[group].size()):
			if str(state[group][index]["item_id"]) == str(item_id):
				return {"group": group, "index": index}
	return {"group": "", "index": -1}

func _validate_state(candidate: Dictionary) -> Dictionary:
	if candidate.size() != 4 or not candidate.has_all(["run_id", "revision", "weapons", "passives"]):
		return _failure(&"INVALID_DATA", "El snapshot tiene un esquema incorrecto.")
	if candidate["run_id"] is not String or candidate["run_id"].is_empty():
		return _failure(&"INVALID_DATA", "run_id inválido.")
	if typeof(candidate["revision"]) != TYPE_INT or candidate["revision"] < 0:
		return _failure(&"INVALID_DATA", "revision inválida.")
	var seen: Dictionary = {}
	for group in ["weapons", "passives"]:
		if candidate[group] is not Array:
			return _failure(&"INVALID_DATA", "La lista " + group + " es inválida.")
		var limit: int = MAX_WEAPONS if group == "weapons" else MAX_PASSIVES
		if candidate[group].size() > limit:
			return _failure(&"CAPACITY_REACHED", "La lista " + group + " está llena.")
		for entry in candidate[group]:
			if entry is not Dictionary or entry.size() != 2 or not entry.has_all(["item_id", "level"]):
				return _failure(&"INVALID_DATA", "Entrada equipada inválida.")
			if (entry["item_id"] is not StringName and entry["item_id"] is not String) or str(entry["item_id"]).is_empty():
				return _failure(&"INVALID_DATA", "item_id equipado inválido.")
			var key := str(entry["item_id"])
			if seen.has(key):
				return _failure(&"ALREADY_OWNED", "ID equipado duplicado.")
			seen[key] = true
			var definition := _definition(StringName(key))
			if definition.is_empty():
				return _failure(&"UNKNOWN_ID", "ID equipado ausente del catálogo.")
			if definition["group"] != group:
				return _failure(&"INVALID_DATA", "La categoría no coincide con el catálogo.")
			var levels: Variant = definition["data"].get("levels", null)
			if levels is not Array or levels.is_empty():
				return _failure(&"INVALID_DATA", "La definición no tiene niveles válidos.")
			if typeof(entry["level"]) != TYPE_INT or entry["level"] < 1 or entry["level"] > levels.size():
				return _failure(&"INVALID_DATA", "Nivel equipado fuera de rango.")
	return _success(null)

func _commit(candidate: Dictionary) -> Dictionary:
	var next_state := {"run_id": candidate["run_id"], "revision": _state["revision"] + 1, "weapons": [], "passives": []}
	for group in ["weapons", "passives"]:
		for entry in candidate[group]:
			next_state[group].append({"item_id": StringName(str(entry["item_id"])), "level": entry["level"]})
	_state = next_state
	inventory_changed.emit(_state["run_id"], _state["revision"], snapshot())
	return _success(snapshot())

func _success(value: Variant) -> Dictionary:
	return {"ok": true, "code": &"OK", "message": "", "value": value}

func _failure(code: StringName, message: String) -> Dictionary:
	return {"ok": false, "code": code, "message": message, "value": null}
