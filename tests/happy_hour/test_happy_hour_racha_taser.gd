extends "res://tests/datos_prueba.gd"

## Regresiones de Happy Hour (revisión del PR #33):
## 1) La racha se reinicia en el momento del daño, aunque el daño y la puntuación
##    ocurran en el mismo frame (en cualquier orden).
## 2) El x2 del Taser en Happy Hour no lo pisa el escalado de cada disparo;
##    en la partida normal no hay x2; la cadena nunca pasa de 8 objetivos.

const EnemigoEscena = preload("res://enemigo(gordo_bolito).tscn")

var _pasan := 0
var _fallan := 0

func _init() -> void:
	# Carpeta de datos temporal: no toca el ranking, el récord ni los ajustes reales.
	aislar()
	call_deferred("_run")

func _run() -> void:
	print("=== HAPPY HOUR: RACHA Y TASER ===")
	await _probar_racha()
	await _probar_taser("res://happy_hour.tscn", 2)
	await _probar_taser("res://mundo.tscn", 1)
	await _probar_maximo_objetivos()
	paused = false
	print("Total: %d | PASAN: %d | FALLAN: %d" % [_pasan + _fallan, _pasan, _fallan])
	quit(0 if _fallan == 0 else 1)

func _probar_racha() -> void:
	var mundo := await _cargar("res://happy_hour.tscn")
	var hh = mundo.get_node("HappyHour")
	var jugador = mundo.get_node("Jugador(Amado Neftali)")

	# Daño -> baja -> moneda, todo en el mismo frame.
	hh.racha = 5
	_assert("arranca con racha x1.5", is_equal_approx(hh.multiplicador_combo(), 1.5))
	var antes: int = hh.puntaje
	jugador.recibir_dano(5)
	var moneda = _matar_enemigo(mundo, hh)
	_recoger(moneda, jugador)
	_assert("daño + baja + moneda en el mismo frame: 10 + 5 puntos", hh.puntaje - antes == 15)
	_assert("y la racha queda en 1", hh.racha == 1)

	# Orden inverso: baja -> moneda -> daño (la baja y la moneda llevan el x1.5).
	await process_frame
	hh.racha = 5
	antes = hh.puntaje
	moneda = _matar_enemigo(mundo, hh)
	_recoger(moneda, jugador)
	jugador.recibir_dano(5)
	_assert("orden inverso: baja y moneda con x1.5 (15 + 8)", hh.puntaje - antes == 23)
	_assert("y el daño reinicia la racha en ese momento", hh.racha == 0)

	# Curar no rompe la racha.
	hh.racha = 4
	jugador.curar(5)
	_assert("curar no reinicia la racha", hh.racha == 4)

func _probar_taser(ruta: String, multiplicador: int) -> void:
	var mundo := await _cargar(ruta)
	var jugador = mundo.get_node("Jugador(Amado Neftali)")
	var taser = mundo.get_node("TaserRecursivo")
	var modo := "Happy Hour" if multiplicador == 2 else "partida normal"
	_assert("%s: multiplicador del Taser = %d" % [modo, multiplicador], is_equal_approx(taser.multiplicador_dano, float(multiplicador)))
	var objetivo = _crear_objetivo(mundo, jugador.global_position + Vector2(60, 0))
	var dano_base: int = jugador._calcular_dano_final(14)
	for disparo in range(2):
		var vida_antes: int = objetivo.vida
		jugador._atacar_taser(1)
		var dano: int = vida_antes - objetivo.vida
		_assert("%s: disparo %d hace %d (14 x%d)" % [modo, disparo + 1, dano_base * multiplicador, multiplicador], dano == dano_base * multiplicador)

func _probar_maximo_objetivos() -> void:
	var mundo := await _cargar("res://happy_hour.tscn")
	var jugador = mundo.get_node("Jugador(Amado Neftali)")
	var taser = mundo.get_node("TaserRecursivo")
	for i in range(12):
		_crear_objetivo(mundo, jugador.global_position + Vector2(50 + i * 40, 0))
	jugador._atacar_taser(20)
	_assert("la cadena nunca pasa de 8 objetivos", taser.max_targets <= taser.MAX_TARGETS and taser.ultimo_resultado.size() == 8)

# --- Ayudantes ---
func _cargar(ruta: String) -> Node:
	paused = false
	change_scene_to_file(ruta)
	for _i in range(15):
		await process_frame
	var mundo := current_scene
	# Escena quieta: sin oleadas ni enemigos sueltos que alteren las cuentas.
	var generador = mundo.get_node_or_null("GeneradorEnemigos")
	if generador != null:
		generador.process_mode = Node.PROCESS_MODE_DISABLED
	var hh = mundo.get_node_or_null("HappyHour")
	if hh != null:
		hh.set_process(false)
	for enemigo in get_nodes_in_group("enemigo"):
		enemigo.remove_from_group("enemigo")
		enemigo.queue_free()
	await process_frame
	return mundo

func _crear_objetivo(mundo: Node, posicion: Vector2) -> Node:
	var enemigo = EnemigoEscena.instantiate()
	enemigo.global_position = posicion
	mundo.add_child(enemigo)
	enemigo.process_mode = Node.PROCESS_MODE_DISABLED
	enemigo.vida = 100000
	enemigo.vida_maxima = 100000
	return enemigo

## Mata un enemigo por el camino real (señal muerte_real) y devuelve su moneda.
func _matar_enemigo(mundo: Node, hh: Node) -> Node:
	var enemigo = EnemigoEscena.instantiate()
	enemigo.global_position = Vector2(-5000, -5000)
	mundo.add_child(enemigo)
	hh._on_enemigo_creado(enemigo)
	var monedas: Array = []
	enemigo.moneda_creada.connect(func(m): monedas.append(m))
	enemigo.recibir_dano(enemigo.vida)
	return monedas[0] if not monedas.is_empty() else null

func _recoger(moneda: Node, jugador: Node) -> void:
	if moneda != null:
		moneda._on_body_entered(jugador)

func _assert(etiqueta: String, condicion: bool) -> void:
	if condicion:
		print("  OK  ", etiqueta)
		_pasan += 1
	else:
		push_error("FALLO: " + etiqueta)
		print("  FALLO  ", etiqueta)
		_fallan += 1
