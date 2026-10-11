class_name WaveManager
extends Node

signal estado_cola_cambio(programados: Array, ejecutados: Array, pendientes: int)

const SpawnQueueScript = preload("res://scripts/algorithms/spawn_queue.gd")
const ENEMIGO_ESCENA = preload("res://enemigo(gordo_bolito).tscn")

@export var radio_spawn: float = 260.0

var _cola = SpawnQueueScript.new()
var _programados: Array[String] = []
var _ejecutados: Array[String] = []

func _ready() -> void:
	preparar_oleada_demo()

func preparar_oleada_demo() -> void:
	_cola.clear()
	_programados.clear()
	_ejecutados.clear()
	var eventos := [
		{"id": "W01", "sequence": 1, "angle": 0.00},
		{"id": "W02", "sequence": 2, "angle": 0.55},
		{"id": "W03", "sequence": 3, "angle": 1.10},
		{"id": "W04", "sequence": 4, "angle": 2.75},
		{"id": "W05", "sequence": 5, "angle": 3.40},
	]
	for evento in eventos:
		_cola.enqueue(evento)
		_programados.append(evento["id"])
	_emitir_estado()
	print("FIFO programado: ", " -> ".join(_programados))

func _on_timer_timeout() -> void:
	despachar_siguiente_evento()

func despachar_siguiente_evento() -> Dictionary:
	if _cola.is_empty():
		_emitir_estado()
		return {}
	var evento: Dictionary = _cola.dequeue()
	_ejecutados.append(evento["id"])
	var jugador = get_tree().get_first_node_in_group("jugador")
	if jugador != null:
		var nuevo_enemigo = ENEMIGO_ESCENA.instantiate()
		var direccion := Vector2.from_angle(float(evento["angle"]))
		nuevo_enemigo.global_position = jugador.global_position + direccion * radio_spawn
		get_parent().add_child(nuevo_enemigo)
	print("FIFO ejecutado #%d: %s" % [evento["sequence"], evento["id"]])
	_emitir_estado()
	return evento

func obtener_orden_programado() -> Array[String]:
	return _programados.duplicate()

func obtener_orden_ejecutado() -> Array[String]:
	return _ejecutados.duplicate()

func pendientes() -> int:
	return _cola.size()

func _emitir_estado() -> void:
	estado_cola_cambio.emit(
		_programados.duplicate(),
		_ejecutados.duplicate(),
		_cola.size()
	)
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var texto = get_tree().current_scene.get_node_or_null("HUD/PanelCheckpoint/TextoCola")
	if texto:
		var ejecutados_texto := "—" if _ejecutados.is_empty() else " → ".join(_ejecutados)
		texto.text = "FIFO — Programados: %s\nEjecutados: %s | Pendientes: %d" % [
			" → ".join(_programados),
			ejecutados_texto,
			_cola.size(),
		]
