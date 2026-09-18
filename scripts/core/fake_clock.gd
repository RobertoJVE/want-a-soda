class_name FakeClock
extends RefCounted

## Reloj inyectable para pruebas de RunState.
## No avanza por sí mismo: quien controla la simulación decide cada delta.

var _elapsed_s: float = 0.0

func advance(delta_s: float) -> bool:
	if is_nan(delta_s) or is_inf(delta_s) or delta_s < 0.0:
		return false
	_elapsed_s += delta_s
	return true

func reset() -> void:
	_elapsed_s = 0.0

func get_elapsed_s() -> float:
	return _elapsed_s
