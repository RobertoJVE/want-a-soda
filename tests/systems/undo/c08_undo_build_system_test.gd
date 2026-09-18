extends SceneTree

## Ejecutar: godot --headless --path . --script tests/systems/undo/c08_undo_build_system_test.gd

const ActionHistoryStackScript = preload("res://scripts/algorithms/action_history_stack.gd")
const DataCatalogScript = preload("res://scripts/data/data_catalog.gd")
const InventorySystemScript = preload("res://scripts/systems/inventory_system.gd")
const UndoBuildSystemScript = preload("res://scripts/systems/undo_build_system.gd")
const FIXTURE_PATH := "res://docs/data_examples/catalog.fixture.json"
const BASE_STATS := {"max_hp": 100, "move_speed_px_s": 300.0, "armor_flat": 0, "pickup_radius_px": 95.0}

var _failures: Array = []
var _inventory_events := 0

func _init() -> void:
	_test_undo_build_system()
	if _failures.is_empty():
		print("C08 UndoBuildSystem: todas las comprobaciones pasaron.")
		quit(0)
	else:
		for failure in _failures:
			push_error("C08: " + failure)
		quit(1)

func _test_undo_build_system() -> void:
	var catalog = _catalog()
	_expect(catalog != null, "Carga el fixture de C03.")
	if catalog == null:
		return
	var inventory = InventorySystemScript.new(catalog)
	inventory.inventory_changed.connect(_on_inventory_changed)
	_expect(inventory.reset("undo-run")["ok"], "C04 inicializa la partida.")
	var history = ActionHistoryStackScript.new()
	var undo = UndoBuildSystemScript.new(inventory, catalog, BASE_STATS, history)
	var initial: Dictionary = inventory.snapshot()
	var initial_events := _inventory_events
	_expect(_rejected_unchanged(undo.undo(), &"EMPTY", inventory, initial, initial_events) and not undo.can_undo(), "Undo vacío no muta inventario ni señales.")
	_expect(_rejected_unchanged(undo.try_add(&"missing"), &"UNKNOWN_ID", inventory, initial, initial_events) and not undo.can_undo(), "Alta fallida no registra historial.")

	var upgrade: Dictionary = undo.try_upgrade(&"shotgun")
	_expect(upgrade["ok"] and undo.can_undo(), "Mejora válida registra snapshot previo en J05.")
	var after_upgrade: Dictionary = inventory.snapshot()
	_expect(after_upgrade["weapons"][0]["level"] == 2 and upgrade["value"]["resolved_stats"]["weapons"][0]["level"] == 2, "Wrapper entrega build y stats resueltos.")
	_expect(_inventory_events == initial_events + 1, "Mutación confirmada emite solo la señal C04.")

	var add_boots: Dictionary = undo.try_add(&"boots")
	_expect(add_boots["ok"], "Alta válida registra segundo snapshot previo.")
	var after_boots: Dictionary = inventory.snapshot()
	_expect(after_boots["passives"].size() == 1 and is_equal_approx(add_boots["value"]["resolved_stats"]["stats"]["move_speed_px_s"], 324.0), "C07 recalcula Botas después del cambio.")
	_expect(_inventory_events == initial_events + 2, "C08 no agrega señal paralela.")

	var undo_boots: Dictionary = undo.undo()
	_expect(undo_boots["ok"] and inventory.snapshot()["weapons"] == after_upgrade["weapons"] and inventory.snapshot()["passives"].is_empty(), "Primer Undo restaura LIFO y elimina Botas.")
	_expect(is_equal_approx(undo_boots["value"]["resolved_stats"]["stats"]["move_speed_px_s"], 300.0), "Undo recalcula stats sin pasivo.")
	_expect(_inventory_events == initial_events + 3 and undo.can_undo(), "Undo confirmado emite una señal C04 y conserva historial previo.")
	var undo_upgrade: Dictionary = undo.undo()
	_expect(undo_upgrade["ok"] and inventory.snapshot()["weapons"] == initial["weapons"] and inventory.snapshot()["passives"] == initial["passives"], "Segundo Undo restaura el snapshot inicial.")
	_expect(_inventory_events == initial_events + 4 and not undo.can_undo(), "Dos Undo consumen snapshots LIFO y emiten una señal cada uno.")

	var foreign: Dictionary = initial.duplicate(true)
	foreign["run_id"] = "other-run"
	history.push(foreign)
	var before_invalid_restore: Dictionary = inventory.snapshot()
	var events_before_invalid_restore := _inventory_events
	_expect(_rejected_unchanged(undo.undo(), &"INVALID_ARGUMENT", inventory, before_invalid_restore, events_before_invalid_restore) and undo.can_undo(), "Restore inválido deja el snapshot en J05 y no muta C04.")
	undo.clear_history()
	_expect(not undo.can_undo(), "clear_history usa la pila J05 inyectada.")

	var invalid_base_undo = UndoBuildSystemScript.new(inventory, catalog, {"max_hp": 100}, history)
	var before_invalid_base: Dictionary = inventory.snapshot()
	_expect(_rejected_unchanged(invalid_base_undo.try_upgrade(&"shotgun"), &"INVALID_ARGUMENT", inventory, before_invalid_base, _inventory_events), "Stats base inválidos bloquean la mutación antes de tocar C04.")
	_expect(undo.resolve_current()["ok"], "resolve_current expone cálculo C07 para el consumidor.")

func _catalog() -> Variant:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE_PATH))
	if parsed is not Dictionary:
		return null
	var catalog = DataCatalogScript.new()
	return catalog if catalog.load_from_dict(parsed, FIXTURE_PATH)["ok"] else null

func _on_inventory_changed(_run_id: String, _revision: int, _snapshot: Dictionary) -> void:
	_inventory_events += 1

func _rejected_unchanged(result: Dictionary, code: StringName, inventory: RefCounted, expected: Dictionary, event_count: int) -> bool:
	return not result["ok"] and result["code"] == code and inventory.call("snapshot") == expected and _inventory_events == event_count

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
