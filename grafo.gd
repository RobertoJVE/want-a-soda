# grafo.gd
class_name Grafo
extends RefCounted

# Diccionario que funciona como lista de adyacencia: { "Zona": ["Vecino1", "Vecino2"] }
var adyacencia: Dictionary = {}

func agregar_nodo(nodo: String) -> void:
	if not adyacencia.has(nodo):
		adyacencia[nodo] = []

func agregar_arista(origen: String, destino: String, bidireccional: bool = true) -> void:
	agregar_nodo(origen)
	agregar_nodo(destino)
	if not adyacencia[origen].has(destino):
		adyacencia[origen].append(destino)
	if bidireccional and not adyacencia[destino].has(origen):
		adyacencia[destino].append(origen)

func obtener_vecinos(nodo: String) -> Array:
	return adyacencia.get(nodo, [])

func existe_nodo(nodo: String) -> bool:
	return adyacencia.has(nodo)

# --- BFS (Búsqueda en Anchura): Ruta más corta por capas ---
func bfs_ruta_mas_corta(inicio: String, destino: String, zonas_bloqueadas: Array = []) -> Array:
	if not existe_nodo(inicio) or not existe_nodo(destino):
		return []
	if inicio in zonas_bloqueadas or destino in zonas_bloqueadas:
		return []
	if inicio == destino:
		return [inicio]

	var cola: Array = [[inicio]]
	var visitados: Dictionary = {inicio: true}

	while cola.size() > 0:
		var camino_actual: Array = cola.pop_front()
		var nodo_actual: String = camino_actual[camino_actual.size() - 1]

		for vecino in obtener_vecinos(nodo_actual):
			if vecino in zonas_bloqueadas or visitados.has(vecino):
				continue
			
			var nuevo_camino = camino_actual.duplicate()
			nuevo_camino.append(vecino)
			
			if vecino == destino:
				return nuevo_camino
				
			visitados[vecino] = true
			cola.append(nuevo_camino)

	return [] # No hay ruta posible

# --- DFS (Búsqueda en Profundidad): Exploración rama por rama ---
func dfs_explorar(inicio: String, zonas_bloqueadas: Array = []) -> Array:
	if not existe_nodo(inicio) or inicio in zonas_bloqueadas:
		return []

	var visitados: Dictionary = {}
	var recorrido: Array = []
	var pila: Array = [inicio]

	while pila.size() > 0:
		var actual: String = pila.pop_back()
		if not visitados.has(actual) and not actual in zonas_bloqueadas:
			visitados[actual] = true
			recorrido.append(actual)
			
			# Recorremos vecinos en orden inverso para mantener la lógica de pila
			var vecinos = obtener_vecinos(actual)
			for i in range(vecinos.size() - 1, -1, -1):
				var vecino = vecinos[i]
				if not visitados.has(vecino) and not vecino in zonas_bloqueadas:
					pila.append(vecino)

	return recorrido

func detectar_zonas_aisladas(inicio: String, zonas_bloqueadas: Array = []) -> Array:
	var alcanzables = dfs_explorar(inicio, zonas_bloqueadas)
	var aisladas = []
	for zona in adyacencia.keys():
		if not zona in alcanzables and not zona in zonas_bloqueadas:
			aisladas.append(zona)
	return aisladas
