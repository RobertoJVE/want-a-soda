extends CanvasLayer

## Menú de pausa (autoload "MenuPausa").
## Esc lo abre durante la partida normal y Happy Hour: Continuar, Reiniciar,
## volumen (música y general), Controles, pantalla completa y Salir al menú.
## Reiniciar y Salir piden confirmación. No modifica las escenas del juego: detecta
## la escena actual por su ruta y no se abre sobre el menú de nivel, la derrota ni
## la pantalla final de Happy Hour.
## También maneja los ajustes guardados (volúmenes y pantalla completa) y F11.

const RUTA_AJUSTES := "user://ajustes.cfg"
const ESCENA_MENU := "res://menu_principal.tscn"
const ESCENAS_PARTIDA := ["res://mundo.tscn", "res://happy_hour.tscn"]
const BUS_MUSICA := "Musica"
const BUS_GENERAL := "Master"

## Guía de teclas (las que existen en el código del juego).
const CONTROLES := [
	["Flechas", "Mover a Amado (las armas disparan solas)"],
	["Esc", "Abrir / cerrar este menú"],
	["P", "Pausa rápida"],
	["R", "Reiniciar la partida"],
	["F3", "Panel de árboles (misiones)"],
	["I", "Inventario: armas y pasivos que tienes"],
	["K", "Ranking (partida normal)"],
	["B", "Atajo a la pelea con los jefes (demo)"],
	["N", "Silenciar / activar la música"],
	["F11", "Pantalla completa / ventana"],
	["Menú de nivel", "Clic o flechas + Enter; botón para deshacer"],
	["Happy Hour (final)", "Enter guarda el nombre · Esc no guarda · M menú"],
]

var abierto := false
var volumen_musica := 0.8
var volumen_general := 1.0
var pantalla_completa := true

var _pausa_previa := false
var _accion_pendiente := ""

var _fondo: ColorRect
var _panel: PanelContainer
var _vista_principal: VBoxContainer
var _vista_controles: VBoxContainer
var _vista_confirmar: VBoxContainer
var _label_confirmar: Label
var _boton_continuar: Button
var _boton_confirmar_si: Button
var _boton_volver_controles: Button
var _slider_musica: HSlider
var _slider_general: HSlider
var _label_musica: Label
var _label_general: Label
var _check_silencio: CheckBox
var _check_pantalla: CheckBox
var _aviso_esc: Label

func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cargar_ajustes()
	_construir_ui()
	_cerrar_ui()
	# Diferido: la música crea su bus en su propio _ready.
	call_deferred("_aplicar_ajustes")

func _process(_delta: float) -> void:
	_aviso_esc.visible = es_partida() and not abierto
	if abierto and not es_partida():
		_cerrar_ui() # Cambió la escena (ej. reinicio o salida): no dejar el menú colgado.

func es_partida() -> bool:
	var escena := get_tree().current_scene
	return escena != null and ESCENAS_PARTIDA.has(escena.scene_file_path)

# _input corre después del _input de la escena y antes de su _unhandled_input:
# así P y R del CheckpointController no actúan con el menú abierto.
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_F11:
		alternar_pantalla_completa()
		get_viewport().set_input_as_handled()
		return
	if not es_partida():
		return
	if abierto:
		if event.keycode == KEY_ESCAPE:
			_atras()
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_P, KEY_R, KEY_K, KEY_F3, KEY_M, KEY_T]:
			get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_ESCAPE and puede_abrirse():
		abrir()
		get_viewport().set_input_as_handled()

## No se abre sobre el menú de nivel, la derrota, la pantalla final de Happy Hour,
## el panel de árboles (F3), el ranking (K) ni mientras se escribe en un campo de texto.
## F3 y K manejan su propia pausa: si el menú los cerrara a la fuerza, su pausa no se
## restauraría y el juego quedaría trabado al continuar.
func puede_abrirse() -> bool:
	if not es_partida():
		return false
	var escena := get_tree().current_scene
	var menu_nivel = escena.get_node_or_null("MenuNivel")
	if menu_nivel != null and menu_nivel.visible:
		return false
	var controlador = escena.get_node_or_null("CheckpointController")
	if controlador != null and "_derrota_activa" in controlador and controlador._derrota_activa:
		return false
	var happy_hour = escena.get_node_or_null("HappyHour")
	if happy_hour != null and "terminado" in happy_hour and happy_hour.terminado:
		return false
	var jugador = escena.get_node_or_null("Jugador(Amado Neftali)")
	if jugador != null and "derrotado" in jugador and jugador.derrotado:
		return false
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return false
	var arboles = escena.get_node_or_null("HUD/PanelArboles")
	if arboles != null and arboles.visible:
		return false
	if _ranking_abierto(escena):
		return false
	# Pantalla de victoria de los jefes (Guille): no abrir nada encima.
	for victoria in get_tree().get_nodes_in_group("pantalla_victoria"):
		if victoria is CanvasItem and victoria.visible:
			return false
	var inventario = get_node_or_null("/root/InventarioUI")
	if inventario != null and "abierto" in inventario and inventario.abierto:
		return false
	return true

func _ranking_abierto(escena: Node) -> bool:
	for nombre in ["Ranking", "VisualizadorRanking"]:
		var ranking = escena.get_node_or_null(nombre)
		if ranking != null and "panel_ranking" in ranking and ranking.panel_ranking != null and ranking.panel_ranking.visible:
			return true
	return false

func abrir() -> void:
	if abierto:
		return
	_pausa_previa = get_tree().paused
	get_tree().paused = true
	abierto = true
	_sincronizar_controles()
	_mostrar_vista(_vista_principal)
	_fondo.show()
	_boton_continuar.grab_focus()

func continuar() -> void:
	if not abierto:
		return
	_cerrar_ui()
	get_tree().paused = _pausa_previa

func _cerrar_ui() -> void:
	abierto = false
	_accion_pendiente = ""
	_fondo.hide()

func _atras() -> void:
	if _vista_principal.visible:
		continuar()
	else:
		_mostrar_vista(_vista_principal)
		_boton_continuar.grab_focus()

# --- Acciones con confirmación ---
func pedir_reiniciar() -> void:
	_pedir_confirmacion("reiniciar", "¿Reiniciar la partida?\nSe pierde el progreso de esta partida.", "Sí, reiniciar")

func pedir_salir() -> void:
	_pedir_confirmacion("salir", "¿Salir al menú principal?\nSe pierde el progreso de esta partida.", "Sí, salir")

func _pedir_confirmacion(accion: String, texto: String, texto_si: String) -> void:
	_accion_pendiente = accion
	_label_confirmar.text = texto
	_boton_confirmar_si.text = texto_si
	_mostrar_vista(_vista_confirmar)
	_boton_confirmar_si.grab_focus()

func confirmar() -> void:
	var accion := _accion_pendiente
	_cerrar_ui()
	get_tree().paused = false
	if accion == "reiniciar":
		var controlador = get_tree().current_scene.get_node_or_null("CheckpointController")
		if controlador != null and controlador.has_method("reiniciar_partida"):
			controlador.reiniciar_partida()
		else:
			get_tree().reload_current_scene()
	elif accion == "salir":
		get_tree().change_scene_to_file(ESCENA_MENU)

func cancelar_confirmacion() -> void:
	_accion_pendiente = ""
	_mostrar_vista(_vista_principal)
	_boton_continuar.grab_focus()

func mostrar_controles() -> void:
	_mostrar_vista(_vista_controles)
	_boton_volver_controles.grab_focus()

# --- Ajustes (volumen y pantalla) ---
func establecer_volumen_musica(valor: float) -> void:
	volumen_musica = clampf(valor, 0.0, 1.0)
	_aplicar_volumenes()
	_guardar_ajustes()

func establecer_volumen_general(valor: float) -> void:
	volumen_general = clampf(valor, 0.0, 1.0)
	_aplicar_volumenes()
	_guardar_ajustes()

func alternar_pantalla_completa() -> void:
	establecer_pantalla_completa(not pantalla_completa)

func establecer_pantalla_completa(valor: bool) -> void:
	pantalla_completa = valor
	_aplicar_pantalla()
	_guardar_ajustes()
	if _check_pantalla != null:
		_check_pantalla.set_pressed_no_signal(pantalla_completa)

func _aplicar_ajustes() -> void:
	_aplicar_volumenes()
	_aplicar_pantalla()
	var musica = get_node_or_null("/root/Musica")
	if musica != null and musica.has_signal("silencio_cambiado"):
		musica.silencio_cambiado.connect(func(_s): _sincronizar_controles())

func _aplicar_volumenes() -> void:
	_volumen_bus(BUS_MUSICA, volumen_musica)
	_volumen_bus(BUS_GENERAL, volumen_general)
	_actualizar_textos_volumen()

func _volumen_bus(nombre: String, lineal: float) -> void:
	var indice := AudioServer.get_bus_index(nombre)
	if indice >= 0:
		AudioServer.set_bus_volume_db(indice, -80.0 if lineal <= 0.001 else linear_to_db(lineal))

func _aplicar_pantalla() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var modo := DisplayServer.WINDOW_MODE_FULLSCREEN if pantalla_completa else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != modo:
		DisplayServer.window_set_mode(modo)

func _cargar_ajustes() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA_AJUSTES) != OK:
		return
	volumen_musica = clampf(float(cfg.get_value("audio", "musica", volumen_musica)), 0.0, 1.0)
	volumen_general = clampf(float(cfg.get_value("audio", "general", volumen_general)), 0.0, 1.0)
	pantalla_completa = bool(cfg.get_value("pantalla", "completa", pantalla_completa))

func _guardar_ajustes() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "musica", volumen_musica)
	cfg.set_value("audio", "general", volumen_general)
	cfg.set_value("pantalla", "completa", pantalla_completa)
	cfg.save(RUTA_AJUSTES)

func _sincronizar_controles() -> void:
	if _slider_musica == null:
		return
	_slider_musica.set_value_no_signal(volumen_musica * 100.0)
	_slider_general.set_value_no_signal(volumen_general * 100.0)
	var musica = get_node_or_null("/root/Musica")
	_check_silencio.set_pressed_no_signal(musica != null and musica.silenciada)
	_check_pantalla.set_pressed_no_signal(pantalla_completa)
	_actualizar_textos_volumen()

func _actualizar_textos_volumen() -> void:
	if _label_musica == null:
		return
	_label_musica.text = "Música: %d%%" % roundi(volumen_musica * 100.0)
	_label_general.text = "General: %d%%" % roundi(volumen_general * 100.0)

# --- Interfaz ---
func _mostrar_vista(vista: Control) -> void:
	for v in [_vista_principal, _vista_controles, _vista_confirmar]:
		v.visible = v == vista

func _construir_ui() -> void:
	_fondo = ColorRect.new()
	_fondo.color = Color(0.02, 0.01, 0.06, 0.78)
	_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fondo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fondo.add_child(centro)

	_panel = PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.09, 0.05, 0.12, 0.97)
	estilo.set_border_width_all(3)
	estilo.border_color = Color("#f59e0b")
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = 28
	estilo.content_margin_right = 28
	estilo.content_margin_top = 18
	estilo.content_margin_bottom = 18
	_panel.add_theme_stylebox_override("panel", estilo)
	_panel.custom_minimum_size = Vector2(460, 0)
	centro.add_child(_panel)

	var contenedor := VBoxContainer.new()
	_panel.add_child(contenedor)

	# Vista principal
	_vista_principal = _crear_vista(contenedor, "PAUSA")
	_boton_continuar = _crear_boton(_vista_principal, "Continuar", continuar)
	_crear_boton(_vista_principal, "Reiniciar partida", pedir_reiniciar)

	_label_musica = _crear_texto(_vista_principal, "", 18, Color(1, 1, 1))
	_slider_musica = _crear_slider(_vista_principal, func(v): establecer_volumen_musica(v / 100.0))
	_check_silencio = CheckBox.new()
	_check_silencio.text = "Silenciar música (N)"
	_check_silencio.toggled.connect(func(activo):
		var musica = get_node_or_null("/root/Musica")
		if musica != null:
			musica.establecer_silencio(activo))
	_vista_principal.add_child(_check_silencio)
	_label_general = _crear_texto(_vista_principal, "", 18, Color(1, 1, 1))
	_slider_general = _crear_slider(_vista_principal, func(v): establecer_volumen_general(v / 100.0))

	_check_pantalla = CheckBox.new()
	_check_pantalla.text = "Pantalla completa (F11)"
	_check_pantalla.toggled.connect(establecer_pantalla_completa)
	_vista_principal.add_child(_check_pantalla)

	_crear_boton(_vista_principal, "Controles", mostrar_controles)
	_crear_boton(_vista_principal, "Salir al menú principal", pedir_salir)

	# Vista de controles
	_vista_controles = _crear_vista(contenedor, "CONTROLES")
	var tabla := GridContainer.new()
	tabla.columns = 2
	tabla.add_theme_constant_override("h_separation", 18)
	tabla.add_theme_constant_override("v_separation", 6)
	for fila in CONTROLES:
		_crear_texto(tabla, fila[0], 18, Color("#fbbf24"))
		var desc := _crear_texto(tabla, fila[1], 18, Color(1, 1, 1))
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_vista_controles.add_child(tabla)
	_boton_volver_controles = _crear_boton(_vista_controles, "Volver", cancelar_confirmacion)

	# Vista de confirmación
	_vista_confirmar = _crear_vista(contenedor, "¿SEGURO?")
	_label_confirmar = _crear_texto(_vista_confirmar, "", 20, Color(1, 1, 1))
	_boton_confirmar_si = _crear_boton(_vista_confirmar, "Sí", confirmar)
	_crear_boton(_vista_confirmar, "Cancelar", cancelar_confirmacion)

	# Recordatorio en partida (esquina inferior derecha).
	_aviso_esc = Label.new()
	_aviso_esc.text = "Esc — menú"
	_aviso_esc.add_theme_font_size_override("font_size", 16)
	_aviso_esc.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	_aviso_esc.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_aviso_esc.add_theme_constant_override("outline_size", 4)
	_aviso_esc.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_aviso_esc.offset_left = -130
	_aviso_esc.offset_top = -30
	_aviso_esc.offset_right = -12
	_aviso_esc.offset_bottom = -6
	_aviso_esc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_aviso_esc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_aviso_esc)

func _crear_vista(padre: Node, titulo: String) -> VBoxContainer:
	var vista := VBoxContainer.new()
	vista.add_theme_constant_override("separation", 10)
	padre.add_child(vista)
	_crear_texto(vista, titulo, 32, Color("#f59e0b"))
	return vista

func _crear_texto(padre: Node, texto: String, tamano: int, color: Color) -> Label:
	var label := Label.new()
	label.text = texto
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", tamano)
	label.add_theme_color_override("font_color", color)
	padre.add_child(label)
	return label

func _crear_boton(padre: Node, texto: String, accion: Callable) -> Button:
	var boton := Button.new()
	boton.text = texto
	boton.custom_minimum_size = Vector2(0, 40)
	boton.add_theme_font_size_override("font_size", 20)
	boton.pressed.connect(accion)
	boton.mouse_entered.connect(boton.grab_focus)
	padre.add_child(boton)
	return boton

func _crear_slider(padre: Node, al_cambiar: Callable) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.custom_minimum_size = Vector2(0, 24)
	slider.value_changed.connect(al_cambiar)
	padre.add_child(slider)
	return slider
