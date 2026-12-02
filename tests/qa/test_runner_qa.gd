extends "res://tests/datos_prueba.gd"

# Pruebas de QA del mundo:
# - Integridad (INT): mundo.tscn usa mundo.gd, los nodos que usan los demás existen y no
#   quedan marcas de conflicto de git. Protege merges grandes como la integración de Guille.
# - Ruta táctica hacia el paquete (#1) y posición del paquete (#3), usando mundo.gd sin el
#   resto de la escena (sin jugador ni mapa) y con obstáculos puestos a mano.
# - Bug #5: el bonus de 5 paquetes de cigarros no sube a Amado más allá de NIVEL_MAXIMO,
#   pero el paquete se recoge igual (misión y diccionario EstadoMundo).
# - Bug #2: el mensaje de "Deshacer mejora anterior" sale en un aviso temporal visible
#   (antes iba a HUD/PanelCheckpoint/TextoBuild, que está oculto) y nunca tapa el Game Over.
# - Game Over de la integración (GO): HUD/PanelDerrota con menu_muerte.gd. R reinicia una
#   sola vez al morir, F3 no abre el panel de árboles encima y SALIR vuelve al menú
#   principal sin pausa.
# - Bug #4: con 2 elecciones pendientes, un doble clic real en el menú de nivel elige una
#   sola mejora (el menú se reabre en el mismo frame con Boton1 bajo el cursor), también si
#   el segundo clic llega lento (~400 ms) pero Godot lo marca como double_click.
# - Atajo de jefes (JEF): la tecla B llama iniciar_fase_jefes() una sola vez (en
#   GeneradorEnemigos o en el grupo "fase_jefes"), avisa si todavía no existe y no actúa con
#   pausa, menú de nivel, derrota ni en Happy Hour.
#
# Los scripts se cargan con load() y no con preload(): si mundo.gd no compila, preload
# rompería todo el runner antes de empezar; así la prueba de integridad lo reporta.

const TIMEOUT_SEGUNDOS := 30.0
const RUTA_MUNDO_GD := "res://mundo.gd"
const RUTA_MUNDO_TSCN := "res://mundo.tscn"
const NODOS_REQUERIDOS := ["MissionController", "GeneradorEnemigos", "TaserRecursivo",
	"CheckpointController", "MenuNivel", "HUD/PanelArboles", "HUD/TextoControles",
	"Jugador(Amado Neftali)"]
const MARCAS_CONFLICTO := ["<<<<<<<", "=======", ">>>>>>>"]

var MundoScript # sin tipo: se leen sus constantes (MARGEN_PAQUETE, PASO_CELDA...) en ejecución
var MapaScript
var _fallos: Array[String] = []
var _pasan := 0

func _init() -> void:
	aislar()
	create_timer(TIMEOUT_SEGUNDOS, true).timeout.connect(func():
		push_error("FAIL: el runner de QA no terminó en %d s" % int(TIMEOUT_SEGUNDOS))
		quit(1))
	call_deferred("_run")

func _assert(nombre: String, condicion: bool) -> void:
	if condicion:
		_pasan += 1
		print("PASS: ", nombre)
	else:
		_fallos.append(nombre)
		push_error("FAIL: " + nombre)

func _run() -> void:
	var mundo_gd_ok := _probar_integridad_escena()
	_probar_sin_marcas_de_conflicto()

	if mundo_gd_ok:
		MundoScript = load(RUTA_MUNDO_GD)
		MapaScript = load("res://scripts/gameplay/mapa_horizontal.gd")
		var mundo = MundoScript.new()
		root.add_child(mundo)
		current_scene = mundo # _obtener_enemigos_activos() busca en la escena actual.
		await process_frame

		_probar_destino_junto_a_vehiculo(mundo)
		_probar_bolito_sobre_el_paquete(mundo)
		_probar_paquete_nunca_dentro_de_vehiculo(mundo)

		mundo.queue_free()
	else:
		push_error("Se saltan las pruebas #1 y #3: mundo.gd no carga.")

	if mundo_gd_ok:
		await _probar_cigarros_nivel_maximo()
		await _probar_aviso_deshacer()
		await _probar_game_over_integracion()
		await _probar_doble_clic_menu_nivel()
		await _probar_doble_clic_lento()
		await _probar_atajo_jefes()
		await _probar_atajo_jefes_mundo_real()

	print("QA: %d PASAN, %d FALLAN" % [_pasan, _fallos.size()])
	quit(0 if _fallos.is_empty() else 1)

# --- Integridad de la escena principal ---

# Devuelve si mundo.gd carga; las pruebas #1 y #3 lo necesitan.
func _probar_integridad_escena() -> bool:
	var script = load(RUTA_MUNDO_GD)
	var script_ok: bool = script != null and script.can_instantiate()
	_assert("INT mundo.gd carga sin errores", script_ok)

	var escena = load(RUTA_MUNDO_TSCN)
	_assert("INT mundo.tscn carga", escena is PackedScene)
	if not (escena is PackedScene):
		return script_ok
	var instancia: Node = escena.instantiate()
	var script_raiz = instancia.get_script()
	_assert("INT mundo.tscn usa mundo.gd en el nodo raíz",
		script_raiz != null and script_raiz.resource_path == RUTA_MUNDO_GD)
	_assert("INT el nodo raíz tiene _actualizar_ruta_tactica", instancia.has_method("_actualizar_ruta_tactica"))

	var faltan: Array[String] = []
	for ruta in NODOS_REQUERIDOS:
		if instancia.get_node_or_null(ruta) == null:
			faltan.append(ruta)
	_assert("INT existen los nodos que usan los demás scripts" + ("" if faltan.is_empty() else " (faltan: %s)" % ", ".join(faltan)),
		faltan.is_empty())
	instancia.free() # instantiate() sin add_child: no corre ningún _ready().
	return script_ok

# Recorre res:// (sin carpetas ocultas como .godot) y busca líneas que empiecen con una
# marca de conflicto de git en los .gd, los .tscn y project.godot.
func _probar_sin_marcas_de_conflicto() -> void:
	var hallazgos: Array[String] = []
	var revisados := _buscar_marcas_conflicto("res://", hallazgos)
	var detalle := "" if hallazgos.is_empty() else " (en: %s)" % ", ".join(hallazgos.slice(0, 5))
	_assert("INT sin marcas de conflicto en %d archivos .gd/.tscn/project.godot%s" % [revisados, detalle],
		hallazgos.is_empty() and revisados > 0)

func _buscar_marcas_conflicto(carpeta: String, hallazgos: Array[String]) -> int:
	var dir := DirAccess.open(carpeta)
	if dir == null:
		return 0
	var revisados := 0
	for sub in dir.get_directories():
		if not sub.begins_with("."):
			revisados += _buscar_marcas_conflicto(carpeta.path_join(sub), hallazgos)
	for archivo in dir.get_files():
		var ruta := carpeta.path_join(archivo)
		if not (archivo.ends_with(".gd") or archivo.ends_with(".tscn") or ruta == "res://project.godot"):
			continue
		revisados += 1
		var lineas := FileAccess.get_file_as_string(ruta).split("\n")
		for i in range(lineas.size()):
			for marca in MARCAS_CONFLICTO:
				if lineas[i].begins_with(marca):
					hallazgos.append("%s:%d" % [ruta, i + 1])
					break
	return revisados

func _id_celda(pos: Vector2) -> String:
	return "%d_%d" % [int(round(pos.x / mundo_paso())), int(round(pos.y / mundo_paso()))]

func mundo_paso() -> float:
	return MundoScript.PASO_CELDA

# #1: el paquete está libre, pero el centro de su celda queda a menos de 24 px de un
# vehículo. Antes esa celda se bloqueaba y salía "CAMINO BLOQUEADO" sin bolitos.
func _probar_destino_junto_a_vehiculo(mundo) -> void:
	var pos_amado := Vector2(330.0, 495.0)
	mundo.pos_cigarros = Vector2(660.0, 495.0)
	mundo.obstaculos_rect.assign([Rect2(672.0, 470.0, 50.0, 50.0)]) # a 12 px del centro de la celda
	mundo._actualizar_ruta_tactica(pos_amado)
	var celda: Dictionary = mundo.estado.celdas.get(_id_celda(mundo.pos_cigarros), {})
	_assert("#1 celda del paquete junto a un vehículo no se bloquea", celda.get("bloqueada", true) == false)
	_assert("#1 sin bolitos no sale CAMINO BLOQUEADO", not mundo.label_alerta.visible)
	_assert("#1 la línea amarilla llega al paquete", mundo.linea_guia.get_point_count() >= 2
		and mundo.linea_guia.get_point_position(mundo.linea_guia.get_point_count() - 1) == mundo.pos_cigarros)

# Un bolito encima del paquete sí bloquea la celda: es la mecánica de la alerta.
func _probar_bolito_sobre_el_paquete(mundo) -> void:
	var pos_amado := Vector2(330.0, 495.0)
	mundo.obstaculos_rect.clear()
	var bolito := CharacterBody2D.new()
	mundo.add_child(bolito)
	bolito.global_position = mundo.pos_cigarros
	mundo._actualizar_ruta_tactica(pos_amado)
	_assert("#1 bolito sobre el paquete sí bloquea y avisa", mundo.label_alerta.visible)
	bolito.free()
	mundo._actualizar_ruta_tactica(pos_amado)
	_assert("#1 al eliminar el bolito desaparece la alerta", not mundo.label_alerta.visible)

# #3: si el azar no encuentra lugar, el paquete nunca queda dentro de un vehículo.
func _probar_paquete_nunca_dentro_de_vehiculo(mundo) -> void:
	# Toda la calle tapada desde x=0 hasta x=3000: los 15 intentos al azar fallan seguro.
	mundo.obstaculos_rect.assign([Rect2(0.0, 0.0, 3000.0, 1000.0)])
	var punto: Vector2 = mundo._buscar_posicion_libre(1000.0, 500.0)
	_assert("#3 calle tapada: el paquete queda fuera de todo vehículo", mundo._es_punto_libre(punto, 0.0))
	_assert("#3 calle tapada: respeta el margen de 55 px", mundo._es_punto_libre(punto, MundoScript.MARGEN_PAQUETE))
	_assert("#3 calle tapada: el paquete sigue dentro de la calle", punto.y >= MundoScript.CALLE_Y_MIN and punto.y <= MundoScript.CALLE_Y_MAX)

	# Varios carros con huecos entre ellos: cualquier punto devuelto debe estar libre.
	mundo.obstaculos_rect.assign([Rect2(900.0, 250.0, 300.0, 200.0), Rect2(900.0, 500.0, 300.0, 300.0)])
	var siempre_libre := true
	for i in range(50):
		var p: Vector2 = mundo._buscar_posicion_libre(1000.0, randf_range(300.0, 700.0))
		siempre_libre = siempre_libre and mundo._es_punto_libre(p, 0.0)
	_assert("#3 con huecos: 50 paquetes nunca caen dentro de un vehículo", siempre_libre)

	# Con un MapaHorizontal real que tiene cargados los tramos 0 y 1 (x de 0 a 3200).
	var mapa = MapaScript.new()
	mapa.name = "MapaHorizontal"
	mundo.add_child(mapa)
	var tramo_0 := Node2D.new()
	var tramo_1 := Node2D.new()
	mapa._tramos = {0: tramo_0, 1: tramo_1}
	var fin_cargado: float = 2.0 * mapa.ANCHO

	mundo.obstaculos_rect.assign([Rect2(0.0, 0.0, 2800.0, 1000.0)])
	var en_tramo: Vector2 = mundo._buscar_posicion_libre(1000.0, 500.0)
	_assert("#3 tramos cargados: busca hacia adelante y queda libre", mundo._es_punto_libre(en_tramo, MundoScript.MARGEN_PAQUETE))
	_assert("#3 tramos cargados: no elige un tramo sin cargar", en_tramo.x >= 0.0 and en_tramo.x < fin_cargado)

	mundo.obstaculos_rect.clear()
	var desde_lejos: Vector2 = mundo._buscar_posicion_libre(5000.0, 500.0)
	_assert("#3 objetivo fuera de lo cargado: retrocede a un tramo cargado", desde_lejos.x >= 0.0 and desde_lejos.x < fin_cargado)

	# Todo lo cargado tapado: el tope corta la búsqueda (no se cuelga) y el paquete va
	# justo después del último tramo cargado, fuera de cualquier vehículo conocido.
	mundo.obstaculos_rect.assign([Rect2(0.0, 0.0, fin_cargado, 1000.0)])
	var todo_tapado: Vector2 = mundo._buscar_posicion_libre(1000.0, 500.0)
	_assert("#3 todo tapado: termina y no queda dentro de un vehículo", mundo._es_punto_libre(todo_tapado, 0.0))

	# Todo lo cargado tapado y además un vehículo que cruza el borde del último tramo
	# (revisión de Javier): el respaldo tampoco puede quedar dentro de ese vehículo.
	mundo.obstaculos_rect.assign([Rect2(0.0, 0.0, fin_cargado, 1000.0),
		Rect2(fin_cargado - 100.0, 400.0, 250.0, 200.0)])
	var borde_tapado: Vector2 = mundo._buscar_posicion_libre(1000.0, 500.0)
	_assert("#3 vehículo en el borde del último tramo: el paquete no queda dentro (%s)" % borde_tapado,
		mundo._es_punto_libre(borde_tapado, 0.0))

	mapa.free()
	tramo_0.free()
	tramo_1.free()
	mundo.obstaculos_rect.clear()

# --- Bug #5: paquete de cigarros y NIVEL_MAXIMO ---

# Carga mundo.tscn completo como escena actual y espera dos frames (lo que se agrega
# diferido en los _ready ya está en el árbol).
func _cargar_mundo_completo() -> Node:
	var mundo = load(RUTA_MUNDO_TSCN).instantiate()
	root.add_child(mundo)
	current_scene = mundo
	await process_frame
	await process_frame
	return mundo

func _probar_cigarros_nivel_maximo() -> void:
	var mundo = await _cargar_mundo_completo()
	var jugador = mundo.get_node("Jugador(Amado Neftali)")
	var misiones = mundo.get_node("MissionController")
	var maximo: int = jugador.NIVEL_MAXIMO

	# Nivel máximo: el 5.º paquete no sube de nivel ni deja elecciones pendientes.
	jugador.nivel_actual = maximo
	jugador.elecciones_pendientes = 0
	mundo.cigarros_recogidos = 4
	var id_paquete: String = mundo.id_paquete_actual
	var progreso_antes: int = misiones.progreso["cigarros"]
	mundo._recoger_paquete_cigarros()
	_assert("#5 en nivel %d el bonus de cigarros no pasa del máximo (nivel %d)" % [maximo, jugador.nivel_actual],
		jugador.nivel_actual == maximo)
	_assert("#5 en nivel máximo el bonus no deja elecciones pendientes", jugador.elecciones_pendientes == 0)
	_assert("#5 el paquete se cuenta igual", mundo.cigarros_recogidos == 5)
	_assert("#5 el paquete cuenta para la misión", misiones.progreso["cigarros"] == progreso_antes + 1)
	_assert("#5 el paquete sale del diccionario y aparece el siguiente",
		not mundo.estado.zonas.has(id_paquete) and mundo.estado.zonas.has(mundo.id_paquete_actual)
		and mundo.id_paquete_actual != id_paquete)

	# Un nivel antes del máximo el bonus sí sube (llega justo al máximo).
	jugador.nivel_actual = maximo - 1
	mundo.cigarros_recogidos = 9
	mundo._recoger_paquete_cigarros()
	_assert("#5 en nivel %d el bonus sí sube al máximo" % (maximo - 1), jugador.nivel_actual == maximo)

	paused = false
	mundo.queue_free()
	await process_frame

# --- Bug #2: aviso visible al deshacer una mejora ---

func _probar_aviso_deshacer() -> void:
	var mundo = await _cargar_mundo_completo()
	var jugador = mundo.get_node("Jugador(Amado Neftali)")
	var menu = mundo.get_node("MenuNivel")
	var boton_deshacer: Button = menu.get_node("VBoxContainer/Button")
	var controles: Label = mundo.get_node("HUD/TextoControles")
	var aviso: Label = mundo.get_node_or_null("AvisoTemporal/Texto")
	_assert("#2 existe el aviso temporal, oculto al empezar", aviso != null and not aviso.visible)
	if aviso == null:
		mundo.queue_free()
		await process_frame
		return
	var capa: CanvasLayer = aviso.get_parent()
	_assert("#2 el aviso se dibuja encima del menú de nivel", capa.layer > menu.layer)

	# Caso 1: historial vacío. Se abre el menú de mejoras como al subir de nivel.
	jugador.elecciones_pendientes = 2
	jugador._abrir_mejora_pendiente()
	var controles_antes := controles.text
	boton_deshacer.pressed.emit()
	await process_frame
	_assert("#2 historial vacío: el aviso se ve con su mensaje",
		aviso.is_visible_in_tree() and aviso.text == "Undo: historial vacío (sin cambios)")
	_assert("#2 el aviso no toca HUD/TextoControles", controles.text == controles_antes)
	await create_timer(2.8, true).timeout
	_assert("#2 el aviso se esconde solo (2.5 s), aun con el juego en pausa", paused and not aviso.visible)

	# Caso 2: se elige una mejora, el menú se reabre (queda otra elección) y se deshace.
	_assert("#2 se elige una mejora", menu.seleccionar_mejora(0) and menu.visible)
	boton_deshacer.pressed.emit()
	await process_frame
	_assert("#2 tras elegir una mejora: el aviso dice que restauró el build",
		aviso.is_visible_in_tree() and aviso.text == "Undo LIFO: build anterior restaurado")

	# El aviso lee el mensaje en el momento de la señal: eso exige que el jugador (que hace
	# el Undo) esté conectado antes que CheckpointController.
	var orden: Array = []
	for conexion in menu.deshacer_solicitado.get_connections():
		orden.append(conexion["callable"].get_object())
	var controlador = mundo.get_node("CheckpointController")
	_assert("#2 el jugador recibe deshacer_solicitado antes que CheckpointController",
		orden.has(jugador) and orden.has(controlador) and orden.find(jugador) < orden.find(controlador))

	# Deshacer y elegir otra mejora en el mismo frame (revisión de Javier): el aviso muestra
	# el mensaje del Undo, no el de la mejora elegida después.
	boton_deshacer.pressed.emit()
	var mensaje_undo: String = jugador.ultimo_mensaje_build
	_assert("#2 se elige otra mejora en el mismo frame", menu.seleccionar_mejora(0))
	var mensaje_mejora: String = jugador.ultimo_mensaje_build
	await process_frame
	_assert("#2 deshacer y elegir en el mismo frame: el aviso muestra el Undo ('%s', no '%s')" % [aviso.text, mensaje_mejora],
		mensaje_undo.begins_with("Undo") and aviso.text == mensaje_undo and aviso.is_visible_in_tree())

	# Al morir con el aviso en pantalla, se esconde (no queda encima del Game Over).
	menu.hide()
	paused = false
	jugador.recibir_dano(1000)
	await process_frame
	_assert("#2 al morir el aviso se esconde y se ve el Game Over",
		not aviso.visible and mundo.get_node("HUD/PanelDerrota").visible)

	# Con la derrota activa, deshacer no vuelve a mostrar el aviso.
	menu.deshacer_solicitado.emit()
	await process_frame
	_assert("#2 con la derrota activa el aviso no se muestra", not aviso.visible)

	paused = false
	mundo.queue_free()
	await process_frame

# --- Game Over de la integración (HUD/PanelDerrota con scripts/ui/menu_muerte.gd) ---

var _cambios_de_escena := 0

func _contar_cambio_de_escena() -> void:
	_cambios_de_escena += 1

func _tecla(codigo: Key) -> InputEventKey:
	var evento := InputEventKey.new()
	evento.keycode = codigo
	evento.pressed = true
	return evento

# Las teclas se mandan con root.push_input: recorren la cadena real de input (_input,
# GUI, _unhandled_input), igual que en el juego.
func _probar_game_over_integracion() -> void:
	var mundo = await _cargar_mundo_completo()
	var panel = mundo.get_node("HUD/PanelDerrota")
	mundo.get_node("Jugador(Amado Neftali)").recibir_dano(1000)
	await process_frame
	_assert("GO al morir se ve el Game Over y el juego queda en pausa", panel.visible and paused)

	root.push_input(_tecla(KEY_F3))
	await process_frame
	_assert("GO F3 no abre el panel de árboles con el Game Over", not mundo.get_node("HUD/PanelArboles").visible)

	# Dos R en el mismo frame: la escena se recarga una sola vez.
	_cambios_de_escena = 0
	scene_changed.connect(_contar_cambio_de_escena)
	root.push_input(_tecla(KEY_R))
	root.push_input(_tecla(KEY_R))
	for i in range(6):
		await process_frame
	scene_changed.disconnect(_contar_cambio_de_escena)
	_assert("GO R reinicia una sola vez al morir (%d cambios de escena)" % _cambios_de_escena,
		_cambios_de_escena == 1 and current_scene != null and current_scene != mundo and not paused)

	# SALIR: se espera la animación de entrada (habilita el botón) y la transición pixelada.
	var nuevo = current_scene
	await process_frame
	nuevo.get_node("Jugador(Amado Neftali)").recibir_dano(1000)
	var panel_nuevo = nuevo.get_node("HUD/PanelDerrota")
	await create_timer(1.5, true).timeout
	panel_nuevo._boton_salir.pressed.emit()
	await create_timer(0.8, true).timeout
	_assert("GO SALIR lleva al menú principal sin pausa", current_scene != null
		and current_scene.scene_file_path == "res://menu_principal.tscn" and not paused)

# --- Bug #4: doble clic en el menú de nivel ---

# En headless la ventana mide 64x64 y el stretch la escala: los clics se mandan con
# coordenadas locales del viewport (push_input(evento, true)) para que lleguen a la GUI.
func _clic_mouse(pos: Vector2, presionado: bool, doble := false) -> void:
	var evento := InputEventMouseButton.new()
	evento.button_index = MOUSE_BUTTON_LEFT
	evento.position = pos
	evento.global_position = pos
	evento.pressed = presionado
	evento.double_click = doble
	evento.button_mask = MOUSE_BUTTON_MASK_LEFT if presionado else 0
	root.push_input(evento, true)

# La guarda del menú mide tiempo real (Time.get_ticks_msec). create_timer no sirve aquí:
# en headless, con audio sonando (autoload de música), avanza más rápido que el reloj real.
# Se esperan frames hasta pasar la guarda + 100 ms reales, con tope para no colgarse.
const TOPE_FRAMES_GUARDA := 200000

func _esperar_fin_guarda(menu) -> void:
	await _esperar_ms_desde_apertura(menu, menu.GUARDA_CLIC_MS + 100)

# Espera hasta que pasen al menos `ms` milisegundos reales desde que se abrió el menú.
func _esperar_ms_desde_apertura(menu, ms: int) -> void:
	for i in range(TOPE_FRAMES_GUARDA):
		if Time.get_ticks_msec() - menu._abierto_en_ms >= ms:
			return
		await process_frame
	push_error("#4 la espera de %d ms llegó al tope de %d frames" % [ms, TOPE_FRAMES_GUARDA])

func _probar_doble_clic_menu_nivel() -> void:
	var mundo = await _cargar_mundo_completo()
	var jugador = mundo.get_node("Jugador(Amado Neftali)")
	var menu = mundo.get_node("MenuNivel")
	jugador.elecciones_pendientes = 2
	jugador._abrir_mejora_pendiente()
	# El jugador mira las opciones antes de hacer clic.
	await _esperar_fin_guarda(menu)
	var pos: Vector2 = menu.get_node("VBoxContainer/Boton1").get_global_rect().get_center()
	var movimiento := InputEventMouseMotion.new()
	movimiento.position = pos
	movimiento.global_position = pos
	root.push_input(movimiento, true)
	await process_frame
	var historial_inicial: int = jugador.historial_build._data.size()

	# Doble clic: el primero elige y el menú se reabre; el segundo cae sobre el menú nuevo.
	_clic_mouse(pos, true)
	await process_frame
	_clic_mouse(pos, false)
	await process_frame
	_clic_mouse(pos, true, true)
	await process_frame
	_clic_mouse(pos, false)
	for i in range(3):
		await process_frame
	var elegidas: int = jugador.historial_build._data.size() - historial_inicial
	_assert("#4 doble clic con 2 elecciones elige una sola mejora (%d)" % elegidas,
		elegidas == 1 and jugador.elecciones_pendientes == 1)
	_assert("#4 tras el doble clic el menú sigue abierto para la segunda elección", menu.visible and paused)

	# Pasado el tiempo de guarda (del menú reabierto), un clic normal sí elige.
	await _esperar_fin_guarda(menu)
	_clic_mouse(pos, true)
	await process_frame
	_clic_mouse(pos, false)
	for i in range(3):
		await process_frame
	_assert("#4 un clic después del tiempo de guarda sí elige",
		jugador.historial_build._data.size() - historial_inicial == 2 and jugador.elecciones_pendientes == 0)

	# La guarda es solo para el mouse: pulsar por código justo al abrir (Happy Hour y
	# test_xp_menu lo hacen) sigue eligiendo.
	jugador.elecciones_pendientes = 1
	jugador._abrir_mejora_pendiente()
	menu.get_node("VBoxContainer/Boton1").pressed.emit()
	_assert("#4 pressed.emit() justo al abrir sigue eligiendo", jugador.elecciones_pendientes == 0)

	paused = false
	mundo.queue_free()
	await process_frame

# Revisión de Javier: un doble clic lento (segundo clic a ~400 ms, que ya pasó la guarda de
# 350 ms) pero que Godot marca como double_click tampoco gasta la segunda mejora.
func _probar_doble_clic_lento() -> void:
	var mundo = await _cargar_mundo_completo()
	var jugador = mundo.get_node("Jugador(Amado Neftali)")
	var menu = mundo.get_node("MenuNivel")
	jugador.elecciones_pendientes = 2
	jugador._abrir_mejora_pendiente()
	await _esperar_fin_guarda(menu)
	var pos: Vector2 = menu.get_node("VBoxContainer/Boton1").get_global_rect().get_center()
	var movimiento := InputEventMouseMotion.new()
	movimiento.position = pos
	movimiento.global_position = pos
	root.push_input(movimiento, true)
	await process_frame
	var historial_inicial: int = jugador.historial_build._data.size()

	# Primer clic: elige y el menú se reabre (_abierto_en_ms se reinicia).
	_clic_mouse(pos, true)
	await process_frame
	_clic_mouse(pos, false)
	await process_frame
	# Segundo clic del doble clic, ~400 ms reales después de reabrirse.
	await _esperar_ms_desde_apertura(menu, 400)
	var ms_segundo_clic: int = Time.get_ticks_msec() - menu._abierto_en_ms
	_clic_mouse(pos, true, true)
	await process_frame
	_clic_mouse(pos, false)
	for i in range(3):
		await process_frame
	var elegidas: int = jugador.historial_build._data.size() - historial_inicial
	_assert("#4 doble clic lento (%d ms, double_click) gasta una sola mejora (%d)" % [ms_segundo_clic, elegidas],
		ms_segundo_clic > menu.GUARDA_CLIC_MS and elegidas == 1 and jugador.elecciones_pendientes == 1)
	_assert("#4 tras el doble clic lento el menú sigue abierto", menu.visible and paused)

	# Un clic normal (double_click = false) después de la espera sigue eligiendo.
	_clic_mouse(pos, true, false)
	await process_frame
	_clic_mouse(pos, false)
	for i in range(3):
		await process_frame
	_assert("#4 un clic normal tras el doble clic lento sí elige",
		jugador.historial_build._data.size() - historial_inicial == 2 and jugador.elecciones_pendientes == 0)

	paused = false
	mundo.queue_free()
	await process_frame

# --- Atajo de demo B: fase de jefes ---

class FaseJefesFalsa extends Node:
	var llamadas := 0
	func iniciar_fase_jefes() -> void:
		llamadas += 1

const RUTA_CHECKPOINT := "res://scripts/gameplay/checkpoint_controller.gd"

# Mundo mínimo con el CheckpointController real, un GeneradorEnemigos sin la función y un
# MenuNivel oculto. Así la prueba no depende de si los jefes de Guille ya entraron.
func _crear_mundo_falso(con_happy_hour := false) -> Node:
	var mundo := Node2D.new()
	mundo.name = "MundoFalso"
	var generador := Node.new()
	generador.name = "GeneradorEnemigos"
	mundo.add_child(generador)
	var menu := CanvasLayer.new()
	menu.name = "MenuNivel"
	menu.hide()
	mundo.add_child(menu)
	if con_happy_hour:
		var happy := Node.new()
		happy.name = "HappyHour"
		mundo.add_child(happy)
	var controlador = load(RUTA_CHECKPOINT).new()
	controlador.name = "CheckpointController"
	mundo.add_child(controlador)
	root.add_child(mundo)
	current_scene = mundo
	await process_frame
	await process_frame # el aviso temporal se agrega diferido
	return mundo

func _crear_fase_falsa(mundo: Node) -> FaseJefesFalsa:
	var fase := FaseJefesFalsa.new()
	fase.name = "FaseJefesFalsa"
	fase.add_to_group("fase_jefes")
	mundo.add_child(fase)
	return fase

func _pulsar_b() -> void:
	root.push_input(_tecla(KEY_B))
	await process_frame
	await process_frame # el aviso se muestra diferido

func _cerrar_mundo_falso(mundo: Node) -> void:
	paused = false
	mundo.queue_free()
	await process_frame

func _probar_atajo_jefes() -> void:
	# Sin la función en ningún lado: B avisa y no truena.
	var mundo = await _crear_mundo_falso()
	var aviso: Label = mundo.get_node_or_null("AvisoTemporal/Texto")
	await _pulsar_b()
	_assert("JEF sin iniciar_fase_jefes: B muestra 'Jefes todavía no disponibles'",
		aviso != null and aviso.visible and aviso.text == "Jefes todavía no disponibles")
	_assert("JEF sin iniciar_fase_jefes: la partida sigue sin pausa", not paused)
	await _cerrar_mundo_falso(mundo)

	# Nodo del grupo "fase_jefes": B lo llama una sola vez aunque se pulse dos veces.
	mundo = await _crear_mundo_falso()
	var fase := _crear_fase_falsa(mundo)
	await _pulsar_b()
	await _pulsar_b()
	_assert("JEF B llama iniciar_fase_jefes() del grupo fase_jefes una sola vez (%d)" % fase.llamadas,
		fase.llamadas == 1)
	await _cerrar_mundo_falso(mundo)

	# GeneradorEnemigos tiene prioridad sobre el grupo.
	mundo = await _crear_mundo_falso()
	mundo.get_node("GeneradorEnemigos").free()
	var generador := FaseJefesFalsa.new()
	generador.name = "GeneradorEnemigos"
	mundo.add_child(generador)
	fase = _crear_fase_falsa(mundo)
	await _pulsar_b()
	_assert("JEF B usa primero GeneradorEnemigos.iniciar_fase_jefes()",
		generador.llamadas == 1 and fase.llamadas == 0)
	await _cerrar_mundo_falso(mundo)

	# Con el juego en pausa (P, F3, K y el menú de pausa pausan el árbol): no se llama.
	mundo = await _crear_mundo_falso()
	fase = _crear_fase_falsa(mundo)
	paused = true
	await _pulsar_b()
	_assert("JEF con el juego en pausa B no hace nada", fase.llamadas == 0)
	paused = false
	await _pulsar_b()
	_assert("JEF al reanudar B sí funciona (la pausa no gastó el atajo)", fase.llamadas == 1)
	await _cerrar_mundo_falso(mundo)

	# Con el menú de nivel abierto (aunque el árbol no estuviera en pausa): no se llama.
	mundo = await _crear_mundo_falso()
	fase = _crear_fase_falsa(mundo)
	mundo.get_node("MenuNivel").show()
	await _pulsar_b()
	_assert("JEF con el menú de nivel abierto B no hace nada", fase.llamadas == 0)
	await _cerrar_mundo_falso(mundo)

	# Con la derrota activa (aunque se quite la pausa): no se llama.
	mundo = await _crear_mundo_falso()
	fase = _crear_fase_falsa(mundo)
	mundo.get_node("CheckpointController").activar_derrota()
	paused = false
	await _pulsar_b()
	_assert("JEF con la derrota activa B no hace nada", fase.llamadas == 0)
	await _cerrar_mundo_falso(mundo)

	# En Happy Hour: no se llama ni avisa.
	mundo = await _crear_mundo_falso(true)
	fase = _crear_fase_falsa(mundo)
	aviso = mundo.get_node_or_null("AvisoTemporal/Texto")
	await _pulsar_b()
	_assert("JEF en Happy Hour B no hace nada", fase.llamadas == 0 and aviso != null and not aviso.visible)
	await _cerrar_mundo_falso(mundo)

# Con mundo.tscn real: vale antes y después de que entren los jefes. B o bien inicia la
# fase (una sola vez) o bien avisa que no está disponible, y no deja la partida en pausa.
func _probar_atajo_jefes_mundo_real() -> void:
	var mundo = await _cargar_mundo_completo()
	var controlador = mundo.get_node("CheckpointController")
	var aviso: Label = mundo.get_node_or_null("AvisoTemporal/Texto")
	await _pulsar_b()
	var iniciada: bool = controlador._fase_jefes_iniciada
	_assert("JEF mundo real: B inicia la fase de jefes o avisa que no está disponible",
		iniciada or (aviso != null and aviso.visible and aviso.text == "Jefes todavía no disponibles"))
	paused = false
	mundo.queue_free()
	await process_frame
