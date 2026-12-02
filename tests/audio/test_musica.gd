extends "res://tests/datos_prueba.gd"

## Pruebas del director de música (autoload Musica): menú desde el inicio,
## partida con inicio al azar, loop al final, Happy Hour x1.25, pausa, silencio
## con N y archivo faltante sin errores.

var _pasan := 0
var _fallan := 0
var musica: Node

func _init() -> void:
	# Carpeta de datos temporal: no toca el ranking, el récord ni los ajustes reales.
	aislar()
	call_deferred("_run")

func _run() -> void:
	print("=== MÚSICA ===")
	musica = root.get_node_or_null("Musica")
	_assert("el autoload Musica existe", musica != null)
	if musica == null:
		_terminar()
		return

	change_scene_to_file("res://menu_principal.tscn")
	await _esperar(0.6)
	_assert("el menú toca su canción", musica.pista_actual == musica.MUSICA_MENU and musica._reproductor.playing)
	_assert("el menú empieza desde el inicio", musica.ultimo_inicio_s == 0.0)
	_assert("la canción del menú está en loop", musica._reproductor.stream.loop)

	change_scene_to_file("res://mundo.tscn")
	await _esperar(0.6)
	_assert("la partida cambia a la canción de partida", musica.pista_actual == musica.MUSICA_PARTIDA and musica._reproductor.playing)
	_assert("la partida normal va a velocidad x1", is_equal_approx(musica._reproductor.pitch_scale, 1.0))
	var duracion: float = musica._reproductor.stream.get_length()
	_assert("el inicio al azar cae dentro de la canción", musica.ultimo_inicio_s >= 0.0 and musica.ultimo_inicio_s <= duracion - musica.MARGEN_FINAL_S)
	_assert("la canción de partida está en loop", musica._reproductor.stream.loop)
	_assert("el menú se apaga al entrar a la partida", not musica._saliente.playing or musica._saliente.stream == musica._streams.get(musica.MUSICA_MENU))

	# Reiniciar la partida (R) vuelve a sortear el punto de inicio.
	var inicios := {}
	inicios[snappedf(musica.ultimo_inicio_s, 0.01)] = true
	for _i in range(4):
		reload_current_scene()
		await _esperar(0.3)
		inicios[snappedf(musica.ultimo_inicio_s, 0.01)] = true
	_assert("cada partida empieza en un punto distinto", inicios.size() >= 4)

	# Muchos sorteos: todos dentro del rango y repartidos por la canción.
	var minimo := INF
	var maximo := -INF
	for _i in range(300):
		var x: float = musica.inicio_aleatorio(duracion)
		minimo = minf(minimo, x)
		maximo = maxf(maximo, x)
	await _esperar(1.2)
	_assert("reiniciar rápido varias veces no deja la música en silencio", musica._reproductor.playing and is_equal_approx(musica._reproductor.volume_db, musica.VOLUMEN_DB))
	_assert("los sorteos cubren la canción completa", minimo >= 0.0 and minimo < duracion * 0.1 and maximo > duracion * 0.8 and maximo <= duracion - musica.MARGEN_FINAL_S)
	_assert("canción más corta que el margen empieza en 0", musica.inicio_aleatorio(5.0) == 0.0)

	# Si el sorteo cae al final, la canción vuelve a empezar.
	musica._reproductor.play(duracion - 0.5)
	await _esperar(1.5)
	var pos: float = musica._reproductor.get_playback_position()
	_assert("al llegar al final vuelve a empezar (loop)", musica._reproductor.playing and pos < 5.0)

	# Pausa: baja el volumen; al reanudar vuelve.
	paused = true
	await _esperar(1.0)
	_assert("en pausa baja el volumen", musica._reproductor.volume_db < musica.VOLUMEN_DB - 3.0)
	paused = false
	await _esperar(1.0)
	_assert("al reanudar vuelve el volumen", is_equal_approx(musica._reproductor.volume_db, musica.VOLUMEN_DB))

	# N silencia y vuelve a activar.
	var bus := AudioServer.get_bus_index("Musica")
	_tecla(KEY_N)
	await process_frame
	_assert("N silencia la música", musica.silenciada and AudioServer.is_bus_mute(bus))
	_tecla(KEY_N)
	await process_frame
	_assert("N la vuelve a activar", not musica.silenciada and not AudioServer.is_bus_mute(bus))
	_assert("la música va por su propio bus", bus >= 0 and musica._reproductor.bus == "Musica")
	_assert("silenciar la música no apaga el volumen general", not AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")))

	# Happy Hour (si la escena existe en esta rama): misma canción a x1.25.
	if ResourceLoader.exists("res://happy_hour.tscn"):
		change_scene_to_file("res://happy_hour.tscn")
		await _esperar(0.6)
		_assert("Happy Hour usa la canción de partida", musica.pista_actual == musica.MUSICA_PARTIDA)
		_assert("Happy Hour va a x1.25", is_equal_approx(musica._reproductor.pitch_scale, 1.25))

	# Volver al menú: la canción del menú empieza desde el inicio.
	change_scene_to_file("res://menu_principal.tscn")
	await _esperar(0.6)
	_assert("al volver al menú suena su canción desde el inicio", musica.pista_actual == musica.MUSICA_MENU and musica.ultimo_inicio_s == 0.0 and is_equal_approx(musica._reproductor.pitch_scale, 1.0))

	_assert("archivo faltante no truena", musica._cargar("res://assets/audio/musica/no_existe.mp3") == null)
	_terminar()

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
