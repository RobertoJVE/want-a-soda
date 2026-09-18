class_name GameManager
extends Node

## Adaptador delgado entre el árbol de Godot y RunState.
## Este ticket no lo registra como autoload ni modifica escenas.

signal run_started(run_id: String)
signal run_state_changed(run_id: String, lifecycle: int)
signal encounter_changed(run_id: String, encounter: int)
signal terminal_resolved(run_id: String, result: StringName)
signal run_finished(run_id: String, result: StringName, summary: Dictionary)
signal frame_closed(run_id: String, terminal_was_resolved: bool)

const RunStateScript = preload("res://scripts/core/run_state.gd")
const RunSummaryValidatorScript = preload("res://scripts/core/run_summary_validator.gd")

var _run_state: RunState
var _summary_emitted := false
var _frame_open := false
var _frame_serial := 0
var _frame_run_id := ""

func _init(clock: RefCounted = null, catalog_ready: bool = false) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# El reloj se publica antes de los ticks normales; el terminal se cierra aparte.
	process_priority = -1000
	_run_state = RunStateScript.new(clock, catalog_ready)
	_run_state.state_changed.connect(_on_state_changed)
	_run_state.encounter_changed.connect(_on_encounter_changed)
	_run_state.terminal_resolved.connect(_on_terminal_resolved)

func _process(delta: float) -> void:
	var begun := _begin_frame(delta)
	if not begun.ok:
		push_error(begun.message)
		return
	# SceneTreeTimer se procesa después de los nodos; CONNECT_DEFERRED cierra
	# después del lote de timers/tweens, no en el primer flush de _process.
	var closer := get_tree().create_timer(0.0, true, false, true)
	closer.timeout.connect(_close_scheduled_frame.bind(_frame_serial, _frame_run_id), CONNECT_DEFERRED | CONNECT_ONE_SHOT)

func start_run(config: Dictionary, seed: int) -> OpResult:
	var result := _run_state.start_run(config, seed)
	if result.ok:
		_summary_emitted = false
		_invalidate_frame()
	return result

func finish_boot(catalog_valid: bool) -> OpResult:
	return _run_state.finish_boot(catalog_valid)

func complete_initialization() -> OpResult:
	var initialized_run_id: String = _run_state.get_run_view()["run_id"]
	var result := _run_state.complete_initialization()
	if result.ok:
		run_started.emit(initialized_run_id)
	return result

func request_pause() -> OpResult:
	return _run_state.request_pause()

func resume() -> OpResult:
	return _run_state.resume()

func request_menu() -> OpResult:
	var result := _run_state.request_menu()
	if result.ok:
		_invalidate_frame()
	return result

func restart_run(seed: int = -1) -> OpResult:
	var result := _run_state.restart_run(seed)
	if result.ok:
		_summary_emitted = false
		_invalidate_frame()
	return result

func queue_terminal(reason: StringName, source_run_id: String = "") -> OpResult:
	return _run_state.queue_terminal(reason, source_run_id)

func notify_boss_spawned(kind: StringName, boss_instance_id: int, source_run_id: String = "") -> OpResult:
	return _run_state.notify_boss_spawned(kind, boss_instance_id, source_run_id)

func notify_boss_died(kind: StringName, boss_instance_id: int, source_run_id: String = "") -> OpResult:
	return _run_state.notify_boss_died(kind, boss_instance_id, source_run_id)

func notify_boss_despawned(kind: StringName, boss_instance_id: int, source_run_id: String = "") -> OpResult:
	return _run_state.notify_boss_despawned(kind, boss_instance_id, source_run_id)

func finalize_summary(summary: Dictionary) -> OpResult:
	var view := get_run_view()
	if _summary_emitted or (view["lifecycle"] != RunState.Lifecycle.VICTORY and view["lifecycle"] != RunState.Lifecycle.DEFEAT):
		return OpResult.failure(&"INVALID_STATE", "No hay un resultado terminal pendiente de resumen.")
	if summary.get("run_id", "") != view["run_id"] or summary.get("result", &"") != view["result"]:
		return OpResult.failure(&"INVALID_ARGUMENT", "El resumen debe pertenecer al resultado terminal activo.")
	var summary_copy := summary.duplicate(true)
	var validation := RunSummaryValidatorScript.validate(summary_copy, _run_state.get_summary_context())
	if not validation.ok:
		return validation
	# Marcar antes de emitir SUMMARY: un listener puede iniciar otra partida.
	_summary_emitted = true
	var result := _run_state.mark_summary_ready()
	if not result.ok:
		_summary_emitted = false
		return result
	run_finished.emit(view["run_id"], view["result"], summary_copy)
	return OpResult.success(summary_copy)

func advance_frame(delta_s: float) -> OpResult:
	var begun := begin_frame(delta_s)
	if not begun.ok:
		return begun
	return close_frame()

## Simulación manual: begin_frame -> productores -> close_frame.
## Si está dentro del árbol, desactivar _process antes de usar estas fases.
func begin_frame(delta_s: float) -> OpResult:
	if is_inside_tree() and is_processing():
		return OpResult.failure(&"INVALID_STATE", "El árbol controla los frames automáticos; no mezclar con ticks manuales.")
	return _begin_frame(delta_s)

func close_frame() -> OpResult:
	if is_inside_tree() and is_processing():
		return OpResult.failure(&"INVALID_STATE", "No cerrar un frame automático desde un productor.")
	return _resolve_open_frame()

func _begin_frame(delta_s: float) -> OpResult:
	if _frame_open:
		return OpResult.failure(&"INVALID_STATE", "El frame anterior todavía no fue cerrado.")
	if is_nan(delta_s) or is_inf(delta_s) or delta_s < 0.0:
		return OpResult.failure(&"INVALID_ARGUMENT", "El delta debe ser finito y no negativo.")
	if _run_state.get_run_view()["lifecycle"] == RunState.Lifecycle.RUNNING:
		var advance_result := _run_state.advance(delta_s)
		if not advance_result.ok:
			return advance_result
	_frame_serial += 1
	_frame_open = true
	_frame_run_id = get_run_view()["run_id"]
	return OpResult.success({"frame_id": _frame_serial})

func _resolve_open_frame() -> OpResult:
	if not _frame_open:
		return OpResult.failure(&"INVALID_STATE", "No hay un frame abierto para resolver.")
	var closed_run_id := _frame_run_id
	_frame_open = false
	_frame_run_id = ""
	var result := _run_state.resolve_frame()
	if result.ok:
		frame_closed.emit(closed_run_id, result.value.get("resolved", false))
	return result

func _close_scheduled_frame(frame_id: int, source_run_id: String) -> void:
	# Un reset entre el tick y el cierre no debe resolver la partida nueva.
	if not _frame_open or frame_id != _frame_serial or source_run_id != get_run_view()["run_id"]:
		return
	var result := _resolve_open_frame()
	if not result.ok:
		push_error(result.message)

func _invalidate_frame() -> void:
	_frame_serial += 1
	_frame_open = false
	_frame_run_id = ""

func get_run_view() -> Dictionary:
	return _run_state.get_run_view()

func _on_state_changed(run_id: String, lifecycle: int) -> void:
	run_state_changed.emit(run_id, lifecycle)

func _on_encounter_changed(run_id: String, encounter: int) -> void:
	encounter_changed.emit(run_id, encounter)

func _on_terminal_resolved(run_id: String, result: StringName) -> void:
	terminal_resolved.emit(run_id, result)
