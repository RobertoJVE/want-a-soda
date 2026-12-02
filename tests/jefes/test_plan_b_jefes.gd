extends "res://tests/datos_prueba.gd"

## Pruebas del plan B de jefes: nodo en el grupo "fase_jefes", minuto 5, atajo
## (iniciar_fase_jefes), enemigos normales eliminados, oleadas detenidas, jefes con
## fase 2 y refuerzos, armas que los dañan, victoria y teclas en la victoria.

var _pasan := 0
var _fallan := 0

func _init() -> void:
	aislar()
	call_deferred("_run")

func _run() -> void:
	print("=== PLAN B: JEFES ===")
	var mundo := await _cargar("res://mundo.tscn")
	var fase = get_first_node_in_group("fase_jefes")
	_assert("la partida normal tiene un nodo en el grupo fase_jefes", fase != null and fase.get_parent() == mundo)
	_assert("tiene iniciar_fase_jefes()", fase != null and fase.has_method("iniciar_fase_jefes"))
	_assert("hay un solo nodo fase_jefes", get_nodes_in_group("fase_jefes").size() == 1)
	if fase == null:
		_terminar()
		return

	# Minuto 5: se dispara solo con el reloj de la partida.
	var generador = mundo.get_node("GeneradorEnemigos")
	await _esperar(1.0)
	var normales_antes := get_nodes_in_group("enemigo").size()
	_assert("antes del minuto 5 no hay jefes", not fase.iniciada and get_nodes_in_group("jefe").is_empty())
	generador._tiempo_partida_s = fase.MINUTO_JEFES_S - 0.05
	await _esperar(0.3)
	_assert("al minuto 5 empieza la fase de jefes", fase.iniciada)
	_assert("las oleadas se detienen y la cola queda vacía", generador.process_mode == Node.PROCESS_MODE_DISABLED and generador.pendientes() == 0)
	_assert("los enemigos normales dejan de contar (había %d)" % normales_antes, get_nodes_in_group("enemigo").filter(func(e): return not e.is_in_group("jefe")).is_empty())
	await _esperar(fase.RETRASO_JEFES_S + 0.4)
	var jefes := get_nodes_in_group("jefe")
	_assert("aparecen los %d jefes" % fase.JEFES.size(), jefes.size() == fase.JEFES.size() and fase.jefes_vivos() == fase.JEFES.size())
	_assert("los jefes son atacables (grupo enemigo)", jefes.all(func(j): return j.is_in_group("enemigo")))
	_assert("cada jefe tiene su barra de vida", fase._barras.size() == jefes.size())
	fase.iniciar_fase_jefes()
	await _esperar(fase.RETRASO_JEFES_S + 0.3)
	_assert("llamar iniciar_fase_jefes() otra vez no duplica jefes", get_nodes_in_group("jefe").size() == fase.JEFES.size())

	# Las armas del jugador les hacen daño (Taser y llamada con empuje).
	var jugador = mundo.get_node("Jugador(Amado Neftali)")
	var jefe = jefes[0]
	var vida_antes: int = jefe.vida
	jugador._aplicar_dano_a_enemigo(jefe, 50, Vector2(300, 0))
	_assert("el daño de las armas baja la vida del jefe", jefe.vida == vida_antes - 50)
	_assert("la barra de vida se actualiza", is_equal_approx(fase._barras[jefe].value, jefe.vida))

	# Fase 2 al 50 % con refuerzos.
	var enemigos_antes := get_nodes_in_group("enemigo").size()
	jefe.recibir_dano(jefe.vida - jefe.vida_maxima / 2)
	await _esperar(0.2)
	_assert("al 50 % el jefe pasa a fase 2", jefe.fase == 2)
	_assert("en fase 2 llama refuerzos", get_nodes_in_group("enemigo").size() >= enemigos_antes + jefe.refuerzos_fase_2)

	# Derrotar a un jefe no gana; derrotar a todos sí.
	jefe.recibir_dano(jefe.vida)
	await _esperar(0.2)
	_assert("con un jefe vivo todavía no hay victoria", not fase.ganada and fase.jefes_vivos() == fase.JEFES.size() - 1)
	for otro in get_nodes_in_group("jefe"):
		if is_instance_valid(otro) and not otro.derrotado:
			otro.recibir_dano(otro.vida)
	await _esperar(0.3)
	_assert("al derrotar a todos los jefes sale la victoria", fase.ganada and fase._panel_victoria.visible and paused)

	# Teclas en la victoria: P/Esc/F3/K no hacen nada; M vuelve al menú.
	_tecla(KEY_P)
	await _esperar(0.1)
	_assert("P no quita la pausa en la victoria", paused and fase._panel_victoria.visible)
	_tecla(KEY_ESCAPE)
	await _esperar(0.1)
	var menu_pausa = root.get_node_or_null("MenuPausa")
	_assert("Esc no abre el menú de pausa en la victoria", menu_pausa == null or not menu_pausa.abierto)
	_tecla(KEY_M)
	await _esperar(0.6)
	_assert("M vuelve al menú principal sin pausa", current_scene.scene_file_path == "res://menu_principal.tscn" and not paused)

	# R en la victoria reinicia una partida nueva con su propio nodo de fase.
	mundo = await _cargar("res://mundo.tscn")
	fase = get_first_node_in_group("fase_jefes")
	fase.iniciar_fase_jefes()
	await _esperar(fase.RETRASO_JEFES_S + 0.3)
	for j in get_nodes_in_group("jefe"):
		j.recibir_dano(j.vida)
	await _esperar(0.3)
	_tecla(KEY_R)
	await _esperar(0.6)
	var fase_nueva = get_first_node_in_group("fase_jefes")
	_assert("R en la victoria reinicia una partida limpia", current_scene != mundo and fase_nueva != null and not fase_nueva.iniciada and not paused)
	_assert("la partida nueva no trae jefes", get_nodes_in_group("jefe").is_empty())

	# Si Amado ya perdió, el atajo no inicia la fase.
	var jugador2 = current_scene.get_node("Jugador(Amado Neftali)")
	jugador2.recibir_dano(9999)
	await _esperar(0.1)
	fase_nueva.iniciar_fase_jefes()
	_assert("con Amado derrotado no empieza la fase", not fase_nueva.iniciada)

	# Happy Hour no tiene jefes.
	await _cargar("res://happy_hour.tscn")
	_assert("Happy Hour no tiene fase de jefes", get_nodes_in_group("fase_jefes").is_empty())
	_terminar()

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
