class_name C02RunStateTest
extends RefCounted

## Pruebas deterministas para C02. J03 puede invocar run_all() desde su runner.

const GameManagerScript = preload("res://scripts/core/game_manager.gd")
const FakeClockScript = preload("res://scripts/core/fake_clock.gd")
const RunStateScript = preload("res://scripts/core/run_state.gd")

static func run_all() -> Array:
	var failures: Array = []
	_test_lifecycle_and_clock(failures)
	_test_restart_and_stale_events(failures)
	_test_terminal_priority(failures)
	_test_boss_timeout_and_view_copy(failures)
	_test_split_frame_terminal(failures)
	_test_administrative_miniboss_cleanup(failures)
	_test_summary_validation_and_retry(failures)
	return failures

static func _test_lifecycle_and_clock(failures: Array) -> void:
	var clock = FakeClockScript.new()
	var boot_manager = GameManagerScript.new(clock)
	_expect(not boot_manager.start_run(_valid_config(), 1).ok, "BOOT no inicia sin catálogo válido.", failures)
	_expect(not boot_manager.finish_boot(false).ok, "Catálogo inválido mantiene BOOT.", failures)
	_expect(boot_manager.finish_boot(true).ok, "Catálogo válido abre MENU.", failures)
	var manager = GameManagerScript.new(clock, true)
	_expect(manager.request_pause().code == &"INVALID_STATE", "No pausa durante MENU.", failures)
	var invalid_start = manager.start_run({"wave_id": &"only_one"}, 17)
	_expect(not invalid_start.ok, "Rechaza configuración incompleta.", failures)
	_expect(str(manager.get_run_view()["run_id"]).is_empty(), "Configuración inválida no inicia una partida parcial.", failures)
	var started = manager.start_run(_valid_config(), 17)
	_expect(started.ok, "Inicia desde MENU.", failures)
	_expect(manager.get_run_view()["lifecycle"] == RunStateScript.Lifecycle.RUN_INIT, "Inicia en RUN_INIT.", failures)
	_expect(manager.complete_initialization().ok, "Completa inicialización.", failures)
	_expect(manager.advance_frame(3.5).ok, "Avanza reloj durante RUNNING.", failures)
	_expect(is_equal_approx(manager.get_run_view()["elapsed_s"], 3.5), "Registra tiempo activo.", failures)
	_expect(not manager.advance_frame(-1.0).ok, "Rechaza delta negativo.", failures)
	_expect(is_equal_approx(manager.get_run_view()["elapsed_s"], 3.5), "Delta inválido no muta el reloj.", failures)
	_expect(manager.request_pause().ok, "Pausa desde RUNNING.", failures)
	manager.advance_frame(10.0)
	_expect(is_equal_approx(manager.get_run_view()["elapsed_s"], 3.5), "No avanza reloj durante pausa.", failures)
	_expect(manager.resume().ok, "Reanuda desde PAUSED.", failures)
	_expect(manager.advance_frame(1.0).ok, "Vuelve a avanzar tras reanudar.", failures)
	_expect(is_equal_approx(manager.get_run_view()["elapsed_s"], 4.5), "Conserva el tiempo al reanudar.", failures)
	boot_manager.free()
	manager.free()

static func _test_restart_and_stale_events(failures: Array) -> void:
	var manager = GameManagerScript.new(FakeClockScript.new(), true)
	_expect(manager.start_run(_valid_config(), 3).ok, "Inicia run para reinicio.", failures)
	manager.complete_initialization()
	var old_run_id: String = manager.get_run_view()["run_id"]
	for seed in [4, 5, 6]:
		var restarted = manager.restart_run(seed)
		_expect(restarted.ok, "Reinicio permitido desde partida activa.", failures)
		_expect(manager.get_run_view()["run_id"] != old_run_id, "Cada reinicio crea run_id nuevo.", failures)
		old_run_id = manager.get_run_view()["run_id"]
		manager.complete_initialization()
	var stale = manager.queue_terminal(RunStateScript.TERMINAL_DEFEAT_PLAYER_DEAD, "run-3-irrelevant")
	_expect(stale.ok and stale.value.get("ignored", false), "Ignora evento de run anterior.", failures)
	_expect(manager.get_run_view()["lifecycle"] == RunStateScript.Lifecycle.RUNNING, "Evento viejo no muta la partida actual.", failures)
	manager.free()

static func _test_terminal_priority(failures: Array) -> void:
	var manager = GameManagerScript.new(FakeClockScript.new(), true)
	manager.start_run(_valid_config(), 21)
	manager.complete_initialization()
	_expect(manager.queue_terminal(RunStateScript.TERMINAL_VICTORY_BOSS_DEAD).ok, "Encola victoria.", failures)
	_expect(manager.queue_terminal(RunStateScript.TERMINAL_DEFEAT_PLAYER_DEAD).ok, "Encola derrota prioritaria.", failures)
	var resolved = manager.advance_frame(0.0)
	_expect(resolved.ok and resolved.value.get("resolved", false), "Resuelve un terminal por frame.", failures)
	_expect(manager.get_run_view()["lifecycle"] == RunStateScript.Lifecycle.DEFEAT, "Muerte tiene prioridad sobre victoria.", failures)
	_expect(manager.advance_frame(0.0).value.get("resolved", true) == false, "No resuelve un segundo terminal.", failures)
	manager.free()

static func _test_boss_timeout_and_view_copy(failures: Array) -> void:
	var manager = GameManagerScript.new(FakeClockScript.new(), true)
	manager.start_run(_valid_config(), 31)
	manager.complete_initialization()
	_expect(manager.notify_boss_spawned(&"final_boss", 900).ok, "Registra CIO activo.", failures)
	manager.advance_frame(60.0)
	_expect(manager.notify_boss_spawned(&"final_boss", 900).value.get("ignored", false), "Spawn duplicado no reinicia el plazo del CIO.", failures)
	_expect(not manager.notify_boss_died(&"miniboss", 800).ok, "Muerte tardía de otro jefe no cambia FINAL_BOSS.", failures)
	_expect(manager.get_run_view()["encounter"] == RunStateScript.Encounter.FINAL_BOSS, "El CIO sigue siendo el encuentro activo.", failures)
	manager.advance_frame(30.0)
	_expect(manager.get_run_view()["lifecycle"] == RunStateScript.Lifecycle.DEFEAT, "Plazo del CIO produce derrota.", failures)
	var view = manager.get_run_view()
	view["lifecycle"] = RunStateScript.Lifecycle.RUNNING
	_expect(manager.get_run_view()["lifecycle"] == RunStateScript.Lifecycle.DEFEAT, "La vista no comparte estado mutable.", failures)
	var partial_summary := {"run_id": manager.get_run_view()["run_id"], "result": &"defeat"}
	_expect(not manager.finalize_summary(partial_summary).ok, "Rechaza un resumen incompleto sin cerrar el terminal.", failures)
	_expect(manager.get_run_view()["lifecycle"] == RunStateScript.Lifecycle.DEFEAT, "Resumen inválido permite reintentar.", failures)
	var summary := _valid_summary(manager, 31)
	_expect(manager.finalize_summary(summary).ok, "Finaliza el resumen después del terminal.", failures)
	_expect(not manager.finalize_summary(summary).ok, "No emite dos resúmenes para la misma partida.", failures)
	manager.free()

static func _test_split_frame_terminal(failures: Array) -> void:
	var manager = GameManagerScript.new(FakeClockScript.new(), true)
	manager.start_run(_valid_config(), 41)
	manager.complete_initialization()
	var closed_frames: Array = []
	manager.frame_closed.connect(func(_id: String, was_terminal: bool): closed_frames.append(was_terminal))
	manager.queue_terminal(RunStateScript.TERMINAL_VICTORY_BOSS_DEAD)
	_expect(manager.begin_frame(0.25).ok, "Abrir frame no resuelve una victoria pendiente.", failures)
	_expect(manager.get_run_view()["lifecycle"] == RunStateScript.Lifecycle.RUNNING, "Los productores todavía pueden aportar eventos al frame.", failures)
	_expect(not manager.begin_frame(1.0).ok, "No permite dos avances dentro del mismo frame abierto.", failures)
	_expect(is_equal_approx(manager.get_run_view()["elapsed_s"], 0.25), "Frame repetido no duplica tiempo.", failures)
	manager.queue_terminal(RunStateScript.TERMINAL_DEFEAT_PLAYER_DEAD)
	_expect(manager.close_frame().ok, "Cierra el frame después de recoger productores.", failures)
	_expect(manager.get_run_view()["lifecycle"] == RunStateScript.Lifecycle.DEFEAT, "Muerte tardía del mismo frame vence a victoria.", failures)
	_expect(not manager.close_frame().ok, "Un frame solo se cierra una vez.", failures)
	_expect(closed_frames.size() == 1 and closed_frames[0], "Notifica cierre una sola vez, después del terminal.", failures)
	manager.restart_run(42)
	manager.complete_initialization()
	manager.begin_frame(0.0)
	manager.queue_terminal(RunStateScript.TERMINAL_VICTORY_BOSS_DEAD)
	manager.restart_run(43)
	manager.complete_initialization()
	_expect(not manager.close_frame().ok, "Reiniciar invalida el frame abierto de la partida anterior.", failures)
	_expect(manager.get_run_view()["lifecycle"] == RunStateScript.Lifecycle.RUNNING, "El cierre viejo no termina la partida nueva.", failures)
	manager.free()

static func _test_administrative_miniboss_cleanup(failures: Array) -> void:
	var manager = GameManagerScript.new(FakeClockScript.new(), true)
	manager.start_run(_valid_config(), 51)
	manager.complete_initialization()
	var run_id: String = manager.get_run_view()["run_id"]
	var terminal_events: Array = []
	manager.terminal_resolved.connect(func(_id: String, result: StringName): terminal_events.append(result))
	manager.advance_frame(180.0)
	manager.notify_boss_spawned(&"miniboss", 100, run_id)
	manager.advance_frame(120.0)
	_expect(not manager.notify_boss_despawned(&"miniboss", 101, run_id).ok, "No limpia una instancia ajena al encuentro.", failures)
	_expect(manager.get_run_view()["encounter"] == RunStateScript.Encounter.MINI_BOSS, "Despawn inválido no modifica el encuentro.", failures)
	_expect(manager.notify_boss_despawned(&"miniboss", 100, "old-run").value.get("ignored", false), "Ignora despawn de otra partida.", failures)
	_expect(manager.notify_boss_despawned(&"miniboss", 100, run_id).ok, "Limpia administrativamente el mini jefe vivo.", failures)
	_expect(manager.get_run_view()["encounter"] == RunStateScript.Encounter.NORMAL, "Limpieza habilita la entrada del CIO.", failures)
	_expect(terminal_events.is_empty(), "Retirar mini jefe no produce terminal ni victoria.", failures)
	var clock_at_signal: Array = []
	manager.encounter_changed.connect(func(_id: String, encounter: int):
		if encounter == RunStateScript.Encounter.FINAL_BOSS:
			clock_at_signal.append(manager.get_run_view()["boss_elapsed_s"])
	)
	_expect(manager.notify_boss_spawned(&"final_boss", 200, run_id).ok, "CIO entra después de la limpieza sin simular muerte.", failures)
	_expect(clock_at_signal.size() == 1 and is_equal_approx(clock_at_signal[0], 0.0), "Señal del CIO ya expone su reloj inicializado.", failures)
	manager.advance_frame(89.0)
	_expect(manager.notify_boss_despawned(&"miniboss", 100, run_id).value.get("ignored", false), "Despawn repetido no modifica FINAL_BOSS.", failures)
	_expect(manager.get_run_view()["encounter"] == RunStateScript.Encounter.FINAL_BOSS, "Aviso viejo no cancela el encuentro del CIO.", failures)
	_expect(manager.get_run_view()["lifecycle"] == RunStateScript.Lifecycle.RUNNING, "Plazo del CIO no incluye tiempo del mini jefe.", failures)
	manager.advance_frame(1.0)
	_expect(manager.get_run_view()["lifecycle"] == RunStateScript.Lifecycle.DEFEAT, "CIO vence exactamente a los 90 s desde su spawn.", failures)
	manager.free()

static func _test_summary_validation_and_retry(failures: Array) -> void:
	var manager = GameManagerScript.new(FakeClockScript.new(), true)
	manager.start_run(_valid_config(), 61)
	manager.complete_initialization()
	manager.queue_terminal(RunStateScript.TERMINAL_DEFEAT_PLAYER_DEAD)
	manager.advance_frame(2.0)
	var emitted: Array = []
	manager.run_finished.connect(func(_id: String, _result: StringName, summary: Dictionary): emitted.append(summary))
	var valid := _valid_summary(manager, 61)
	var invalid_cases: Array = []
	for field in ["seed", "balance_version", "duration_s", "player_level", "kills", "build"]:
		var missing := valid.duplicate(true)
		missing.erase(field)
		invalid_cases.append(missing)
	var wrong_seed := valid.duplicate(true)
	wrong_seed["seed"] = 999
	invalid_cases.append(wrong_seed)
	var wrong_version := valid.duplicate(true)
	wrong_version["balance_version"] = "other-version"
	invalid_cases.append(wrong_version)
	for duration in [NAN, INF, -1.0, 999.0, "two"]:
		var bad_duration := valid.duplicate(true)
		bad_duration["duration_s"] = duration
		invalid_cases.append(bad_duration)
	for level in [0, 21, 1.5, true]:
		var bad_level := valid.duplicate(true)
		bad_level["player_level"] = level
		invalid_cases.append(bad_level)
	var duplicate_item := valid.duplicate(true)
	duplicate_item["build"]["passives"].append({"item_id": &"shotgun", "level": 1})
	invalid_cases.append(duplicate_item)
	var too_many := valid.duplicate(true)
	too_many["build"]["weapons"] = []
	for item_index in range(6):
		too_many["build"]["weapons"].append({"item_id": "test_weapon_%d" % item_index, "level": 1})
	invalid_cases.append(too_many)
	var extra_field := valid.duplicate(true)
	extra_field["node"] = manager
	invalid_cases.append(extra_field)
	var invalid_damage := valid.duplicate(true)
	invalid_damage["damage_by_weapon"] = {"shotgun": -1}
	invalid_cases.append(invalid_damage)
	for invalid in invalid_cases:
		_expect(manager.finalize_summary(invalid).code == &"INVALID_ARGUMENT", "Resumen inválido se rechaza con INVALID_ARGUMENT.", failures)
		_expect(manager.get_run_view()["lifecycle"] == RunStateScript.Lifecycle.DEFEAT, "Fallo de resumen conserva terminal para reintento.", failures)
		_expect(emitted.is_empty(), "Resumen inválido no publica run_finished.", failures)
	valid["damage_by_weapon"] = {"shotgun": 15}
	_expect(manager.finalize_summary(valid).ok, "Permite reintentar con el resumen completo válido.", failures)
	_expect(manager.get_run_view()["lifecycle"] == RunStateScript.Lifecycle.SUMMARY, "Solo un resumen válido abre SUMMARY.", failures)
	_expect(emitted.size() == 1, "Publica un único resumen final.", failures)
	valid["build"]["weapons"][0]["level"] = 5
	_expect(emitted.size() == 1 and emitted[0]["build"]["weapons"][0]["level"] == 1, "El payload final no comparte el build del caller.", failures)
	_expect(not manager.finalize_summary(_valid_summary(manager, 61)).ok, "No permite una segunda finalización.", failures)
	manager.free()

static func _valid_summary(manager: GameManager, seed: int) -> Dictionary:
	var view: Dictionary = manager.get_run_view()
	return {
		"run_id": view["run_id"],
		"seed": seed,
		"balance_version": "test-v1",
		"result": view["result"],
		"duration_s": view["elapsed_s"],
		"player_level": 1,
		"kills": 0,
		"build": {"weapons": [{"item_id": &"shotgun", "level": 1}], "passives": []},
	}

static func _valid_config() -> Dictionary:
	return {
		"wave_id": &"cp2_test_wave",
		"map_id": &"colonia_test",
		"balance_version": "test-v1",
	}

static func _expect(condition: bool, message: String, failures: Array) -> void:
	if not condition:
		failures.append(message)
