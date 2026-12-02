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

const MARGEN_PAQUETE := 55.0
## Tope de columnas (de PASO_CELDA px) que revisa la búsqueda de respaldo.
const MAX_COLUMNAS_BUSQUEDA := 60

func _es_punto_libre(punto: Vector2, margen: float) -> bool:
	for rect in obstaculos_rect:
		if rect.grow(margen).has_point(punto):
			return false
	return true

# Rango X de los tramos que MapaHorizontal tiene cargados. Fuera de él todavía no se
# conocen los vehículos (se crean al cargar el tramo), así que el paquete no va ahí.
# Sin mapa (por ejemplo en pruebas) no hay límite.
func _rango_x_cargado() -> Vector2:
	var mapa = get_node_or_null("MapaHorizontal")
	if mapa == null or not "_tramos" in mapa or mapa._tramos.is_empty():
		return Vector2(-INF, INF)
	var indices: Array = mapa._tramos.keys()
	return Vector2(float(indices.min()) * mapa.ANCHO, float(indices.max() + 1) * mapa.ANCHO)

func _es_lugar_para_paquete(punto: Vector2, margen: float, rango_x: Vector2) -> bool:
	return punto.x >= rango_x.x and punto.x < rango_x.y and _es_punto_libre(punto, margen)

func _buscar_posicion_libre(x_objetivo: float, y_preferida: float) -> Vector2:
	var y_min := CALLE_Y_MIN + 40.0
	var y_max := CALLE_Y_MAX - 40.0
	var rango_x := _rango_x_cargado()
	var candidato := Vector2(x_objetivo, clampf(y_preferida, y_min, y_max))
	for intento in range(15):
		if _es_lugar_para_paquete(candidato, MARGEN_PAQUETE, rango_x):
			return candidato
		candidato.y = randf_range(y_min, y_max)
		if intento > 7:
			candidato.x += 75.0
	# Respaldo determinista: el azar no encontró lugar. Se recorre la calle en una
	# cuadrícula, solo dentro de los tramos cargados y con un tope de columnas: primero
	# hacia adelante y luego hacia atrás desde el objetivo, con el margen normal y, si no
	# alcanza, solo fuera de los vehículos (margen 0).
	for margen: float in [MARGEN_PAQUETE, 0.0]:
		for sentido: float in [1.0, -1.0]:
			for columna in range(MAX_COLUMNAS_BUSQUEDA):
				var x: float = x_objetivo + sentido * float(columna) * PASO_CELDA
				if (sentido > 0.0 and x >= rango_x.y) or (sentido < 0.0 and x < rango_x.x):
					break # ya salió del rango cargado en este sentido
				if x < rango_x.x or x >= rango_x.y:
					continue # todavía no entra al rango cargado
				var y := y_min
				while y <= y_max:
					var punto := Vector2(x, y)
					if _es_lugar_para_paquete(punto, margen, rango_x):
						return punto
					y += PASO_CELDA
	# Caso extremo (toda la calle cargada tapada): se coloca justo después del último tramo
	# cargado. Un vehículo puede cruzar ese borde, así que desde ahí se avanza de celda en
	# celda (con tope) hasta un punto fuera de todo vehículo (margen 0), aunque quede fuera
	# del rango cargado.
	push_warning("Sin lugar libre para el paquete en los tramos cargados; se coloca al final del tramo.")
	var x_seguro := rango_x.y if is_finite(rango_x.y) else x_objetivo + float(MAX_COLUMNAS_BUSQUEDA) * PASO_CELDA
	var respaldo := Vector2(x_seguro, clampf(y_preferida, y_min, y_max))
	for columna in range(MAX_COLUMNAS_BUSQUEDA):
		if _es_punto_libre(respaldo, 0.0):
			return respaldo
		respaldo.x += PASO_CELDA
	push_warning("El respaldo del paquete no encontró un punto libre tras %d columnas." % MAX_COLUMNAS_BUSQUEDA)
	return respaldo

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
				# La celda del paquete no se bloquea por la calle ni por vehículos: el paquete
				# ya se colocó libre (_buscar_posicion_libre), pero el centro de su celda puede
				# caer cerca de un carro y daba un "CAMINO BLOQUEADO" falso. Los bolitos sí la
				# bloquean: es la mecánica de la alerta (eliminarlos libera el camino).
				if id != id_destino:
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

	# subir_nivel() no revisa el tope (ganar_xp sí); en el nivel máximo el paquete se recoge
	# igual, pero el bonus no sube de nivel.
	if cigarros_recogidos % 5 == 0 and jugador != null and jugador.nivel_actual < jugador.NIVEL_MAXIMO:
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
