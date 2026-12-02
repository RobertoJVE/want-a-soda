class_name WaveManager
extends Node

signal estado_cola_cambio(programados: Array, ejecutados: Array, pendientes: int)
signal enemigo_creado(enemigo: Node)
signal fase_jefes_iniciada(jefes: Array)

const SpawnQueueScript = preload("res://scripts/algorithms/spawn_queue.gd")
const ENEMIGO_ESCENA = preload("res://enemigo(gordo_bolito).tscn")
const ENEMIGO_TENCHIS_ESCENA = preload("res://enemigo_tenchis.tscn")
const ENEMIGO_MUSCULOSO_ESCENA = preload("res://enemigo_marero_musculoso.tscn")
const JEFE_CARLOS_ESCENA = preload("res://jefe_carlos_mario.tscn")
const PantallaVictoriaScript = preload("res://scripts/ui/pantalla_victoria.gd")
const TIEMPO_FASE_JEFES_S := 300.0
const MAX_SPAWNS_PER_FRAME := 5
const MAX_ACTIVE_ENEMIES := 70
const DISTANCIA_MINIMA_SPAWN := 30.0
const INTENTOS_POSICION_SPAWN := 32

@export var radio_spawn: float = 320.0
@export var radio_spawn_vertical: float = 190.0
@export var modo_continuo := false
@export_range(0.0, 1.0, 0.05) var probabilidad_tenchis: float = 0.35

var numero_oleada := 1
var fase_jefes_activa := false
var jefes_activos: Array[Node] = []
var _pantalla_victoria: Node

var _cola = SpawnQueueScript.new()
var _programados: Array[String] = []
var _ejecutados: Array[String] = []
var _tiempo_s := 0.0
var _tiempo_partida_s := 0.0
var _ultimo_evento := "—"
var _ultimo_evento_data: Dictionary = {}

func _ready() -> void:
	if modo_continuo:
		_preparar_oleada_inicial()
	else:
		preparar_oleada_demo()
	_emitir_estado.call_deferred()

func _process(delta: float) -> void:
	if fase_jefes_activa:
		return
	_tiempo_partida_s += maxf(delta, 0.0)
	if modo_continuo and _tiempo_partida_s >= TIEMPO_FASE_JEFES_S and not _es_happy_hour():
		iniciar_fase_jefes()
		return
	avanzar_tiempo(delta)
	if modo_continuo and _cola.is_empty():
		_preparar_siguiente_oleada()

func _es_happy_hour() -> bool:
	return get_parent() != null and get_parent().has_node("HappyHour")

## Al minuto 5: detiene oleadas, elimina enemigos y saca por detrás a Carlos Mario Vampiro.
func iniciar_fase_jefes() -> Array[Node]:
	if not is_inside_tree() or _es_happy_hour() or get_tree().paused:
		return []
	if fase_jefes_activa:
		return jefes_activos.duplicate()

	_tiempo_partida_s = maxf(_tiempo_partida_s, TIEMPO_FASE_JEFES_S)
	fase_jefes_activa = true
	jefes_activos.clear()

	# 1. Vaciar la cola de oleadas pendientes
	_cola.clear()
	_programados.clear()
	_ejecutados.clear()
	_ultimo_evento = "FASE DE JEFES"
	_ultimo_evento_data.clear()

	# 2. Eliminar todos los enemigos activos dejando solo a Amado Neftalí
	for enemigo in get_tree().get_nodes_in_group("enemigo"):
		if is_instance_valid(enemigo) and not enemigo.is_queued_for_deletion():
			enemigo.remove_from_group("enemigo")
			enemigo.queue_free()

	# 3. Preparar menú final GANASTE y aviso
	var escena := get_parent()
	if escena != null and (_pantalla_victoria == null or not is_instance_valid(_pantalla_victoria)):
		_pantalla_victoria = escena.get_node_or_null("PantallaVictoria")
		if _pantalla_victoria == null:
			_pantalla_victoria = PantallaVictoriaScript.new()
			escena.add_child(_pantalla_victoria)

	if escena != null:
		var checkpoint := escena.get_node_or_null("CheckpointController")
		if checkpoint != null and checkpoint.has_method("mostrar_aviso"):
			checkpoint.mostrar_aviso("¡MINUTO 5! APARECE CARLOS MARIO VAMPIRO")

	# 4. Aparecer a Carlos Mario Vampiro desde atrás del jugador
	var jugador := get_tree().get_first_node_in_group("jugador") as Node2D
	var jefe := JEFE_CARLOS_ESCENA.instantiate()
	jefe.set("indice_barra_hud", 0)
	if jugador != null:
		var pos := jugador.global_position + Vector2(-290.0, 0.0)
		pos.y = clampf(pos.y, 345.0, 720.0)
		jefe.global_position = pos
	else:
		jefe.global_position = Vector2(450.0, 500.0)
	get_parent().add_child(jefe)
	jefes_activos.append(jefe)
	enemigo_creado.emit(jefe)
	if jefe.has_signal("jefe_derrotado"):
		jefe.jefe_derrotado.connect(_on_jefe_derrotado)
	elif jefe.has_signal("muerte_real"):
		jefe.muerte_real.connect(func(_id: int): _on_jefe_derrotado(jefe))

	_emitir_estado()
	fase_jefes_iniciada.emit(jefes_activos.duplicate())
	return jefes_activos.duplicate()

func _on_jefe_derrotado(jefe: Node) -> void:
	jefes_activos.erase(jefe)
	var quedan_vivos := false
	for j in jefes_activos:
		if is_instance_valid(j) and not j.is_queued_for_deletion():
			quedan_vivos = true
			break
	if not quedan_vivos and _pantalla_victoria != null and is_instance_valid(_pantalla_victoria):
		_pantalla_victoria.mostrar_victoria.call_deferred()

func obtener_max_enemigos_actual() -> int:
	var minutos_transcurridos := int(floor(_tiempo_partida_s / 60.0))
	return mini(MAX_ACTIVE_ENEMIES, 20 + minutos_transcurridos * 10)

func preparar_oleada_demo() -> void:
	numero_oleada = 1
	_tiempo_partida_s = 0.0
	var eventos: Array[Dictionary] = [
		{"id": "W01", "sequence": 1, "time_s": 1.0, "type": "spawn", "count": 1, "angle": 0.00},
		{"id": "W02", "sequence": 2, "time_s": 2.0, "type": "spawn", "count": 1, "angle": 0.55},
		{"id": "W03", "sequence": 3, "time_s": 2.0, "type": "warning_spawn", "count": 1, "angle": 1.10, "message": "¡Oleada en camino!"},
		{"id": "W04", "sequence": 4, "time_s": 3.0, "type": "spawn", "count": 1, "angle": 2.75},
		{"id": "W05", "sequence": 5, "time_s": 4.0, "type": "spawn", "count": 1, "angle": 3.40},
	]
	programar_eventos(eventos)

func _preparar_oleada_inicial() -> void:
	numero_oleada = 1
	_tiempo_partida_s = 0.0
	var eventos: Array[Dictionary] = [
		{"id": "W01", "sequence": 1, "time_s": 1.0, "type": "spawn", "count": 2, "angle": randf() * TAU, "random_angle": true, "enemy": "bolito"},
		{"id": "W02", "sequence": 2, "time_s": 2.0, "type": "spawn", "count": 2, "angle": randf() * TAU, "random_angle": true, "enemy": "bolito"},
		{"id": "W03", "sequence": 3, "time_s": 2.5, "type": "warning_spawn", "count": 1, "angle": randf() * TAU, "random_angle": true, "enemy": "tenchis", "message": "¡Cuidado, ahí viene la Tenchis!"},
		{"id": "W04", "sequence": 4, "time_s": 3.5, "type": "spawn", "count": 2, "angle": randf() * TAU, "random_angle": true, "enemy": "bolito"},
		{"id": "W05", "sequence": 5, "time_s": 4.5, "type": "spawn", "count": 2, "angle": randf() * TAU, "random_angle": true, "enemy": "tenchis"},
	]
	programar_eventos(eventos)

func _preparar_siguiente_oleada() -> void:
	numero_oleada += 1
	var minutos := int(floor(_tiempo_partida_s / 60.0))
	var eventos: Array[Dictionary] = []
	var cantidad_por_evento := mini(2 + minutos + floori(float(numero_oleada - 1) / 3.0), 10)
	var intervalo_spawn := maxf(0.35, 1.0 - float(minutos) * 0.13)

	for i in range(6):
		var es_tenchis := (i == 2) or (randf() < probabilidad_tenchis)
		var angulo_base := (float(i) * TAU / 6.0) + randf_range(-0.45, 0.45)
		var evento := {
			"id": "W%02d-%02d" % [numero_oleada, i + 1],
			"sequence": i + 1,
			"time_s": 0.6 + float(i) * intervalo_spawn,
			"type": "warning_spawn" if i == 2 else "spawn",
			"count": cantidad_por_evento,
			"angle": fposmod(angulo_base, TAU),
			"random_angle": true,
			"enemy": "tenchis" if es_tenchis else ("musculoso" if i == 4 else "bolito"),
		}
		if i == 2:
			evento["message"] = "¡Oleada %d en 360°!" % numero_oleada
		eventos.append(evento)
	programar_eventos(eventos)

## Rechaza eventos fuera de orden para preservar FIFO por (time_s, sequence).
func programar_eventos(eventos: Array[Dictionary]) -> bool:
	var vistos := {}
	var tiempo_anterior := -1.0
	var secuencia_anterior := -1
	for evento in eventos:
		if not evento.has_all(["id", "sequence", "time_s", "type", "count", "angle"]):
			return false
		var id := str(evento["id"])
		var secuencia := int(evento["sequence"])
		var tiempo := float(evento["time_s"])
		var tipo := str(evento["type"])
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
		var pendiente := evento.duplicate(true)
		pendiente["remaining"] = int(evento["count"])
		_cola.enqueue(pendiente)
		_programados.append(str(evento["id"]))
	_emitir_estado()
	return true

func avanzar_tiempo(delta: float) -> int:
	_tiempo_s += maxf(delta, 0.0)
	return procesar_eventos_pendientes()

func procesar_eventos_pendientes() -> int:
	var generados := 0
	while generados < MAX_SPAWNS_PER_FRAME and _procesar_un_spawn(false):
		generados += 1
	return generados

## Punto de prueba: ejecuta un spawn sin esperar el reloj.
func despachar_siguiente_evento() -> Dictionary:
	var completados := _ejecutados.size()
	if not _procesar_un_spawn(true):
		return {}
	if _ejecutados.size() > completados:
		return _ultimo_evento_data.duplicate(true)
	return {}

func _seleccionar_escena_enemigo(evento: Dictionary) -> PackedScene:
	var tipo_enemigo := str(evento.get("enemy", ""))
	if tipo_enemigo == "musculoso":
		return ENEMIGO_MUSCULOSO_ESCENA
	if tipo_enemigo == "tenchis":
		return ENEMIGO_TENCHIS_ESCENA
	if tipo_enemigo == "bolito":
		return ENEMIGO_ESCENA
	return ENEMIGO_ESCENA

func _calcular_posicion_spawn_360(jugador: Node2D, evento: Dictionary, intento: int) -> Vector2:
	var indice_en_evento := int(evento["count"]) - int(evento["remaining"])
	var angulo: float
	if bool(evento.get("random_angle", false)):
		angulo = randf() * TAU
	else:
		var desplazamiento := float(indice_en_evento) - (float(evento["count"]) - 1.0) / 2.0
		angulo = float(evento["angle"]) + desplazamiento * 0.25
		angulo += float(intento) * TAU / INTENTOS_POSICION_SPAWN

	var direccion := Vector2.from_angle(angulo)
	var posicion: Vector2 = jugador.global_position + Vector2(direccion.x * radio_spawn, direccion.y * radio_spawn_vertical)
	posicion.y = clampf(posicion.y, 355.0, 735.0)

	if posicion.distance_to(jugador.global_position) < 170.0:
		var lado := -1.0 if direccion.x < 0.0 else 1.0
		posicion.x = jugador.global_position.x + lado * radio_spawn

	return posicion

func _procesar_un_spawn(ignorar_tiempo: bool) -> bool:
	if fase_jefes_activa or _cola.is_empty() or not is_inside_tree():
		return false
	var evento: Dictionary = _cola.peek()
	if not ignorar_tiempo and float(evento["time_s"]) > _tiempo_s:
		return false
	var jugador = get_tree().get_first_node_in_group("jugador") as Node2D
	var activos := get_tree().get_nodes_in_group("enemigo")
	if jugador == null or activos.size() >= obtener_max_enemigos_actual():
		return false

	var posicion := Vector2.ZERO
	var disponible := false
	for intento in range(INTENTOS_POSICION_SPAWN):
		posicion = _calcular_posicion_spawn_360(jugador, evento, intento)
		disponible = true
		for enemigo in activos:
			if enemigo is Node2D and posicion.distance_to(enemigo.global_position) < DISTANCIA_MINIMA_SPAWN:
				disponible = false
				break
		if disponible:
			break
	if not disponible:
		return false # Reintentar el mismo evento sin consumirlo.

	var escena_enemigo := _seleccionar_escena_enemigo(evento)
	var nuevo_enemigo = escena_enemigo.instantiate()
	nuevo_enemigo.global_position = posicion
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

func obtener_tiempo_partida_s() -> float:
	return _tiempo_partida_s

func contar_eventos_de_tipo(tipo: String) -> int:
	var cantidad := 0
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
	var mins := int(floor(_tiempo_partida_s / 60.0))
	var segs := int(_tiempo_partida_s) % 60
	var activos := get_tree().get_nodes_in_group("enemigo").size()
	var max_actual := obtener_max_enemigos_actual()
	if texto_oleada:
		if fase_jefes_activa:
			texto_oleada.text = "FASE DE JEFES | %02d:%02d | Jefes: %d" % [mins, segs, jefes_activos.size()]
		else:
			texto_oleada.text = "Oleada %d | %02d:%02d | Enemigos: %d/%d" % [numero_oleada, mins, segs, activos, max_actual]
	if texto:
		var ejecutados_texto := "—" if _ejecutados.is_empty() else " → ".join(_ejecutados)
		var frente := obtener_frente()
		var siguiente := "—" if frente.is_empty() else "%s a %.1f s (%d restante)" % [frente["id"], frente["time_s"], frente["remaining"]]
		texto.text = "FIFO — Programados: %s\nEjecutados: %s | Pendientes: %d | Max: %d\nSiguiente: %s | Último: %s" % [
			" → ".join(_programados), ejecutados_texto, _cola.size(), max_actual, siguiente, _ultimo_evento,
		]
