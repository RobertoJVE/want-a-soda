class_name PantallaVictoria
extends CanvasLayer

const ESCENA_MENU_PRINCIPAL := "res://menu_principal.tscn"

var _ya_mostrada: bool = false
var _lbl_puntaje: Label
var _boton_reiniciar: Button
var _boton_menu: Button
var _boton_salir: Button

func _ready() -> void:
	name = "PantallaVictoria"
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("pantalla_victoria")
	visible = false
	_construir_ui()

func _construir_ui() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(0.05, 0.14, 0.08, 0.86)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var contenedor := VBoxContainer.new()
	contenedor.anchor_left = 0.12
	contenedor.anchor_right = 0.88
	contenedor.anchor_top = 0.16
	contenedor.anchor_bottom = 0.86
	contenedor.alignment = BoxContainer.ALIGNMENT_CENTER
	contenedor.add_theme_constant_override("separation", 18)
	fondo.add_child(contenedor)

	var lbl_titulo := Label.new()
	lbl_titulo.name = "TituloVictoria"
	lbl_titulo.text = "GANASTE"
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo.add_theme_font_size_override("font_size", 76)
	lbl_titulo.add_theme_color_override("font_color", Color("#fde047"))
	lbl_titulo.add_theme_color_override("font_outline_color", Color("#14532d"))
	lbl_titulo.add_theme_constant_override("outline_size", 12)
	contenedor.add_child(lbl_titulo)

	var lbl_sub := Label.new()
	lbl_sub.text = "¡Derrotaste a Carlos Mario Vampiro!"
	lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sub.add_theme_font_size_override("font_size", 24)
	lbl_sub.add_theme_color_override("font_color", Color("#bbf7d0"))
	lbl_sub.add_theme_color_override("font_outline_color", Color("#052e16"))
	lbl_sub.add_theme_constant_override("outline_size", 6)
	contenedor.add_child(lbl_sub)

	_lbl_puntaje = Label.new()
	_lbl_puntaje.name = "PuntajeVictoria"
	_lbl_puntaje.text = "Puntaje final: 0 pts"
	_lbl_puntaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_puntaje.add_theme_font_size_override("font_size", 32)
	_lbl_puntaje.add_theme_color_override("font_color", Color("#ffffff"))
	_lbl_puntaje.add_theme_color_override("font_outline_color", Color("#052e16"))
	_lbl_puntaje.add_theme_constant_override("outline_size", 8)
	contenedor.add_child(_lbl_puntaje)

	var fila_botones := HBoxContainer.new()
	fila_botones.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_botones.add_theme_constant_override("separation", 20)
	contenedor.add_child(fila_botones)

	_boton_reiniciar = _crear_boton("REINICIAR (R)", Color("#15803d"))
	_boton_reiniciar.name = "BotonReiniciar"
	_boton_reiniciar.pressed.connect(_on_reiniciar_pressed)
	fila_botones.add_child(_boton_reiniciar)

	_boton_menu = _crear_boton("MENÚ PRINCIPAL", Color("#b45309"))
	_boton_menu.name = "BotonMenuPrincipal"
	_boton_menu.pressed.connect(_on_menu_pressed)
	fila_botones.add_child(_boton_menu)

	_boton_salir = _crear_boton("SALIR", Color("#991b1b"))
	_boton_salir.name = "BotonSalir"
	_boton_salir.pressed.connect(_on_salir_pressed)
	fila_botones.add_child(_boton_salir)

func _crear_boton(texto: String, color_fondo: Color) -> Button:
	var btn := Button.new()
	btn.text = texto
	btn.custom_minimum_size = Vector2(220, 56)
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", Color.WHITE)

	var estilo := StyleBoxFlat.new()
	estilo.bg_color = color_fondo
	estilo.set_border_width_all(3)
	estilo.border_color = Color("#fde047")
	estilo.set_corner_radius_all(8)

	var hover := estilo.duplicate() as StyleBoxFlat
	hover.bg_color = color_fondo.lightened(0.15)

	btn.add_theme_stylebox_override("normal", estilo)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	return btn

func mostrar_victoria() -> void:
	if _ya_mostrada:
		return
	var escena := get_tree().current_scene if is_inside_tree() else get_parent()
	if escena == null:
		return

	var jugador := get_tree().get_first_node_in_group("jugador")
	if jugador != null and is_instance_valid(jugador) and bool(jugador.get("derrotado")):
		return
	var checkpoint := escena.get_node_or_null("CheckpointController")
	if checkpoint != null and bool(checkpoint.get("_derrota_activa")):
		return

	_ya_mostrada = true

	if checkpoint != null:
		checkpoint.set("_derrota_activa", true)
	for ruta in ["MenuNivel", "HUD/PanelArboles", "HUD/PanelDerrota"]:
		var nodo := escena.get_node_or_null(ruta)
		if nodo != null and nodo.has_method("hide"):
			nodo.hide()

	var puntaje := 0
	var ranking := escena.get_node_or_null("Ranking")
	if ranking != null:
		if ranking.has_method("_fila_actual"):
			puntaje = int(ranking._fila_actual("Amado").get("puntaje", 0))
		if ranking.has_method("registrar_partida_normal"):
			ranking.registrar_partida_normal()

	_lbl_puntaje.text = "Puntaje final: %d pts" % puntaje
	visible = true
	get_tree().paused = true
	_boton_reiniciar.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			get_viewport().set_input_as_handled()
			_on_reiniciar_pressed()
		elif event.keycode in [KEY_P, KEY_F3, KEY_K]:
			get_viewport().set_input_as_handled()

func _on_reiniciar_pressed() -> void:
	var checkpoint := get_parent().get_node("CheckpointController")
	checkpoint.reiniciar_partida()

func _on_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(ESCENA_MENU_PRINCIPAL)

func _on_salir_pressed() -> void:
	get_tree().paused = false
	get_tree().quit()
