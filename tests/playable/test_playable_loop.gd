extends SceneTree

const WorldScene = preload("res://mundo.tscn")
const EnemyScene = preload("res://enemigo(gordo_bolito).tscn")

class FakeEnemy extends Node2D:
	var hits := 0
	func recibir_dano(_cantidad) -> void:
		hits += 1

var _passed := 0
var _failed := 0

# Si un error de script corta _run() antes de llegar a quit(), Godot seguiría corriendo
# el juego para siempre. Este temporizador cierra el runner con código 1 pasado ese tiempo.
const TIMEOUT_SEGUNDOS := 60.0

func _init() -> void:
	create_timer(TIMEOUT_SEGUNDOS, true).timeout.connect(_abortar_por_timeout)
	call_deferred("_run")

func _abortar_por_timeout() -> void:
	push_error("FAIL: el runner no terminó en %d s (¿error de script en _run?)" % int(TIMEOUT_SEGUNDOS))
	print("Total: %d | PASAN: %d | FALLAN: %d (+ timeout)" % [_passed + _failed + 1, _passed, _failed + 1])
	quit(1)

# Desde que MapaHorizontal instancia tramo_a.tscn–tramo_d.tscn, el fondo de cada tramo es
# un Sprite2D con otro nombre (ColoniaA…ColoniaD) dentro de la escena instanciada. Solo se
# llama "Fondo" si la escena no existe. Se busca el Sprite2D cuya textura es colonia_*.png.
func _fondo_de_tramo(tramo: Node) -> Sprite2D:
	if tramo == null:
		return null
	for sprite in tramo.find_children("*", "Sprite2D", true, false):
		if sprite.texture != null and sprite.texture.resource_path.get_file().begins_with("colonia_"):
			return sprite
	return null

# Tamaño en pantalla del fondo: textura × escala acumulada (la escena del tramo se escala
# para ocupar ANCHO × ALTO, el sprite queda con escala 1).
func _tamano_en_tramo(fondo: Sprite2D, tramo: Node2D) -> Vector2:
	return fondo.texture.get_size() * (fondo.global_scale / tramo.global_scale)

func _run() -> void:
	print("=== PLAYABLE: DERROTA Y CONTROLES ===")
	var mundo = WorldScene.instantiate()
	root.add_child(mundo)
	current_scene = mundo
	var jugador = mundo.get_node("Jugador(Amado Neftali)")
	var controlador = mundo.get_node("CheckpointController")
	var hud = mundo.get_node("HUD")
	var mapa = mundo.get_node("MapaHorizontal")
	mapa._actualizar_tramos()
	_assert("mapa mantiene tres tramos horizontales", mapa._tramos.size() == 3)
	_assert("tramo tiene límites superior e inferior", mapa._tramos[0].has_node("BordeSuperior") and mapa._tramos[0].has_node("BordeInferior"))
	jugador.global_position.x += mapa.ANCHO
	mapa._actualizar_tramos()
	_assert("tramos cambian al cruzar horizontalmente", mapa._tramos.has(2) and not mapa._tramos.has(-1))
	jugador.global_position.x += mapa.ANCHO
	mapa._actualizar_tramos()
	var fondo_c := _fondo_de_tramo(mapa._tramos.get(2))
	var fondo_d := _fondo_de_tramo(mapa._tramos.get(3))
	var hay_fondos := fondo_c != null and fondo_d != null
	_assert("tercer y cuarto tramo tienen fondo", hay_fondos)
	_assert("tercer y cuarto panel aparecen en orden", hay_fondos and fondo_c.texture.resource_path.ends_with("colonia_c.png") and fondo_d.texture.resource_path.ends_with("colonia_d.png"))
	_assert("panel D usa la ilustración reemplazada", hay_fondos and fondo_d.texture.get_size() == Vector2(1024, 572))
	_assert("paneles de tamaño distinto cubren el mismo tramo", hay_fondos
		and _tamano_en_tramo(fondo_c, mapa._tramos[2]).is_equal_approx(Vector2(mapa.ANCHO, mapa.ALTO))
		and _tamano_en_tramo(fondo_d, mapa._tramos[3]).is_equal_approx(Vector2(mapa.ANCHO, mapa.ALTO)))
	jugador.global_position.x -= mapa.ANCHO * 2.0
	mapa._actualizar_tramos()
	var muestra_enemigo = EnemyScene.instantiate()
	_assert("jugador y enemigo tienen escala visual reducida", jugador.scale == Vector2(0.7, 0.7) and muestra_enemigo.scale == Vector2(0.6, 0.6))
	muestra_enemigo.free()
	jugador.actualizar_hud_vida()
	_assert("HUD académico oculto", not hud.get_node("PanelCheckpoint").visible)
	_assert("HUD jugable muestra vida", hud.get_node("TextoVida").text == "Vida: 100/100")
	var taser = mundo.get_node("TaserRecursivo")
	_assert("inicio solo con escopeta", jugador.armas_equipadas.is_empty() and not jugador.get_node("TimerEscopeta").is_stopped() and taser.get_node("Timer").is_stopped())

	var build_inicial: Dictionary = jugador.obtener_build()
	var atajo := InputEventKey.new()
	atajo.keycode = KEY_1
	atajo.pressed = true
	Input.parse_input_event(atajo)
	await process_frame
	_assert("atajo 1 no regala mejora", jugador.obtener_build() == build_inicial)
	_assert("menú XP permanece disponible", not mundo.get_node("MenuNivel").visible)
	var generador = mundo.get_node("GeneradorEnemigos")
	_assert("modo de oleadas continuas activo", generador.modo_continuo)
	seed(20261202)
	_assert("primera oleada FIFO programada", generador.obtener_orden_programado() == ["W01", "W02", "W03", "W04", "W05"])
	var spawns_en_calle := true
	var spawns_sin_solaparse := true
	for oleada in range(1, 10):
		var orden: Array[String] = generador.obtener_orden_programado()
		_assert("oleada %d anunciada y programada" % oleada, generador.numero_oleada == oleada and not orden.is_empty()
			and hud.get_node("TextoOleada").text.begins_with("Oleada %d |" % oleada))
		for paso in range(20):
			if generador.pendientes() == 0:
				break
			var generados: int = generador.avanzar_tiempo(20.0 if paso == 0 else 0.0)
			_assert("límite por paso y por partida", generados <= 5 and get_nodes_in_group("enemigo").size() <= generador.obtener_max_enemigos_actual())
			var enemigos_oleada := get_nodes_in_group("enemigo")
			for i in range(enemigos_oleada.size()):
				for j in range(i + 1, enemigos_oleada.size()):
					if enemigos_oleada[i].global_position.distance_to(enemigos_oleada[j].global_position) < 30.0:
						spawns_sin_solaparse = false
			for enemigo in enemigos_oleada:
				if absf(enemigo.global_position.x - jugador.global_position.x) > generador.radio_spawn + 0.1 or enemigo.global_position.y < 355.0 or enemigo.global_position.y > 735.0:
					spawns_en_calle = false
				enemigo.free()
		_assert("oleada %d completa en orden FIFO" % oleada, generador.pendientes() == 0 and generador.obtener_orden_ejecutado() == orden)
		generador._process(0.016)
	_assert("oleadas 2 a 9 generan dentro de la calle", spawns_en_calle and generador.numero_oleada == 10)
	_assert("oleadas múltiples no superponen enemigos", spawns_sin_solaparse)
	var lejano := FakeEnemy.new()
	lejano.global_position = jugador.global_position + Vector2(2000, 0)
	var candidatos_lejanos: Array[Node] = [lejano]
	_assert("Taser no alcanza primer objetivo lejano", taser.ejecutar_cadena(jugador.global_position, candidatos_lejanos).is_empty() and lejano.hits == 0 and taser.ultimo_motivo_corte == "fuera_de_alcance")
	lejano.free()
	var enemigo_lejano = EnemyScene.instantiate()
	enemigo_lejano.global_position = jugador.global_position + Vector2(2000, 0)
	mundo.add_child(enemigo_lejano)
	var hijos_antes := mundo.get_child_count()
	jugador._on_timer_escopeta_timeout()
	_assert("escopeta no apunta fuera de rango", mundo.get_child_count() == hijos_antes)
	enemigo_lejano.free()
	var enemigo_cercano = EnemyScene.instantiate()
	enemigo_cercano.global_position = jugador.global_position + Vector2(100, 0)
	mundo.add_child(enemigo_cercano)
	var distancia_inicial: float = enemigo_cercano.global_position.distance_to(jugador.global_position)
	for i in range(45):
		await physics_frame
	_assert("enemigo se acerca sin ser repelido", enemigo_cercano.global_position.distance_to(jugador.global_position) < distancia_inicial)
	_assert("contacto enemigo vuelve a causar daño", jugador.vida < jugador.vida_maxima)
	enemigo_cercano.free()

	generador.set_process(false)
	for enemigo in get_nodes_in_group("enemigo"):
		enemigo.free()
	var objetivos: Array[Node2D] = []
	for distancia in [80, 150]:
		var objetivo := FakeEnemy.new()
		objetivo.position = jugador.position + Vector2(distancia, 0)
		objetivo.add_to_group("enemigo")
		mundo.add_child(objetivo)
		objetivos.append(objetivo)
	jugador._procesar_armas_automaticas(2.0)
	_assert("Taser inactivo antes de adquirirlo", objetivos[0].hits == 0 and objetivos[1].hits == 0)
	_assert("adquirir Taser equipa el arma", jugador.aplicar_mejora("taser") and jugador.tiene_arma("taser"))
	jugador._procesar_armas_automaticas(2.0)
	_assert("Taser equipado usa cadena recursiva", objetivos[0].hits == 1 and objetivos[1].hits == 1 and taser.profundidad_real == 2)
	for objetivo in objetivos:
		objetivo.free()

	jugador.recibir_dano(100)
	_assert("vida llega a cero una sola vez", jugador.derrotado and jugador.vida == 0)
	# Desde que CheckpointController crea el menú de muerte, este reemplaza a PanelDerrota
	# (que sigue en el HUD, escondido; el botón Reintentar todavía reinicia).
	var menu_muerte = mundo.get_node_or_null("MenuMuerte")
	_assert("derrota pausa el mundo y muestra el menú de muerte", paused
		and menu_muerte != null and menu_muerte.visible and not hud.get_node("PanelDerrota").visible)
	_assert("escopeta se detiene", jugador.get_node("TimerEscopeta").is_stopped())
	_assert("HUD de vida refleja derrota", hud.get_node("TextoVida").text == "Vida: 0/100")
	jugador.recibir_dano(1)
	jugador.ganar_xp(5)
	_assert("daño y XP no avanzan tras derrota", jugador.vida == 0 and jugador.nivel_actual == 1)
	var pausa_evento := InputEventKey.new()
	pausa_evento.keycode = KEY_P
	pausa_evento.pressed = true
	controlador._unhandled_input(pausa_evento)
	_assert("P no reanuda una partida derrotada", paused)

	hud.get_node("PanelDerrota/Reiniciar").pressed.emit()
	for i in range(4):
		await process_frame
		if current_scene != null and current_scene != mundo:
			break
	_assert("reinicio quita la pausa", not paused)
	_assert("reinicio carga una escena nueva", current_scene != null and current_scene != mundo)
	if current_scene != null:
		var nuevo_jugador = current_scene.get_node("Jugador(Amado Neftali)")
		_assert("reinicio restaura vida", nuevo_jugador.vida == nuevo_jugador.vida_maxima and not nuevo_jugador.derrotado)
	print("Total: %d | PASAN: %d | FALLAN: %d" % [_passed + _failed, _passed, _failed])
	quit(0 if _failed == 0 else 1)

func _assert(nombre: String, condicion: bool) -> void:
	if condicion:
		_passed += 1
		print("PASS: ", nombre)
	else:
		_failed += 1
		push_error("FAIL: " + nombre)
