extends SceneTree

const ActionHistoryStackScript = preload("res://scripts/algorithms/action_history_stack.gd")
const MissionTreeScript = preload("res://scripts/algorithms/mission_tree.gd")
const MissionControllerScript = preload("res://scripts/gameplay/mission_controller.gd")
const GRAFO_FIXTURE_PATH := "res://docs/data_examples/graph.fixture.json"

var _fallos: Array[String] = []

func _init() -> void:
	_probar_grafo_bfs_y_dfs()
	_probar_grafo_mapa_colonia()
	_probar_zonas_aisladas_mapa_desconectado()
	_probar_diccionario_estado_mundo()
	_probar_arbol_misiones_recorridos()
	_probar_integracion_pila_y_diccionario()
	_probar_bfs_casos_limite()
	_probar_get_clave_inexistente()
	_probar_codigos_arbol_misiones()
	_probar_evento_duplicado_controlador()

	if _fallos.is_empty():
		print("✅ CHECKPOINT 3 OK: Grafo (BFS/DFS), Diccionario, Árbol (Pre/Postorden) e Integración LIFO verificados.")
		quit(0)
	else:
		for fallo in _fallos:
			push_error("❌ " + fallo)
		quit(1)

func _assert_true(condicion: bool, mensaje: String) -> void:
	if not condicion:
		_fallos.append(mensaje)

func _probar_grafo_bfs_y_dfs() -> void:
	var g := Grafo.new()
	for id in ["A", "B", "C", "D"]:
		g.agregar_nodo(id)
	g.agregar_arista("A", "B")
	g.agregar_arista("B", "D")
	g.agregar_arista("A", "C")
	g.agregar_arista("C", "D")

	var ruta: Array = g.bfs_ruta_mas_corta("A", "D", ["B"])
	_assert_true(ruta == ["A", "C", "D"], "BFS debe rodear el nodo bloqueado B y elegir A -> C -> D.")

	var alcanzables: Array = g.dfs_explorar("A", ["B", "C"])
	_assert_true(not ("D" in alcanzables), "DFS debe detectar que D quedó aislado cuando B y C están bloqueados.")

# Construye un Grafo a partir de una lista de adyacencia { "zona": ["vecino", ...] }.
# La lista ya trae ambas direcciones, por eso cada arista se agrega como dirigida.
func _grafo_desde_adyacencia(adyacencia: Dictionary) -> Grafo:
	var g := Grafo.new()
	for zona in adyacencia.keys():
		g.agregar_nodo(zona)
		for vecino in adyacencia[zona]:
			g.agregar_arista(zona, vecino, false)
	return g

func _cargar_adyacencia_fixture() -> Dictionary:
	var texto := FileAccess.get_file_as_string(GRAFO_FIXTURE_PATH)
	if texto.is_empty():
		return {}
	var datos = JSON.parse_string(texto)
	if not (datos is Dictionary) or not (datos.get("adjacency") is Dictionary):
		return {}
	return datos["adjacency"]

func _probar_grafo_mapa_colonia() -> void:
	var adyacencia := _cargar_adyacencia_fixture()
	_assert_true(not adyacencia.is_empty(), "El fixture del mapa de la colonia debe cargarse desde " + GRAFO_FIXTURE_PATH + ".")
	if adyacencia.is_empty():
		return

	var g := _grafo_desde_adyacencia(adyacencia)
	_assert_true(g.adyacencia.size() == 6, "El mapa de la colonia debe tener 6 zonas.")

	var ruta: Array = g.bfs_ruta_mas_corta("entrada", "salva_cola")
	_assert_true(ruta == ["entrada", "tienda", "plaza", "salva_cola"],
		"BFS debe encontrar la ruta más corta entrada -> tienda -> plaza -> salva_cola.")

	var desvio: Array = g.bfs_ruta_mas_corta("entrada", "salva_cola", ["tienda"])
	_assert_true(desvio == ["entrada", "parqueo", "callejon", "plaza", "salva_cola"],
		"Con la tienda bloqueada, BFS debe desviarse por parqueo y callejon.")

	_assert_true(g.detectar_zonas_aisladas("entrada").is_empty(),
		"En el mapa completo de la colonia ninguna zona debe quedar aislada.")

func _probar_zonas_aisladas_mapa_desconectado() -> void:
	# Mapa de la colonia más una cancha y una bodega que no conectan con el resto.
	var adyacencia := _cargar_adyacencia_fixture().duplicate(true)
	adyacencia["cancha"] = ["bodega"]
	adyacencia["bodega"] = ["cancha"]
	var g := _grafo_desde_adyacencia(adyacencia)

	var aisladas: Array = g.detectar_zonas_aisladas("entrada")
	aisladas.sort()
	_assert_true(aisladas == ["bodega", "cancha"],
		"detectar_zonas_aisladas debe devolver la cancha y la bodega, que no conectan con la entrada.")

	_assert_true(g.bfs_ruta_mas_corta("entrada", "cancha").is_empty(),
		"BFS no debe encontrar ruta hacia una zona desconectada.")

func _probar_diccionario_estado_mundo() -> void:
	var estado := EstadoMundo.new()
	estado.zonas["10_5"] = {"despejada": false, "bolitos": 2, "bloqueada": true, "soda": false}
	estado.zonas["Paquete_Cigarros"] = {"despejada": false, "bolitos": 0, "bloqueada": false, "soda": true}

	var celda: Dictionary = estado.zonas.get("10_5", {})
	_assert_true(celda.get("bloqueada", false) == true, "Consulta O(1) con .get() debe leer celda bloqueada.")

	estado.despejar_zona("Paquete_Cigarros")
	_assert_true(estado.zonas["Paquete_Cigarros"]["despejada"] == true, "Actualizar zona debe marcarla como despejada.")

func _probar_arbol_misiones_recorridos() -> void:
	var arbol = MissionTreeScript.crear_desde_definiciones(MissionTreeScript.DEFINICIONES)
	_assert_true(arbol != null, "El árbol de misiones debe crearse desde DEFINICIONES.")
	if arbol == null:
		return

	var pre: Array = arbol.preorden()
	var post: Array = arbol.postorden()

	_assert_true(pre.size() > 0, "Recorrido preorden debe devolver nodos del árbol de misiones.")
	_assert_true(post.size() == pre.size(), "Recorrido postorden debe visitar la misma cantidad de nodos que preorden.")
	_assert_true(arbol.altura() >= 1, "La altura del árbol de misiones debe ser >= 1.")
	_assert_true(arbol.contar_hojas() >= 1, "El árbol de misiones debe tener al menos una hoja.")
	_assert_true(arbol.indice.has("recoger_5_cigarros"), "El árbol debe incluir la misión de 5 cajas de cigarros.")

func _probar_integracion_pila_y_diccionario() -> void:
	var estado := EstadoMundo.new()
	var pila = ActionHistoryStackScript.new()

	var build_inicial := {"dano_escopeta": 15, "recarga_escopeta": 2.0, "speed": 300.0}
	estado.jugador["build"] = build_inicial.duplicate(true)

	pila.push(estado.jugador["build"].duplicate(true))
	estado.jugador["build"] = {"dano_escopeta": 20, "recarga_escopeta": 2.0, "speed": 300.0}

	var restaurado: Dictionary = pila.pop()
	estado.jugador["build"] = restaurado
	_assert_true(estado.jugador["build"]["dano_escopeta"] == 15, "Deshacer (LIFO) debe restaurar el build dentro de EstadoMundo.")

# --- Casos límite ---

# MissionNode guarda referencia al padre y el padre a sus hijos: ese ciclo impide que
# RefCounted libere los nodos. Se rompe a mano al terminar cada prueba con un árbol.
func _liberar_arbol(arbol) -> void:
	if arbol == null:
		return
	for nodo in arbol.indice.values():
		nodo.padre = null
		nodo.hijos.clear()

func _probar_bfs_casos_limite() -> void:
	var g := _grafo_desde_adyacencia(_cargar_adyacencia_fixture())

	_assert_true(g.bfs_ruta_mas_corta("entrada", "zona_fantasma").is_empty(),
		"BFS hacia un destino inexistente debe devolver ruta vacía.")
	_assert_true(g.bfs_ruta_mas_corta("zona_fantasma", "plaza").is_empty(),
		"BFS desde un origen inexistente debe devolver ruta vacía.")

	_assert_true(g.bfs_ruta_mas_corta("entrada", "salva_cola", ["tienda", "callejon"]).is_empty(),
		"Si tienda y callejon están bloqueados no hay ruta posible a salva_cola.")

	_assert_true(g.bfs_ruta_mas_corta("entrada", "salva_cola", ["salva_cola"]).is_empty(),
		"BFS debe devolver ruta vacía si el destino está bloqueado.")

func _probar_get_clave_inexistente() -> void:
	var estado := EstadoMundo.new()
	var total_antes: int = estado.zonas.size()

	var zona: Dictionary = estado.zonas.get("Zona_Fantasma", {})
	_assert_true(zona.is_empty(), ".get() con una zona inexistente debe devolver el valor por defecto.")
	_assert_true(estado.consultar_zona("Zona_Fantasma") == null,
		"consultar_zona() con una zona inexistente debe devolver null sin crashear.")
	_assert_true(estado.zonas.size() == total_antes, ".get() no debe agregar la clave al diccionario.")

func _probar_codigos_arbol_misiones() -> void:
	var arbol = MissionTreeScript.crear_desde_definiciones(MissionTreeScript.DEFINICIONES)
	_assert_true(arbol != null, "El árbol de misiones debe crearse para probar sus códigos de error.")
	if arbol == null:
		return

	var desconocida: Dictionary = arbol.completar_mision("mision_fantasma", {})
	_assert_true(desconocida["code"] == "UNKNOWN_ID", "Completar una misión inexistente debe devolver UNKNOWN_ID.")

	# derrotar_3_bolitos depende de derrotar_1_bolito, que aún no está completada.
	var bloqueada: Dictionary = arbol.completar_mision("derrotar_3_bolitos", {"bajas": 3})
	_assert_true(bloqueada["code"] == "BLOCKED", "Completar una misión con el padre pendiente debe devolver BLOCKED.")

	var primera: Dictionary = arbol.completar_mision("comenzar_turno", {})
	_assert_true(primera["code"] == "OK", "La raíz comenzar_turno debe poder completarse.")
	var repetida: Dictionary = arbol.completar_mision("comenzar_turno", {})
	_assert_true(repetida["code"] == "ALREADY_COMPLETED", "Completar dos veces la misma misión debe devolver ALREADY_COMPLETED.")

	_liberar_arbol(arbol)

func _probar_evento_duplicado_controlador() -> void:
	# mission_controller extiende Node y arma su árbol en _ready(), que solo corre dentro
	# de la escena. Aquí se prepara a mano: árbol propio y un run_token fijo.
	# Desde las recompensas, registrar_hecho() llama a _aplicar_recompensas(), que usa
	# get_parent(); por eso el controlador cuelga de un Node vacío que hace de "mundo"
	# (sin estado ni jugador, así que no se entrega ninguna gaseosa en la prueba).
	var mundo_falso := Node.new()
	var controlador = MissionControllerScript.new()
	mundo_falso.add_child(controlador)
	controlador.arbol = MissionTreeScript.crear_desde_definiciones(MissionTreeScript.DEFINICIONES)
	controlador.run_token = 777

	var primero: Dictionary = controlador.registrar_hecho("bajas", 1, 777)
	_assert_true(primero["code"] == "OK", "La primera baja con el run_token correcto debe registrarse.")

	var duplicado: Dictionary = controlador.registrar_hecho("bajas", 1, 777)
	_assert_true(duplicado["code"] == "DUPLICATE_EVENT", "Registrar dos veces la misma baja debe devolver DUPLICATE_EVENT.")
	_assert_true(controlador.progreso["bajas"] == 1, "Un evento duplicado no debe sumar progreso.")

	_liberar_arbol(controlador.arbol)
	mundo_falso.free() # libera también al controlador, que es su hijo
