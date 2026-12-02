class_name RankingHappyHour
extends RefCounted

## Ranking propio de Happy Hour (su puntaje no es el de la partida normal).
## Reutiliza el QuickSort y la búsqueda binaria de visualizador_grafo_ranking.gd
## sin modificar ese archivo: se instancia el script, se usan sus funciones y se libera.

const RUTA_POR_DEFECTO := "user://ranking_happy_hour.json"
const SCRIPT_RANKING := "res://visualizador_grafo_ranking.gd"
const LARGO_MAXIMO_NOMBRE := 12
const MAXIMO_ENTRADAS := 50

var ruta: String
var entradas: Array[Dictionary] = []

func _init(ruta_archivo: String = RUTA_POR_DEFECTO) -> void:
	ruta = ruta_archivo
	cargar()

## Devuelve "" si el nombre es válido o el mensaje de error para mostrar.
static func validar_nombre(texto: String) -> String:
	var nombre := texto.strip_edges()
	if nombre.is_empty():
		return "Escribe un nombre."
	if nombre.length() > LARGO_MAXIMO_NOMBRE:
		return "Máximo %d caracteres." % LARGO_MAXIMO_NOMBRE
	var permitidos := RegEx.new()
	permitidos.compile("^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ0-9 _-]+$")
	if permitidos.search(nombre) == null:
		return "Solo letras, números, espacios, - y _."
	var letra := RegEx.new()
	letra.compile("[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]")
	if letra.search(nombre) == null:
		return "El nombre necesita al menos una letra."
	return ""

static func limpiar_nombre(texto: String) -> String:
	var espacios := RegEx.new()
	espacios.compile(" {2,}")
	return espacios.sub(texto.strip_edges(), " ", true)

## Agrega la partida, ordena con QuickSort y devuelve el puesto (1 = primero).
## Los empates comparten puesto. Devuelve 0 si el nombre no es válido.
func agregar(nombre: String, puntaje: int, bajas: int) -> int:
	if not validar_nombre(nombre).is_empty():
		return 0
	entradas.append({
		"nombre": limpiar_nombre(nombre),
		"puntaje": maxi(0, puntaje),
		"bajas": maxi(0, bajas),
		"fecha": Time.get_datetime_string_from_system(false, true),
	})
	entradas = ordenar(entradas)
	if entradas.size() > MAXIMO_ENTRADAS:
		entradas.resize(MAXIMO_ENTRADAS)
	guardar()
	return puesto_de(puntaje)

## Puesto de un puntaje con búsqueda binaria. Si hay empates, el primero de ellos.
## Devuelve 0 si el puntaje no está en el ranking.
func puesto_de(puntaje: int) -> int:
	var indice := buscar(entradas, puntaje)
	if indice < 0:
		return 0
	while indice > 0 and int(entradas[indice - 1]["puntaje"]) == puntaje:
		indice -= 1
	return indice + 1

func top(cantidad: int) -> Array[Dictionary]:
	return entradas.slice(0, mini(cantidad, entradas.size()))

static func ordenar(lista: Array[Dictionary]) -> Array[Dictionary]:
	var algoritmos = _instanciar_algoritmos()
	if algoritmos == null:
		var copia := lista.duplicate()
		copia.sort_custom(func(a, b): return int(a["puntaje"]) > int(b["puntaje"]))
		return copia
	var ordenada: Array[Dictionary] = algoritmos.quicksort_ranking(lista)
	algoritmos.free()
	return ordenada

static func buscar(lista_ordenada_desc: Array[Dictionary], puntaje: int) -> int:
	var algoritmos = _instanciar_algoritmos()
	if algoritmos == null:
		for i in range(lista_ordenada_desc.size()):
			if int(lista_ordenada_desc[i]["puntaje"]) == puntaje:
				return i
		return -1
	var indice: int = algoritmos.busqueda_binaria_puntaje(lista_ordenada_desc, puntaje)
	algoritmos.free()
	return indice

static func _instanciar_algoritmos() -> Object:
	if not ResourceLoader.exists(SCRIPT_RANKING):
		return null
	var script: Script = load(SCRIPT_RANKING)
	if script == null:
		return null
	return script.new()

func cargar() -> void:
	entradas.clear()
	if not FileAccess.file_exists(ruta):
		return
	var archivo := FileAccess.open(ruta, FileAccess.READ)
	if archivo == null:
		return
	var datos = JSON.parse_string(archivo.get_as_text())
	archivo.close()
	if not datos is Array:
		return
	for item in datos:
		if item is Dictionary and item.has("nombre") and item.has("puntaje"):
			entradas.append({
				"nombre": str(item["nombre"]),
				"puntaje": int(item["puntaje"]),
				"bajas": int(item.get("bajas", 0)),
				"fecha": str(item.get("fecha", "")),
			})
	entradas = ordenar(entradas)

func guardar() -> void:
	var archivo := FileAccess.open(ruta, FileAccess.WRITE)
	if archivo == null:
		return
	archivo.store_string(JSON.stringify(entradas))
	archivo.close()

func borrar_archivo() -> void:
	if FileAccess.file_exists(ruta):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
	entradas.clear()
