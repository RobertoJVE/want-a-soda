extends "res://tests/datos_prueba.gd"

var fallos := 0

func _init() -> void:
	aislar()
	create_timer(25.0, true).timeout.connect(func(): quit(1))
	call_deferred("_run")

func comprobar(nombre: String, ok: bool) -> void:
	print(("PASS: " if ok else "FAIL: ") + nombre)
	if not ok:
		fallos += 1

func _run() -> void:
	change_scene_to_file("res://mundo.tscn")
	await scene_changed
	var mundo := current_scene
	var generador = mundo.get_node("GeneradorEnemigos")
	var jugador = get_first_node_in_group("jugador")
	var controlador = mundo.get_node("CheckpointController")
	var ranking = mundo.get_node("Ranking")
	var marero = generador._seleccionar_escena_enemigo({"enemy": "musculoso"}).instantiate()
	mundo.add_child(marero)
	comprobar("Marero tiene combate y árbol de decisiones", marero.is_in_group("enemigo") and marero.has_method("recibir_dano") and "ultima_decision" in marero)
	generador._tiempo_partida_s = 299.0
	generador._process(0.5)
	comprobar("sin jefe antes del minuto cinco", get_nodes_in_group("jefe").is_empty())
	generador._process(0.5)
	comprobar("aparición automática y sin pendientes FIFO", get_nodes_in_group("jefe").size() == 1 and generador.pendientes() == 0)
	var jefe = get_first_node_in_group("jefe")
	if jefe == null:
		quit(1)
		return
	generador.iniciar_fase_jefes()
	comprobar("activación repetida no duplica jefe", get_nodes_in_group("jefe").size() == 1)
	jefe.global_position = jugador.global_position + Vector2(100, 0)
	jefe.set_physics_process(false)
	var vida: int = jefe.vida
	jugador._on_timer_escopeta_timeout()
	await create_timer(0.5).timeout
	comprobar("la escopeta golpea al jefe", jefe.vida < vida)
	vida = jefe.vida
	jugador._atacar_taser(1)
	var taser := mundo.get_node("TaserRecursivo") as TaserRecursivo
	comprobar("Taser recursivo alcanza al jefe y actualiza su barra", jefe.vida < vida and jefe._barra_hud.value == jefe.vida and taser.profundidad_real == 1)
	var rayos := taser.find_children("*", "AnimatedSprite2D", true, false)
	comprobar("el rayo personalizado cubre el tramo hasta el jefe", rayos.size() == 1
		and rayos[0].sprite_frames.get_frame_count(&"default") == 4
		and rayos[0].global_position.is_equal_approx(jugador.global_position.lerp(jefe.global_position, 0.5))
		and is_equal_approx(rayos[0].scale.x * 64.0, jugador.global_position.distance_to(jefe.global_position)))
	await create_timer(0.4).timeout
	comprobar("la descarga elimina sus sprites y su marca final", taser.get_child_count() == 1 and taser.has_node("Timer"))
	jefe._lanzar_cerveza_cadejo()
	var cerveza := mundo.get_children().filter(func(nodo): return nodo.has_method("_impactar"))
	comprobar("ataque del jefe crea su proyectil", cerveza.size() == 1)
	if cerveza.size() == 1:
		var vida_jugador: int = jugador.vida
		cerveza[0].destino = jugador.global_position
		cerveza[0]._process(cerveza[0].duracion_vuelo)
		comprobar("la cerveza impacta y daña al jugador", jugador.vida < vida_jugador and cerveza[0].is_queued_for_deletion())
	var bajas: int = ranking.enemigos_eliminados
	var filas: int = ranking.ranking_datos.size()
	jefe.recibir_dano(jefe.vida)
	jefe.recibir_dano(1)
	await process_frame
	await process_frame
	var victoria = mundo.get_node("PantallaVictoria")
	comprobar("victoria guarda exactamente una vez e incluye la baja final", victoria.visible and paused and ranking.enemigos_eliminados == bajas + 1 and ranking.ranking_datos.size() == filas + 1 and ranking.ranking_datos[0].bajas == bajas + 1)
	controlador.activar_derrota()
	comprobar("victoria excluye derrota", not mundo.get_node("HUD/PanelDerrota").visible)
	victoria._on_reiniciar_pressed()
	await scene_changed
	mundo = current_scene
	controlador = mundo.get_node("CheckpointController")
	comprobar("reinicio limpia la fase", not paused and get_nodes_in_group("jefe").is_empty())
	var evento := InputEventKey.new()
	evento.keycode = KEY_B
	evento.pressed = true
	controlador._unhandled_input(evento)
	comprobar("B activa el jefe real", get_nodes_in_group("jefe").size() == 1)
	jugador = get_first_node_in_group("jugador")
	jefe = get_first_node_in_group("jefe")
	jugador.recibir_dano(99999)
	jefe.recibir_dano(jefe.vida)
	await process_frame
	comprobar("derrota excluye victoria", mundo.get_node("HUD/PanelDerrota").visible and not mundo.get_node("PantallaVictoria").visible)
	controlador.reiniciar_partida()
	await scene_changed
	mundo = current_scene
	jefe = mundo.get_node("GeneradorEnemigos").iniciar_fase_jefes()[0]
	jefe.recibir_dano(jefe.vida)
	await process_frame
	await process_frame
	mundo.get_node("PantallaVictoria")._on_menu_pressed()
	await scene_changed
	comprobar("victoria vuelve al menú principal", not paused and current_scene.scene_file_path == "res://menu_principal.tscn")
	paused = false
	change_scene_to_file("res://happy_hour.tscn")
	await scene_changed
	await process_frame
	generador = current_scene.get_node("GeneradorEnemigos")
	generador._tiempo_partida_s = 300.0
	generador.iniciar_fase_jefes()
	comprobar("Happy Hour no inicia jefes", get_nodes_in_group("jefe").is_empty() and not generador.fase_jefes_activa)
	quit(0 if fallos == 0 else 1)
