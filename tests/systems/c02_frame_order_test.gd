extends SceneTree

## Ejecutor focalizado de C02; no sustituye el runner general J03.
## godot --headless --path . --script tests/systems/c02_frame_order_test.gd

const GameManagerScript = preload("res://scripts/core/game_manager.gd")
const FakeClockScript = preload("res://scripts/core/fake_clock.gd")
const RunStateScript = preload("res://scripts/core/run_state.gd")
const UnitTestsScript = preload("res://tests/systems/c02_run_state_test.gd")

class LateTerminalProducer:
	extends Node
	var manager: GameManager
	var observations: Dictionary
	var fire_from_timer := false
	func _process(_delta: float) -> void:
		set_process(false)
		if fire_from_timer:
			get_tree().create_timer(0.0, true, false, true).timeout.connect(_emit_death, CONNECT_ONE_SHOT)
		else:
			_emit_death()
	func _emit_death() -> void:
		observations["producer_frame"] = Engine.get_process_frames()
		observations["lifecycle_before_death"] = manager.get_run_view()["lifecycle"]
		observations["premature_close"] = manager.close_frame().code
		observations["death_accepted"] = manager.queue_terminal(RunState.TERMINAL_DEFEAT_PLAYER_DEAD).ok

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var failures: Array = UnitTestsScript.run_all()
	await _test_frame_order(false, failures)
	await _test_frame_order(true, failures)
	for failure in failures:
		push_error(str(failure))
	if failures.is_empty():
		print("C02: pruebas unitarias y orden real de callbacks PASS.")
	quit(0 if failures.is_empty() else 1)

func _test_frame_order(use_timer: bool, failures: Array) -> void:
	var holder := Node.new()
	root.add_child(holder)
	var manager = GameManagerScript.new(FakeClockScript.new(), true)
	manager.start_run({"wave_id": &"cp2_test_wave", "map_id": &"colonia_test", "balance_version": "test-v1"}, 71)
	manager.complete_initialization()
	manager.queue_terminal(RunStateScript.TERMINAL_VICTORY_BOSS_DEAD)
	var observations := {"terminal_count": 0}
	manager.terminal_resolved.connect(func(_id: String, result: StringName):
		observations["terminal_count"] += 1
		observations["result"] = result
		observations["terminal_frame"] = Engine.get_process_frames()
	)
	holder.add_child(manager)
	var producer := LateTerminalProducer.new()
	producer.manager = manager
	producer.observations = observations
	producer.fire_from_timer = use_timer
	producer.process_priority = 1000
	holder.add_child(producer)
	# process_frame se emite antes de _process: esperar dos inicios deja cerrar
	# el frame en el que el productor se ejecutó después de GameManager.
	await process_frame
	await process_frame
	if observations.get("lifecycle_before_death", -1) != RunStateScript.Lifecycle.RUNNING:
		failures.append("GameManager resolvió victoria antes del productor tardío.")
	if observations.get("premature_close", &"") != &"INVALID_STATE":
		failures.append("Un productor pudo cerrar prematuramente el frame automático.")
	if not observations.get("death_accepted", false):
		failures.append("La muerte del mismo frame fue rechazada.")
	if observations.get("result", &"") != &"defeat" or observations["terminal_count"] != 1:
		failures.append("No se resolvió una única derrota prioritaria.")
	if not observations.has("producer_frame") or observations.get("terminal_frame", -1) != observations.get("producer_frame", -2):
		failures.append("El terminal no se cerró en el frame del productor.")
	holder.free()
