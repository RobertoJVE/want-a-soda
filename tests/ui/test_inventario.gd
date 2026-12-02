extends "res://tests/datos_prueba.gd"

## Pruebas del inventario visible (autoload InventarioUI): I abre/cierra y pausa,
## muestra solo lo que Amado tiene (escopeta, armas, pasivos con nivel), se
## actualiza al deshacer, respeta los topes y no choca con los otros menús.

var _pasan := 0
var _fallan := 0
var inv: CanvasLayer

func _init() -> void:
	aislar()
	call_deferred("_run")

func _run() -> void:
	print("=== INVENTARIO ===")
	inv = root.get_node_or_null("InventarioUI")
	_assert("el autoload InventarioUI existe", inv != null)
	if inv == null:
		_terminar()
		return

	await _cargar("res://menu_principal.tscn")
	_tecla(KEY_I)
	await process_frame
	_assert("en el menú principal I no abre nada", not inv.abierto and not inv._aviso_tecla.visible)

	var mundo := await _cargar("res://mundo.tscn")
	var jugador = mundo.get_node("Jugador(Amado Neftali)")
	_assert("en partida se ve el aviso 'I — inventario'", inv._aviso_tecla.visible)
	_tecla(KEY_I)
	await process_frame
	_assert("I abre el inventario y pausa", inv.abierto and paused and inv._fondo.visible)
	_assert("al inicio solo está la escopeta", _ids(inv._grilla_armas) == ["escopeta"])
	_assert("sin pasivos se muestra el aviso de vacío", inv._grilla_pasivos.get_child_count() == 0 and inv._vacio_pasivos.visible)
	_tecla(KEY_P)
	_tecla(KEY_R)
	await _esperar(0.2)
	_assert("P y R no actúan con el inventario abierto", paused and inv.abierto and current_scene == mundo)
	_tecla(KEY_I)
	await process_frame
	_assert("I otra vez cierra y reanuda", not inv.abierto and not paused)

	# Solo lo que se tiene, con su nivel.
	jugador.aplicar_mejora("taser")
	jugador.aplicar_mejora("machete")
	jugador.aplicar_mejora("taser")
	jugador.aplicar_mejora("botas_rapidas")
	inv.abrir()
	await process_frame
	_assert("aparecen las armas que tiene (en orden)", _ids(inv._grilla_armas) == ["escopeta", "taser", "machete"])
	_assert("aparecen los pasivos que tiene", _ids(inv._grilla_pasivos) == ["botas_rapidas"] and not inv._vacio_pasivos.visible)
	var armas: Array = inv.obtener_armas()
	_assert("el nivel de cada arma sale del diccionario de niveles", int(armas[1]["nivel"]) == 2 and int(armas[2]["nivel"]) == 1)
	_assert("nombres e íconos salen del catálogo del menú de nivel", armas[1]["nombre"] == "Taser de Vigilante" and armas[1]["icono"] == "icono_taser.png")
	_assert("el contador de armas no cuenta la escopeta", inv._titulo_armas.text.begins_with("ARMAS  2/5"))
	_assert("la casilla tiene ícono cargado", _icono_de(inv._grilla_armas, "taser") != null)

	# Esc cierra el inventario y no abre el menú de pausa.
	_tecla(KEY_ESCAPE)
	await process_frame
	var menu_pausa = root.get_node_or_null("MenuPausa")
	_assert("Esc cierra el inventario sin abrir la pausa", not inv.abierto and (menu_pausa == null or not menu_pausa.abierto) and not paused)

	# Deshacer: al reabrir ya no aparece lo deshecho.
	jugador.deshacer_ultima_mejora()
	inv.abrir()
	await process_frame
	_assert("después de deshacer, el pasivo ya no aparece", inv._grilla_pasivos.get_child_count() == 0)
	inv.cerrar()

	# Tope: 5 armas y nivel máximo marcado.
	for arma in ["garrafon", "cana_rica", "resortera", "capirucho"]:
		jugador.aplicar_mejora(arma)
	for _i in range(10):
		jugador.aplicar_mejora("machete")
	inv.abrir()
	await process_frame
	_assert("con el tope se ven escopeta + 5 armas", inv._grilla_armas.get_child_count() == 6 and inv._titulo_armas.text.begins_with("ARMAS  5/5"))
	var machete: Dictionary = inv.obtener_armas().filter(func(a): return a["id"] == "machete")[0]
	_assert("un arma al nivel máximo se marca MAX", int(machete["nivel"]) == 8 and _texto_de(inv._grilla_armas, "machete").contains("MAX"))
	inv.cerrar()

	# Si ya estaba en pausa con P, al cerrar sigue en pausa.
	_tecla(KEY_P)
	await process_frame
	_tecla(KEY_I)
	await process_frame
	_tecla(KEY_I)
	await process_frame
	_assert("cerrar respeta la pausa previa de P", paused and not inv.abierto)
	_tecla(KEY_P)
	await process_frame

	# No se abre sobre el menú de pausa, el menú de nivel ni la derrota.
	if menu_pausa != null:
		menu_pausa.abrir()
		_tecla(KEY_I)
		await process_frame
		_assert("no se abre sobre el menú de pausa", not inv.abierto and menu_pausa.abierto)
		menu_pausa.continuar()
		await process_frame
	jugador.ganar_xp(1000)
	await process_frame
	_tecla(KEY_I)
	await process_frame
	_assert("no se abre sobre el menú de subir de nivel", not inv.abierto)
	var menu_nivel = mundo.get_node("MenuNivel")
	while menu_nivel.visible:
		menu_nivel.seleccionar_mejora(0)
		await process_frame
	jugador.recibir_dano(99999)
	await _esperar(0.2)
	_tecla(KEY_I)
	await process_frame
	_assert("no se abre en la derrota", not inv.abierto)

	# Pantalla de victoria de los jefes: ni el inventario ni la pausa se abren encima.
	mundo = await _cargar("res://mundo.tscn")
	var generador = mundo.get_node("GeneradorEnemigos")
	if generador.has_method("iniciar_fase_jefes"):
		generador.iniciar_fase_jefes()
		await _esperar(0.3)
		var victoria = get_first_node_in_group("pantalla_victoria")
		if victoria != null:
			victoria.mostrar_victoria()
			await _esperar(0.2)
			_tecla(KEY_I)
			await process_frame
			_assert("no se abre sobre la victoria de los jefes", victoria.visible and not inv.abierto)
			var pausa = root.get_node_or_null("MenuPausa")
			if pausa != null:
				_tecla(KEY_ESCAPE)
				await process_frame
				_assert("la pausa tampoco se abre sobre la victoria", not pausa.abierto)

	# Happy Hour: el Taser inicial aparece.
	await _cargar("res://happy_hour.tscn")
	inv.abrir()
	await process_frame
	_assert("en Happy Hour se ve el Taser inicial", "taser" in _ids(inv._grilla_armas) and inv.abierto)
	inv.cerrar()
	_terminar()

# --- Ayudantes ---
func _ids(grilla: GridContainer) -> Array[String]:
	var ids: Array[String] = []
	for casilla in grilla.get_children():
		if casilla.is_queued_for_deletion():
			continue
		ids.append(str(casilla.name).trim_prefix("Casilla_"))
	return ids

func _casilla(grilla: GridContainer, id: String) -> Node:
	for casilla in grilla.get_children():
		if not casilla.is_queued_for_deletion() and casilla.name == "Casilla_" + id:
			return casilla
	return null

func _icono_de(grilla: GridContainer, id: String) -> Texture2D:
	var casilla := _casilla(grilla, id)
	if casilla == null:
		return null
	for nodo in casilla.find_children("*", "TextureRect", true, false):
		return nodo.texture
	return null

func _texto_de(grilla: GridContainer, id: String) -> String:
	var casilla := _casilla(grilla, id)
	var textos := ""
	if casilla != null:
		for nodo in casilla.find_children("*", "Label", true, false):
			textos += nodo.text + " "
	return textos

func _cargar(ruta: String) -> Node:
	paused = false
	change_scene_to_file(ruta)
	await _esperar(0.5)
	return current_scene

func _terminar() -> void:
	paused = false
	print("Total: %d | PASAN: %d | FALLAN: %d" % [_pasan + _fallan, _pasan, _fallan])
	quit(0 if _fallan == 0 else 1)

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
