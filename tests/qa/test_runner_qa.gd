extends SceneTree

# Pruebas de QA del mundo:
# - Integridad (INT): mundo.tscn usa mundo.gd, los nodos que usan los demás existen y no
#   quedan marcas de conflicto de git. Protege merges grandes como la integración de Guille.
# - Ruta táctica hacia el paquete (#1) y posición del paquete (#3), usando mundo.gd sin el
#   resto de la escena (sin jugador ni mapa) y con obstáculos puestos a mano.
# - Menú de muerte (MM): con mundo.tscn completo, al llegar la vida a 0 se ve el Game Over
#   y no PanelDerrota; R reinicia una sola vez; SALIR vuelve al menú principal. En Happy
#   Hour (mundo con nodo HappyHour) no se crea, para no tapar su pantalla final.
# - Bug #5: el bonus de 5 paquetes de cigarros no sube a Amado más allá de NIVEL_MAXIMO,
#   pero el paquete se recoge igual (misión y diccionario EstadoMundo).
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
		await _probar_menu_muerte_happy_hour()
		await _probar_cigarros_nivel_maximo()
		await _probar_menu_muerte()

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

	mapa.free()
	tramo_0.free()
	tramo_1.free()
	mundo.obstaculos_rect.clear()

# --- Menú de muerte (scripts/ui/menu_muerte.gd, creado por CheckpointController) ---

var _cambios_de_escena := 0

func _contar_cambio_de_escena() -> void:
	_cambios_de_escena += 1

func _tecla(codigo: Key) -> InputEventKey:
	var evento := InputEventKey.new()
	evento.keycode = codigo
	evento.pressed = true
	return evento

# Carga mundo.tscn completo como escena actual y espera a que el menú (agregado diferido)
# esté en el árbol.
func _cargar_mundo_completo() -> Node:
	var mundo = load(RUTA_MUNDO_TSCN).instantiate()
	root.add_child(mundo)
	current_scene = mundo
	await process_frame
	await process_frame
	return mundo

func _probar_menu_muerte() -> void:
	var mundo = await _cargar_mundo_completo()
	var menu = mundo.get_node_or_null("MenuMuerte")
	var panel_derrota = mundo.get_node("HUD/PanelDerrota")
	_assert("MM CheckpointController crea el menú de muerte (oculto al empezar)", menu != null and not menu.visible)
	if menu == null:
		mundo.queue_free()
		return

	mundo.get_node("Jugador(Amado Neftali)").recibir_dano(1000)
	await process_frame
	await process_frame
	_assert("MM vida en 0 muestra el menú de muerte", menu.visible)
	_assert("MM PanelDerrota queda escondido, no borrado", panel_derrota != null and not panel_derrota.visible)
	_assert("MM la derrota deja el juego en pausa", paused)

	# Aviso "R  REINICIAR": existe, aparece con el Game Over (tras la animación de entrada)
	# y se dibuja después de la capa roja, en el mismo Control, así que no queda tapado.
	var aviso_r: Label = null
	for etiqueta in menu.find_children("*", "Label", true, false):
		if etiqueta.text == "R  REINICIAR":
			aviso_r = etiqueta
	_assert("MM existe el texto R  REINICIAR en el menú de muerte", aviso_r != null)
	if aviso_r != null:
		await create_timer(1.3, true).timeout
		_assert("MM R  REINICIAR se ve al aparecer el Game Over",
			aviso_r.is_visible_in_tree() and aviso_r.modulate.a > 0.99)
		_assert("MM R  REINICIAR se dibuja encima de la capa roja",
			aviso_r.get_parent() == menu._fondo_rojo.get_parent()
			and aviso_r.get_index() > menu._fondo_rojo.get_index())

	root.push_input(_tecla(KEY_F3))
	await process_frame
	_assert("MM F3 no abre el panel de árboles debajo del Game Over", not mundo.get_node("HUD/PanelArboles").visible)

	# Solo teclas R (dos en el mismo frame), sin tocar el botón viejo: la escena se recarga
	# una sola vez. push_input recorre la cadena real: _input del menú y luego
	# _unhandled_input de CheckpointController.
	scene_changed.connect(_contar_cambio_de_escena)
	root.push_input(_tecla(KEY_R))
	root.push_input(_tecla(KEY_R))
	for i in range(6):
		await process_frame
	scene_changed.disconnect(_contar_cambio_de_escena)
	_assert("MM R reinicia la partida al morir", current_scene != null and current_scene != mundo)
	_assert("MM R reinicia una sola vez (%d cambios de escena)" % _cambios_de_escena, _cambios_de_escena == 1)
	_assert("MM tras reiniciar no hay pausa ni Game Over", not paused
		and current_scene.get_node_or_null("MenuMuerte") != null
		and not current_scene.get_node("MenuMuerte").visible)

	# SALIR: transición pixelada (0.38 s) y luego menu_principal.tscn.
	var nuevo = current_scene
	await process_frame
	nuevo.get_node("Jugador(Amado Neftali)").recibir_dano(1000)
	var menu_nuevo = nuevo.get_node("MenuMuerte")
	menu_nuevo._activar_boton_salir() # sin esperar la animación de entrada
	menu_nuevo._boton_salir.pressed.emit()
	await create_timer(0.8, true).timeout
	_assert("MM SALIR vuelve al menú principal sin pausa", current_scene != null
		and current_scene.scene_file_path == "res://menu_principal.tscn" and not paused)

# --- Bug #5: paquete de cigarros y NIVEL_MAXIMO ---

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

# --- Menú de muerte y Happy Hour ---

# happy_hour.tscn todavía no está en esta rama: se simula con un Node "HappyHour" dentro de
# mundo.tscn, igual que en esa escena (hijo de Mundo, después de CheckpointController).
func _probar_menu_muerte_happy_hour() -> void:
	var escena = load(RUTA_MUNDO_TSCN)

	# Como en happy_hour.tscn: el nodo ya está cuando la escena entra al árbol.
	var mundo_a = escena.instantiate()
	var happy_a := Node.new()
	happy_a.name = "HappyHour"
	mundo_a.add_child(happy_a)
	root.add_child(mundo_a)
	current_scene = mundo_a # mundo.gd busca enemigos en la escena actual
	await process_frame
	await process_frame
	_assert("MM con nodo HappyHour no se crea el menú de muerte", not mundo_a.has_node("MenuMuerte"))
	mundo_a.queue_free()
	await process_frame

	# El nodo llega después del _ready de CheckpointController (mismo frame): la revisión
	# diferida igual lo ve.
	var mundo_b = escena.instantiate()
	root.add_child(mundo_b)
	current_scene = mundo_b # mundo.gd busca enemigos en la escena actual
	var happy_b := Node.new()
	happy_b.name = "HappyHour"
	mundo_b.add_child(happy_b)
	await process_frame
	await process_frame
	_assert("MM HappyHour agregado tras _ready tampoco crea el menú", not mundo_b.has_node("MenuMuerte"))
	mundo_b.queue_free()
	await process_frame

	# Sin HappyHour (partida normal) sí se crea.
	var mundo_c = escena.instantiate()
	root.add_child(mundo_c)
	current_scene = mundo_c # mundo.gd busca enemigos en la escena actual
	await process_frame
	await process_frame
	_assert("MM sin nodo HappyHour sí se crea el menú de muerte", mundo_c.has_node("MenuMuerte"))
	mundo_c.queue_free()
	await process_frame
