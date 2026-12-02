class_name FaseJefes
extends Node

## Plan B de la fase de jefes (si los jefes de Guille no llegan a tiempo).
## Va en el grupo "fase_jefes": la tecla B de Roberto (y cualquier otro script)
## lo encuentra con get_first_node_in_group("fase_jefes").iniciar_fase_jefes().
## - Al minuto 5 de la partida normal (o con iniciar_fase_jefes()):
##   mueren los enemigos normales, se detienen las oleadas, sale un aviso y
##   aparecen los jefes con su barra de vida.
## - Derrotar a todos los jefes termina la partida con la pantalla de victoria
##   (R juega otra vez, M vuelve al menú principal).

signal fase_iniciada
signal victoria

const MINUTO_JEFES_S := 300.0
const RETRASO_JEFES_S := 1.6
const ESCENA_MENU := "res://menu_principal.tscn"

## Los jefes del plan B: reutilizan el arte de Gordito Bolito y de Tenchis.
const JEFES := [
	{
		"nombre": "El Patrón Bolito",
		"vida_maxima": 1000, "velocidad": 85.0, "velocidad_embestida": 500.0,
		"dano_contacto": 5, "dano_embestida": 12, "cada_cuanto_embiste": 4.0,
		"escena_sprite": "res://enemigo(gordo_bolito).tscn", "escala": 2.6,
		"tinte": Color(1.0, 0.55, 0.55), "escena_refuerzo": "res://enemigo(gordo_bolito).tscn",
		"refuerzos_fase_2": 3,
	},
	{
		"nombre": "La Tenchis Mayor",
		"vida_maxima": 700, "velocidad": 135.0, "velocidad_embestida": 580.0,
		"dano_contacto": 4, "dano_embestida": 10, "cada_cuanto_embiste": 3.0,
		"escena_sprite": "res://enemigo_tenchis.tscn", "escala": 2.0,
		"tinte": Color(0.85, 0.65, 1.0), "escena_refuerzo": "res://enemigo_tenchis.tscn",
		"refuerzos_fase_2": 3,
	},
]

var iniciada := false
var ganada := false
var jefes: Array[Node] = []
var tiempo_partida_s := 0.0
var _tiempo_generador_al_iniciar := 0.0
var _tiempo_desde_inicio := 0.0

var _mundo: Node
var _jugador: Node2D
var _generador: Node
var _capa: CanvasLayer
var _caja_barras: VBoxContainer
var _barras := {}
var _aviso: Label
var _panel_victoria: ColorRect
var _label_victoria: Label

func _ready() -> void:
	add_to_group("fase_jefes")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mundo = get_parent()
	_jugador = _mundo.get_node_or_null("Jugador(Amado Neftali)") as Node2D
	_generador = _mundo.get_node_or_null("GeneradorEnemigos")
	_crear_hud()

func _process(delta: float) -> void:
	if ganada:
		get_tree().paused = true # Si alguien quita la pausa, la victoria sigue.
		return
	if get_tree().paused:
		return
	tiempo_partida_s += delta
	if iniciada:
		_tiempo_desde_inicio += delta
	if not iniciada and _tiempo_de_partida() >= MINUTO_JEFES_S:
		iniciar_fase_jefes()

func _tiempo_de_partida() -> float:
	if _generador != null and _generador.has_method("obtener_tiempo_partida_s"):
		return _generador.obtener_tiempo_partida_s()
	return tiempo_partida_s

## Punto de entrada de la fase (minuto 5 o atajo B). Llamarlo dos veces no duplica jefes.
func iniciar_fase_jefes() -> void:
	if iniciada or ganada:
		return
	if _jugador != null and "derrotado" in _jugador and _jugador.derrotado:
		return
	iniciada = true
	_tiempo_generador_al_iniciar = _tiempo_de_partida()
	_detener_oleadas()
	_eliminar_enemigos_normales()
	_mostrar_aviso("¡LLEGARON LOS JEFES!")
	fase_iniciada.emit()
	var timer := get_tree().create_timer(RETRASO_JEFES_S, false)
	timer.timeout.connect(_aparecer_jefes)

func _detener_oleadas() -> void:
	if _generador == null:
		return
	if "modo_continuo" in _generador:
		_generador.modo_continuo = false
	if _generador.has_method("programar_eventos"):
		var vacio: Array[Dictionary] = []
		_generador.programar_eventos(vacio) # Vacía la cola FIFO.
	_generador.process_mode = Node.PROCESS_MODE_DISABLED

func _eliminar_enemigos_normales() -> void:
	for enemigo in get_tree().get_nodes_in_group("enemigo"):
		if enemigo.is_in_group("jefe") or not is_instance_valid(enemigo):
			continue
		enemigo.remove_from_group("enemigo")
		enemigo.process_mode = Node.PROCESS_MODE_DISABLED
		if enemigo is CanvasItem:
			var tween := enemigo.create_tween()
			tween.tween_property(enemigo, "modulate", Color(1, 1, 1, 0), 0.35)
			tween.tween_callback(enemigo.queue_free)
		else:
			enemigo.queue_free()

func _aparecer_jefes() -> void:
	if ganada or not is_inside_tree():
		return
	var centro := _jugador.global_position if _jugador != null else Vector2(800, 520)
	for i in range(JEFES.size()):
		var jefe := JefeFinal.new().configurar(JEFES[i])
		var lado := -1.0 if i % 2 == 0 else 1.0
		jefe.global_position = Vector2(centro.x + lado * 380.0, clampf(centro.y, JefeFinal.CALLE_Y_MIN, JefeFinal.CALLE_Y_MAX))
		jefe.vida_cambiada.connect(_on_vida_jefe)
		jefe.muerte_real.connect(_on_jefe_derrotado.bind(jefe))
		jefes.append(jefe)
		_mundo.add_child(jefe)
		_crear_barra(jefe)

func jefes_vivos() -> int:
	var vivos := 0
	for jefe in jefes:
		if is_instance_valid(jefe) and not jefe.derrotado:
			vivos += 1
	return vivos

func _on_jefe_derrotado(_id: int, jefe: Node) -> void:
	if _barras.has(jefe):
		_barras[jefe].get_parent().queue_free()
		_barras.erase(jefe)
	if jefes_vivos() == 0 and not ganada:
		_ganar()

func _ganar() -> void:
	ganada = true
	victoria.emit()
	var ranking = _mundo.get_node_or_null("Ranking")
	if ranking != null and ranking.has_method("registrar_partida_normal"):
		ranking.registrar_partida_normal()
	get_tree().paused = true
	var nivel: int = _jugador.nivel_actual if _jugador != null and "nivel_actual" in _jugador else 1
	# Reloj propio: el del generador se detiene al empezar la fase de jefes.
	var total := maxf(tiempo_partida_s, _tiempo_generador_al_iniciar + _tiempo_desde_inicio)
	var minutos := floori(total / 60.0)
	var segundos := int(total) % 60
	_label_victoria.text = "¡VICTORIA!\n\nAmado le ganó a los jefes del barrio\n\nTiempo: %d:%02d     Nivel: %d\n\nR — jugar otra vez     M — menú principal" % [minutos, segundos, nivel]
	_panel_victoria.show()

# En la victoria: R la maneja el CheckpointController (reinicia); M vuelve al menú;
# P, F3, K y Esc no hacen nada (no quitan la pausa ni abren paneles encima).
func _input(event: InputEvent) -> void:
	if not ganada or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_M:
		get_viewport().set_input_as_handled()
		get_tree().paused = false
		get_tree().change_scene_to_file(ESCENA_MENU)
	elif event.keycode in [KEY_P, KEY_F3, KEY_K, KEY_ESCAPE, KEY_B]:
		get_viewport().set_input_as_handled()

# --- HUD ---
func _crear_hud() -> void:
	_capa = CanvasLayer.new()
	_capa.layer = 60
	_capa.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_capa)

	_caja_barras = VBoxContainer.new()
	_caja_barras.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_caja_barras.offset_left = -260
	_caja_barras.offset_right = 260
	_caja_barras.offset_top = 52
	_caja_barras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.add_child(_caja_barras)

	_aviso = _crear_label(48, Color(1.0, 0.3, 0.2))
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_aviso.offset_left = -400
	_aviso.offset_right = 400
	_aviso.offset_top = -60
	_aviso.offset_bottom = 60
	_aviso.modulate.a = 0.0
	_capa.add_child(_aviso)

	_panel_victoria = ColorRect.new()
	_panel_victoria.color = Color(0.02, 0.06, 0.02, 0.85)
	_panel_victoria.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel_victoria.hide()
	_capa.add_child(_panel_victoria)
	_label_victoria = _crear_label(34, Color(1.0, 0.9, 0.3))
	_label_victoria.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label_victoria.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_panel_victoria.add_child(_label_victoria)

func _crear_label(tamano: int, color: Color) -> Label:
	var label := Label.new()
	var ajustes := LabelSettings.new()
	ajustes.font_size = tamano
	ajustes.font_color = color
	ajustes.outline_size = maxi(4, floori(tamano / 6.0))
	ajustes.outline_color = Color(0, 0, 0)
	label.label_settings = ajustes
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _crear_barra(jefe: JefeFinal) -> void:
	var fila := VBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nombre := _crear_label(18, Color(1, 1, 1))
	nombre.text = jefe.nombre
	fila.add_child(nombre)
	var barra := ProgressBar.new()
	barra.max_value = jefe.vida_maxima
	barra.value = jefe.vida
	barra.show_percentage = false
	barra.custom_minimum_size = Vector2(520, 16)
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.1, 0.0, 0.0, 0.8)
	var relleno := StyleBoxFlat.new()
	relleno.bg_color = jefe.tinte.darkened(0.2)
	barra.add_theme_stylebox_override("background", fondo)
	barra.add_theme_stylebox_override("fill", relleno)
	fila.add_child(barra)
	_caja_barras.add_child(fila)
	_barras[jefe] = barra

func _on_vida_jefe(jefe: Node, vida: int, _vida_maxima: int) -> void:
	if _barras.has(jefe):
		_barras[jefe].value = vida

func _mostrar_aviso(texto: String) -> void:
	_aviso.text = texto
	_aviso.modulate.a = 1.0
	var tween := _aviso.create_tween()
	tween.tween_interval(1.8)
	tween.tween_property(_aviso, "modulate:a", 0.0, 0.6)
