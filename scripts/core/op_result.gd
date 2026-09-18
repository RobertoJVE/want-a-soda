class_name OpResult
extends RefCounted

## Resultado uniforme de una orden entre sistemas.
## Los getters devuelven copias y las operaciones fallidas no mutan estado.

var ok: bool
var code: StringName
var message: String
var value: Variant

func _init(
		is_ok: bool,
		result_code: StringName,
		result_message: String = "",
		result_value: Variant = null
	) -> void:
	ok = is_ok
	code = result_code
	message = result_message
	value = result_value

static func success(result_value: Variant = null, result_message: String = "") -> OpResult:
	return OpResult.new(true, &"OK", result_message, result_value)

static func failure(result_code: StringName, result_message: String) -> OpResult:
	return OpResult.new(false, result_code, result_message)
