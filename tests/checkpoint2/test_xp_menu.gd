extends SceneTree

const WorldScene = preload("res://mundo.tscn")
const EnemyScene = preload("res://enemigo(gordo_bolito).tscn")

var _passed := 0
var _failed := 0

func _init() -> void:
	preload("res://tests/datos_prueba.gd").aislar()
	call_deferred("_run")

func _run() -> void:
	print("=== CHECKPOINT 2: XP, MENÚ Y UNDO ===")
	var mundo = WorldScene.instantiate()
	root.add_child(mundo)
	current_scene = mundo
	var jugador = mundo.get_node("Jugador(Amado Neftali)")
	var menu = mundo.get_node("MenuNivel")
	var controlador = mundo.get_node("CheckpointController")
	var texto_estado = mundo.get_node("HUD/PanelCheckpoint/TextoEstado")
	jugador.actualizar_hud_xp()
	jugador.actualizar_hud_build()
	var build_inicial: Dictionary = jugador.obtener_build()

	# DD-013: derrota y pickup garantizados, sin duplicar XP por dos señales.
	var enemigo = EnemyScene.instantiate()
	enemigo.global_position = Vector2(10000, 10000)
	mundo.add_child(enemigo)
	enemigo.recibir_dano(enemigo.vida)
	enemigo.recibir_dano(1)
	await process_frame
	var monedas: Array[Node] = []
	for hijo in mundo.get_children():
		if hijo.get_script() != null and hijo.get_script().resource_path == "res://moneda_xp.gd":
			monedas.append(hijo)
	_assert("enemigo derrotado suelta exactamente una moneda", monedas.size() == 1)
	if monedas.size() == 1:
		monedas[0]._on_body_entered(jugador)
		monedas[0]._on_body_entered(jugador)
		_assert("pickup duplicado solo otorga 1 XP", jugador.xp_actual == 1)

	jugador.ganar_xp(19)
	_assert("20 XP alcanzan nivel 3", jugador.nivel_actual == 3)
	_assert("no se pierden ni duplican XP", jugador.xp_actual == 0)
	_assert("dos niveles crean dos elecciones", jugador.elecciones_pendientes == 2)
	_assert("menú visible y juego pausado", menu.visible and paused)
	_assert("HUD indica pausa de mejora", texto_estado.text.contains("MEJORA"))
	var ofertas := _ids(menu)
	_assert("el menú ofrece 3 mejoras distintas del catálogo", ofertas.size() == 3 and _sin_repetidos(ofertas) and _todas_en_catalogo(menu, ofertas))
	_assert("índice inválido no aplica mejora", not menu.seleccionar_mejora(-1) and not menu.seleccionar_mejora(3) and jugador.obtener_build() == build_inicial)
	var tecla_p := InputEventKey.new()
	tecla_p.keycode = KEY_P
	tecla_p.pressed = true
	controlador._unhandled_input(tecla_p)
	_assert("P no omite una elección pendiente", paused and menu.visible)

	# El menú baraja 3 de 18 opciones: para probar efectos concretos se fijan las ofertas.
	_forzar_ofertas(menu, ["escopeta_dano", "escopeta_recarga", "machete"])
	menu.get_node("VBoxContainer/Boton%d" % (_indice(menu, "escopeta_dano") + 1)).pressed.emit()
	_assert("primera oferta cambia el daño real", jugador.dano_escopeta == build_inicial["dano_escopeta"] + 5)
	_assert("sigue abierta la segunda elección", jugador.elecciones_pendientes == 1 and menu.visible and paused)
	_forzar_ofertas(menu, ["botas_rapidas", "escopeta_recarga", "garrafon"])
	menu.get_node("VBoxContainer/Boton%d" % (_indice(menu, "escopeta_recarga") + 1)).pressed.emit()
	_assert("segunda oferta cambia la recarga real", is_equal_approx(jugador.recarga_escopeta, build_inicial["recarga_escopeta"] - 0.25))
	_assert("terminadas las elecciones se reanuda", jugador.elecciones_pendientes == 0 and not menu.visible and not paused)
	_assert("HUD vuelve a EN JUEGO", texto_estado.text.contains("EN JUEGO"))
	_assert("dos mejoras crean dos entradas de historial", jugador.historial_build._data.size() == 2)
	_assert("primer Undo revierte solo la recarga", jugador.deshacer_ultima_mejora() and is_equal_approx(jugador.recarga_escopeta, build_inicial["recarga_escopeta"]) and jugador.dano_escopeta == build_inicial["dano_escopeta"] + 5)
	_assert("segundo Undo restaura build inicial", jugador.deshacer_ultima_mejora() and jugador.obtener_build() == build_inicial)
	_assert("Undo no revierte XP o nivel", jugador.nivel_actual == 3 and jugador.xp_actual == 0)
	_assert("Undo con historial vacío avisa y no cambia nada", not jugador.deshacer_ultima_mejora() and jugador.obtener_build() == build_inicial)

	# Armas y pasivos: el inventario es una lista (Array) de ids.
	jugador.ganar_xp(26)
	_assert("XP sobrante se conserva", jugador.nivel_actual == 4 and jugador.xp_actual == 1 and jugador.elecciones_pendientes == 1)
	_forzar_ofertas(menu, ["taser", "machete", "botas_rapidas"])
	menu.seleccionar_mejora(_indice(menu, "taser"))
	_assert("elegir un arma la agrega a la lista de armas", jugador.armas_equipadas == ["taser"] and int(jugador.niveles_armas.get("taser", 0)) == 1 and not paused)
	jugador.ganar_xp(34)
	_assert("siguiente nivel abre de nuevo el menú", jugador.nivel_actual == 5 and menu.visible and paused)
	menu.get_node("VBoxContainer/Button").pressed.emit()
	_assert("botón Undo quita el arma de la lista", jugador.armas_equipadas.is_empty() and jugador.obtener_build() == build_inicial)
	_assert("botón Undo no consume elección", jugador.elecciones_pendientes == 1 and menu.visible and paused)
	_forzar_ofertas(menu, ["botas_rapidas", "machete", "escopeta_dano"])
	menu.seleccionar_mejora(_indice(menu, "botas_rapidas"))
	_assert("elegir un pasivo lo agrega a la lista de pasivos", jugador.pasivos_equipados == ["botas_rapidas"] and not paused)
	jugador.deshacer_ultima_mejora()

	# Tope de la lista: 5 armas. Con 5 equipadas no se ofrecen armas nuevas.
	for arma in ["machete", "taser", "garrafon", "cana_rica", "resortera"]:
		jugador.aplicar_mejora(arma)
	var historial_antes: int = jugador.historial_build._data.size()
	_assert("una sexta arma no entra y no deja historial", not jugador.aplicar_mejora("capirucho") and jugador.armas_equipadas.size() == 5 and jugador.historial_build._data.size() == historial_antes)
	_assert("con 5 armas el menú no ofrece armas nuevas", not _alguna_oferta_en(menu, jugador, true, ["capirucho"]))
	_assert("sin recarga disponible el menú no la ofrece", not _alguna_oferta_en(menu, jugador, false, ["escopeta_recarga"]))
	menu.hide()
	paused = false

	var jugador_cap = preload("res://jugador(amado_neftali).tscn").instantiate()
	jugador_cap.ganar_xp(10000)
	_assert("nivel máximo es 20", jugador_cap.nivel_actual == 20 and jugador_cap.xp_actual == 0)
	jugador_cap.free()

	paused = false
	print("Total: %d | PASAN: %d | FALLAN: %d" % [_passed + _failed, _passed, _failed])
	quit(0 if _failed == 0 else 1)

func _ids(menu) -> Array[String]:
	var ids: Array[String] = []
	for opcion in menu.opciones_actuales:
		ids.append(opcion["id"])
	ids.sort()
	return ids

func _forzar_ofertas(menu, ids: Array) -> void:
	menu.opciones_actuales.clear()
	for id in ids:
		for item in menu.CATALOGO_MEJORAS:
			if item["id"] == id:
				var copia: Dictionary = item.duplicate(true)
				copia["titulo_final"] = item["nombre"]
				menu.opciones_actuales.append(copia)
	menu._pintar_tarjetas()

func _sin_repetidos(ids: Array[String]) -> bool:
	for i in range(1, ids.size()):
		if ids[i] == ids[i - 1]:
			return false
	return true

func _todas_en_catalogo(menu, ids: Array[String]) -> bool:
	var catalogo := {}
	for item in menu.CATALOGO_MEJORAS:
		catalogo[item["id"]] = true
	for id in ids:
		if not catalogo.has(id):
			return false
	return true

## Genera muchas veces las ofertas al azar y revisa si alguna vez aparece un id prohibido.
func _alguna_oferta_en(menu, jugador, permitir_recarga: bool, prohibidos: Array) -> bool:
	for _i in range(60):
		menu._generar_opciones(jugador, permitir_recarga)
		for opcion in menu.opciones_actuales:
			if prohibidos.has(opcion["id"]):
				return true
	return false

func _indice(menu, tipo: String) -> int:
	for i in range(menu.opciones_actuales.size()):
		if menu.opciones_actuales[i]["id"] == tipo:
			return i
	return -1

func _assert(label: String, condition: bool) -> void:
	if condition:
		print("  OK  ", label)
		_passed += 1
	else:
		print("  FALLO  ", label)
		_failed += 1
