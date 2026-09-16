class_name GameManager
extends Node

## Adaptador delgado entre el árbol de Godot y RunState.
## Este ticket no lo registra como autoload ni modifica escenas.

signal run_started(run_id: String)
signal run_state_changed(run_id: String, lifecycle: int)
signal encounter_changed(run_id: String, encounter: int)
signal terminal_resolved(run_id: String, result: StringName)
signal run_finished(run_id: String, result: StringName, summary: Dictionary)

const RunStateScript = preload("res://scripts/core/run_state.gd")

var _run_state: RunState
var _summary_emitted := false

func _init(clock: RefCounted = null, catalog_ready: bool = false) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run_state = RunStateScript.new(clock, catalog_ready)
	_run_state.state_changed.connect(_on_state_changed)
	_run_state.encounter_changed.connect(_on_encounter_changed)
	_run_state.terminal_resolved.connect(_on_terminal_resolved)

func _process(delta: float) -> void:
	advance_frame(delta)

func start_run(config: Dictionary, seed: int) -> OpResult:
	var result := _run_state.start_run(config, seed)
	if result.ok:
		_summary_emitted = false
	return result

func finish_boot(catalog_valid: bool) -> OpResult:
	return _run_state.finish_boot(catalog_valid)

func complete_initialization() -> OpResult:
	var result := _run_state.complete_initialization()
	if result.ok:
		run_started.emit(_run_state.get_run_view()["run_id"])
	return result

func request_pause() -> OpResult:
	return _run_state.request_pause()

func resume() -> OpResult:
	return _run_state.resume()

func request_menu() -> OpResult:
	return _run_state.request_menu()

func restart_run(seed: int = -1) -> OpResult:
	var result := _run_state.restart_run(seed)
	if result.ok:
		_summary_emitted = false
	return result

func queue_terminal(reason: StringName, source_run_id: String = "") -> OpResult:
	return _run_state.queue_terminal(reason, source_run_id)

func notify_boss_spawned(kind: StringName, boss_instance_id: int, source_run_id: String = "") -> OpResult:
	return _run_state.notify_boss_spawned(kind, boss_instance_id, source_run_id)

func notify_boss_died(kind: StringName, boss_instance_id: int, source_run_id: String = "") -> OpResult:
	return _run_state.notify_boss_died(kind, boss_instance_id, source_run_id)

func finalize_summary(summary: Dictionary) -> OpResult:
	var view := get_run_view()
	if _summary_emitted or (view["lifecycle"] != RunState.Lifecycle.VICTORY and view["lifecycle"] != RunState.Lifecycle.DEFEAT):
		return OpResult.failure(&"INVALID_STATE", "No hay un resultado terminal pendiente de resumen.")
	if summary.get("run_id", "") != view["run_id"] or summary.get("result", &"") != view["result"]:
		return OpResult.failure(&"INVALID_ARGUMENT", "El resumen debe pertenecer al resultado terminal activo.")
	var summary_copy := summary.duplicate(true)
	var result := _run_state.mark_summary_ready()
	if not result.ok:
		return result
	_summary_emitted = true
	run_finished.emit(view["run_id"], view["result"], summary_copy)
	return OpResult.success(summary_copy)

func advance_frame(delta_s: float) -> OpResult:
	if _run_state.get_run_view()["lifecycle"] == RunState.Lifecycle.RUNNING:
		var advance_result := _run_state.advance(delta_s)
		if not advance_result.ok:
			return advance_result
	return _run_state.resolve_frame()

func get_run_view() -> Dictionary:
	return _run_state.get_run_view()

func _on_state_changed(run_id: String, lifecycle: int) -> void:
	run_state_changed.emit(run_id, lifecycle)

func _on_encounter_changed(run_id: String, encounter: int) -> void:
	encounter_changed.emit(run_id, encounter)

func _on_terminal_resolved(run_id: String, result: StringName) -> void:
	terminal_resolved.emit(run_id, result)
