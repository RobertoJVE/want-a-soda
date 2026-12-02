extends SceneTree

class RankingEnMemoria extends "res://visualizador_grafo_ranking.gd":
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_construir_ui()

var _ranking: RankingEnMemoria
var _pasan := 0
var _fallan := 0

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_ranking = RankingEnMemoria.new()
	root.add_child(_ranking)
	_probar_orden("QuickSort vacío", [], [])
	_probar_orden("QuickSort con un puntaje", [20], [20])
	_probar_orden("QuickSort conserva puntajes repetidos", [20, 50, 20, 10], [50, 20, 20, 10])
	_probar_orden("QuickSort con datos ya ordenados", [50, 20, 10], [50, 20, 10])
	_probar_orden("QuickSort invierte el orden ascendente", [10, 20, 50], [50, 20, 10])

	var datos: Array[Dictionary] = [{"puntaje": 50}, {"puntaje": 20}, {"puntaje": 10}]
	_assert("búsqueda del puntaje central", _ranking.busqueda_binaria_puntaje(datos, 20) == 1)
	_assert("búsqueda del primer puntaje", _ranking.busqueda_binaria_puntaje(datos, 50) == 0)
	_assert("búsqueda del último puntaje", _ranking.busqueda_binaria_puntaje(datos, 10) == 2)
	_assert("puntaje inexistente devuelve -1", _ranking.busqueda_binaria_puntaje(datos, 30) == -1)
	_assert("ranking vacío devuelve -1", _ranking.busqueda_binaria_puntaje([], 20) == -1)

	_enviar_tecla(KEY_R)
	await process_frame
	_assert("R queda libre para reiniciar", not _ranking.panel_ranking.visible)
	_ranking.panel_ranking.hide()
	_enviar_tecla(KEY_K)
	await process_frame
	_assert("K abre y pausa el ranking", _ranking.panel_ranking.visible and paused)
	_enviar_tecla(KEY_K)
	await process_frame
	_assert("K cierra y restaura la pausa anterior", not _ranking.panel_ranking.visible and not paused)

	_ranking.free()
	print("Total: %d | PASAN: %d | FALLAN: %d" % [_pasan + _fallan, _pasan, _fallan])
	quit(0 if _fallan == 0 else 1)

func _probar_orden(nombre: String, puntajes: Array[int], esperados: Array[int]) -> void:
	var entrada: Array[Dictionary] = []
	for puntaje in puntajes:
		entrada.append({"puntaje": puntaje})
	var obtenidos: Array[int] = []
	for fila in _ranking.quicksort_ranking(entrada):
		obtenidos.append(fila["puntaje"])
	_assert(nombre, obtenidos == esperados)

func _enviar_tecla(tecla: Key) -> void:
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
