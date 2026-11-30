extends Node2D

var grafo_tactico = Grafo.new()
var estado = EstadoMundo.new()

# Configuración de la cuadrícula táctica sobre la calle (alineada con MapaHorizontal)
const PASO_CELDA := 55.0
const RADIO_EVASION_BOLITO := 82.0
const CALLE_Y_MIN := 275.0
const CALLE_Y_MAX := 755.0

var obstaculos_rect: Array[Rect2] = []
var linea_guia: Line2D
var paquete_cigarros: Control
var pos_cigarros: Vector2
var label_alerta: Label
var label_estado: Label
var cigarros_recogidos := 0
var id_paquete_actual := ""
var _tiempo_recalculo := 0.0

@onready var jugador = get_node_or_null("Jugador(Amado Neftali)")
@onready var mission_controller = get_node_or_null("MissionController")

func _ready():
	_crear_hud_alerta()

	linea_guia = Line2D.new()
	linea_guia.width = 5.0
	linea_guia.default_color = Color(1.0, 0.9, 0.1, 0.95)
	linea_guia.joint_mode = Line2D.LINE_JOINT_ROUND
	linea_guia.begin_cap_mode = Line2D.LINE_CAP_ROUND
	linea_guia.end_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(linea_guia)

	_cargar_obstaculos_del_mapa()

	var base_pos = jugador.global_position if jugador != null else Vector2(800, 480)
	var pos_inicial_cigarros = _buscar_posicion_libre(base_pos.x + 560.0, base_pos.y)
	_crear_paquete_cigarros(pos_inicial_cigarros)

func _cargar_obstaculos_del_mapa() -> void:
	obstaculos_rect.clear()
	var mapa = get_node_or_null("MapaHorizontal")
	if mapa == null:
		return

	for col in mapa.find_children("*", "CollisionShape2D", true, false):
		if col.shape == null:
			continue
		var padre = col.get_parent()
		if padre != null and (padre.name == "BordeSuperior" or padre.name == "BordeInferior"):
			continue

		var tamano := Vector2.ZERO
		if col.shape is RectangleShape2D:
			tamano = col.shape.size
		elif col.shape is CapsuleShape2D:
			tamano = Vector2(col.shape.radius * 2.0, col.shape.height)

		if absf(sin(col.global_rotation)) > 0.7:
			tamano = Vector2(tamano.y, tamano.x)

		tamano *= col.global_scale.abs()
		var rect := Rect2(col.global_position - tamano / 2.0, tamano)
		obstaculos_rect.append(rect)

func _buscar_posicion_libre(x_objetivo: float, y_preferida: float) -> Vector2:
	var candidato := Vector2(x_objetivo, clampf(y_preferida, CALLE_Y_MIN + 40.0, CALLE_Y_MAX - 40.0))
	for intento in range(15):
		var choca := false
		for rect in obstaculos_rect:
			if rect.grow(55.0).has_point(candidato):
				choca = true
				break
		if not choca:
			return candidato
		candidato.y = randf_range(CALLE_Y_MIN + 40.0, CALLE_Y_MAX - 40.0)
		if intento > 7:
			candidato.x += 75.0
	return candidato

func _crear_hud_alerta() -> void:
	var capa_hud = CanvasLayer.new()
	capa_hud.layer = 20
	add_child(capa_hud)

	label_alerta = Label.new()
	label_alerta.text = "⚠️ CAMINO BLOQUEADO, ELIMINA BOLITOS"
	label_alerta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_alerta.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label_alerta.offset_top = 48.0
	label_alerta.offset_bottom = 85.0
	label_alerta.add_theme_font_size_override("font_size", 22)
	label_alerta.add_theme_color_override("font_color", Color(1.0, 0.25, 0.2, 1.0))
	label_alerta.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	label_alerta.add_theme_constant_override("outline_size", 6)
	label_alerta.visible = false
	capa_hud.add_child(label_alerta)

	# Resumen en vivo del diccionario EstadoMundo (se crea por código para no tocar hud.tscn).
	label_estado = Label.new()
	label_estado.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	label_estado.offset_left = 12.0
	label_estado.offset_top = -58.0
	label_estado.offset_bottom = -8.0
	label_estado.add_theme_font_size_override("font_size", 15)
	label_estado.add_theme_color_override("font_color", Color(0.95, 0.95, 0.85, 1.0))
	label_estado.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	label_estado.add_theme_constant_override("outline_size", 5)
	capa_hud.add_child(label_estado)

# Muestra en pantalla lo que resumen y filtran las funciones propias de EstadoMundo.
func _actualizar_hud_estado() -> void:
	if label_estado == null:
		return
	var resumen: Dictionary = estado.resumen_estado()
	var objetivos: Array = estado.filtrar_zonas_por_soda()
	label_estado.text = "ESTADO DEL MUNDO — Cajas recogidas: %d | Objetivo activo: %s\nCeldas bloqueadas: %d/%d (bolitos cerca: %d) | Misiones premiadas: %d (+%d vida)" % [
		resumen["sodas_recolectadas"],
		", ".join(objetivos) if not objetivos.is_empty() else "ninguno",
		resumen["celdas_bloqueadas"],
		resumen["celdas_totales"],
		resumen["bolitos_cerca_de_la_ruta"],
		resumen["misiones_premiadas"],
		resumen["vida_por_misiones"],
	]

func _crear_paquete_cigarros(posicion: Vector2) -> void:
	pos_cigarros = posicion
	if paquete_cigarros != null and is_instance_valid(paquete_cigarros):
		paquete_cigarros.queue_free()

	paquete_cigarros = Control.new()
	paquete_cigarros.position = pos_cigarros - Vector2(14, 18)

	var cuerpo_blanco = ColorRect.new()
	cuerpo_blanco.size = Vector2(28, 36)
	cuerpo_blanco.color = Color(0.95, 0.95, 0.95, 1.0)
	paquete_cigarros.add_child(cuerpo_blanco)

	var tapa_roja = ColorRect.new()
	tapa_roja.size = Vector2(28, 12)
	tapa_roja.color = Color(0.85, 0.12, 0.12, 1.0)
	paquete_cigarros.add_child(tapa_roja)

	var texto = Label.new()
	texto.text = "CIGARROS"
	texto.position = Vector2(-22, -22)
	texto.add_theme_font_size_override("font_size", 12)
	texto.add_theme_color_override("font_color", Color(1.0, 0.95, 0.3, 1.0))
	texto.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	texto.add_theme_constant_override("outline_size", 4)
	paquete_cigarros.add_child(texto)

	add_child(paquete_cigarros)

	# Inserción: cada paquete tiene una clave única en el diccionario de objetivos.
	id_paquete_actual = "Paquete_Cigarros_%d" % (cigarros_recogidos + 1)
	estado.zonas[id_paquete_actual] = {
		"despejada": false,
		"bolitos": 0,
		"bloqueada": false,
		"soda": true
	}

func _process(delta: float) -> void:
	if jugador == null:
		return

	var pos_amado: Vector2 = jugador.global_position

	if pos_amado.distance_to(pos_cigarros) < 48.0:
		_recoger_paquete_cigarros()
		return

	_tiempo_recalculo += delta
	if _tiempo_recalculo < 0.08:
		if linea_guia.get_point_count() > 0:
			linea_guia.set_point_position(0, pos_amado)
		return
	_tiempo_recalculo = 0.0

	_cargar_obstaculos_del_mapa()
	_actualizar_ruta_tactica(pos_amado)

func _actualizar_ruta_tactica(pos_amado: Vector2) -> void:
	var enemigos: Array = _obtener_enemigos_activos()

	grafo_tactico = Grafo.new()
	estado.celdas.clear()

	var col_inicio := int(round(pos_amado.x / PASO_CELDA))
	var row_inicio := int(round(pos_amado.y / PASO_CELDA))
	var id_inicio := "%d_%d" % [col_inicio, row_inicio]

	var col_destino := int(round(pos_cigarros.x / PASO_CELDA))
	var row_destino := int(round(pos_cigarros.y / PASO_CELDA))
	var id_destino := "%d_%d" % [col_destino, row_destino]

	var col_min := mini(col_inicio, col_destino) - 4
	var col_max := maxi(col_inicio, col_destino) + 4
	var row_min := mini(int(floor(CALLE_Y_MIN / PASO_CELDA)), mini(row_inicio, row_destino))
	var row_max := maxi(int(ceil(CALLE_Y_MAX / PASO_CELDA)), maxi(row_inicio, row_destino))

	var posiciones_celdas: Dictionary = {}

	for c in range(col_min, col_max + 1):
		for r in range(row_min, row_max + 1):
			var id := "%d_%d" % [c, r]
			var pos_celda := Vector2(c * PASO_CELDA, r * PASO_CELDA)
			posiciones_celdas[id] = pos_celda
			grafo_tactico.agregar_nodo(id)

			if c > col_min:
				grafo_tactico.agregar_arista(id, "%d_%d" % [c - 1, r])
			if r > row_min:
				grafo_tactico.agregar_arista(id, "%d_%d" % [c, r - 1])

			var es_peligrosa := false
			var bolitos_cerca := 0

			if id != id_inicio:
				if pos_celda.y < CALLE_Y_MIN or pos_celda.y > CALLE_Y_MAX:
					es_peligrosa = true

				if not es_peligrosa:
					for rect in obstaculos_rect:
						if rect.grow(24.0).has_point(pos_celda):
							es_peligrosa = true
							break

				if not es_peligrosa:
					for enemigo in enemigos:
						if enemigo.global_position.distance_to(pos_celda) < RADIO_EVASION_BOLITO:
							es_peligrosa = true
							bolitos_cerca += 1

			estado.celdas[id] = {
				"despejada": not es_peligrosa,
				"bolitos": bolitos_cerca,
				"bloqueada": es_peligrosa,
				"soda": id == id_destino
			}

	# El diccionario de estado es la fuente de verdad: el grafo lee de él qué celdas evitar.
	var bloqueadas: Array = estado.obtener_celdas_bloqueadas()
	_actualizar_hud_estado()

	# 1. DFS: Detecta si el destino quedó aislado
	var alcanzables: Array = grafo_tactico.dfs_explorar(id_inicio, bloqueadas)
	if not (id_destino in alcanzables):
		linea_guia.clear_points()
		label_alerta.visible = true
		return

	# 2. BFS: Calcula la ruta óptima rodeando los carros del mapa y a los bolitos
	label_alerta.visible = false
	var ruta_ids: Array = grafo_tactico.bfs_ruta_mas_corta(id_inicio, id_destino, bloqueadas)

	linea_guia.clear_points()
	if ruta_ids.is_empty():
		label_alerta.visible = true
		return

	linea_guia.add_point(pos_amado)
	for i in range(1, ruta_ids.size() - 1):
		var id_paso: String = ruta_ids[i]
		if posiciones_celdas.has(id_paso):
			linea_guia.add_point(posiciones_celdas[id_paso])
	linea_guia.add_point(pos_cigarros)

func _obtener_enemigos_activos() -> Array:
	var lista: Array = []
	for cuerpo in get_tree().current_scene.find_children("*", "CharacterBody2D", true, false):
		if cuerpo != jugador and is_instance_valid(cuerpo):
			lista.append(cuerpo)
	return lista

func _recoger_paquete_cigarros() -> void:
	cigarros_recogidos += 1
	estado.despejar_zona(id_paquete_actual) # Actualización: suma el paquete al jugador.
	estado.eliminar_zona(id_paquete_actual) # Eliminación: el objetivo recogido sale del estado.
	print("🚬 ¡Paquete de cigarros #%d recogido! Estado actualizado en O(1)." % cigarros_recogidos)

	if mission_controller != null and mission_controller.has_method("registrar_hecho"):
		mission_controller.registrar_hecho("cigarros", cigarros_recogidos, mission_controller.run_token)

	if cigarros_recogidos % 5 == 0 and jugador != null:
		if jugador.has_method("subir_nivel"):
			jugador.subir_nivel()
		if jugador.has_method("_abrir_mejora_pendiente"):
			jugador._abrir_mejora_pendiente()
		print("🎉 ¡BONUS DE 5 CAJAS DE CIGARROS! Amado Neftalí subió de nivel.")

	var siguiente_x = pos_cigarros.x + randf_range(540.0, 680.0)
	var siguiente_y = randf_range(CALLE_Y_MIN + 40.0, CALLE_Y_MAX - 40.0)
	var nueva_pos = _buscar_posicion_libre(siguiente_x, siguiente_y)
	_crear_paquete_cigarros(nueva_pos)
	_actualizar_hud_estado()
