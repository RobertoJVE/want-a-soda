extends SceneTree

## Runner de C02 — Carlos Valencia
## Ejecuta únicamente las pruebas de RunState, GameManager y orden de callbacks.
## Salida: 0 si todas pasan; 1 si alguna falla.
## Uso: godot --headless --path . --script tests/systems/test_runner_c02.gd

const C02RunStateTestScript = preload("res://tests/systems/c02_run_state_test.gd")
const C02FrameOrderTestScript = preload("res://tests/systems/c02_frame_order_test.gd")

var _passed: int = 0
var _failed: int = 0

func _init() -> void:
	# La suite de callbacks necesita un árbol inicializado y frames reales.
	_run.call_deferred()

func _run() -> void:
	print("╔══════════════════════════════════════════════╗")
	print("║       RUNNER DE C02 — Carlos Valencia        ║")
	print("╚══════════════════════════════════════════════╝")
	print("")
	_run_run_state_suite()
	await _run_frame_order_suite()
	_report_final()

func _run_run_state_suite() -> void:
	print("🎮 C02 RunState y GameManager")
	var failures: Array = C02RunStateTestScript.run_all()
	if failures.is_empty():
		_assert("C02: ciclo, reinicio, terminales y CIO", true)
	else:
		for failure in failures:
			_assert("C02: " + str(failure), false)
	print("")

func _run_frame_order_suite() -> void:
	print("🎮 C02 orden de callbacks (nodos y timers)")
	var failures: Array = await C02FrameOrderTestScript.run_all(self)
	if failures.is_empty():
		_assert("C02: un cierre posterior a productores", true)
	else:
		for failure in failures:
			_assert("C02 callbacks: " + str(failure), false)
	print("")

func _assert(label: String, condition: bool) -> void:
	if condition:
		print("  ✅ " + label)
		_passed += 1
	else:
		print("  ❌ FALLO: " + label)
		_failed += 1

func _report_final() -> void:
	print("══════════════════════════════════════════════")
	print("  Total: %d pruebas | ✅ %d pasaron | ❌ %d fallaron" % [_passed + _failed, _passed, _failed])
	print("══════════════════════════════════════════════")
	if _failed == 0:
		print("🎉 TODAS LAS PRUEBAS PASARON")
		quit(0)
	else:
		print("⚠️  EXISTEN PRUEBAS FALLIDAS — Revisar antes de hacer commit")
		quit(1)
