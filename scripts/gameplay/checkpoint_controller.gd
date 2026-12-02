extends Node

const RUTA_MENU_MUERTE := "res://scripts/ui/menu_muerte.gd"

var _derrota_activa := false
var _reiniciando := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var jugador = get_parent().get_node_or_null("Jugador(Amado Neftali)")
	if jugador != null:
		jugador.murio.connect(activar_derrota)
	_crear_menu_muerte()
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
	get_tree().paused = true
	var panel = get_parent().get_node_or_null("HUD/PanelDerrota")
	if panel:
		panel.show()
		panel.get_node("Reiniciar").grab_focus()
	_actualizar_estado("DERROTA")

# El menú de muerte (Game Over) se crea por código para no tocar mundo.tscn. Se agrega
# diferido porque en _ready el padre todavía está montando sus hijos. Al morir, el menú
# esconde HUD/PanelDerrota (no se borra: tree_demo_panel y las pruebas lo usan).
func _crear_menu_muerte() -> void:
	var script = load(RUTA_MENU_MUERTE)
	if script == null or get_parent() == null:
		return
	var menu = script.new()
	menu.name = "MenuMuerte"
	_agregar_menu_muerte.call_deferred(menu)

# Happy Hour (happy_hour.tscn instancia mundo.tscn) tiene su propia pantalla final y pide
# el nombre para el ranking; el Game Over la taparía. Se revisa aquí, ya diferido, y no en
# _ready, para no depender del orden en que se agregan o inician los nodos.
func _agregar_menu_muerte(menu: Node) -> void:
	var mundo = get_parent()
	if mundo == null or mundo.has_node("HappyHour"):
		menu.free()
		return
	mundo.add_child(menu)

# R, el botón Reintentar o ambos en el mismo frame recargan la escena una sola vez.
func reiniciar_partida() -> void:
	if _reiniciando:
		return
	_reiniciando = true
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
