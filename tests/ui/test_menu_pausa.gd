extends "res://tests/datos_prueba.gd"

## Pruebas del menú de pausa (autoload MenuPausa): abrir con Esc, bloquear P/R
## con el menú abierto, continuar, confirmar reiniciar/salir, volumen, controles,
## pantalla completa y casos en que no debe abrirse.

const RUTA_AJUSTES := "user://ajustes.cfg"

var _pasan := 0
var _fallan := 0
var menu: CanvasLayer
var _respaldo_ajustes := ""

func _init() -> void:
	# Carpeta de datos temporal: no toca el ranking, el récord ni los ajustes reales.
	aislar()
	call_deferred("_run")

func _run() -> void:
	print("=== MENÚ DE PAUSA ===")
	_respaldar_ajustes()
	menu = root.get_node_or_null("MenuPausa")
	_assert("el autoload MenuPausa existe", menu != null)
	if menu == null:
		_terminar()
		return

	# En el menú principal Esc no abre nada.
	change_scene_to_file("res://menu_principal.tscn")
	await _esperar(0.4)
	_tecla(KEY_ESCAPE)
	await process_frame
	_assert("en el menú principal Esc no abre el menú de pausa", not menu.abierto)
	_assert("en el menú principal no se muestra el aviso Esc", not menu._aviso_esc.visible)

	change_scene_to_file("res://mundo.tscn")
	await _esperar(0.6)
	var mundo := current_scene
	_assert("en partida se muestra el aviso 'Esc — menú'", menu._aviso_esc.visible)
	_tecla(KEY_ESCAPE)
	await process_frame
	_assert("Esc abre el menú y pausa", menu.abierto and paused and menu._fondo.visible)
	_assert("el foco queda en Continuar", menu._boton_continuar.has_focus())

	_tecla(KEY_P)
	await process_frame
	_assert("P no quita la pausa con el menú abierto", paused and menu.abierto)
	_tecla(KEY_R)
	await _esperar(0.2)
	_assert("R no reinicia con el menú abierto", current_scene == mundo and menu.abierto)

	_tecla(KEY_ESCAPE)
	await process_frame
	_assert("Esc otra vez cierra el menú y reanuda", not menu.abierto and not paused)

	# Si ya estaba en pausa con P, al continuar sigue en pausa.
	_tecla(KEY_P)
	await process_frame
	_tecla(KEY_ESCAPE)
	await process_frame
	menu._boton_continuar.pressed.emit()
	await process_frame
	_assert("Continuar respeta la pausa previa de P", not menu.abierto and paused)
	_tecla(KEY_P)
	await process_frame

	# Esc + P en el otro orden: abrir con Esc, cerrar con Esc y P sigue funcionando.
	_tecla(KEY_ESCAPE)
	await process_frame
	_tecla(KEY_ESCAPE)
	await process_frame
	_tecla(KEY_P)
	await process_frame
	_assert("tras cerrar el menú, P pausa normal", paused and not menu.abierto)
	_tecla(KEY_P)
	await process_frame
	_assert("y P quita la pausa: el juego no queda trabado", not paused)

	# No se abre encima del panel F3 ni del ranking (K): manejan su propia pausa.
	var arboles = mundo.get_node_or_null("HUD/PanelArboles")
	if arboles != null:
		_tecla(KEY_F3)
		await process_frame
		var f3_abierto: bool = arboles.visible
		_tecla(KEY_ESCAPE)
		await process_frame
		_assert("Esc no abre la pausa encima del panel F3", f3_abierto and not menu.abierto)
		_tecla(KEY_F3)
		await process_frame
		_assert("al cerrar F3 el juego no queda pausado", not arboles.visible and not paused)
	var ranking = mundo.get_node_or_null("Ranking")
	if ranking != null and "panel_ranking" in ranking:
		_tecla(KEY_K)
		await process_frame
		var k_abierto: bool = ranking.panel_ranking.visible
		_tecla(KEY_ESCAPE)
		await process_frame
		_assert("Esc no abre la pausa encima del ranking (K)", k_abierto and not menu.abierto)
		_tecla(KEY_K)
		await process_frame
		_assert("al cerrar el ranking el juego no queda pausado", not ranking.panel_ranking.visible and not paused)
		_tecla(KEY_ESCAPE)
		await process_frame
		_assert("después de cerrar K, Esc abre la pausa", menu.abierto)
		menu.continuar()
		await process_frame
		_assert("y Continuar reanuda", not paused)

	# Controles.
	menu.abrir()
	menu.mostrar_controles()
	_assert("Controles muestra la guía de teclas", menu._vista_controles.visible and not menu._vista_principal.visible)
	_tecla(KEY_ESCAPE)
	await process_frame
	_assert("Esc en Controles vuelve al menú, sin cerrarlo", menu.abierto and menu._vista_principal.visible)

	# Volumen: música y general, y se guardan.
	menu._slider_musica.value = 40
	menu._slider_general.value = 70
	var bus_musica := AudioServer.get_bus_index("Musica")
	var bus_general := AudioServer.get_bus_index("Master")
	_assert("la barra de música cambia el bus de música", is_equal_approx(AudioServer.get_bus_volume_db(bus_musica), linear_to_db(0.4)))
	_assert("la barra general cambia el bus Master", is_equal_approx(AudioServer.get_bus_volume_db(bus_general), linear_to_db(0.7)))
	menu._slider_musica.value = 0
	_assert("música en 0 queda en silencio", AudioServer.get_bus_volume_db(bus_musica) <= -79.0)
	var cfg := ConfigFile.new()
	cfg.load(RUTA_AJUSTES)
	_assert("el volumen se guarda en ajustes", is_equal_approx(float(cfg.get_value("audio", "musica", -1)), 0.0) and is_equal_approx(float(cfg.get_value("audio", "general", -1)), 0.7))
	menu._check_silencio.button_pressed = true
	_assert("la casilla Silenciar silencia la música", root.get_node("Musica").silenciada and AudioServer.is_bus_mute(bus_musica))
	menu._check_silencio.button_pressed = false
	_assert("y la vuelve a activar", not root.get_node("Musica").silenciada)
	menu._slider_musica.value = 80
	menu._slider_general.value = 100

	# Pantalla completa (en headless solo cambia el ajuste guardado).
	var antes: bool = menu.pantalla_completa
	_tecla(KEY_F11)
	await process_frame
	_assert("F11 alterna pantalla completa", menu.pantalla_completa != antes and menu._check_pantalla.button_pressed == menu.pantalla_completa)
	_tecla(KEY_F11)
	await process_frame
	_assert("F11 otra vez la regresa", menu.pantalla_completa == antes)

	# Reiniciar pide confirmación; Cancelar no reinicia.
	menu.pedir_reiniciar()
	_assert("Reiniciar pide confirmación", menu._vista_confirmar.visible and menu._accion_pendiente == "reiniciar")
	menu.cancelar_confirmacion()
	await process_frame
	_assert("Cancelar no reinicia y vuelve al menú", current_scene == mundo and menu.abierto and menu._vista_principal.visible)
	menu.pedir_reiniciar()
	menu._boton_confirmar_si.pressed.emit()
	await _esperar(0.5)
	_assert("Confirmar reinicia la partida", current_scene != mundo and current_scene.scene_file_path == "res://mundo.tscn" and not menu.abierto and not paused)

	# No se abre sobre el menú de subir de nivel.
	mundo = current_scene
	var jugador = mundo.get_node("Jugador(Amado Neftali)")
	jugador.ganar_xp(5)
	await process_frame
	var menu_nivel = mundo.get_node("MenuNivel")
	_tecla(KEY_ESCAPE)
	await process_frame
	_assert("no se abre sobre el menú de subir de nivel", menu_nivel.visible and not menu.abierto)
	menu_nivel.seleccionar_mejora(0)
	await process_frame

	# No se abre en la derrota.
	jugador.recibir_dano(9999)
	await _esperar(0.2)
	_tecla(KEY_ESCAPE)
	await process_frame
	_assert("no se abre en la derrota", not menu.abierto)

	# Salir al menú principal (con confirmación).
	get_tree_reiniciar()
	await _esperar(0.5)
	menu.abrir()
	menu.pedir_salir()
	_assert("Salir pide confirmación", menu._vista_confirmar.visible and menu._accion_pendiente == "salir")
	menu.confirmar()
	await _esperar(0.5)
	_assert("Confirmar salir lleva al menú principal sin pausa", current_scene.scene_file_path == "res://menu_principal.tscn" and not paused and not menu.abierto)

	# Happy Hour: Esc abre el menú y detiene el reloj; en la pantalla final no se abre.
	if ResourceLoader.exists("res://happy_hour.tscn"):
		change_scene_to_file("res://happy_hour.tscn")
		await _esperar(0.8)
		var hh = current_scene.get_node("HappyHour")
		_tecla(KEY_ESCAPE)
		await process_frame
		var reloj: float = hh.tiempo_restante
		await _esperar(0.5)
		_assert("en Happy Hour Esc abre el menú y el reloj se detiene", menu.abierto and is_equal_approx(hh.tiempo_restante, reloj))
		menu.continuar()
		await process_frame
		hh._terminar("Prueba")
		await process_frame
		_tecla(KEY_ESCAPE)
		await process_frame
		_assert("en la pantalla final de Happy Hour no se abre", not menu.abierto)

	_terminar()

func get_tree_reiniciar() -> void:
	paused = false
	change_scene_to_file("res://mundo.tscn")

func _terminar() -> void:
	paused = false
	_restaurar_ajustes()
	print("Total: %d | PASAN: %d | FALLAN: %d" % [_pasan + _fallan, _pasan, _fallan])
	quit(0 if _fallan == 0 else 1)

func _respaldar_ajustes() -> void:
	if FileAccess.file_exists(RUTA_AJUSTES):
		_respaldo_ajustes = FileAccess.get_file_as_string(RUTA_AJUSTES)

func _restaurar_ajustes() -> void:
	if _respaldo_ajustes.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA_AJUSTES))
	else:
		var f := FileAccess.open(RUTA_AJUSTES, FileAccess.WRITE)
		f.store_string(_respaldo_ajustes)
		f.close()

func _esperar(segundos: float) -> void:
	var fin := Time.get_ticks_msec() + int(segundos * 1000.0)
	while Time.get_ticks_msec() < fin:
		await process_frame

func _tecla(codigo: int) -> void:
	for presionada in [true, false]:
		var e := InputEventKey.new()
		e.keycode = codigo
		e.physical_keycode = codigo
		e.pressed = presionada
		root.push_input(e)

func _assert(etiqueta: String, condicion: bool) -> void:
	if condicion:
		print("  OK  ", etiqueta)
		_pasan += 1
	else:
		push_error("FALLO: " + etiqueta)
		print("  FALLO  ", etiqueta)
		_fallan += 1
