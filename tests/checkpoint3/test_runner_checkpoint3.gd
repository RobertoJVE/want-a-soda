extends SceneTree

const ActionHistoryStackScript = preload("res://scripts/algorithms/action_history_stack.gd")
const MissionTreeScript = preload("res://scripts/algorithms/mission_tree.gd")

var _fallos: Array[String] = []

func _init() -> void:
	_probar_grafo_bfs_y_dfs()
	_probar_diccionario_estado_mundo()
	_probar_arbol_misiones_recorridos()
	_probar_integracion_pila_y_diccionario()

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
	
