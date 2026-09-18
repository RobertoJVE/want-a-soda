class_name RunState
extends RefCounted

## Estado puro de una partida. No conoce escenas, UI, enemigos ni inventario.

signal state_changed(run_id: String, lifecycle: int)
signal encounter_changed(run_id: String, encounter: int)
signal terminal_resolved(run_id: String, result: StringName)

enum Lifecycle {
	BOOT,
	MENU,
	RUN_INIT,
	RUNNING,
	LEVEL_UP,
	PAUSED,
	VICTORY,
	DEFEAT,
	SUMMARY,
}

enum Encounter {
	NORMAL,
	MINI_BOSS,
	FINAL_BOSS,
}

const TERMINAL_DEFEAT_PLAYER_DEAD := &"defeat_player_dead"
const TERMINAL_DEFEAT_BOSS_TIMEOUT := &"defeat_boss_timeout"
const TERMINAL_VICTORY_BOSS_DEAD := &"victory_boss_dead"
const BOSS_TIMEOUT_S := 90.0

const FakeClockScript = preload("res://scripts/core/fake_clock.gd")

var _clock: RefCounted
var _lifecycle: int = Lifecycle.BOOT
var _encounter: int = Encounter.NORMAL
var _run_id := ""
var _run_number := 0
var _session_token := ""
var _seed := 0
var _config: Dictionary = {}
var _result: StringName = &""
var _pending_terminal: StringName = &""
var _boss_spawn_time_s := -1.0
var _active_boss_instance_id := -1
var _retired_miniboss_instance_id := -1

func _init(clock: RefCounted = null, catalog_ready: bool = false) -> void:
	_clock = clock if clock != null else FakeClockScript.new()
	_session_token = "%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if catalog_ready:
		_lifecycle = Lifecycle.MENU

func finish_boot(catalog_valid: bool) -> OpResult:
	if _lifecycle != Lifecycle.BOOT:
		return OpResult.failure(&"INVALID_STATE", "BOOT ya fue resuelto.")
	if not catalog_valid:
		return OpResult.failure(&"INVALID_DATA", "El catálogo no es válido; no se puede abrir el menú.")
	_set_lifecycle(Lifecycle.MENU)
	return OpResult.success(get_run_view())

func start_run(config: Dictionary, seed: int) -> OpResult:
	if _lifecycle != Lifecycle.MENU and _lifecycle != Lifecycle.SUMMARY:
		return OpResult.failure(&"INVALID_STATE", "Solo se puede iniciar desde MENU o SUMMARY.")
	var config_result := _validate_config(config)
	if not config_result.ok:
		return config_result
	_begin_run(config, seed)
	return OpResult.success(get_run_view())

func complete_initialization() -> OpResult:
	if _lifecycle != Lifecycle.RUN_INIT:
		return OpResult.failure(&"INVALID_STATE", "La partida no está inicializándose.")
	_set_lifecycle(Lifecycle.RUNNING)
	return OpResult.success(get_run_view())

func request_pause() -> OpResult:
	if _lifecycle != Lifecycle.RUNNING:
		return OpResult.failure(&"INVALID_STATE", "Solo se puede pausar una partida en ejecución.")
	_set_lifecycle(Lifecycle.PAUSED)
	return OpResult.success(get_run_view())

func resume() -> OpResult:
	if _lifecycle != Lifecycle.PAUSED:
		return OpResult.failure(&"INVALID_STATE", "Solo se puede reanudar una partida pausada.")
	_set_lifecycle(Lifecycle.RUNNING)
	return OpResult.success(get_run_view())

func request_menu() -> OpResult:
	if _lifecycle == Lifecycle.BOOT:
		return OpResult.failure(&"INVALID_STATE", "El catálogo todavía no permite abrir el menú.")
	_run_id = ""
	_seed = 0
	_config.clear()
	_clock.reset()
	_encounter = Encounter.NORMAL
	_result = &""
	_pending_terminal = &""
	_boss_spawn_time_s = -1.0
	_active_boss_instance_id = -1
	_retired_miniboss_instance_id = -1
	_set_lifecycle(Lifecycle.MENU)
	return OpResult.success(get_run_view())

func restart_run(seed: int = -1) -> OpResult:
	if _lifecycle == Lifecycle.BOOT or _lifecycle == Lifecycle.MENU or _config.is_empty():
		return OpResult.failure(&"INVALID_STATE", "No hay una partida anterior para reiniciar.")
	var previous_config := _config.duplicate(true)
	var next_seed := seed if seed >= 0 else _seed + 1
	var config_result := _validate_config(previous_config)
	if not config_result.ok:
		return config_result
	_begin_run(previous_config, next_seed)
	return OpResult.success(get_run_view())

func advance(delta_s: float) -> OpResult:
	if _lifecycle != Lifecycle.RUNNING:
		return OpResult.failure(&"INVALID_STATE", "El reloj solo avanza durante RUNNING.")
	if not _clock.advance(delta_s):
		return OpResult.failure(&"INVALID_ARGUMENT", "El delta debe ser finito y no negativo.")
	if _encounter == Encounter.FINAL_BOSS and get_boss_elapsed_s() >= BOSS_TIMEOUT_S:
		queue_terminal(TERMINAL_DEFEAT_BOSS_TIMEOUT)
	return OpResult.success(get_run_view())

func queue_terminal(reason: StringName, source_run_id: String = "") -> OpResult:
	if not source_run_id.is_empty() and source_run_id != _run_id:
		return OpResult.success({"ignored": true}, "Evento de una partida anterior ignorado.")
	if _lifecycle != Lifecycle.RUNNING:
		return OpResult.failure(&"INVALID_STATE", "Solo se aceptan terminales durante RUNNING.")
	if _terminal_priority(reason) == 0:
		return OpResult.failure(&"INVALID_ARGUMENT", "Razón terminal desconocida.")
	if _terminal_priority(reason) > _terminal_priority(_pending_terminal):
		_pending_terminal = reason
	return OpResult.success({"pending_reason": _pending_terminal})

func resolve_frame() -> OpResult:
	if _pending_terminal.is_empty():
		return OpResult.success({"resolved": false})
	var result := &"victory" if _pending_terminal == TERMINAL_VICTORY_BOSS_DEAD else &"defeat"
	# state_changed permite callbacks síncronos que reinician o vuelven a MENU.
	# El terminal sigue perteneciendo a la partida que acabamos de resolver.
	var resolved_run_id := _run_id
	_pending_terminal = &""
	_result = result
	_set_lifecycle(Lifecycle.VICTORY if result == &"victory" else Lifecycle.DEFEAT)
	terminal_resolved.emit(resolved_run_id, result)
	return OpResult.success({"resolved": true, "result": result})

func mark_summary_ready() -> OpResult:
	if _lifecycle != Lifecycle.VICTORY and _lifecycle != Lifecycle.DEFEAT:
		return OpResult.failure(&"INVALID_STATE", "No existe un resultado terminal para resumir.")
	_set_lifecycle(Lifecycle.SUMMARY)
	return OpResult.success(get_run_view())

func notify_boss_spawned(kind: StringName, boss_instance_id: int, source_run_id: String = "") -> OpResult:
	if not source_run_id.is_empty() and source_run_id != _run_id:
		return OpResult.success({"ignored": true}, "Evento de jefe de una partida anterior ignorado.")
	if _lifecycle != Lifecycle.RUNNING:
		return OpResult.failure(&"INVALID_STATE", "El encuentro solo cambia durante RUNNING.")
	if boss_instance_id < 0:
		return OpResult.failure(&"INVALID_ARGUMENT", "La instancia del jefe debe ser válida.")
	if kind == &"miniboss":
		if _encounter == Encounter.MINI_BOSS and _active_boss_instance_id == boss_instance_id:
			return OpResult.success({"ignored": true}, "Spawn duplicado de mini jefe ignorado.")
		if _encounter != Encounter.NORMAL:
			return OpResult.failure(&"INVALID_STATE", "Ya existe otro encuentro activo.")
		_active_boss_instance_id = boss_instance_id
		_set_encounter(Encounter.MINI_BOSS)
		return OpResult.success(get_run_view())
	if kind == &"final_boss":
		if _encounter == Encounter.FINAL_BOSS and _active_boss_instance_id == boss_instance_id:
			return OpResult.success({"ignored": true}, "Spawn duplicado del CIO ignorado.")
		if _encounter != Encounter.NORMAL:
			return OpResult.failure(&"INVALID_STATE", "Ya existe otro encuentro activo.")
		_active_boss_instance_id = boss_instance_id
		_boss_spawn_time_s = _clock.get_elapsed_s()
		_set_encounter(Encounter.FINAL_BOSS)
		return OpResult.success(get_run_view())
	return OpResult.failure(&"INVALID_ARGUMENT", "Tipo de jefe desconocido.")

func notify_boss_died(kind: StringName, boss_instance_id: int, source_run_id: String = "") -> OpResult:
	if not source_run_id.is_empty() and source_run_id != _run_id:
		return OpResult.success({"ignored": true}, "Muerte de jefe de una partida anterior ignorada.")
	if _lifecycle != Lifecycle.RUNNING:
		return OpResult.failure(&"INVALID_STATE", "El encuentro solo cambia durante RUNNING.")
	if boss_instance_id != _active_boss_instance_id:
		return OpResult.failure(&"INVALID_STATE", "La instancia no corresponde al jefe activo.")
	if kind == &"miniboss" and _encounter == Encounter.MINI_BOSS:
		_retired_miniboss_instance_id = boss_instance_id
		_active_boss_instance_id = -1
		_set_encounter(Encounter.NORMAL)
		return OpResult.success(get_run_view())
	if kind == &"final_boss" and _encounter == Encounter.FINAL_BOSS:
		return queue_terminal(TERMINAL_VICTORY_BOSS_DEAD)
	return OpResult.failure(&"INVALID_STATE", "El jefe indicado no es el encuentro activo.")

## Limpieza administrativa: no representa una muerte ni decide una victoria.
func notify_boss_despawned(kind: StringName, boss_instance_id: int, source_run_id: String = "") -> OpResult:
	if not source_run_id.is_empty() and source_run_id != _run_id:
		return OpResult.success({"ignored": true}, "Despawn de una partida anterior ignorado.")
	if _lifecycle != Lifecycle.RUNNING:
		return OpResult.failure(&"INVALID_STATE", "La limpieza del encuentro requiere RUNNING.")
	if kind != &"miniboss" or boss_instance_id < 0:
		return OpResult.failure(&"INVALID_ARGUMENT", "Solo se retira administrativamente el mini jefe con una instancia válida.")
	if boss_instance_id == _retired_miniboss_instance_id:
		return OpResult.success({"ignored": true}, "Despawn duplicado del mini jefe ignorado.")
	if _encounter != Encounter.MINI_BOSS or boss_instance_id != _active_boss_instance_id:
		return OpResult.failure(&"INVALID_STATE", "La instancia no corresponde al mini jefe activo.")
	_retired_miniboss_instance_id = boss_instance_id
	_active_boss_instance_id = -1
	_set_encounter(Encounter.NORMAL)
	return OpResult.success(get_run_view())

func _begin_run(config: Dictionary, seed: int) -> void:
	_run_number += 1
	_seed = seed
	_run_id = "run-%d-%s-%d" % [seed, _session_token, _run_number]
	_config = config.duplicate(true)
	_clock.reset()
	_encounter = Encounter.NORMAL
	_result = &""
	_pending_terminal = &""
	_boss_spawn_time_s = -1.0
	_active_boss_instance_id = -1
	_retired_miniboss_instance_id = -1
	_set_lifecycle(Lifecycle.RUN_INIT)

func get_summary_context() -> Dictionary:
	return {
		"run_id": _run_id,
		"seed": _seed,
		"balance_version": _config.get("balance_version", ""),
		"result": _result,
		"duration_s": _clock.get_elapsed_s(),
	}.duplicate(true)

func get_run_view() -> Dictionary:
	return {
		"run_id": _run_id,
		"lifecycle": _lifecycle,
		"encounter": _encounter,
		"elapsed_s": _clock.get_elapsed_s(),
		"survival_s": min(_clock.get_elapsed_s(), 300.0),
		"boss_elapsed_s": get_boss_elapsed_s(),
		"result": _result,
	}.duplicate(true)

func _validate_config(config: Dictionary) -> OpResult:
	var expected := ["wave_id", "map_id", "balance_version"]
	if config.size() != expected.size():
		return OpResult.failure(&"INVALID_ARGUMENT", "La configuración debe contener wave_id, map_id y balance_version.")
	for key in expected:
		if not config.has(key) or str(config[key]).is_empty():
			return OpResult.failure(&"INVALID_ARGUMENT", "Falta o está vacío el campo %s." % key)
	for key in config:
		if not expected.has(key):
			return OpResult.failure(&"INVALID_ARGUMENT", "Campo de configuración desconocido: %s." % key)
	return OpResult.success()

func _terminal_priority(reason: StringName) -> int:
	match reason:
		TERMINAL_DEFEAT_PLAYER_DEAD:
			return 3
		TERMINAL_DEFEAT_BOSS_TIMEOUT:
			return 2
		TERMINAL_VICTORY_BOSS_DEAD:
			return 1
	return 0

func _set_lifecycle(next_lifecycle: int) -> void:
	_lifecycle = next_lifecycle
	state_changed.emit(_run_id, _lifecycle)

func _set_encounter(next_encounter: int) -> void:
	_encounter = next_encounter
	encounter_changed.emit(_run_id, _encounter)

func get_boss_elapsed_s() -> float:
	if _boss_spawn_time_s < 0.0:
		return -1.0
	return _clock.get_elapsed_s() - _boss_spawn_time_s
