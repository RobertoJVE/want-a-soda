extends "res://tests/datos_prueba.gd"

const MUNDO := "res://mundo.tscn"
const MENU := "res://menu_principal.tscn"
const BOLITO := preload("res://enemigo(gordo_bolito).tscn")

class RegistroErrores:
	extends Logger

	var error_de_script := false

	func _log_error(_funcion: String, _archivo: String, _linea: int, _codigo: String,
			_razon: String, _notificar: bool, tipo: int, _trazas: Array[ScriptBacktrace]) -> void:
		if tipo == ERROR_TYPE_SCRIPT and OS.get_thread_caller_id() == OS.get_main_thread_id():
			error_de_script = true

var fallos := 0
var registro := RegistroErrores.new()

func _init() -> void:
	aislar()
	create_timer(15.0, true).timeout.connect(func():
		push_error("FAIL: timeout al verificar la salida con proyectiles")
		quit(1))
	call_deferred("_run")

func _run() -> void:
	OS.add_logger(registro)
	for salir in [false, true]:
		for botella in [true, false]:
			await _probar_transicion(salir, botella)
	OS.remove_logger(registro)
	quit(0 if fallos == 0 else 1)

func _probar_transicion(salir: bool, botella: bool) -> void:
	change_scene_to_file(MUNDO)
	await scene_changed
	var mundo := current_scene
	var jugador := _detener_generador_y_jugador(mundo)
	var menu_pausa = root.get_node("MenuPausa")
	var etiqueta := "%s con %s" % ["salir" if salir else "reiniciar", "botella" if botella else "piedra"]
	var ruta_proyectil := "anim_botella_cana.png" if botella else "anim_piedra.png"
	var destino := jugador.global_position + Vector2(240, 0)
	registro.error_de_script = false

	# La confirmación debe correr antes de que el proyectil reanude su espera
	# de process_frame. Así el jugador anterior ya está fuera del árbol.
	process_frame.connect(func():
		menu_pausa.abrir()
		if salir:
			menu_pausa.pedir_salir()
		else:
			menu_pausa.pedir_reiniciar()
		menu_pausa.confirmar(), CONNECT_ONE_SHOT)
	if botella:
		jugador._atacar_cana_rica(1)
	else:
		jugador._atacar_resortera(1)
	var efectos := _buscar_efectos(mundo, [ruta_proyectil])
	_verificar(etiqueta + ": proyectil en vuelo al confirmar", efectos.size() == 1)
	var efecto: WeakRef = weakref(efectos.front()) if not efectos.is_empty() else null
	await scene_changed
	_verificar(etiqueta + ": llega al destino sin pausa", current_scene.scene_file_path == (MENU if salir else MUNDO) and not paused)
	if not salir and current_scene.scene_file_path == MUNDO:
		_detener_generador_y_jugador(current_scene)
	var enemigo = BOLITO.instantiate()
	enemigo.position = destino
	current_scene.add_child(enemigo)
	enemigo.set_physics_process(false)
	var vida_inicial: int = enemigo.vida
	await create_timer(1.0).timeout
	_verificar(etiqueta + ": no deja proyectiles ni explosiones", (efecto == null or efecto.get_ref() == null)
		and _buscar_efectos(current_scene, [ruta_proyectil, "anim_explosion_cana.png"]).is_empty())
	_verificar(etiqueta + ": no daña enemigos de la escena nueva", enemigo.vida == vida_inicial)
	_verificar(etiqueta + ": sin errores de script durante la transición", not registro.error_de_script)
	enemigo.queue_free()

func _detener_generador_y_jugador(mundo: Node) -> Node2D:
	mundo.get_node("GeneradorEnemigos").set_process(false)
	var jugador := get_first_node_in_group("jugador") as Node2D
	jugador.set_physics_process(false)
	jugador.get_node("TimerEscopeta").stop()
	return jugador

func _buscar_efectos(escena: Node, nombres: Array[String]) -> Array[Node]:
	return escena.find_children("*", "Sprite2D", true, false).filter(func(sprite):
		return sprite.texture != null and sprite.texture.resource_path.get_file() in nombres)

func _verificar(nombre: String, condicion: bool) -> void:
	print(("PASS: " if condicion else "FAIL: ") + nombre)
	if not condicion:
		fallos += 1
