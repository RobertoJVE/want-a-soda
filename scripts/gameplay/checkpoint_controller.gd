extends Node

var _derrota_activa := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var jugador = get_parent().get_node_or_null("Jugador(Amado Neftali)")
	if jugador != null:
		jugador.murio.connect(activar_derrota)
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
