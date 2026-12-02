extends Node

var enemigo_escena = preload("res://enemigo(gordo_bolito).tscn")
var radio_spawn = 700 # Distancia para que nazcan fuera de la pantalla

<<<<<<< Updated upstream
func _on_timer_timeout():
	var jugador = get_tree().get_first_node_in_group("jugador")
	if jugador == null:
		return # Si Amado no está, no generamos enemigos
		
	var nuevo_enemigo = enemigo_escena.instantiate()
	
	# Calcular un ángulo aleatorio en un círculo de 360 grados
	var angulo_aleatorio = randf() * TAU 
	
	# Determinar el punto exacto alrededor del jugador usando trigonometría
	var direccion = Vector2(cos(angulo_aleatorio), sin(angulo_aleatorio))
	nuevo_enemigo.global_position = jugador.global_position + (direccion * radio_spawn)
	
	get_parent().add_child(nuevo_enemigo)
=======
const SpawnQueueScript = preload("res://scripts/algorithms/spawn_queue.gd")
const ENEMIGO_GORDO_ESCENA: PackedScene = preload("res://enemigo(gordo_bolito).tscn")
const RUTA_TENCHIS := "res://enemigo_tenchis.tscn"

const MAX_SPAWNS_PER_FRAME := 4
const MAX_ACTIVE_ENEMIES := 50
const DISTANCIA_RECICLAJE_X := 920.0

@export var radio_spawn: float = 640.0
@export var modo_continuo: bool = true

var numero_oleada: int = 1
var _escena_tenchis: PackedScene = null
var _tiempo_supervivencia: float = 0.0
var _ultimo_segundo_mostrado: int = -1
var _contador_lotes: int = 0
var _timer_reciclaje: float = 0.0

var _cola = SpawnQueueScript.new()
var _programados: Array[String] = []
var _ejecutados: Array[String] = []
var _tiempo_s: float = 0.0
var _ultimo_evento: String = "—"
var _ultimo_evento_data: Dictionary = {}

func _ready() -> void:
	if ResourceLoader.exists(RUTA_TENCHIS):
		_escena_tenchis = load(RUTA_TENCHIS) as PackedScene
	preparar_oleada_demo()
	call_deferred("_actualizar_hud_tiempo")

func _process(delta: float) -> void:
	_tiempo_supervivencia += maxf(delta, 0.0)
	avanzar_tiempo(delta)

	var segundo_actual: int = int(_tiempo_supervivencia)
	if segundo_actual != _ultimo_segundo_mostrado:
		_ultimo_segundo_mostrado = segundo_actual
		_actualizar_hud_tiempo()

	_timer_reciclaje += delta
	if _timer_reciclaje >= 0.35:
		_timer_reciclaje = 0.0
		_reciclar_enemigos_rezagados()

	if modo_continuo and _cola.is_empty():
		_programar_lote_vampire_survivors()

func _obtener_limite_enemigos_actual() -> int:
	if _tiempo_supervivencia < 60.0:
		return 20
	elif _tiempo_supervivencia < 120.0:
		return 30
	elif _tiempo_supervivencia < 180.0:
		return 40
	else:
		return 50

func _formatear_tiempo(segundos: float) -> String:
	var total_seg: int = int(floor(segundos))
	var minutos: int = total_seg / 60
	var segs: int = total_seg % 60
	return "%02d:%02d" % [minutos, segs]

func _actualizar_hud_tiempo() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var hud := get_tree().current_scene.get_node_or_null("HUD")
	var texto_oleada := get_tree().current_scene.get_node_or_null("HUD/TextoOleada") as Label
	if hud == null or texto_oleada == null:
		return

	texto_oleada.text = "Oleada %d (Máx: %d)" % [numero_oleada, _obtener_limite_enemigos_actual()]

	var texto_tiempo := hud.get_node_or_null("TextoTiempo") as Label
	if texto_tiempo == null:
		texto_tiempo = texto_oleada.duplicate() as Label
		texto_tiempo.name = "TextoTiempo"
		texto_tiempo.autowrap_mode = TextServer.AUTOWRAP_OFF
		hud.add_child(texto_tiempo)

	texto_tiempo.text = "|  Tiempo: %s" % _formatear_tiempo(_tiempo_supervivencia)
	texto_tiempo.position = Vector2(
		texto_oleada.position.x + texto_oleada.get_minimum_size().x + 16.0,
		texto_oleada.position.y
	)

func preparar_oleada_demo() -> void:
	numero_oleada = 1
	_contador_lotes = 1
	var eventos: Array[Dictionary] = [
		{"id": "W01", "sequence": 1, "time_s": 0.7, "type": "spawn", "count": 1, "angle": 0.00, "enemigo": "gordo"},
		{"id": "W02", "sequence": 2, "time_s": 2.1, "type": "spawn", "count": 1, "angle": 1.25, "enemigo": "gordo"},
		{"id": "W03", "sequence": 3, "time_s": 3.5, "type": "warning_spawn", "count": 1, "angle": 2.50, "enemigo": "tenchis", "message": "¡Tenchis en camino!"},
		{"id": "W04", "sequence": 4, "time_s": 4.9, "type": "spawn", "count": 2, "angle": 3.75, "enemigo": "gordo"},
		{"id": "W05", "sequence": 5, "time_s": 6.3, "type": "spawn", "count": 1, "angle": 5.00, "enemigo": "tenchis"},
	]
	programar_eventos(eventos)

func _programar_lote_vampire_survivors() -> void:
	_contador_lotes += 1
	numero_oleada = 1 + int(_tiempo_supervivencia / 60.0)

	var limite_actual: int = _obtener_limite_enemigos_actual()
	var cantidad_base: int = 1
	var intervalo_spawn: float = 1.15

	if limite_actual == 20:
		cantidad_base = 1
		intervalo_spawn = 1.15
	elif limite_actual == 30:
		cantidad_base = 2
		intervalo_spawn = 0.95
	elif limite_actual == 40:
		cantidad_base = 2
		intervalo_spawn = 0.78
	else:
		cantidad_base = 3
		intervalo_spawn = 0.62

	var intensidad: float = clampf(_tiempo_supervivencia / 240.0, 0.0, 1.0)
	var eventos: Array[Dictionary] = []
	var angulo_base: float = randf() * TAU

	for i in range(6):
		var prob_tenchis: float = lerpf(0.25, 0.48, intensidad)
		var tipo_enemigo: String = "tenchis" if randf() < prob_tenchis else "gordo"
		var extra: int = 1 if (tipo_enemigo == "tenchis" and limite_actual >= 40 and i % 3 == 0) else 0

		var evento: Dictionary = {
			"id": "VS%02d-%02d" % [_contador_lotes, i + 1],
			"sequence": i + 1,
			"time_s": float(i + 1) * intervalo_spawn,
			"type": "warning_spawn" if (i == 0 and _contador_lotes % 4 == 0) else "spawn",
			"count": mini(4, cantidad_base + extra),
			"angle": angulo_base + (float(i) * TAU / 6.0) + randf_range(-0.20, 0.20),
			"enemigo": tipo_enemigo
		}
		if evento["type"] == "warning_spawn":
			evento["message"] = "¡La colonia se está llenando! (Tope: %d)" % limite_actual
		eventos.append(evento)

	programar_eventos(eventos)

func programar_eventos(eventos: Array[Dictionary]) -> bool:
	var vistos := {}
	var tiempo_anterior: float = -1.0
	var secuencia_anterior: int = -1
	for evento in eventos:
		if not evento.has_all(["id", "sequence", "time_s", "type", "count", "angle"]):
			return false
		var id: String = str(evento["id"])
		var secuencia: int = int(evento["sequence"])
		var tiempo: float = float(evento["time_s"])
		var tipo: String = str(evento["type"])
		if id.is_empty() or vistos.has(id) or secuencia <= 0 or tiempo < 0.0 or int(evento["count"]) < 1:
			return false
		if tipo != "spawn" and tipo != "warning_spawn":
			return false
		if tiempo < tiempo_anterior or (tiempo == tiempo_anterior and secuencia <= secuencia_anterior):
			return false
		vistos[id] = true
		tiempo_anterior = tiempo
		secuencia_anterior = secuencia

	_cola.clear()
	_programados.clear()
	_ejecutados.clear()
	_tiempo_s = 0.0
	_ultimo_evento = "—"
	_ultimo_evento_data.clear()

	for evento in eventos:
		var pendiente: Dictionary = evento.duplicate(true)
		pendiente["remaining"] = int(evento["count"])
		_cola.enqueue(pendiente)
		_programados.append(str(evento["id"]))

	_emitir_estado()
	return true

func avanzar_tiempo(delta: float) -> int:
	_tiempo_s += maxf(delta, 0.0)
	return procesar_eventos_pendientes()

func procesar_eventos_pendientes() -> int:
	var generados: int = 0
	while generados < MAX_SPAWNS_PER_FRAME and _procesar_un_spawn(false):
		generados += 1
	return generados

func despachar_siguiente_evento() -> Dictionary:
	var completados: int = _ejecutados.size()
	if not _procesar_un_spawn(true):
		return {}
	if _ejecutados.size() > completados:
		return _ultimo_evento_data.duplicate(true)
	return {}

func _calcular_posicion_alrededor_jugador(jugador: Node2D, angulo_base: float, desplazamiento: float) -> Vector2:
	var angulo_spawn: float = angulo_base + desplazamiento * 0.35
	var vel_jugador: Vector2 = Vector2.ZERO
	if jugador is CharacterBody2D:
		vel_jugador = (jugador as CharacterBody2D).velocity

	if vel_jugador.length() > 20.0:
		var ang_mov: float = vel_jugador.angle()
		var r: float = randf()
		if r < 0.55:
			angulo_spawn = ang_mov + randf_range(-0.75, 0.75) + desplazamiento * 0.18
		elif r < 0.85:
			var lado: float = 1.0 if randf() < 0.5 else -1.0
			angulo_spawn = ang_mov + lado * randf_range(0.85, 2.15)
		else:
			angulo_spawn = ang_mov + PI + randf_range(-0.70, 0.70)
	else:
		angulo_spawn = randf() * TAU

	var direccion: Vector2 = Vector2.from_angle(angulo_spawn)
	var dist_x: float = randf_range(600.0, 710.0)
	var dist_y: float = randf_range(230.0, 350.0)
	var posicion: Vector2 = jugador.global_position + Vector2(direccion.x * dist_x, direccion.y * dist_y)
	posicion.y = clampf(posicion.y, 355.0, 735.0)
	return posicion

func _reciclar_enemigos_rezagados() -> void:
	if not is_inside_tree():
		return
	var jugador := get_tree().get_first_node_in_group("jugador") as Node2D
	if jugador == null:
		return

	for nodo in get_tree().get_nodes_in_group("enemigo"):
		if not is_instance_valid(nodo) or nodo.is_queued_for_deletion() or not (nodo is Node2D):
			continue
		var enemigo := nodo as Node2D
		if absf(enemigo.global_position.x - jugador.global_position.x) > DISTANCIA_RECICLAJE_X:
			enemigo.global_position = _calcular_posicion_alrededor_jugador(jugador, randf() * TAU, 0.0)

func _procesar_un_spawn(ignorar_tiempo: bool) -> bool:
	if _cola.is_empty() or not is_inside_tree():
		return false
	var evento: Dictionary = _cola.peek()
	if not ignorar_tiempo and float(evento["time_s"]) > _tiempo_s:
		return false

	var jugador := get_tree().get_first_node_in_group("jugador") as Node2D
	var limite_activo: int = _obtener_limite_enemigos_actual()
	if jugador == null or get_tree().get_nodes_in_group("enemigo").size() >= limite_activo:
		return false

	var escena_a_instanciar: PackedScene = ENEMIGO_GORDO_ESCENA
	if str(evento.get("enemigo", "gordo")) == "tenchis" and _escena_tenchis != null:
		escena_a_instanciar = _escena_tenchis

	var nuevo_enemigo = escena_a_instanciar.instantiate()
	var indice_en_evento: int = int(evento["count"]) - int(evento["remaining"])
	var desplazamiento: float = float(indice_en_evento) - (float(evento["count"]) - 1.0) / 2.0

	nuevo_enemigo.global_position = _calcular_posicion_alrededor_jugador(
		jugador,
		float(evento["angle"]),
		desplazamiento
	)
	get_parent().add_child(nuevo_enemigo)
	enemigo_creado.emit(nuevo_enemigo)

	evento["remaining"] = int(evento["remaining"]) - 1
	if int(evento["remaining"]) == 0:
		_cola.dequeue()
		_ejecutados.append(str(evento["id"]))
		_ultimo_evento_data = evento.duplicate(true)
		_ultimo_evento = "%s: %s" % [evento["id"], evento.get("message", "enemigo generado")]
	_emitir_estado()
	return true

func obtener_orden_programado() -> Array[String]:
	return _programados.duplicate()

func obtener_orden_ejecutado() -> Array[String]:
	return _ejecutados.duplicate()

func pendientes() -> int:
	return _cola.size()

func obtener_frente() -> Dictionary:
	return {} if _cola.is_empty() else _cola.peek().duplicate(true)

func obtener_tiempo_s() -> float:
	return _tiempo_s

func obtener_tiempo_supervivencia() -> float:
	return _tiempo_supervivencia

func contar_eventos_de_tipo(tipo: String) -> int:
	var cantidad: int = 0
	for evento in _cola.snapshot():
		if evento["type"] == tipo:
			cantidad += 1
	return cantidad

func _emitir_estado() -> void:
	estado_cola_cambio.emit(_programados.duplicate(), _ejecutados.duplicate(), _cola.size())
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var texto = get_tree().current_scene.get_node_or_null("HUD/PanelCheckpoint/TextoCola")
	var texto_oleada = get_tree().current_scene.get_node_or_null("HUD/TextoOleada")
	if texto_oleada:
		texto_oleada.text = "Oleada %d (Máx: %d)" % [numero_oleada, _obtener_limite_enemigos_actual()]
	if texto:
		var ejecutados_texto: String = "—" if _ejecutados.is_empty() else " → ".join(_ejecutados)
		var frente := obtener_frente()
		var siguiente := "—" if frente.is_empty() else "%s a %.1f s (%d restante)" % [frente["id"], frente["time_s"], frente["remaining"]]
		texto.text = "FIFO — Programados: %s\nEjecutados: %s | Pendientes: %d\nSiguiente: %s | Último: %s" % [
			" → ".join(_programados), ejecutados_texto, _cola.size(), siguiente, _ultimo_evento,
		]
>>>>>>> Stashed changes
