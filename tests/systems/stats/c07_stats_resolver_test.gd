extends SceneTree

## Ejecutar: godot --headless --path . --script tests/systems/stats/c07_stats_resolver_test.gd

const DataCatalogScript = preload("res://scripts/data/data_catalog.gd")
const InventorySystemScript = preload("res://scripts/systems/inventory_system.gd")
const StatsResolverScript = preload("res://scripts/systems/stats_resolver.gd")
const FIXTURE_PATH := "res://docs/data_examples/catalog.fixture.json"
const BASE_STATS := {"max_hp": 100, "move_speed_px_s": 300.0, "armor_flat": 0, "pickup_radius_px": 95.0}

var _failures: Array = []
var _inventory_events := 0

func _init() -> void:
	_test_resolver()
	if _failures.is_empty():
		print("C07 StatsResolver: todas las comprobaciones pasaron.")
		quit(0)
	else:
		for failure in _failures:
			push_error("C07: " + failure)
		quit(1)

func _test_resolver() -> void:
	var catalog = _catalog_with_all_passive_kinds()
	_expect(catalog != null, "Carga fixture C03 ampliado para stats.")
	if catalog == null:
		return
	var inventory = InventorySystemScript.new(catalog)
	inventory.inventory_changed.connect(_on_inventory_changed)
	_expect(inventory.reset("stats-run")["ok"], "C04 crea snapshot inicial consumible.")
	for item_id in [&"taser", &"boots", &"vest", &"rancheras", &"scarf", &"raptor"]:
		_expect(inventory.try_add(item_id)["ok"], "Agrega " + str(item_id) + ".")
	for _index in range(2):
		_expect(inventory.try_upgrade(&"shotgun")["ok"], "Sube Escopeta.")
	_expect(inventory.try_upgrade(&"boots")["ok"], "Sube Botas.")
	for _index in range(2):
		_expect(inventory.try_upgrade(&"vest")["ok"], "Sube Chaleco.")
	_expect(inventory.try_upgrade(&"rancheras")["ok"], "Sube Rancheras.")
	_expect(inventory.try_upgrade(&"scarf")["ok"], "Sube Bufanda.")
	for _index in range(3):
		_expect(inventory.try_upgrade(&"raptor")["ok"], "Sube Raptor.")

	var snapshot: Dictionary = inventory.snapshot()
	var original_snapshot: Dictionary = snapshot.duplicate(true)
	var original_base: Dictionary = BASE_STATS.duplicate(true)
	var event_count := _inventory_events
	var result: Dictionary = StatsResolverScript.resolve(BASE_STATS, snapshot, catalog)
	_expect(result["ok"], "Resuelve snapshot válido.")
	if result["ok"]:
		var resolved: Dictionary = result["value"]
		var stats: Dictionary = resolved["stats"]
		_expect(resolved["run_id"] == "stats-run" and resolved["inventory_revision"] == snapshot["revision"], "Conserva identidad y revisión como metadatos.")
		_expect(stats["max_hp"] == 120 and stats["armor_flat"] == 3, "Suma Bufanda y Chaleco desde la base.")
		_expect(is_equal_approx(stats["move_speed_px_s"], 348.0) and is_equal_approx(stats["pickup_radius_px"], 133.0), "Aplica Botas y Raptor como porcentajes de la base.")
		_expect(is_equal_approx(stats["attack_speed_multiplier"], 1.2), "Rancheras produce multiplicador total de ataque.")
		_expect(resolved["weapons"].size() == 2 and resolved["weapons"][0]["item_id"] == &"shotgun" and resolved["weapons"][1]["item_id"] == &"taser", "Perfiles de armas se ordenan por ID.")
		var shotgun: Dictionary = resolved["weapons"][0]
		_expect(shotgun["level"] == 3 and shotgun["damage"] == 18 and is_equal_approx(shotgun["effective_cooldown_s"], 0.85 / 1.2), "Perfil usa la fila final de Escopeta L3 y cooldown derivado.")
	_expect(snapshot == original_snapshot and BASE_STATS == original_base and inventory.snapshot() == original_snapshot and _inventory_events == event_count, "Resolver no muta base, snapshot ni C04, ni emite señales.")

	var repeated: Dictionary = StatsResolverScript.resolve(BASE_STATS, snapshot, catalog)
	_expect(repeated == result, "Mismo input devuelve resultado determinista.")
	var reordered: Dictionary = snapshot.duplicate(true)
	reordered["weapons"].reverse()
	reordered["passives"].reverse()
	_expect(StatsResolverScript.resolve(BASE_STATS, reordered, catalog) == result, "El orden del inventario no altera stats ni perfiles.")
	_expect(not StatsResolverScript.resolve({"max_hp": 100}, snapshot, catalog)["ok"], "Rechaza base_stats incompleto.")
	var malformed: Dictionary = snapshot.duplicate(true)
	malformed.erase("revision")
	_expect(_code(StatsResolverScript.resolve(BASE_STATS, malformed, catalog), &"INVALID_DATA"), "Rechaza snapshot con esquema inválido.")
	var unknown: Dictionary = snapshot.duplicate(true)
	unknown["weapons"][0]["item_id"] = &"missing"
	_expect(_code(StatsResolverScript.resolve(BASE_STATS, unknown, catalog), &"UNKNOWN_ID"), "Rechaza ID ausente del catálogo.")
	var bad_level: Dictionary = snapshot.duplicate(true)
	bad_level["passives"][0]["level"] = 6
	_expect(_code(StatsResolverScript.resolve(BASE_STATS, bad_level, catalog), &"INVALID_DATA"), "Rechaza nivel fuera de rango.")
	var duplicate: Dictionary = snapshot.duplicate(true)
	duplicate["passives"][0]["item_id"] = duplicate["weapons"][0]["item_id"]
	_expect(_code(StatsResolverScript.resolve(BASE_STATS, duplicate, catalog), &"INVALID_DATA"), "Rechaza IDs duplicados.")

func _catalog_with_all_passive_kinds() -> Variant:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE_PATH))
	if parsed is not Dictionary:
		return null
	var data: Dictionary = parsed.duplicate(true)
	data["passives"].append(_passive("scarf", "max_health_flat", [10, 20, 30, 40, 50]))
	data["passives"].append(_passive("raptor", "pickup_radius_pct", [0.1, 0.2, 0.3, 0.4, 0.5]))
	var catalog = DataCatalogScript.new()
	return catalog if catalog.load_from_dict(data, FIXTURE_PATH)["ok"] else null

func _passive(item_id: String, effect_stat: String, values: Array) -> Dictionary:
	var levels: Array = []
	for index in range(values.size()):
		levels.append({"level": index + 1, "value": values[index]})
	return {"id": item_id, "display_name": item_id, "category": "passive", "effect_stat": effect_stat, "levels": levels}

func _on_inventory_changed(_run_id: String, _revision: int, _snapshot: Dictionary) -> void:
	_inventory_events += 1

func _code(result: Dictionary, code: StringName) -> bool:
	return not result["ok"] and result["code"] == code

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
