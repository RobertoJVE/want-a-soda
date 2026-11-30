class_name MissionTree
extends RefCounted

const MissionNodeScript = preload("res://scripts/algorithms/mission_node.gd")
# Columnas: id, nombre, tipo de progreso, umbral, id del padre, recompensa (vida que cura la gaseosa).
# La recompensa es opcional: una fila de 5 columnas vale 0.
const DEFINICIONES := [
	["comenzar_turno", "Comenzar turno", "", 0, "", 0],
	["derrotar_1_bolito", "Derrotar 1 bolito", "bajas", 1, "comenzar_turno", 5],
	["derrotar_3_bolitos", "Derrotar 3 bolitos", "bajas", 3, "derrotar_1_bolito", 10],
	["derrotar_5_bolitos", "Derrotar 5 bolitos", "bajas", 5, "derrotar_3_bolitos", 15],
	["recoger_1_centavo", "Recoger 1 centavo", "centavos", 1, "comenzar_turno", 5],
	["recoger_3_centavos", "Recoger 3 centavos", "centavos", 3, "recoger_1_centavo", 10],
	["recoger_5_centavos", "Recoger 5 centavos", "centavos", 5, "recoger_3_centavos", 15],
	["elegir_mejora", "Elegir una mejora", "mejoras", 1, "recoger_5_centavos", 10],
	["recoger_1_cigarro", "Recoger 1 caja de cigarros", "cigarros", 1, "comenzar_turno", 5],
	["recoger_3_cigarros", "Recoger 3 cajas de cigarros", "cigarros", 3, "recoger_1_cigarro", 10],
	["recoger_5_cigarros", "Subir nivel (5 cajas de cigarros)", "cigarros", 5, "recoger_3_cigarros", 15],
]

var raiz: MissionNode
var indice: Dictionary = {}

static func crear_desde_definiciones(definiciones: Array) -> MissionTree:
	var arbol := MissionTree.new()
	var padres := {}
	for fila in definiciones:
		if not (fila is Array) or fila.size() < 5 or fila.size() > 6 or str(fila[0]).is_empty() or arbol.indice.has(str(fila[0])):
			return null
		var recompensa: int = int(fila[5]) if fila.size() == 6 else 0
		if recompensa < 0:
			return null
		var nodo = MissionNodeScript.new(str(fila[0]), str(fila[1]), str(fila[2]), int(fila[3]), recompensa)
		arbol.indice[nodo.id] = nodo
		padres[nodo.id] = str(fila[4])
	for id in padres:
		var padre_id: String = padres[id]
		if padre_id.is_empty():
			if arbol.raiz != null:
				return null
			arbol.raiz = arbol.indice[id]
		elif not arbol.indice.has(padre_id) or not arbol.indice[padre_id].agregar_hijo(arbol.indice[id]):
			return null
	if arbol.raiz == null:
		return null
	var visitados := {}
	arbol._visitar_ids(arbol.raiz, visitados)
	if visitados.size() != arbol.indice.size():
		return null
	return arbol

func _visitar_ids(nodo: MissionNode, visitados: Dictionary) -> void:
	if visitados.has(nodo.id):
		return
	visitados[nodo.id] = true
	for hijo in nodo.hijos:
		_visitar_ids(hijo, visitados)
		
func postorden() -> Array[Dictionary]:
	var filas: Array[Dictionary] = []
	_postorden(raiz, 0, filas)
	return filas

# Postorden: primero los hijos y luego el nodo, así cada nodo ya conoce el total de su rama.
# Acumula misiones completadas y vida entregada por la rama en O(n).
func _postorden(nodo: MissionNode, nivel: int, filas: Array[Dictionary]) -> Dictionary:
	var completadas_subarbol := 0
	var recompensa_subarbol := 0
	for hijo in nodo.hijos:
		var rama: Dictionary = _postorden(hijo, nivel + 1, filas)
		completadas_subarbol += rama["completadas"]
		recompensa_subarbol += rama["recompensa"]
	if nodo.completada:
		completadas_subarbol += 1
		recompensa_subarbol += nodo.recompensa
	filas.append({
		"id": nodo.id,
		"nombre": nodo.nombre,
		"nivel": nivel,
		"completada": nodo.completada,
		"total_rama_completada": completadas_subarbol,
		"recompensa_rama": recompensa_subarbol
	})
	return {"completadas": completadas_subarbol, "recompensa": recompensa_subarbol}

# Vida ya entregada por las misiones completadas de la rama que empieza en `id`.
# Devuelve -1 si la misión no existe (consulta a un nodo inexistente sin error).
func recompensa_rama(id: String) -> int:
	if not indice.has(id):
		return -1
	var filas: Array[Dictionary] = []
	return int(_postorden(indice[id], 0, filas)["recompensa"])
func preorden() -> Array[Dictionary]:
	var filas: Array[Dictionary] = []
	_preorden(raiz, 0, filas)
	return filas

func _preorden(nodo: MissionNode, nivel: int, filas: Array[Dictionary]) -> void:
	filas.append({"id": nodo.id, "nombre": nodo.nombre, "nivel": nivel,
		"texto": "  ".repeat(nivel) + nodo.nombre, "completada": nodo.completada})
	for hijo in nodo.hijos:
		_preorden(hijo, nivel + 1, filas)

func altura() -> int:
	return _altura(raiz)

func _altura(nodo: MissionNode) -> int:
	var maximo := 0
	for hijo in nodo.hijos:
		maximo = maxi(maximo, 1 + _altura(hijo))
	return maximo

func contar_hojas() -> int:
	return _contar_hojas(raiz)

func _contar_hojas(nodo: MissionNode) -> int:
	if nodo.hijos.is_empty():
		return 1
	var total := 0
	for hijo in nodo.hijos:
		total += _contar_hojas(hijo)
	return total

func misiones_disponibles() -> Array[String]:
	var disponibles: Array[String] = []
	for fila in preorden():
		var nodo: MissionNode = indice[fila["id"]]
		if not nodo.completada and (nodo.padre == null or nodo.padre.completada):
			disponibles.append(nodo.id)
	return disponibles

func completar_mision(id: String, progreso: Dictionary) -> Dictionary:
	if not indice.has(id):
		return {"ok": false, "code": "UNKNOWN_ID"}
	var nodo: MissionNode = indice[id]
	if nodo.completada:
		return {"ok": false, "code": "ALREADY_COMPLETED"}
	if nodo.padre != null and not nodo.padre.completada:
		return {"ok": false, "code": "BLOCKED"}
	if nodo.tipo != "" and int(progreso.get(nodo.tipo, 0)) < nodo.umbral:
		return {"ok": false, "code": "CONDITION_NOT_MET"}
	nodo.completada = true
	return {"ok": true, "code": "OK"}

func actualizar_desde_progreso(progreso: Dictionary) -> Array[String]:
	var completadas: Array[String] = []
	_actualizar_recursivo(raiz, progreso, completadas)
	return completadas

func _actualizar_recursivo(nodo: MissionNode, progreso: Dictionary, completadas: Array[String]) -> void:
	if not nodo.completada and completar_mision(nodo.id, progreso)["ok"]:
		completadas.append(nodo.id)
	for hijo in nodo.hijos:
		_actualizar_recursivo(hijo, progreso, completadas)
