class_name TaserRecursivo
extends Node2D

const MAX_TARGETS := 8

@export var dano: int = 10
@export var max_targets: int = 3
@export var alcance_salto: float = 360.0

var ultimo_resultado: Array[Node] = []

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T:
		disparar()

func _on_timer_timeout() -> void:
	disparar()

func disparar() -> Array[Node]:
	var jugador = get_tree().get_first_node_in_group("jugador")
	if jugador == null:
		ultimo_resultado = []
		_actualizar_hud("TASER — 0 objetivos (sin jugador)")
		return ultimo_resultado
	var candidatos: Array[Node] = []
	for nodo in get_tree().get_nodes_in_group("enemigo"):
		if is_instance_valid(nodo) and nodo.has_method("recibir_dano"):
			candidatos.append(nodo)
	ultimo_resultado = ejecutar_cadena(jugador.global_position, candidatos)
	_dibujar_cadena(jugador.global_position, ultimo_resultado)
	_actualizar_hud("TASER — objetivos: %d/%d" % [ultimo_resultado.size(), clampi(max_targets, 0, MAX_TARGETS)])
	return ultimo_resultado

func ejecutar_cadena(origen: Vector2, candidatos: Array[Node]) -> Array[Node]:
	var visitados: Dictionary = {}
	var resultado: Array[Node] = []
	var primero := _buscar_mas_cercano(origen, candidatos, visitados)
	_encadenar_recursivo(
		primero,
		candidatos,
		visitados,
		clampi(max_targets, 0, MAX_TARGETS),
		resultado
	)
	return resultado

func _encadenar_recursivo(
	actual: Node,
	candidatos: Array[Node],
	visitados: Dictionary,
	restantes: int,
	resultado: Array[Node]
) -> void:
	# Casos base: se alcanzó el límite o ya no existe un objetivo válido.
	if restantes <= 0 or actual == null or not is_instance_valid(actual):
		return
	var id := actual.get_instance_id()
	if visitados.has(id):
		return
	visitados[id] = true
	actual.recibir_dano(dano)
	resultado.append(actual)
	# Paso recursivo: buscar el vecino no visitado y resolver el resto.
	var siguiente := _buscar_mas_cercano(actual.global_position, candidatos, visitados)
	if siguiente != null and actual.global_position.distance_to(siguiente.global_position) > alcance_salto:
		siguiente = null
	_encadenar_recursivo(siguiente, candidatos, visitados, restantes - 1, resultado)

func _buscar_mas_cercano(
	origen: Vector2,
	candidatos: Array[Node],
	visitados: Dictionary
) -> Node:
	var elegido: Node = null
	var distancia_elegida := INF
	for candidato in candidatos:
		if not is_instance_valid(candidato) or visitados.has(candidato.get_instance_id()):
			continue
		var distancia := origen.distance_to(candidato.global_position)
		if distancia < distancia_elegida:
			distancia_elegida = distancia
			elegido = candidato
	return elegido

func _dibujar_cadena(origen: Vector2, objetivos: Array[Node]) -> void:
	if objetivos.is_empty():
		return
	var linea := Line2D.new()
	linea.width = 7.0
	linea.default_color = Color(0.2, 0.9, 1.0, 0.95)
	linea.z_index = 20
	linea.add_point(to_local(origen))
	for objetivo in objetivos:
		if is_instance_valid(objetivo):
			linea.add_point(to_local(objetivo.global_position))
	add_child(linea)
	var tween := linea.create_tween()
	tween.tween_property(linea, "modulate:a", 0.0, 0.35)
	tween.tween_callback(linea.queue_free)

func _actualizar_hud(mensaje: String) -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var texto = get_tree().current_scene.get_node_or_null("HUD/PanelCheckpoint/TextoTaser")
	if texto:
		texto.text = mensaje
