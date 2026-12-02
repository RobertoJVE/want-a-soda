extends SceneTree

const WORLD = preload("res://mundo.tscn")
const MONEDA = preload("res://moneda_xp.tscn")
const ENEMIGOS: Array[PackedScene] = [
	preload("res://enemigo(gordo_bolito).tscn"),
	preload("res://enemigo_tenchis.tscn"),
]
const ARMAS := ["machete", "taser", "garrafon", "cana_rica", "resortera", "capirucho"]
const PASIVOS := {
	"cafe_cargado": ["mult_cadencia", 1.12],
	"botas_rapidas": ["mult_velocidad", 1.12],
	"guantes_box": ["mult_dano", 1.15],
	"lente_mira": ["prob_critico", 0.12],
	"iman_chafa": ["mult_imanes", 1.25],
	"gorra_visera": ["mult_area", 1.14],
	"chaleco_carton": ["armadura_plana", 2.0],
	"soda_energetica": ["mult_cadencia", 1.07],
	"pan_dulce": ["regeneracion_vida", 0.8],
}
var pasaron := 0
var fallaron := 0

func _initialize() -> void:
	preload("res://tests/datos_prueba.gd").aislar()
	create_timer(60.0, true).timeout.connect(func():
		push_error("FAIL: timeout Stage 2")
		quit(1)
	)
	call_deferred("_run")

func verificar(nombre: String, ok: bool) -> void:
	if ok:
		pasaron += 1
		print("PASS: ", nombre)
	else:
		fallaron += 1
		push_error("FAIL: " + nombre)

func _run() -> void:
	change_scene_to_packed(WORLD)
	await scene_changed
	var mundo := current_scene
	var jugador = mundo.get_node("Jugador(Amado Neftali)")
	var generador = mundo.get_node("GeneradorEnemigos")
	var ranking = mundo.get_node("Ranking")
	var panel = mundo.get_node("HUD/PanelDerrota")
	var menu = mundo.get_node("MenuNivel")
	generador.set_process(false)
	jugador.get_node("TimerEscopeta").stop()
	jugador.set_physics_process(false)

	for item in menu.CATALOGO_MEJORAS:
		verificar("icono " + item.id, ResourceLoader.exists(menu.RUTA_ICONS + item.icono))
	for nombre in jugador.SPEC_TIRAS:
		var tira: Sprite2D = jugador._crear_sprite_tira(nombre)
		verificar("tira 2x " + nombre, tira != null and tira.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST
			and tira.hframes == jugador.SPEC_TIRAS[nombre].cols
			and is_equal_approx(tira.scale.x, 0.5 * jugador.SPEC_TIRAS[nombre].esc))
		if tira != null:
			tira.free()
	for id in PASIVOS:
		jugador.vida = 50
		var spec: Array = PASIVOS[id]
		verificar("efecto " + id, jugador.aplicar_mejora(id) and is_equal_approx(float(jugador.get(spec[0])), spec[1]))
		var vida: int = jugador.vida
		jugador._recalcular_estadisticas_pasivos()
		verificar("recalcular sin curar " + id, jugador.vida == vida)
		verificar("Undo de " + id, jugador.deshacer_ultima_mejora() and jugador.vida == vida and jugador.vida_maxima == 100)
	jugador.vida = 50
	jugador.aplicar_mejora("pan_dulce")
	verificar("Rancheras cura 10 una vez", jugador.vida == 60 and jugador.vida_maxima == 110)
	jugador.vida = 105
	jugador.deshacer_ultima_mejora()
	verificar("Undo limita HP a máximo base", jugador.vida == 100 and jugador.vida_maxima == 100)
	for i in range(64):
		jugador.aplicar_mejora("dano")
	var historial_antes: Array = jugador.historial_build._data.duplicate(true)
	verificar("rechazo no desplaza historial lleno", not jugador.aplicar_mejora("inexistente") and jugador.historial_build._data == historial_antes)
	while not jugador.historial_build.is_empty():
		jugador.deshacer_ultima_mejora()
	for i in range(7):
		jugador.aplicar_mejora("recarga" if i % 2 == 0 else "escopeta_recarga")
	verificar("ambos IDs respetan mínimo de recarga", is_equal_approx(jugador.recarga_escopeta, 0.35)
		and not jugador.aplicar_mejora("recarga") and not jugador.aplicar_mejora("escopeta_recarga"))
	for i in range(7):
		jugador.deshacer_ultima_mejora()
	for i in range(5):
		jugador.aplicar_mejora(ARMAS[i])
	verificar("límite cinco armas extra", not jugador.aplicar_mejora(ARMAS[5]))
	for i in range(5):
		jugador.deshacer_ultima_mejora()
	for id in PASIVOS.keys().slice(0, 5):
		jugador.aplicar_mejora(id)
	verificar("límite cinco pasivos", not jugador.aplicar_mejora(PASIVOS.keys()[5]))
	for i in range(5):
		jugador.deshacer_ultima_mejora()

	var moneda = MONEDA.instantiate()
	mundo.add_child(moneda)
	moneda.global_position = jugador.global_position + Vector2(55, 0)
	jugador.aplicar_mejora("iman_chafa")
	var posicion_moneda: Vector2 = moneda.global_position
	moneda._physics_process(0.016)
	verificar("imán atrae moneda fuera del contacto", moneda.global_position.x < posicion_moneda.x)
	moneda.free()
	jugador.deshacer_ultima_mejora()

	for escena in ENEMIGOS:
		for arma in ["escopeta"] + ARMAS:
			var enemigo = escena.instantiate()
			mundo.add_child(enemigo)
			enemigo.set_physics_process(false)
			enemigo.vida = 1000
			enemigo.global_position = jugador.global_position + Vector2(63, 0)
			if arma == "escopeta":
				jugador._on_timer_escopeta_timeout()
			else:
				verificar("equipar y subir nivel " + arma, jugador.aplicar_mejora(arma)
					and jugador.aplicar_mejora(arma) and jugador.get_nivel_arma(arma) == 2)
				if arma == "capirucho":
					jugador._angulo_capirucho = 0.0
					jugador._actualizar_capiruchos(0.0)
				else:
					jugador.set("_cd_" + arma, 0.0)
					jugador._procesar_armas_automaticas(0.016)
			await create_timer(0.45).timeout
			verificar("%s daña %s" % [arma, escena.resource_path], enemigo.vida < 1000)
			if arma != "escopeta":
				jugador.deshacer_ultima_mejora()
				jugador.deshacer_ultima_mejora()
			if arma == "taser":
				var vida: int = enemigo.vida
				jugador._procesar_armas_automaticas(2.0)
				verificar("Undo retira Taser", not jugador.tiene_arma("taser") and enemigo.vida == vida)
			jugador._actualizar_capiruchos(0.0)
			enemigo.free()
			await create_timer(0.65).timeout

	for minuto in [0, 1, 2, 3, 4, 5, 10]:
		generador._tiempo_partida_s = minuto * 60.0
		verificar("límite minuto %d" % minuto, generador.obtener_max_enemigos_actual() == mini(70, 20 + minuto * 10))
	for minuto in [3, 5]:
		generador._tiempo_partida_s = minuto * 60.0
		var limite := mini(70, 20 + minuto * 10)
		var ocupantes: Array[Node2D] = []
		for i in range(limite):
			var nodo := Node2D.new()
			nodo.position = Vector2(-5000, 0)
			nodo.add_to_group("enemigo")
			mundo.add_child(nodo)
			ocupantes.append(nodo)
		var eventos: Array[Dictionary] = [{"id": "CAP", "sequence": 1, "time_s": 0.0, "type": "spawn", "count": 1, "angle": 0.0}]
		generador.programar_eventos(eventos)
		verificar("cap %d retiene el evento" % limite, generador.procesar_eventos_pendientes() == 0
			and generador.pendientes() == 1 and generador.obtener_frente().remaining == 1)
		ocupantes.pop_back().free()
		verificar("cap %d reanuda FIFO" % limite, generador.procesar_eventos_pendientes() == 1
			and generador.obtener_orden_ejecutado() == ["CAP"] and get_nodes_in_group("enemigo").size() == limite)
		for nodo in get_nodes_in_group("enemigo"):
			nodo.free()

	var vacia: Array[Dictionary] = []
	var unica: Array[Dictionary] = [{"puntaje": 9}]
	var datos: Array[Dictionary] = [{"puntaje": 3}, {"puntaje": 9}, {"puntaje": 9}, {"puntaje": 1}]
	var orden: Array[Dictionary] = ranking.quicksort_ranking(datos)
	verificar("QuickSort vacío, unitario, empates y descenso", ranking.quicksort_ranking(vacia).is_empty()
		and ranking.quicksort_ranking(unica) == unica and orden.map(func(fila): return fila.puntaje) == [9, 9, 3, 1])
	var indice: int = ranking.busqueda_binaria_puntaje(orden, 9)
	verificar("búsqueda binaria presente y ausente", indice >= 0 and orden[indice].puntaje == 9
		and ranking.busqueda_binaria_puntaje(orden, 6) == -1 and ranking.busqueda_binaria_puntaje(vacia, 1) == -1)
	verificar("ranking rechaza fila malformada", not ranking.registrar_puntaje("normal", {"puntaje": "9"}))
	var fila := {"nombre": "Prueba", "puntaje": 9, "tiempo_s": 0, "bajas": 0, "nivel": 1}
	verificar("Happy Hour se guarda por separado", ranking.registrar_puntaje("happy_hour", fila)
		and not ranking.ranking_datos.has(fila) and ranking._leer_tabla("happy_hour").any(func(dato): return dato.nombre == "Prueba"))

	var arboles = mundo.get_node("HUD/PanelArboles")
	arboles._abrir()
	verificar("F3 pausa el mundo", paused and arboles.visible)
	jugador.ganar_xp(5)
	verificar("XP abre menú y pausa", menu.visible and paused and jugador.nivel_actual == 2)
	verificar("la mejora cierra F3 antes de mostrar el menú", not arboles.visible)
	for escena in ENEMIGOS:
		var enemigo = escena.instantiate()
		mundo.add_child(enemigo)
		generador.enemigo_creado.emit(enemigo)
		enemigo.recibir_dano(999)
		enemigo.recibir_dano(999)
	verificar("cada enemigo cuenta una vez", ranking.enemigos_eliminados == 2 and mundo.get_node("MissionController").progreso.bajas == 2)
	var filas_antes: int = ranking.ranking_datos.size()
	jugador.recibir_dano(999)
	jugador.recibir_dano(999)
	verificar("derrota única cierra menú y guarda una fila", paused and panel.visible and panel._ya_mostrado and not menu.visible and ranking.ranking_datos.size() == filas_antes + 1)
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_K
	tecla.pressed = true
	ranking._input(tecla)
	verificar("K no abre ranking sobre derrota", not ranking.panel_ranking.visible and paused)
	tecla.keycode = KEY_R
	mundo.get_node("CheckpointController")._unhandled_input(tecla)
	await scene_changed
	var nuevo = current_scene.get_node("Jugador(Amado Neftali)")
	verificar("R reinicia equipamiento, misiones y pausa", not paused and nuevo.armas_equipadas.is_empty()
		and nuevo.pasivos_equipados.is_empty() and nuevo.nivel_actual == 1 and nuevo.vida == 100
		and current_scene.get_node("MissionController").progreso.bajas == 0)
	nuevo.recibir_dano(999)
	current_scene.get_node("HUD/PanelDerrota")._volver_al_menu()
	await scene_changed
	verificar("derrota permite volver al menú", not paused and current_scene.scene_file_path == "res://menu_principal.tscn")
	print("STAGE 2: %d pasaron, %d fallaron" % [pasaron, fallaron])
	quit(0 if fallaron == 0 else 1)
