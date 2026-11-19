# estado_mundo.gd
class_name EstadoMundo
extends RefCounted

# Diccionario principal: clave = zona, valor = propiedades del estado
var zonas: Dictionary = {
	"Iglesia": {"despejada": true, "bolitos": 0, "bloqueada": false, "soda": false},
	"Ferreteria El Amigo": {"despejada": true, "bolitos": 0, "bloqueada": false, "soda": true},
	"Calle Principal": {"despejada": false, "bolitos": 3, "bloqueada": false, "soda": false},
	"Variedades Anita": {"despejada": false, "bolitos": 2, "bloqueada": true, "soda": true},
	"Taller Mecanico": {"despejada": false, "bolitos": 2, "bloqueada": false, "soda": false},
	"Pupuseria Mary": {"despejada": false, "bolitos": 4, "bloqueada": false, "soda": true},
	"LIPS": {"despejada": false, "bolitos": 5, "bloqueada": true, "soda": true},
	"Escuela": {"despejada": false, "bolitos": 6, "bloqueada": false, "soda": true}
}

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

func despejar_zona(nombre_zona: String) -> void:
	if zonas.has(nombre_zona):
		zonas[nombre_zona]["despejada"] = true
		zonas[nombre_zona]["bolitos"] = 0
		zonas[nombre_zona]["bloqueada"] = false
		if zonas[nombre_zona].get("soda", false):
			zonas[nombre_zona]["soda"] = false
			jugador["sodas"] += 1

func obtener_zonas_bloqueadas() -> Array:
	var bloqueadas = []
	for zona in zonas.keys():
		if zonas[zona].get("bloqueada", false):
			bloqueadas.append(zona)
	return bloqueadas

# --- 2 Funciones propias de filtro y resumen (O(n)) ---
func filtrar_zonas_por_soda() -> Array:
	var con_soda = []
	for zona in zonas.keys():
		if zonas[zona].get("soda", false):
			con_soda.append(zona)
	return con_soda

func resumen_estado() -> Dictionary:
	var total_bolitos = 0
	var despejadas = 0
	for zona in zonas.keys():
		total_bolitos += zonas[zona].get("bolitos", 0)
		if zonas[zona].get("despejada", false):
			despejadas += 1
	return {
		"zonas_totales": zonas.size(),
		"despejadas": despejadas,
		"bolitos_restantes": total_bolitos,
		"sodas_recolectadas": jugador["sodas"]
	}
