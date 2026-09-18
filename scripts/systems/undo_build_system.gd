class_name UndoBuildSystem
extends RefCounted

## Orquesta C04, C07 y la pila J05 para el Undo académico del build.
## No mantiene otro inventario, catálogo o historial propio.

const StatsResolverScript = preload("res://scripts/systems/stats_resolver.gd")

var _inventory: RefCounted
var _catalog: RefCounted
var _base_stats: Dictionary
var _history: RefCounted

func _init(inventory: RefCounted, catalog: RefCounted, base_stats: Dictionary, history: RefCounted) -> void:
	_inventory = inventory
	_catalog = catalog
	_base_stats = base_stats.duplicate(true)
	_history = history

func try_add(item_id: StringName) -> Dictionary:
	return _apply_build_change("try_add", [item_id])

func try_upgrade(item_id: StringName) -> Dictionary:
	return _apply_build_change("try_upgrade", [item_id])

func try_replace(old_id: StringName, new_id: StringName) -> Dictionary:
	return _apply_build_change("try_replace", [old_id, new_id])

func undo() -> Dictionary:
	var dependencies := _validate_dependencies()
	if not dependencies["ok"]:
		return dependencies
	if _history.call("is_empty"):
		return _failure(&"EMPTY", "No hay snapshots para deshacer.")
	var previous: Dictionary = _history.call("peek").duplicate(true)
	var preflight := _resolve(previous)
	if not preflight["ok"]:
		return preflight
	var restored: Dictionary = _inventory.call("restore", previous)
	if not restored["ok"]:
		return restored
	var current: Dictionary = _inventory.call("snapshot")
	var resolved := _resolve(current)
	if not resolved["ok"]:
		return resolved
	_history.call("pop")
	return _success(_build_view(current, resolved["value"]))

func resolve_current() -> Dictionary:
	var dependencies := _validate_dependencies()
	if not dependencies["ok"]:
		return dependencies
	return _resolve(_inventory.call("snapshot"))

func can_undo() -> bool:
	return _history != null and _history.has_method("is_empty") and not _history.call("is_empty")

func clear_history() -> void:
	if _history != null and _history.has_method("clear"):
		_history.call("clear")

func _apply_build_change(method_name: String, arguments: Array) -> Dictionary:
	var dependencies := _validate_dependencies()
	if not dependencies["ok"]:
		return dependencies
	var previous: Dictionary = _inventory.call("snapshot")
	var preflight := _resolve(previous)
	if not preflight["ok"]:
		return preflight
	var mutation: Dictionary = _inventory.callv(method_name, arguments)
	if not mutation["ok"]:
		return mutation
	var current: Dictionary = _inventory.call("snapshot")
	var resolved := _resolve(current)
	if not resolved["ok"]:
		return _failure(&"INVALID_STATE", "El build cambió pero no pudo resolverse; revisar catálogo y stats base.")
	_history.call("push", previous)
	return _success(_build_view(current, resolved["value"]))

func _validate_dependencies() -> Dictionary:
	if _inventory == null or not _inventory.has_method("snapshot") or not _inventory.has_method("restore") or not _inventory.has_method("try_add") or not _inventory.has_method("try_upgrade") or not _inventory.has_method("try_replace"):
		return _failure(&"INVALID_ARGUMENT", "inventory no expone el contrato C04.")
	if _history == null or not _history.has_method("push") or not _history.has_method("pop") or not _history.has_method("peek") or not _history.has_method("is_empty") or not _history.has_method("clear"):
		return _failure(&"INVALID_ARGUMENT", "history no expone el contrato J05.")
	return _success(null)

func _resolve(snapshot: Dictionary) -> Dictionary:
	return StatsResolverScript.resolve(_base_stats, snapshot, _catalog)

func _build_view(snapshot: Dictionary, resolved_stats: Dictionary) -> Dictionary:
	return {"snapshot": snapshot.duplicate(true), "resolved_stats": resolved_stats.duplicate(true)}

func _success(value: Variant) -> Dictionary:
	return {"ok": true, "code": &"OK", "message": "", "value": value}

func _failure(code: StringName, message: String) -> Dictionary:
	return {"ok": false, "code": code, "message": message, "value": null}
