extends SceneTree

const MUNDO := "res://mundo.tscn"

var _pasan := 0
var _fallan := 0

func _init() -> void:
	create_timer(15.0, true).timeout.connect(func():
		push_error("La prueba de la demo no terminó.")
		quit(1))
	call_deferred("_run")

func _run() -> void:
	change_scene_to_file(MUNDO)
	await scene_changed
	var mundo := current_scene
	mundo.get_node("GeneradorEnemigos").set_process(false)
	var ranking = mundo.get_node_or_null("VisualizadorRanking")
	_assert("el mundo trae el ranking conectado", ranking != null)
	if ranking != null:
		await _probar_ranking(ranking)

	var jugador = get_first_node_in_group("jugador")
	var menu = mundo.get_node("MenuNivel")
	var taser = mundo.get_node("TaserRecursivo")
	_assert("Amado empieza solo con escopeta", jugador.armas_equipadas.is_empty() and taser.get_node("Timer").is_stopped())
	seed(1)
	jugador.ganar_xp(5)
	_assert("la primera subida abre el menú con tres opciones", jugador.nivel_actual == 2 and menu.visible and menu.opciones_actuales.size() == 3)
	var indice_taser: int = _indice_taser(menu)
	_assert("la primera subida incluye un solo Taser", menu.opciones_actuales.filter(func(opcion): return opcion["id"] == "taser").size() == 1)
	_assert("ofrecer el Taser no lo equipa", not jugador.tiene_arma("taser"))
	if indice_taser >= 0:
		_assert("elegir el Taser lo equipa y reanuda", menu.seleccionar_mejora(indice_taser) and jugador.tiene_arma("taser") and not paused)

	paused = false
	change_scene_to_file(MUNDO)
	await scene_changed
	jugador = get_first_node_in_group("jugador")
	menu = current_scene.get_node("MenuNivel")
	seed(1)
	jugador.ganar_xp(20)
	_assert("subir dos niveles juntos también garantiza la primera oferta", jugador.elecciones_pendientes == 2 and _indice_taser(menu) >= 0)
	var todas_incluyen_taser := true
	for semilla in range(12):
		seed(semilla)
		menu.abrir_mejoras(jugador)
		todas_incluyen_taser = todas_incluyen_taser and _indice_taser(menu) >= 0 and menu.opciones_actuales.size() == 3
	_assert("el primer menú siempre ofrece el Taser y dos alternativas", todas_incluyen_taser)
	indice_taser = _indice_taser(menu)
	menu.seleccionar_mejora(1 if indice_taser == 0 else 0)
	_assert("puede elegirse otra mejora y queda la segunda elección", not jugador.tiene_arma("taser") and jugador.elecciones_pendientes == 1)
	var hubo_oferta_sin_taser := false
	for semilla in range(12):
		seed(semilla)
		menu.abrir_mejoras(jugador)
		hubo_oferta_sin_taser = hubo_oferta_sin_taser or _indice_taser(menu) == -1
	_assert("las siguientes elecciones vuelven al azar", hubo_oferta_sin_taser)
	paused = false
	print("Total: %d | PASAN: %d | FALLAN: %d" % [_pasan + _fallan, _pasan, _fallan])
	quit(0 if _fallan == 0 else 1)

func _probar_ranking(ranking: Node) -> void:
	_pulsar(KEY_K)
	await process_frame
	_assert("K abre el ranking de la partida", ranking.panel_ranking.is_visible_in_tree())

	var filas: Array[Dictionary] = [
		{"nombre": "Ana", "puntaje": 850, "tiempo_s": 20, "bajas": 2, "nivel": 1},
		{"nombre": "Luis", "puntaje": 1200, "tiempo_s": 31, "bajas": 3, "nivel": 2},
	]
	ranking.ranking_datos = filas
	ranking.input_busqueda.text = "1200"
	ranking.input_busqueda.grab_focus()
	_pulsar(KEY_ENTER)
	await process_frame
	_assert("Enter busca el puntaje y muestra su puesto", "puesto #1" in ranking.lbl_resultado_busqueda.text and "Luis" in ranking.lbl_resultado_busqueda.text)
	ranking.input_busqueda.release_focus()
	_pulsar(KEY_K)
	await process_frame
	_assert("K cierra el ranking y la partida continúa", not ranking.panel_ranking.visible and not paused)

func _indice_taser(menu: Node) -> int:
	return menu.opciones_actuales.find_custom(func(opcion): return opcion["id"] == "taser")

func _pulsar(tecla: Key) -> void:
	var evento := InputEventKey.new()
	evento.keycode = tecla
	evento.pressed = true
	Input.parse_input_event(evento)
	var liberacion := evento.duplicate() as InputEventKey
	liberacion.pressed = false
	Input.parse_input_event(liberacion)

func _assert(nombre: String, condicion: bool) -> void:
	if condicion:
		_pasan += 1
		print("PASS: ", nombre)
	else:
		_fallan += 1
		push_error("FAIL: " + nombre)
