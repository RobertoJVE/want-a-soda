extends SceneTree

## Ejecutar: godot --headless --path . --script tests/systems/inventory/c04_inventory_test.gd

const InventorySystemScript = preload("res://scripts/systems/inventory_system.gd")
const DataCatalogScript = preload("res://scripts/data/data_catalog.gd")
const FIXTURE_PATH := "res://docs/data_examples/catalog.fixture.json"

class FakeCatalog:
	extends RefCounted
	var weapons: Dictionary = {}
	var passives: Dictionary = {}

	func _init() -> void:
		weapons["shotgun"] = _definition("shotgun", "weapon")
		for index in range(1, 6):
			var weapon_id := "weapon_%d" % index
			weapons[weapon_id] = _definition(weapon_id, "weapon")
		for index in range(6):
			var passive_id := "passive_%d" % index
			passives[passive_id] = _definition(passive_id, "passive")

	func get_weapon(item_id: StringName) -> Variant:
		var entry: Variant = weapons.get(str(item_id), null)
		return entry.duplicate(true) if entry is Dictionary else null

	func get_passive(item_id: StringName) -> Variant:
		var entry: Variant = passives.get(str(item_id), null)
		return entry.duplicate(true) if entry is Dictionary else null

	func _definition(item_id: String, category: String) -> Dictionary:
		return {"id": item_id, "category": category, "levels": [{"level": 1}, {"level": 2}]}

var _failures: Array = []
var _events: Array = []

func _init() -> void:
	_test_inventory()
	_test_real_catalog_contract()
	if _failures.is_empty():
		print("C04 InventorySystem: todas las comprobaciones pasaron.")
		quit(0)
	else:
		for failure in _failures:
			push_error("C04: " + failure)
		quit(1)

func _test_inventory() -> void:
	var fake_catalog := FakeCatalog.new()
	var inventory = InventorySystemScript.new(fake_catalog)
	inventory.inventory_changed.connect(_on_inventory_changed)
	var empty: Dictionary = inventory.snapshot()
	_expect(_code(inventory.try_add(&"weapon_1"), &"INVALID_STATE") and inventory.snapshot() == empty, "No permite agregar antes de reset.")
	_expect(_code(inventory.reset(""), &"INVALID_ARGUMENT") and inventory.snapshot() == empty and _events.is_empty(), "Reset exige run_id y no muta al fallar.")
	_expect(inventory.reset("run-a")["ok"], "Reset crea partida.")
	_expect(_events.size() == 1 and _events[0]["revision"] == 1, "Reset publica exactamente un evento.")
	var initial: Dictionary = inventory.snapshot()
	_expect(initial["run_id"] == "run-a" and initial["weapons"] == [{"item_id": &"shotgun", "level": 1}] and initial["passives"].is_empty(), "Empieza con Escopeta L1.")
	_expect(_rejected_unchanged(inventory, inventory.try_add(&"shotgun"), &"ALREADY_OWNED", initial, 1), "Rechaza duplicado sin mutación ni señal.")
	_expect(_rejected_unchanged(inventory, inventory.try_add(&"missing"), &"UNKNOWN_ID", initial, 1), "Rechaza ID desconocido sin mutación.")
	_expect(inventory.try_add(&"passive_0")["ok"], "Permite primer pasivo independiente de armas.")
	_expect(inventory.try_upgrade(&"shotgun")["ok"] and inventory.snapshot()["weapons"][0]["level"] == 2, "Upgrade modifica el slot existente.")
	_expect(_events.size() == 3 and inventory.snapshot()["revision"] == 3, "Agregar y mejorar publican una revisión cada uno.")
	var before_max: Dictionary = inventory.snapshot()
	var count_before_max := _events.size()
	_expect(_rejected_unchanged(inventory, inventory.try_upgrade(&"shotgun"), &"MAX_LEVEL", before_max, count_before_max), "Nivel máximo rechaza sin mutación.")
	_expect(_rejected_unchanged(inventory, inventory.try_upgrade(&"weapon_5"), &"UNKNOWN_ID", before_max, count_before_max), "No mejora un objeto no equipado.")
	for index in range(1, 5):
		_expect(inventory.try_add(StringName("weapon_%d" % index))["ok"], "Agrega arma %d." % index)
	for index in range(1, 5):
		_expect(inventory.try_add(StringName("passive_%d" % index))["ok"], "Agrega pasivo %d." % index)
	var full: Dictionary = inventory.snapshot()
	var full_events := _events.size()
	_expect(full["weapons"].size() == InventorySystemScript.MAX_WEAPONS and full["passives"].size() == InventorySystemScript.MAX_PASSIVES, "Inventario alcanza 5+5.")
	_expect(full_events == 11 and full["revision"] == 11, "Cada alta válida confirmó un evento y una revisión.")
	_expect(_rejected_unchanged(inventory, inventory.try_add(&"weapon_5"), &"CAPACITY_REACHED", full, full_events), "Sexta arma rechazada atómicamente.")
	_expect(_rejected_unchanged(inventory, inventory.try_add(&"passive_5"), &"CAPACITY_REACHED", full, full_events), "Sexto pasivo rechazado atómicamente.")
	_expect(_rejected_unchanged(inventory, inventory.try_replace(&"passive_0", &"weapon_5"), &"CAPACITY_REACHED", full, full_events), "Reemplazo cruzado inválido conserva pasivo y build.")
	_expect(_rejected_unchanged(inventory, inventory.try_replace(&"weapon_1", &"missing"), &"UNKNOWN_ID", full, full_events), "Reemplazo con ID desconocido conserva build.")
	_expect(_rejected_unchanged(inventory, inventory.try_replace(&"weapon_1", &"shotgun"), &"ALREADY_OWNED", full, full_events), "Reemplazo duplicado conserva build.")
	_expect(inventory.try_replace(&"weapon_1", &"weapon_5")["ok"], "Reemplazo válido confirma una transacción.")
	var replaced: Dictionary = inventory.snapshot()
	_expect(_events.size() == full_events + 1 and replaced["revision"] == full["revision"] + 1, "Reemplazo emite una sola señal y revisión.")
	_expect(_contains(replaced["weapons"], &"weapon_5", 1) and not _contains(replaced["weapons"], &"weapon_1", 1), "Reemplazo instala nuevo ID en L1.")
	var exposed: Dictionary = inventory.snapshot()
	exposed["weapons"][0]["level"] = 99
	exposed["passives"].clear()
	_expect(inventory.snapshot() == replaced, "Snapshot es copia profunda aislada.")
	_events.back()["state"]["weapons"][0]["level"] = 99
	_expect(inventory.snapshot() == replaced, "Payload de señal tampoco comparte estado interno.")
	var bad_duplicate: Dictionary = replaced.duplicate(true)
	bad_duplicate["passives"][0]["item_id"] = &"shotgun"
	_expect(_rejected_unchanged(inventory, inventory.restore(bad_duplicate), &"ALREADY_OWNED", replaced, full_events + 1), "Restore rechaza IDs duplicados sin mutación.")
	var bad_category: Dictionary = replaced.duplicate(true)
	bad_category["passives"][0]["item_id"] = &"weapon_1"
	_expect(_rejected_unchanged(inventory, inventory.restore(bad_category), &"INVALID_DATA", replaced, full_events + 1), "Restore rechaza categoría incorrecta.")
	var bad_level: Dictionary = replaced.duplicate(true)
	bad_level["weapons"][0]["level"] = 3
	_expect(_rejected_unchanged(inventory, inventory.restore(bad_level), &"INVALID_DATA", replaced, full_events + 1), "Restore rechaza nivel fuera del catálogo.")
	var other_run: Dictionary = replaced.duplicate(true)
	other_run["run_id"] = "run-b"
	_expect(_rejected_unchanged(inventory, inventory.restore(other_run), &"INVALID_ARGUMENT", replaced, full_events + 1), "Restore rechaza snapshot de otra partida.")
	_expect(inventory.restore(full)["ok"], "Restore recupera build anterior.")
	var restored: Dictionary = inventory.snapshot()
	_expect(restored["weapons"] == full["weapons"] and restored["passives"] == full["passives"], "Restore recupera ambas listas.")
	_expect(restored["revision"] == replaced["revision"] + 1 and _events.size() == full_events + 2, "Restore crea revisión nueva y una señal.")
	_expect(inventory.reset("run-b")["ok"], "Reset inicia una partida distinta.")
	var new_run: Dictionary = inventory.snapshot()
	_expect(new_run["weapons"].size() == 1 and new_run["passives"].is_empty() and new_run["revision"] > restored["revision"], "Reset borra el build anterior y avanza revisión.")
	_expect(_rejected_unchanged(inventory, inventory.restore(full), &"INVALID_ARGUMENT", new_run, _events.size()), "No restaura build de run anterior.")
	var current_events := _events.size()
	fake_catalog.weapons.erase("shotgun")
	_expect(_rejected_unchanged(inventory, inventory.reset("run-c"), &"UNKNOWN_ID", new_run, current_events), "Reset fallido por catálogo incompleto conserva partida.")

func _test_real_catalog_contract() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE_PATH))
	_expect(parsed is Dictionary, "Fixture C03 disponible.")
	if parsed is not Dictionary:
		return
	var catalog = DataCatalogScript.new()
	var load_result: Dictionary = catalog.load_from_dict(parsed, FIXTURE_PATH)
	_expect(load_result["ok"], "Catálogo C03 carga para C04.")
	if not load_result["ok"]:
		return
	var inventory = InventorySystemScript.new(catalog)
	_expect(inventory.reset("catalog-run")["ok"], "Reset usa get_weapon público de C03.")
	_expect(inventory.try_add(&"boots")["ok"], "Pasivo usa get_passive público de C03.")
	_expect(inventory.try_upgrade(&"shotgun")["ok"], "Niveles se consultan por API pública de C03.")

func _on_inventory_changed(run_id: String, revision: int, state: Dictionary) -> void:
	_events.append({"run_id": run_id, "revision": revision, "state": state})

func _rejected_unchanged(inventory: RefCounted, result: Dictionary, code: StringName, expected: Dictionary, event_count: int) -> bool:
	return _code(result, code) and inventory.call("snapshot") == expected and _events.size() == event_count

func _code(result: Dictionary, code: StringName) -> bool:
	return not result["ok"] and result["code"] == code

func _contains(entries: Array, item_id: StringName, level: int) -> bool:
	for entry in entries:
		if entry["item_id"] == item_id and entry["level"] == level:
			return true
	return false

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
