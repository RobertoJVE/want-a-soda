extends CanvasLayer

## Inventario visible (autoload "InventarioUI").
## La tecla I lo abre y lo cierra durante la partida normal y Happy Hour, y pausa el
## juego mientras está abierto (como F3 y K). Muestra en una cuadrícula SOLO lo que
## Amado tiene en ese momento: la escopeta base, las armas equipadas y los pasivos,
## cada uno con su ícono, nombre y nivel.
## Lee las listas del jugador (armas_equipadas / pasivos_equipados) y los niveles
## (niveles_armas / niveles_pasivos); los nombres e íconos salen del catálogo del
## menú de nivel, así siempre coinciden con las tarjetas. No modifica ninguna escena.

const ESCENAS_PARTIDA := ["res://mundo.tscn", "res://happy_hour.tscn"]
const RUTA_MENU_NIVEL := "res://menu_nivel.gd"
const RUTA_ICONOS := "res://assets/sprites/icons/"
const ICONO_ESCOPETA := "icono_escopeta.png"
const LIMITE_ARMAS := 5
const LIMITE_PASIVOS := 5
const NIVEL_MAX_ARMA := 8
const NIVEL_MAX_PASIVO := 5
const COLUMNAS := 6
const TAMANO_CASILLA := Vector2(118, 132)

var abierto := false
var _pausa_previa := false
var _catalogo := {}

var _fondo: ColorRect
var _titulo_armas: Label
var _titulo_pasivos: Label
var _grilla_armas: GridContainer
var _grilla_pasivos: GridContainer
var _vacio_pasivos: Label
var _aviso_tecla: Label

func _ready() -> void:
	layer = 96
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cargar_catalogo()
	_construir_ui()
	_cerrar_ui()

func _process(_delta: float) -> void:
	_aviso_tecla.visible = es_partida() and not abierto
	if abierto and not es_partida():
		_cerrar_ui() # Cambió la escena (reinicio o salida): no dejarlo colgado.

func es_partida() -> bool:
	var escena := get_tree().current_scene
	return escena != null and ESCENAS_PARTIDA.has(escena.scene_file_path)

# Va en _input: corre antes que el CheckpointController (_unhandled_input) y, al estar
# después de MenuPausa entre los autoloads, también antes que el menú de pausa.
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if abierto:
		if event.keycode == KEY_I or event.keycode == KEY_ESCAPE:
			cerrar()
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_P, KEY_R, KEY_K, KEY_F3, KEY_M, KEY_B, KEY_T]:
			get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_I and puede_abrirse():
		abrir()
		get_viewport().set_input_as_handled()

## No se abre sobre el menú de nivel, la derrota, la victoria, la pantalla final de
## Happy Hour, el menú de pausa, F3, el ranking ni mientras se escribe un nombre.
func puede_abrirse() -> bool:
	if not es_partida():
		return false
	var escena := get_tree().current_scene
	var jugador = _jugador()
	if jugador == null or ("derrotado" in jugador and jugador.derrotado):
		return false
	var menu_nivel = escena.get_node_or_null("MenuNivel")
	if menu_nivel != null and menu_nivel.visible:
		return false
	var controlador = escena.get_node_or_null("CheckpointController")
	if controlador != null and "_derrota_activa" in controlador and controlador._derrota_activa:
		return false
	var happy_hour = escena.get_node_or_null("HappyHour")
	if happy_hour != null and "terminado" in happy_hour and happy_hour.terminado:
		return false
	for fase in get_tree().get_nodes_in_group("fase_jefes"):
		if "ganada" in fase and fase.ganada:
			return false
	# Pantalla de victoria de los jefes (Guille): no abrir nada encima.
	for victoria in get_tree().get_nodes_in_group("pantalla_victoria"):
		if victoria is CanvasItem and victoria.visible:
			return false
	var menu_pausa = get_node_or_null("/root/MenuPausa")
	if menu_pausa != null and "abierto" in menu_pausa and menu_pausa.abierto:
		return false
	var arboles = escena.get_node_or_null("HUD/PanelArboles")
	if arboles != null and arboles.visible:
		return false
	var ranking = escena.get_node_or_null("Ranking")
	if ranking != null and "panel_ranking" in ranking and ranking.panel_ranking != null and ranking.panel_ranking.visible:
		return false
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return false
	return true

func abrir() -> void:
	if abierto:
		return
	actualizar()
	_pausa_previa = get_tree().paused
	get_tree().paused = true
	abierto = true
	_fondo.show()

func cerrar() -> void:
	if not abierto:
		return
	_cerrar_ui()
	get_tree().paused = _pausa_previa

func _cerrar_ui() -> void:
	abierto = false
	_fondo.hide()

func _jugador() -> Node:
	var escena := get_tree().current_scene
	return escena.get_node_or_null("Jugador(Amado Neftali)") if escena != null else null

# --- Datos ---
func _cargar_catalogo() -> void:
	if not ResourceLoader.exists(RUTA_MENU_NIVEL):
		return
	var script: Script = load(RUTA_MENU_NIVEL)
	var constantes := script.get_script_constant_map()
	for item in constantes.get("CATALOGO_MEJORAS", []):
		_catalogo[str(item["id"])] = item

## Lo que Amado tiene ahora: [{id, nombre, nivel, nivel_max, icono, detalle}].
func obtener_armas() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var jugador = _jugador()
	if jugador == null:
		return lista
	var dano := int(jugador.dano_escopeta) if "dano_escopeta" in jugador else 0
	var recarga := float(jugador.recarga_escopeta) if "recarga_escopeta" in jugador else 0.0
	lista.append({
		"id": "escopeta", "nombre": "Escopeta", "nivel": 0, "nivel_max": 0,
		"icono": ICONO_ESCOPETA, "detalle": "Daño %d · %.2f s" % [dano, recarga],
	})
	if "armas_equipadas" in jugador:
		for id in jugador.armas_equipadas:
			lista.append(_entrada(id, int(jugador.niveles_armas.get(id, 1)), NIVEL_MAX_ARMA))
	return lista

func obtener_pasivos() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var jugador = _jugador()
	if jugador == null or not "pasivos_equipados" in jugador:
		return lista
	for id in jugador.pasivos_equipados:
		lista.append(_entrada(id, int(jugador.niveles_pasivos.get(id, 1)), NIVEL_MAX_PASIVO))
	return lista

func _entrada(id: String, nivel: int, nivel_max: int) -> Dictionary:
	var item: Dictionary = _catalogo.get(id, {})
	return {
		"id": id,
		"nombre": str(item.get("nombre", id.capitalize())),
		"nivel": nivel,
		"nivel_max": nivel_max,
		"icono": str(item.get("icono", "")),
		"detalle": "",
	}

func actualizar() -> void:
	var armas := obtener_armas()
	var pasivos := obtener_pasivos()
	_llenar(_grilla_armas, armas)
	_llenar(_grilla_pasivos, pasivos)
	# La escopeta base no ocupa lugar: el tope es de 5 armas extra.
	_titulo_armas.text = "ARMAS  %d/%d  (+ escopeta)" % [armas.size() - 1, LIMITE_ARMAS]
	_titulo_pasivos.text = "PASIVOS  %d/%d" % [pasivos.size(), LIMITE_PASIVOS]
	_vacio_pasivos.visible = pasivos.is_empty()

func _llenar(grilla: GridContainer, entradas: Array[Dictionary]) -> void:
	for hijo in grilla.get_children():
		grilla.remove_child(hijo)
		hijo.queue_free()
	for entrada in entradas:
		grilla.add_child(_crear_casilla(entrada))

# --- Interfaz ---
func _construir_ui() -> void:
	_fondo = ColorRect.new()
	_fondo.color = Color(0.02, 0.01, 0.06, 0.72)
	_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fondo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fondo.add_child(centro)

	var panel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.09, 0.05, 0.12, 0.97)
	estilo.set_border_width_all(3)
	estilo.border_color = Color("#f59e0b")
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = 24
	estilo.content_margin_right = 24
	estilo.content_margin_top = 16
	estilo.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", estilo)
	centro.add_child(panel)

	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 10)
	panel.add_child(caja)

	caja.add_child(_crear_texto("INVENTARIO", 30, Color("#f59e0b")))
	_titulo_armas = _crear_texto("", 18, Color("#fbbf24"))
	caja.add_child(_titulo_armas)
	_grilla_armas = _crear_grilla()
	caja.add_child(_grilla_armas)
	_titulo_pasivos = _crear_texto("", 18, Color("#fbbf24"))
	caja.add_child(_titulo_pasivos)
	_vacio_pasivos = _crear_texto("Todavía no tienes pasivos", 16, Color(1, 1, 1, 0.6))
	caja.add_child(_vacio_pasivos)
	_grilla_pasivos = _crear_grilla()
	caja.add_child(_grilla_pasivos)
	caja.add_child(_crear_texto("I o Esc — cerrar", 16, Color(1, 1, 1, 0.75)))

	# Recordatorio en partida, sobre el de "Esc — menú".
	_aviso_tecla = Label.new()
	_aviso_tecla.text = "I — inventario"
	_aviso_tecla.add_theme_font_size_override("font_size", 16)
	_aviso_tecla.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	_aviso_tecla.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_aviso_tecla.add_theme_constant_override("outline_size", 4)
	_aviso_tecla.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_aviso_tecla.offset_left = -160
	_aviso_tecla.offset_top = -54
	_aviso_tecla.offset_right = -12
	_aviso_tecla.offset_bottom = -30
	_aviso_tecla.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_aviso_tecla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_aviso_tecla)

func _crear_grilla() -> GridContainer:
	var grilla := GridContainer.new()
	grilla.columns = COLUMNAS
	grilla.add_theme_constant_override("h_separation", 8)
	grilla.add_theme_constant_override("v_separation", 8)
	return grilla

func _crear_casilla(entrada: Dictionary) -> Control:
	var casilla := PanelContainer.new()
	casilla.name = "Casilla_" + str(entrada["id"])
	casilla.custom_minimum_size = TAMANO_CASILLA
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.16, 0.1, 0.2, 1.0)
	estilo.set_border_width_all(2)
	var al_maximo: bool = entrada["nivel_max"] > 0 and entrada["nivel"] >= entrada["nivel_max"]
	estilo.border_color = Color("#22c55e") if al_maximo else Color(1, 1, 1, 0.25)
	estilo.set_corner_radius_all(6)
	estilo.content_margin_left = 6
	estilo.content_margin_right = 6
	estilo.content_margin_top = 6
	estilo.content_margin_bottom = 6
	casilla.add_theme_stylebox_override("panel", estilo)

	var caja := VBoxContainer.new()
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.add_theme_constant_override("separation", 2)
	casilla.add_child(caja)

	var icono := TextureRect.new()
	icono.custom_minimum_size = Vector2(56, 56)
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icono.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ruta: String = RUTA_ICONOS + str(entrada["icono"])
	if not str(entrada["icono"]).is_empty() and ResourceLoader.exists(ruta):
		icono.texture = load(ruta)
	caja.add_child(icono)

	var nombre := _crear_texto(str(entrada["nombre"]), 13, Color(1, 1, 1))
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nombre.custom_minimum_size = Vector2(TAMANO_CASILLA.x - 12, 0)
	caja.add_child(nombre)

	var texto_nivel := ""
	if int(entrada["nivel_max"]) > 0:
		texto_nivel = "NV %d/%d%s" % [entrada["nivel"], entrada["nivel_max"], "  MAX" if al_maximo else ""]
	else:
		texto_nivel = str(entrada["detalle"])
	caja.add_child(_crear_texto(texto_nivel, 13, Color("#22c55e") if al_maximo else Color("#fbbf24")))
	return casilla

func _crear_texto(texto: String, tamano: int, color: Color) -> Label:
	var label := Label.new()
	label.text = texto
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", tamano)
	label.add_theme_color_override("font_color", color)
	return label
