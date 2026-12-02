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
	if ranking == null:
		quit(1)
		return
	await _probar_ranking(ranking)

	var jugador = get_first_node_in_group("jugador")
	var menu = mundo.get_node("MenuNivel")
	var taser = mundo.get_node("TaserRecursivo")
	_assert("Amado empieza solo con escopeta", jugador.armas_equipadas.is_empty() and taser.get_node("Timer").is_stopped())
	seed(1)
	jugador.ganar_xp(5)
	_assert("la primera subida abre el menú con tres opciones", jugador.nivel_actual == 2 and menu.visible and menu.opciones_actuales.size() == 3)
	_pulsar(KEY_K)
	await process_frame
	_assert("K deja la mejora abierta y el ranking cerrado", menu.visible and not ranking.panel_ranking.visible and paused)
	var indice_taser: int = _indice_taser(menu)
	_assert("la primera subida incluye un solo Taser", menu.opciones_actuales.filter(func(opcion): return opcion["id"] == "taser").size() == 1)
	_assert("ofrecer el Taser no lo equipa", not jugador.tiene_arma("taser"))
	if indice_taser >= 0:
		_assert("elegir el Taser lo equipa y reanuda", menu.seleccionar_mejora(indice_taser) and jugador.tiene_arma("taser") and not paused)

	await _probar_derrota(mundo, ranking, jugador)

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
	_assert("K abre el ranking y pausa la partida", ranking.panel_ranking.is_visible_in_tree() and paused)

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
	_assert("la búsqueda tiene el foco antes de cerrar", ranking.input_busqueda.has_focus())
	_pulsar(KEY_K)
	await process_frame
	_assert("K cierra el ranking y la partida continúa", not ranking.panel_ranking.visible and not paused)
	_assert("cerrar devuelve el foco del campo de búsqueda", not ranking.input_busqueda.has_focus())

	_pulsar(KEY_P)
	await process_frame
	_assert("P vuelve a pausar después de cerrar", paused)
	_pulsar(KEY_K)
	await process_frame
	_pulsar(KEY_P)
	_pulsar(KEY_F3)
	await process_frame
	_assert("P y F3 no interrumpen la pausa del ranking", paused and not current_scene.get_node("HUD/PanelArboles").visible)
	_pulsar(KEY_K)
	await process_frame
	_assert("cerrar el ranking conserva una pausa que ya estaba activa", not ranking.panel_ranking.visible and paused)
	_pulsar(KEY_P)
	await process_frame

	var arboles = current_scene.get_node("HUD/PanelArboles")
	_pulsar(KEY_F3)
	await process_frame
	_pulsar(KEY_K)
	await process_frame
	_assert("K no abre el ranking sobre el panel F3", arboles.visible and not ranking.panel_ranking.visible and paused)
	_pulsar(KEY_F3)
	await process_frame

	var menu_muerte := get_first_node_in_group("menu_muerte") as CanvasLayer
	var menu_temporal := menu_muerte == null
	if menu_temporal:
		menu_muerte = CanvasLayer.new()
		menu_muerte.add_to_group("menu_muerte")
		current_scene.add_child(menu_muerte)
	menu_muerte.show()
	_pulsar(KEY_K)
	await process_frame
	_assert("K no abre el ranking sobre el menú de muerte", not ranking.panel_ranking.visible)
	if menu_temporal:
		menu_muerte.free()
	else:
		menu_muerte.hide()

func _probar_derrota(mundo: Node, ranking: Node, jugador: Node) -> void:
	_pulsar(KEY_K)
	await process_frame
	var fila_en_curso := ""
	for linea in ranking.lbl_tabla_ranking.text.split("\n"):
		if "Amado (En Curso)" in linea:
			fila_en_curso = linea
			break
	_assert("el ranking muestra el nivel real de Amado", fila_en_curso.get_slice("|", 5).strip_edges() == str(jugador.nivel_actual))
	_pulsar(KEY_K)
	await process_frame
	var cantidad: int = ranking.ranking_datos.size()
	jugador.recibir_dano(jugador.vida)
	await process_frame
	await process_frame
	_assert("la derrota registra la partida una sola vez", ranking.partida_registrada and ranking.ranking_datos.size() == cantidad + 1)
	var menu_muerte := get_first_node_in_group("menu_muerte") as CanvasLayer
	var derrota_visible: bool = menu_muerte.visible if menu_muerte != null else mundo.get_node("HUD/PanelDerrota").visible
	_assert("la derrota se muestra sin abrir el ranking", derrota_visible and not ranking.panel_ranking.visible and paused)
	_pulsar(KEY_K)
	await process_frame
	_assert("K tampoco abre el ranking después de morir", not ranking.panel_ranking.visible)
	_pulsar(KEY_R)
	await scene_changed
	_assert("R reinicia después de morir y quita la pausa", current_scene != mundo and not paused)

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
