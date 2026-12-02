extends "res://tests/datos_prueba.gd"

## Pruebas del ranking de Happy Hour: validación del nombre, QuickSort + búsqueda
## binaria reutilizados, archivo y la pantalla final (escribir nombre, Enter, Esc).
## Usa un archivo de ranking temporal para no tocar el ranking real.

const RankingHappyHourScript = preload("res://scripts/gameplay/ranking_happy_hour.gd")
const RUTA_PRUEBA := "user://test_ranking_happy_hour.json"

var _pasan := 0
var _fallan := 0

func _init() -> void:
	# Carpeta de datos temporal: no toca el ranking, el récord ni los ajustes reales.
	aislar()
	call_deferred("_run")

func _run() -> void:
	print("=== HAPPY HOUR: RANKING ===")
	_probar_validacion()
	_probar_ranking()
	await _probar_pantalla_final()
	RankingHappyHourScript.new(RUTA_PRUEBA).borrar_archivo()
	print("Total: %d | PASAN: %d | FALLAN: %d" % [_pasan + _fallan, _pasan, _fallan])
	quit(0 if _fallan == 0 else 1)

func _probar_validacion() -> void:
	var v := RankingHappyHourScript.validar_nombre
	_assert("nombre normal es válido", v.call("Carlos").is_empty())
	_assert("acepta tildes, ñ, espacios, - y _", v.call("Peña_ José-2").is_empty())
	_assert("vacío se rechaza", not v.call("").is_empty())
	_assert("solo espacios se rechaza", not v.call("    ").is_empty())
	_assert("más de 12 caracteres se rechaza", not v.call("NombreDemasiadoLargo").is_empty())
	_assert("12 caracteres exactos se acepta", v.call("ABCDEFGHIJKL").is_empty())
	_assert("solo números se rechaza", not v.call("12345").is_empty())
	_assert("símbolos se rechazan", not v.call("Amado<3!").is_empty())
	_assert("emoji se rechaza", not v.call("Amado🍺").is_empty())
	_assert("limpia espacios de más", RankingHappyHourScript.limpiar_nombre("  Don   Amado ") == "Don Amado")

func _probar_ranking() -> void:
	var ranking := RankingHappyHourScript.new(RUTA_PRUEBA)
	ranking.borrar_archivo()
	_assert("ranking vacío no encuentra puntajes", ranking.puesto_de(100) == 0 and ranking.top(5).is_empty())
	var invalido: Dictionary = ranking.agregar("", 500, 3)
	_assert("nombre inválido no se guarda", invalido["resultado"] == RankingHappyHourScript.Resultado.NOMBRE_INVALIDO and ranking.entradas.is_empty())
	_assert("primer puntaje queda en el puesto 1", _puesto(ranking.agregar("Ana", 300, 10)) == 1)
	_assert("puntaje mayor pasa al puesto 1", _puesto(ranking.agregar("Beto", 900, 40)) == 1)
	_assert("puntaje menor queda al final", _puesto(ranking.agregar("Caro", 100, 2)) == 3)
	_assert("empate comparte puesto", _puesto(ranking.agregar("Dani", 300, 9)) == 2 and ranking.puesto_de(300) == 2)
	var puntajes: Array[int] = []
	for e in ranking.entradas:
		puntajes.append(int(e["puntaje"]))
	_assert("QuickSort deja el ranking de mayor a menor", puntajes == [900, 300, 300, 100])
	_assert("búsqueda binaria: puntaje que no existe", ranking.puesto_de(555) == 0)
	_assert("búsqueda binaria: primero y último", ranking.puesto_de(900) == 1 and ranking.puesto_de(100) == 4)
	var recargado := RankingHappyHourScript.new(RUTA_PRUEBA)
	_assert("el ranking se guarda y se vuelve a cargar ordenado", recargado.entradas.size() == 4 and int(recargado.entradas[0]["puntaje"]) == 900)
	_assert("top respeta la cantidad pedida", recargado.top(2).size() == 2 and recargado.top(10).size() == 4)
	ranking.borrar_archivo()
	_probar_resultados_de_guardado()

func _probar_resultados_de_guardado() -> void:
	var R := RankingHappyHourScript.Resultado
	# Fuera del top 50: no se guarda y el ranking queda igual (memoria y archivo).
	var ranking := RankingHappyHourScript.new(RUTA_PRUEBA)
	ranking.borrar_archivo()
	for i in range(RankingHappyHourScript.MAXIMO_ENTRADAS):
		ranking.agregar("Jugador%d" % i, 1000 + i, 1)
	var bajo: Dictionary = ranking.agregar("Bajito", 5, 0)
	_assert("puntaje fuera del top 50 devuelve FUERA_DE_TABLA", bajo["resultado"] == R.FUERA_DE_TABLA and bajo["puesto"] == 0)
	_assert("fuera de la tabla no cambia el ranking", ranking.entradas.size() == 50 and not ranking.entradas.any(func(e): return e["nombre"] == "Bajito"))
	_assert("fuera de la tabla no cambia el archivo", RankingHappyHourScript.new(RUTA_PRUEBA).entradas.size() == 50)
	var empate: Dictionary = ranking.agregar("Empate", int(ranking.entradas[49]["puntaje"]), 0)
	_assert("empate con el último del top 50 queda fuera (el anterior conserva su lugar)", empate["resultado"] == R.FUERA_DE_TABLA)
	var alto: Dictionary = ranking.agregar("Campeón", 99999, 0)
	_assert("un puntaje alto entra aunque la tabla esté llena", alto["resultado"] == R.GUARDADO and alto["puesto"] == 1 and ranking.entradas.size() == 50)
	ranking.borrar_archivo()

	# Error al escribir: no se reporta como guardado y la memoria no cambia.
	var roto := RankingHappyHourScript.new("user://carpeta_que_no_existe/ranking.json")
	var fallo: Dictionary = roto.agregar("Carlos", 500, 3)
	_assert("si no se puede escribir devuelve ERROR_AL_GUARDAR", fallo["resultado"] == R.ERROR_AL_GUARDAR and fallo["puesto"] == 0)
	_assert("tras el error el ranking en memoria queda igual", roto.entradas.is_empty())

func _puesto(resultado: Dictionary) -> int:
	return int(resultado["puesto"]) if resultado["resultado"] == RankingHappyHourScript.Resultado.GUARDADO else -1

func _probar_pantalla_final() -> void:
	RankingHappyHourScript.new(RUTA_PRUEBA).borrar_archivo()
	change_scene_to_file("res://happy_hour.tscn")
	for _i in range(20):
		await process_frame
	var mundo := current_scene
	var hh = mundo.get_node("HappyHour")
	hh.ruta_ranking = RUTA_PRUEBA
	hh.puntaje = 777
	hh.bajas = 12
	hh._terminar("Prueba")
	await process_frame
	_assert("al terminar se pide el nombre", hh._entrada_nombre.visible and hh._entrada_nombre.has_focus() and paused)

	# Escribir "R" y "M" en la caja no reinicia ni vuelve al menú.
	_escribir("Rm")
	for _i in range(5):
		await process_frame
	_assert("R y M escritas en el nombre no reinician ni salen", current_scene == mundo and hh._entrada_nombre.text == "Rm" and paused)

	hh._entrada_nombre.text = ""
	_tecla(KEY_ENTER)
	await process_frame
	_assert("Enter con nombre vacío muestra error y no guarda", not hh._label_error_nombre.text.is_empty() and hh._entrada_nombre.visible and hh._ranking.entradas.is_empty())
	hh._entrada_nombre.text = "@@@"
	_tecla(KEY_ENTER)
	await process_frame
	_assert("símbolos muestran error y no guardan", not hh._label_error_nombre.text.is_empty() and hh._ranking.entradas.is_empty())

	hh._entrada_nombre.text = "Carlos"
	_tecla(KEY_ENTER)
	await process_frame
	_assert("nombre válido se guarda en el puesto 1", hh._puesto_guardado == 1 and not hh._entrada_nombre.visible)
	_assert("la pantalla dice ¡Guardado! solo si se guardó", hh._label_pedir_nombre.text.begins_with("¡Guardado!") and hh.ultimo_resultado_ranking == RankingHappyHourScript.Resultado.GUARDADO)
	_assert("la tabla muestra la partida guardada", hh._label_tabla.text.contains("Carlos") and hh._label_tabla.text.contains("777"))
	_assert("después de guardar se ofrecen R y M", hh._label_controles_final.text.contains("R"))
	var guardado := RankingHappyHourScript.new(RUTA_PRUEBA)
	_assert("la partida quedó en el archivo", guardado.entradas.size() == 1 and guardado.entradas[0]["nombre"] == "Carlos")

	# R reinicia ya fuera de la caja de texto; la nueva partida pide nombre y Esc la omite.
	_tecla(KEY_R)
	for _i in range(20):
		await process_frame
	var hh2 = current_scene.get_node("HappyHour")
	_assert("R reinicia una partida nueva", hh2 != hh and not hh2.terminado and not paused)
	hh2.ruta_ranking = RUTA_PRUEBA
	hh2._terminar("Prueba 2")
	await process_frame
	await _probar_mensajes_pantalla()
	var guardadas_antes := RankingHappyHourScript.new(RUTA_PRUEBA).entradas.size()
	_tecla(KEY_ESCAPE)
	await process_frame
	_assert("Esc omite el ranking sin salir de la escena", not hh2._entrada_nombre.visible and current_scene.get_node_or_null("HappyHour") == hh2 and RankingHappyHourScript.new(RUTA_PRUEBA).entradas.size() == guardadas_antes)
	paused = false

## La pantalla distingue los tres casos: guardado, fuera de la tabla y error.
func _probar_mensajes_pantalla() -> void:
	var hh = current_scene.get_node("HappyHour")
	# Fuera de la tabla.
	var lleno := RankingHappyHourScript.new(RUTA_PRUEBA)
	lleno.borrar_archivo()
	for i in range(RankingHappyHourScript.MAXIMO_ENTRADAS):
		lleno.agregar("Top%d" % i, 5000 + i, 1)
	hh._pedir_nombre()
	hh.puntaje = 10
	hh._on_nombre_enviado("Carlos")
	_assert("pantalla: fuera del top 50 no dice ¡Guardado!", not hh._label_pedir_nombre.text.contains("Guardado") and hh._label_pedir_nombre.text.contains("no se guardó") and hh.ultimo_resultado_ranking == RankingHappyHourScript.Resultado.FUERA_DE_TABLA)
	# Error al escribir.
	hh.ruta_ranking = "user://carpeta_que_no_existe/ranking.json"
	hh._pedir_nombre()
	hh.puntaje = 900
	hh._on_nombre_enviado("Carlos")
	_assert("pantalla: error al escribir no dice ¡Guardado!", not hh._label_pedir_nombre.text.contains("Guardado") and hh._label_pedir_nombre.text.contains("No se pudo guardar") and hh.ultimo_resultado_ranking == RankingHappyHourScript.Resultado.ERROR_AL_GUARDAR)
	hh.ruta_ranking = RUTA_PRUEBA
	lleno.borrar_archivo()
	# Volver a la caja de nombre para la prueba de Esc.
	hh._pedir_nombre()
	await process_frame

func _tecla(codigo: int) -> void:
	for presionada in [true, false]:
		var e := InputEventKey.new()
		e.keycode = codigo
		e.physical_keycode = codigo
		e.pressed = presionada
		root.push_input(e)

func _escribir(texto: String) -> void:
	for c in texto:
		var e := InputEventKey.new()
		e.keycode = OS.find_keycode_from_string(c.to_upper())
		e.unicode = c.unicode_at(0)
		e.pressed = true
		root.push_input(e)
		var suelta := e.duplicate()
		suelta.pressed = false
		root.push_input(suelta)

func _assert(etiqueta: String, condicion: bool) -> void:
	if condicion:
		print("  OK  ", etiqueta)
		_pasan += 1
	else:
		push_error("FALLO: " + etiqueta)
		print("  FALLO  ", etiqueta)
		_fallan += 1
