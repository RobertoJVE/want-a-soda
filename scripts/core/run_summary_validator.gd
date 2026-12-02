class_name RunSummaryValidator
extends RefCounted

## Validación estructural de RunSummary v1, sin depender de ProfileStore/C03.
## El catálogo validará después los IDs y max_level concretos de cada objeto.

const REQUIRED_FIELDS := ["run_id", "seed", "balance_version", "result", "duration_s", "player_level", "kills", "build"]
const OPTIONAL_FIELDS := ["damage_by_weapon"]

static func validate(summary: Dictionary, context: Dictionary) -> OpResult:
	for field in REQUIRED_FIELDS:
		if not summary.has(field):
			return _invalid("Falta el campo obligatorio %s." % field)
	for field in summary:
		if not REQUIRED_FIELDS.has(field) and not OPTIONAL_FIELDS.has(field):
			return _invalid("Campo de resumen desconocido: %s." % str(field))
	if typeof(summary["run_id"]) != TYPE_STRING or summary["run_id"] != context["run_id"]:
		return _invalid("run_id debe identificar la partida terminal activa.")
	if typeof(summary["seed"]) != TYPE_INT or summary["seed"] != context["seed"]:
		return _invalid("seed debe coincidir con la partida activa.")
	if typeof(summary["balance_version"]) != TYPE_STRING or summary["balance_version"].is_empty() or summary["balance_version"] != context["balance_version"]:
		return _invalid("balance_version debe coincidir con la partida activa.")
	if typeof(summary["result"]) != TYPE_STRING and typeof(summary["result"]) != TYPE_STRING_NAME:
		return _invalid("result debe ser victory o defeat.")
	if summary["result"] != context["result"]:
		return _invalid("result debe coincidir con el terminal activo.")
	var duration: Variant = summary["duration_s"]
	if typeof(duration) != TYPE_FLOAT and typeof(duration) != TYPE_INT:
		return _invalid("duration_s debe ser numérico.")
	if is_nan(float(duration)) or is_inf(float(duration)) or float(duration) < 0.0 or not is_equal_approx(float(duration), float(context["duration_s"])):
		return _invalid("duration_s debe ser finito, no negativo y coincidir con el tiempo activo.")
	if typeof(summary["player_level"]) != TYPE_INT or summary["player_level"] < 1 or summary["player_level"] > 20:
		return _invalid("player_level debe ser entero entre 1 y 20.")
	if typeof(summary["kills"]) != TYPE_INT or summary["kills"] < 0:
		return _invalid("kills debe ser entero no negativo.")
	var build_result := _validate_build(summary["build"])
	if not build_result.ok:
		return build_result
	if summary.has("damage_by_weapon"):
		var damage: Variant = summary["damage_by_weapon"]
		if typeof(damage) != TYPE_DICTIONARY:
			return _invalid("damage_by_weapon debe ser Dictionary[String, int].")
		for weapon_id in damage:
			if typeof(weapon_id) != TYPE_STRING or not _is_catalog_id(weapon_id) or typeof(damage[weapon_id]) != TYPE_INT or damage[weapon_id] < 0:
				return _invalid("damage_by_weapon contiene una clave o daño inválido.")
	return OpResult.success()

static func _validate_build(build: Variant) -> OpResult:
	if typeof(build) != TYPE_DICTIONARY or build.size() != 2 or not build.has("weapons") or not build.has("passives"):
		return _invalid("build debe contener solo weapons y passives.")
	var seen_ids: Dictionary = {}
	for category in ["weapons", "passives"]:
		var items: Variant = build[category]
		if typeof(items) != TYPE_ARRAY or items.size() > 5:
			return _invalid("build.%s debe ser Array con hasta cinco objetos." % category)
		for item in items:
			if typeof(item) != TYPE_DICTIONARY or item.size() != 2 or not item.has("item_id") or not item.has("level"):
				return _invalid("Cada EquippedItem requiere solo item_id y level.")
			if not _is_catalog_id(item["item_id"]) or typeof(item["level"]) != TYPE_INT or item["level"] < 1 or item["level"] > 5:
				return _invalid("EquippedItem requiere ID snake_case y nivel entero 1..5.")
			var item_id := str(item["item_id"])
			if seen_ids.has(item_id):
				return _invalid("Un item_id no puede repetirse entre armas y pasivos.")
			seen_ids[item_id] = true
	return OpResult.success()

static func _is_catalog_id(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING and typeof(value) != TYPE_STRING_NAME:
		return false
	var pattern := RegEx.new()
	pattern.compile("^[a-z][a-z0-9]*(?:_[a-z0-9]+)*$")
	return pattern.search(str(value)) != null

static func _invalid(message: String) -> OpResult:
	return OpResult.failure(&"INVALID_ARGUMENT", message)
