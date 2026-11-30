# estado_mundo.gd
class_name EstadoMundo
extends RefCounted

# Diccionario de objetivos del mundo: clave = id único del objetivo (texto),
# valor = su estado. Vive toda la partida; solo cambia cuando se juega.
var zonas: Dictionary = {}

# Diccionario de la cuadrícula táctica: clave = "col_row" (texto único por celda),
# valor = estado de la celda. Se reconstruye en cada recálculo de ruta, por eso
# vive separado de `zonas`: limpiarlo no debe borrar los objetivos.
var celdas: Dictionary = {}

# Misiones ya premiadas: clave = id de la misión (texto único), valor = vida entregada.
# Evita entregar dos veces la recompensa de una misión.
var misiones: Dictionary = {}

var jugador: Dictionary = {
	"zona_actual": "Iglesia",
	"hp": 100,
	"sodas": 0
}

# --- Consultas y operaciones seguras en O(1) ---
func consultar_zona(nombre_zona: String) -> Variant:
	return zonas.get(nombre_zona, null) # Uso estricto de .get() para evitar crashes

func actualizar_zona(nombre_zona: String, datos_nuevos: Dictionary) -> void:
	if zonas.has(nombre_zona):
		for clave in datos_nuevos.keys():
			zonas[nombre_zona][clave] = datos_nuevos[clave]

func despejar_zona(nombre_zona: String) -> bool:
	if not zonas.has(nombre_zona):
		push_warning("EstadoMundo: la zona '%s' no existe; no se despejó nada." % nombre_zona)
		return false
	if zonas[nombre_zona].get("despejada", false):
		push_warning("EstadoMundo: la zona '%s' ya estaba despejada." % nombre_zona)
		return false
	zonas[nombre_zona]["despejada"] = true
	zonas[nombre_zona]["bolitos"] = 0
	zonas[nombre_zona]["bloqueada"] = false
	if zonas[nombre_zona].get("soda", false):
		zonas[nombre_zona]["soda"] = false
		jugador["sodas"] += 1
	return true

# Eliminación en O(1) promedio: un objetivo ya resuelto sale del estado del mundo.
# Se valida con has() antes de erase() para avisar si la clave no existe.
func eliminar_zona(nombre_zona: String) -> bool:
	if not zonas.has(nombre_zona):
		push_warning("EstadoMundo: no se puede eliminar '%s' porque no existe." % nombre_zona)
		return false
	zonas.erase(nombre_zona)
	return true

func obtener_zonas_bloqueadas() -> Array:
	var bloqueadas = []
	for zona in zonas.keys():
		if zonas[zona].get("bloqueada", false):
			bloqueadas.append(zona)
	return bloqueadas

# Celdas tácticas bloqueadas: alimentan al BFS/DFS del grafo. O(n) sobre las celdas.
func obtener_celdas_bloqueadas() -> Array:
	var bloqueadas = []
	for id in celdas.keys():
		if celdas[id].get("bloqueada", false):
			bloqueadas.append(id)
	return bloqueadas

# Inserción con control de repetidos: registra la recompensa de una misión del árbol.
func registrar_mision(id_mision: String, recompensa: int) -> bool:
	if misiones.has(id_mision):
		push_warning("EstadoMundo: la misión '%s' ya entregó su recompensa." % id_mision)
		return false
	misiones[id_mision] = recompensa
	jugador["vida_por_misiones"] = int(jugador.get("vida_por_misiones", 0)) + recompensa
	return true

# --- 2 Funciones propias de filtro y resumen (O(n)) ---
func filtrar_zonas_por_soda() -> Array:
	var con_soda = []
	for zona in zonas.keys():
		if zonas[zona].get("soda", false):
			con_soda.append(zona)
	return con_soda

# Resumen para el HUD: recorre objetivos y celdas una vez, O(z + c).
func resumen_estado() -> Dictionary:
	var total_bolitos = 0
	var despejadas = 0
	for zona in zonas.keys():
		total_bolitos += zonas[zona].get("bolitos", 0)
		if zonas[zona].get("despejada", false):
			despejadas += 1
	var celdas_bloqueadas = 0
	var bolitos_en_celdas = 0
	for id in celdas.keys():
		if celdas[id].get("bloqueada", false):
			celdas_bloqueadas += 1
		bolitos_en_celdas += celdas[id].get("bolitos", 0)
	return {
		"zonas_totales": zonas.size(),
		"despejadas": despejadas,
		"bolitos_restantes": total_bolitos,
		"sodas_recolectadas": jugador["sodas"],
		"celdas_totales": celdas.size(),
		"celdas_bloqueadas": celdas_bloqueadas,
		"bolitos_cerca_de_la_ruta": bolitos_en_celdas,
		"misiones_premiadas": misiones.size(),
		"vida_por_misiones": int(jugador.get("vida_por_misiones", 0))
	}
