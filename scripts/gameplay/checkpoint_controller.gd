extends Node

const DURACION_AVISO := 2.5
# Encima de MenuNivel (capa 1, con fondo oscuro), que es donde está el botón de deshacer.
# El Game Over (HUD/PanelDerrota) también está en la capa 1: para no quedar encima de él,
# el aviso se esconde al morir y no se muestra durante la derrota.
const CAPA_AVISO := 50

const AVISO_JEFES_NO_DISPONIBLES := "Jefes todavía no disponibles"

var _derrota_activa := false
var _fase_jefes_iniciada := false
var _texto_aviso: Label
var _timer_aviso: Timer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var jugador = get_parent().get_node_or_null("Jugador(Amado Neftali)")
	if jugador != null:
		jugador.murio.connect(activar_derrota)
		jugador.murio.connect(_ocultar_aviso)
	_crear_aviso_temporal()
	# El mensaje del Undo se guardaba solo en HUD/PanelCheckpoint/TextoBuild, que está oculto.
	# Conexión directa: el jugador se conecta antes (Jugador va antes que CheckpointController
	# en mundo.tscn, así que su _ready corre primero), y el mensaje se lee justo después de
	# deshacer_ultima_mejora(), antes de que otra mejora del mismo frame lo cambie.
	var menu_nivel = get_parent().get_node_or_null("MenuNivel")
	if menu_nivel != null and menu_nivel.has_signal("deshacer_solicitado"):
		menu_nivel.deshacer_solicitado.connect(_on_deshacer_solicitado)
	var reiniciar = get_parent().get_node_or_null("HUD/PanelDerrota/Reiniciar")
	if reiniciar != null:
		reiniciar.pressed.connect(reiniciar_partida)
	_actualizar_estado("EN JUEGO")

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_P:
		if _derrota_activa:
			return
		var menu = get_tree().current_scene.get_node_or_null("MenuNivel")
		if menu != null and menu.visible:
			return
		get_tree().paused = not get_tree().paused
		_actualizar_estado("PAUSA" if get_tree().paused else "EN JUEGO")
	elif event.keycode == KEY_R:
		reiniciar_partida()
	elif event.keycode == KEY_B:
		intentar_fase_jefes()

# Atajo de demo (B): salta a la fase de jefes. Funciona antes y después de que existan los
# jefes: busca iniciar_fase_jefes() en GeneradorEnemigos y, si no está, en el primer nodo
# del grupo "fase_jefes"; sin ninguna, solo avisa. No actúa en Happy Hour, con la derrota
# activa, con el juego en pausa (P, F3, K, menú de pausa) ni con el menú de nivel abierto,
# y solo se puede usar una vez por partida.
func intentar_fase_jefes() -> bool:
	if _fase_jefes_iniciada or _derrota_activa or get_tree().paused:
		return false
	var mundo = get_parent()
	if mundo == null or mundo.has_node("HappyHour"):
		return false
	var menu_nivel = mundo.get_node_or_null("MenuNivel")
	if menu_nivel != null and menu_nivel.visible:
		return false
	var fase = _buscar_fase_jefes(mundo)
	if fase == null:
		mostrar_aviso(AVISO_JEFES_NO_DISPONIBLES)
		return false
	_fase_jefes_iniciada = true
	fase.iniciar_fase_jefes()
	return true

func _buscar_fase_jefes(mundo: Node) -> Node:
	var generador = mundo.get_node_or_null("GeneradorEnemigos")
	if generador != null and generador.has_method("iniciar_fase_jefes"):
		return generador
	var nodo = get_tree().get_first_node_in_group("fase_jefes")
	if nodo != null and nodo.has_method("iniciar_fase_jefes"):
		return nodo
	return null

func establecer_pausa_mejora(activa: bool) -> void:
	if _derrota_activa:
		return
	get_tree().paused = activa
	_actualizar_estado("MEJORA" if activa else "EN JUEGO")

func activar_derrota() -> void:
	if _derrota_activa:
		return
	_derrota_activa = true
	var arboles = get_parent().get_node_or_null("HUD/PanelArboles")
	if arboles != null and arboles.visible:
		arboles._cerrar()
	var menu = get_parent().get_node_or_null("MenuNivel")
	if menu != null:
		menu.hide()
	var ranking = get_parent().get_node_or_null("Ranking")
	if ranking != null:
		ranking.registrar_partida_normal()
	get_tree().paused = true
	var panel = get_parent().get_node_or_null("HUD/PanelDerrota")
	if panel:
		panel.mostrar_game_over()
		panel.get_node("Reiniciar").grab_focus()
	_actualizar_estado("DERROTA")

# Aviso temporal en su propia capa: no usa HUD/TextoControles, así que no pisa el texto de
# PAUSA de F3 ni la pantalla final de Happy Hour. Corre también con el juego en pausa
# (el Undo se usa con el menú de mejoras abierto).
func _crear_aviso_temporal() -> void:
	var capa := CanvasLayer.new()
	capa.name = "AvisoTemporal"
	capa.layer = CAPA_AVISO
	capa.process_mode = Node.PROCESS_MODE_ALWAYS
	_texto_aviso = Label.new()
	_texto_aviso.name = "Texto"
	_texto_aviso.anchor_left = 0.0
	_texto_aviso.anchor_right = 1.0
	_texto_aviso.anchor_top = 0.04
	_texto_aviso.anchor_bottom = 0.10
	_texto_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto_aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_texto_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texto_aviso.add_theme_font_size_override("font_size", 22)
	_texto_aviso.add_theme_color_override("font_color", Color("#fef08a"))
	_texto_aviso.add_theme_color_override("font_outline_color", Color("#1a0303"))
	_texto_aviso.add_theme_constant_override("outline_size", 6)
	_texto_aviso.hide()
	capa.add_child(_texto_aviso)
	_timer_aviso = Timer.new()
	_timer_aviso.one_shot = true
	_timer_aviso.wait_time = DURACION_AVISO
	_timer_aviso.timeout.connect(_texto_aviso.hide)
	capa.add_child(_timer_aviso)
	# Diferido: en _ready el padre todavía está montando sus hijos.
	get_parent().add_child.call_deferred(capa)

func mostrar_aviso(texto: String) -> void:
	if _derrota_activa or _texto_aviso == null or not _texto_aviso.is_inside_tree():
		return
	_texto_aviso.text = texto
	_texto_aviso.show()
	_timer_aviso.start() # un aviso nuevo reinicia los 2.5 s

func _ocultar_aviso() -> void:
	if _texto_aviso == null:
		return
	_texto_aviso.hide()
	if _timer_aviso.is_inside_tree():
		_timer_aviso.stop()

# El mensaje se captura en el momento de la señal; solo mostrarlo se difiere.
func _on_deshacer_solicitado() -> void:
	var jugador = get_parent().get_node_or_null("Jugador(Amado Neftali)")
	if jugador != null and "ultimo_mensaje_build" in jugador:
		mostrar_aviso.call_deferred(String(jugador.ultimo_mensaje_build))

func reiniciar_partida() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _actualizar_estado(estado: String) -> void:
	if get_tree().current_scene == null:
		return
	var texto = get_tree().current_scene.get_node_or_null("HUD/PanelCheckpoint/TextoEstado")
	if texto:
		texto.text = "Estado: %s | P pausa | R reinicia estructuras" % estado
	var controles = get_tree().current_scene.get_node_or_null("HUD/TextoControles")
	if controles:
		if estado == "PAUSA":
			controles.text = "PAUSA — P continuar | R reiniciar | F3 árboles"
		elif estado == "MEJORA":
			controles.text = "Elige una mejora para continuar"
		elif estado == "DERROTA":
			controles.text = "DERROTA — R reiniciar"
		else:
			controles.text = "P pausa | F3 árboles"
