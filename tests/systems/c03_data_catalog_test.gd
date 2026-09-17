class_name C03DataCatalogTest
extends RefCounted

const DataCatalogScript = preload("res://scripts/data/data_catalog.gd")
const FIXTURE_PATH := "res://docs/data_examples/catalog.fixture.json"

static func run_all() -> Array:
	var failures: Array = []
	var catalog = DataCatalogScript.new()
	_expect(not catalog.load_from_dict({"weapons": [], "passives": []}, "empty")["ok"], "Rechaza catálogo vacío.", failures)
	var single := {"weapons": [_weapon()], "passives": []}
	_expect(catalog.load_from_dict(single, "single")["ok"], "Acepta un registro válido.", failures)
	_expect(catalog.get_weapon(&"shotgun") != null, "Consulta un ID presente.", failures)
	_expect(catalog.get_weapon(&"missing") == null, "ID ausente no crea definición.", failures)
	single["weapons"][0]["display_name"] = "Mutado"
	_expect(catalog.get_weapon(&"shotgun")["display_name"] == "Escopeta", "La entrada externa no cambia el catálogo.", failures)
	var view: Dictionary = catalog.get_weapon(&"shotgun")
	view["display_name"] = "Mutado"
	_expect(catalog.get_weapon(&"shotgun")["display_name"] == "Escopeta", "La consulta entrega copia.", failures)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE_PATH))
	_expect(parsed is Dictionary, "Fixture JSON parseable.", failures)
	if parsed is Dictionary:
		var result: Dictionary = catalog.load_from_dict(parsed, FIXTURE_PATH)
		_expect(result["ok"], "Carga tres armas, tres pasivos y cuatro enemigos.", failures)
		if result["ok"]:
			_expect(result["value"]["items"] == 6 and result["value"]["enemies"] == 4, "Índices tienen seis equipables y cuatro enemigos.", failures)
			_expect(catalog.get_passive(&"boots") != null and catalog.get_enemy(&"boss_cio") != null, "Getters consultan ambos índices.", failures)
			var sorted_items: Array = catalog.list_items_sorted()
			_expect(sorted_items.size() == 6 and sorted_items[0]["id"] == "boots" and sorted_items[5]["id"] == "vest", "Lista de equipables ordenada por ID.", failures)
			var duplicate: Dictionary = parsed.duplicate(true)
			duplicate["passives"][0]["id"] = "shotgun"
			_expect_failure(catalog, duplicate, "duplicate", "passives[0].id", failures)
			var bad_category: Dictionary = parsed.duplicate(true)
			bad_category["weapons"][0]["category"] = "passive"
			_expect_failure(catalog, bad_category, "category", "weapons[0].category", failures)
			var bad_cooldown: Dictionary = parsed.duplicate(true)
			bad_cooldown["weapons"][0]["levels"][0]["cooldown_s"] = 0
			_expect_failure(catalog, bad_cooldown, "cooldown", "weapons[0].levels[0].cooldown_s", failures)
			var bad_number: Dictionary = parsed.duplicate(true)
			bad_number["weapons"][0]["levels"][0]["cooldown_s"] = NAN
			_expect_failure(catalog, bad_number, "nan", "weapons[0].levels[0].cooldown_s", failures)
			var bad_reference: Dictionary = parsed.duplicate(true)
			var bad_enemy: Dictionary = bad_reference["enemies"][0]
			bad_enemy.erase("scene_path")
			_expect_failure(catalog, bad_reference, "scene", "enemies[0].scene_path", failures)
			_expect(catalog.get_weapon(&"shotgun")["category"] == "weapon" and catalog.list_items_sorted().size() == 6, "Una carga fallida conserva índices anteriores.", failures)
	return failures

static func _weapon() -> Dictionary:
	return {"id": "shotgun", "display_name": "Escopeta", "category": "weapon", "behavior_id": "projectile", "levels": [{"level": 1, "damage": 15, "cooldown_s": 1.0, "range_px": 600, "projectile_speed_px_s": 400, "max_targets": 1}]}

static func _expect_failure(catalog: DataCatalog, data: Dictionary, source: String, path: String, failures: Array) -> void:
	var result: Dictionary = catalog.load_from_dict(data, source)
	_expect(not result["ok"] and result["code"] == &"INVALID_DATA", "Rechaza " + source + ".", failures)
	var found := false
	for error in result["value"]:
		if error["path"] == path and error["source"] == source and not str(error["rule"]).is_empty():
			found = true
	_expect(found, "Error de " + source + " incluye fuente, campo y regla.", failures)

static func _expect(condition: bool, message: String, failures: Array) -> void:
	if not condition:
		failures.append(message)
