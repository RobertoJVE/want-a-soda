extends SceneTree

const MissionTreeScript = preload("res://scripts/algorithms/mission_tree.gd")
const MissionControllerScript = preload("res://scripts/gameplay/mission_controller.gd")
const DecisionTreeScript = preload("res://scripts/algorithms/enemy_decision_tree.gd")
const WorldScene = preload("res://mundo.tscn")
const EnemyScene = preload("res://enemigo(gordo_bolito).tscn")
const CoinScene = preload("res://moneda_xp.tscn")
var passed := 0
var failed := 0

func _init() -> void:
	call_deferred("_run")

func _assert(nombre: String, bien: bool) -> void:
	if bien:
		passed += 1
		print("PASS: ", nombre)
	else:
		failed += 1
		push_error("FAIL: " + nombre)

func _run() -> void:
	var arbol = MissionTreeScript.crear_desde_definiciones(MissionTreeScript.DEFINICIONES)
	_assert("T01 ocho nodos", arbol != null and arbol.indice.size() == 8)
	_assert("T01 siete enlaces", arbol.preorden().size() == 8 and arbol.raiz.hijos.size() == 2)
	_assert("T01 altura cuatro", arbol.altura() == 4)
	_assert("T01 dos hojas", arbol.contar_hojas() == 2)
	_assert("T02 preorden y sangría", arbol.preorden()[3]["texto"] == "      Derrotar 5 bolitos")
	arbol.actualizar_desde_progreso({"bajas": 0, "centavos": 0, "mejoras": 0})
	_assert("T03 raíz y dos disponibles", arbol.raiz.completada and arbol.misiones_disponibles() == ["derrotar_1_bolito", "recoger_1_centavo"])
	_assert("T04 bloqueo sin cambio", arbol.completar_mision("derrotar_5_bolitos", {"bajas": 5})["code"] == "BLOCKED" and not arbol.indice["derrotar_5_bolitos"].completada)
	_assert("T15 nodo desconocido", arbol.completar_mision("desconocido", {})["code"] == "UNKNOWN_ID")
	_assert("T28 ID duplicado", MissionTreeScript.crear_desde_definiciones([["a", "A", "", 0, ""], ["a", "A", "", 0, ""]]) == null)
	_assert("T28 dos raíces", MissionTreeScript.crear_desde_definiciones([["a", "A", "", 0, ""], ["b", "B", "", 0, ""]]) == null)
	_assert("T28 padre ausente", MissionTreeScript.crear_desde_definiciones([["a", "A", "", 0, ""], ["b", "B", "", 0, "z"]]) == null)
	_assert("T28 ciclo", MissionTreeScript.crear_desde_definiciones([["a", "A", "", 0, "b"], ["b", "B", "", 0, "a"]]) == null)
	var decisiones = DecisionTreeScript.new()
	var lejos: Dictionary = decisiones.decidir(decisiones.raiz, {"en_contacto": false, "vida": 1, "vida_maxima": 30, "cooldown": 0})
	var retiro: Dictionary = decisiones.decidir(decisiones.raiz, {"en_contacto": true, "vida": 15, "vida_maxima": 30, "cooldown": 0})
	var ataque: Dictionary = decisiones.decidir(decisiones.raiz, {"en_contacto": true, "vida": 30, "vida_maxima": 30, "cooldown": 0})
	var espera: Dictionary = decisiones.decidir(decisiones.raiz, {"en_contacto": true, "vida": 30, "vida_maxima": 30, "cooldown": 0.8})
	_assert("T19 siete nodos", decisiones.recorridos()["preorden"].size() == 7)
	_assert("T20 lejos acerca con una pregunta", lejos["action_id"] == "acercarse" and lejos["question_count"] == 1)
	_assert("T21 mitad de HP retrocede", retiro["action_id"] == "retroceder" and retiro["question_count"] == 2)
	_assert("T22 listo ataca", ataque["action_id"] == "atacar" and ataque["question_count"] == 3)
	_assert("T23 cooldown espera", espera["action_id"] == "esperar" and espera["question_count"] == 3)
	_assert("T24 cooldown negativo listo", decisiones.decidir(decisiones.raiz, {"en_contacto": true, "vida": 16, "vida_maxima": 30, "cooldown": -1})["action_id"] == "atacar")
	_assert("T30 tres recorridos", decisiones.recorridos()["inorden"].size() == 7 and decisiones.recorridos()["postorden"].size() == 7)
	var mundo = WorldScene.instantiate()
	root.add_child(mundo)
	current_scene = mundo
	await process_frame
	var misiones = mundo.get_node("MissionController")
	var jugador = mundo.get_node("Jugador(Amado Neftali)")
	var generador = mundo.get_node("GeneradorEnemigos")
	generador.set_process(false)
	mundo.get_node("TaserRecursivo/Timer").stop()
	jugador.get_node("TimerEscopeta").stop()
	var panel = mundo.get_node("HUD/PanelArboles")
	panel._abrir()
	_assert("T29 panel F3 muestra modelos vivos", panel.visible and panel.get_node("Scroll/VBox/Arbol").text.contains("altura 4"))
	var scroll = panel.get_node("Scroll")
	_assert("T29 cerrar permanece dentro del panel", panel.get_node("Cerrar").position.y + panel.get_node("Cerrar").size.y <= panel.size.y)
	await process_frame
	scroll.scroll_vertical = 10000
	await process_frame
	_assert("T29 último escenario accesible con scroll", scroll.get_node("VBox/Esperar").get_global_rect().intersects(scroll.get_global_rect()))
	scroll.scroll_vertical = 0
	panel._intentar_bloqueada()
	_assert("T04 rechazo visible", panel.get_node("Scroll/VBox/Estado").text.contains("BLOCKED"))
	panel._preparar_decision("atacar")
	panel._enemigo_demo._physics_process(0.016)
	_assert("T22 demo registra golpe real", panel._historial_decisiones.has("atacar"))
	panel._cerrar()
	_assert("T03 runtime raíz", misiones.arbol.raiz.completada and misiones.progreso["bajas"] == 0)
	_assert("T16 token viejo", misiones.registrar_hecho("bajas", 999, -1)["code"] == "STALE_RUN")
	var enemigo = EnemyScene.instantiate()
	mundo.add_child(enemigo)
	misiones.conectar_enemigo(enemigo)
	enemigo.global_position = jugador.global_position + Vector2(120, 0)
	enemigo.recibir_dano(30)
	_assert("T05 muerte real cuenta", misiones.progreso["bajas"] == 1 and misiones.arbol.indice["derrotar_1_bolito"].completada)
	_assert("T05 moneda no se cuenta al caer", misiones.progreso["centavos"] == 0)
	_assert("T09 muerte duplicada", misiones.registrar_hecho("bajas", enemigo.get_instance_id(), misiones.run_token)["code"] == "DUPLICATE_EVENT")
	await process_frame
	var moneda = get_first_node_in_group("__unused__")
	for nodo in mundo.get_children():
		if nodo is Area2D and nodo.scene_file_path == "res://moneda_xp.tscn":
			moneda = nodo
	_assert("T07 una moneda real", moneda != null)
	if moneda != null:
		moneda._on_body_entered(jugador)
	_assert("T06 pickup real", misiones.progreso["centavos"] == 1 and misiones.arbol.indice["recoger_1_centavo"].completada)
	_assert("T09 pickup duplicado", moneda == null or misiones.registrar_hecho("centavos", moneda.get_instance_id(), misiones.run_token)["code"] == "DUPLICATE_EVENT")
	for i in range(2, 6):
		misiones.registrar_hecho("bajas", 1000 + i, misiones.run_token)
		misiones.registrar_hecho("centavos", 2000 + i, misiones.run_token)
	_assert("T07 cadena bajas 1-3-5", misiones.arbol.indice["derrotar_5_bolitos"].completada)
	_assert("T11 quinta moneda abre objetivo", misiones.arbol.indice["recoger_5_centavos"].completada)
	_assert("T12 mejora pendiente", not misiones.arbol.indice["elegir_mejora"].completada)
	misiones.registrar_hecho("mejoras", 1, misiones.run_token)
	_assert("T32 ocho completadas", misiones.arbol.preorden().all(func(fila): return fila["completada"]))
	_assert("T15 repetida", misiones.intentar_completar("elegir_mejora")["code"] == "ALREADY_COMPLETED")
	_assert("T29 panel ligado a runtime", mundo.get_node("HUD/PanelArboles").misiones == misiones)
	var sano = EnemyScene.instantiate()
	mundo.add_child(sano)
	sano.global_position = jugador.global_position + Vector2(40, 0)
	sano.player = jugador
	jugador._contacto_proximo_en = 0.0
	var vida_antes: int = jugador.vida
	sano._physics_process(0.016)
	_assert("T22 único golpe real", jugador.vida == vida_antes - 2 and sano.cooldown_ataque_restante > 0.0)
	vida_antes = jugador.vida
	sano._physics_process(0.016)
	_assert("T23 espera sin doble golpe", jugador.vida == vida_antes and sano.ultima_decision["action_id"] == "esperar")
	sano.queue_free()
	mundo.queue_free()
	print("ÁRBOLES: %d PASAN, %d FALLAN" % [passed, failed])
	quit(0 if failed == 0 else 1)
