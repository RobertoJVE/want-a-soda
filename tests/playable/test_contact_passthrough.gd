extends SceneTree

const WorldScene = preload("res://mundo.tscn")
const EnemyScene = preload("res://enemigo(gordo_bolito).tscn")
const BulletScene = preload("res://bala.tscn")
const CoinScene = preload("res://moneda_xp.tscn")

var _passed := 0
var _failed := 0

func _init() -> void:
	preload("res://tests/datos_prueba.gd").aislar()
	call_deferred("_run")

func _run() -> void:
	var mundo = WorldScene.instantiate()
	root.add_child(mundo)
	current_scene = mundo
	var jugador = mundo.get_node("Jugador(Amado Neftali)")
	var generador = mundo.get_node("GeneradorEnemigos")
	generador.set_process(false)
	jugador.get_node("TimerEscopeta").stop()
	mundo.get_node("TaserRecursivo/Timer").stop()
	_assert("jugador y enemigos no comparten capa física", jugador.collision_layer == 2 and jugador.collision_mask == 1)
	var inicio: Vector2 = jugador.global_position
	# El límite sale del mapa real en vez de un número fijo: la barrera está centrada en
	# MapaHorizontal.BORDE_SUPERIOR y mide 20 px de alto, así que su borde de abajo es
	# BORDE_SUPERIOR + 10. El centro del jugador nunca debe quedar por encima de ese borde.
	var mapa = mundo.get_node("MapaHorizontal")
	var borde_barrera_superior: float = mapa.BORDE_SUPERIOR + 10.0
	Input.action_press("ui_up")
	for i in range(90):
		await physics_frame
	Input.action_release("ui_up")
	print("Barrera superior: jugador terminó en y=%.1f (límite %.1f)" % [jugador.global_position.y, borde_barrera_superior])
	_assert("barrera superior sigue bloqueando", jugador.global_position.y >= borde_barrera_superior)
	jugador.global_position = inicio
	Input.action_press("ui_down")
	for i in range(90):
		await physics_frame
	Input.action_release("ui_down")
	_assert("barrera inferior sigue bloqueando", jugador.global_position.y <= 755.0)
	jugador.global_position = inicio
	var enemigo = EnemyScene.instantiate()
	enemigo.global_position = jugador.global_position + Vector2(90, 0)
	mundo.add_child(enemigo)
	_assert("enemigo choca con barreras y otros enemigos, no con jugador", enemigo.collision_layer == 4 and enemigo.collision_mask == 5)
	var bala = BulletScene.instantiate()
	bala.global_position = enemigo.global_position
	mundo.add_child(bala)
	for i in range(3):
		await physics_frame
	_assert("bala aún daña al enemigo", enemigo.vida == 15)
	enemigo.free()
	var objetivo_uno = EnemyScene.instantiate()
	objetivo_uno.global_position = jugador.global_position + Vector2(500, 0)
	mundo.add_child(objetivo_uno)
	var objetivo_dos = EnemyScene.instantiate()
	objetivo_dos.global_position = jugador.global_position + Vector2(700, 0)
	mundo.add_child(objetivo_dos)
	var bala_unica = BulletScene.instantiate()
	mundo.add_child(bala_unica)
	bala_unica._on_body_entered(objetivo_uno)
	bala_unica._on_body_entered(objetivo_dos)
	_assert("una bala no daña dos objetivos en el mismo frame", objetivo_uno.vida == 15 and objetivo_dos.vida == 30)
	objetivo_uno.free()
	objetivo_dos.free()
	var moneda = CoinScene.instantiate()
	moneda.global_position = jugador.global_position
	mundo.add_child(moneda)
	for i in range(3):
		await physics_frame
	_assert("moneda aún entrega XP al jugador", jugador.xp_actual == 1)
	var cruce = EnemyScene.instantiate()
	cruce.global_position = jugador.global_position + Vector2(90, 0)
	mundo.add_child(cruce)
	Input.action_press("ui_right")
	for i in range(45):
		await physics_frame
	Input.action_release("ui_right")
	_assert("Neftalí atraviesa al enemigo", jugador.global_position.x > cruce.global_position.x + 10.0)
	_assert("atravesar causa daño", jugador.vida < jugador.vida_maxima)
	cruce.free()
	jugador._contacto_proximo_en = 0.0
	var vida_antes: int = jugador.vida
	for i in range(10):
		var miembro = EnemyScene.instantiate()
		miembro.global_position = jugador.global_position + Vector2(float(i % 5) * 2.0, float(i / 5) * 2.0)
		mundo.add_child(miembro)
	for i in range(60):
		await physics_frame
	var perdida: int = vida_antes - int(jugador.vida)
	_assert("multitud causa varios ticks sin daño explosivo", perdida >= 2 and perdida <= 8)
	print("Total: %d | PASAN: %d | FALLAN: %d" % [_passed + _failed, _passed, _failed])
	quit(0 if _failed == 0 else 1)

func _assert(nombre: String, condicion: bool) -> void:
	if condicion:
		_passed += 1
		print("PASS: ", nombre)
	else:
		_failed += 1
		push_error("FAIL: " + nombre)
