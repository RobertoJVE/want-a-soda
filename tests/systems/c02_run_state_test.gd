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
	var summary := {"run_id": manager.get_run_view()["run_id"], "result": &"defeat"}
	_expect(manager.finalize_summary(summary).ok, "Finaliza el resumen después del terminal.", failures)
	_expect(not manager.finalize_summary(summary).ok, "No emite dos resúmenes para la misma partida.", failures)

static func _valid_config() -> Dictionary:
	return {
		"wave_id": &"cp2_test_wave",
		"map_id": &"colonia_test",
		"balance_version": "test-v1",
	}

static func _expect(condition: bool, message: String, failures: Array) -> void:
	if not condition:
		failures.append(message)
