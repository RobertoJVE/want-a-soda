extends SceneTree

## Pruebas del ranking de Happy Hour: validación del nombre, QuickSort + búsqueda
## binaria reutilizados, archivo y la pantalla final (escribir nombre, Enter, Esc).
## Usa un archivo de ranking temporal para no tocar el ranking real.

const RankingHappyHourScript = preload("res://scripts/gameplay/ranking_happy_hour.gd")
const RUTA_PRUEBA := "user://test_ranking_happy_hour.json"

var _pasan := 0
var _fallan := 0

func _init() -> void:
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
	_assert("nombre inválido no se guarda", ranking.agregar("", 500, 3) == 0 and ranking.entradas.is_empty())
	_assert("primer puntaje queda en el puesto 1", ranking.agregar("Ana", 300, 10) == 1)
	_assert("puntaje mayor pasa al puesto 1", ranking.agregar("Beto", 900, 40) == 1)
	_assert("puntaje menor queda al final", ranking.agregar("Caro", 100, 2) == 3)
	_assert("empate comparte puesto", ranking.agregar("Dani", 300, 9) == 2 and ranking.puesto_de(300) == 2)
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
	_tecla(KEY_ESCAPE)
	await process_frame
	_assert("Esc omite el ranking sin salir de la escena", not hh2._entrada_nombre.visible and current_scene.get_node_or_null("HappyHour") == hh2 and RankingHappyHourScript.new(RUTA_PRUEBA).entradas.size() == 1)
	paused = false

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
