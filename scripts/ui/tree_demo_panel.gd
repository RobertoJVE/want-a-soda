extends ColorRect

const EnemyScene = preload("res://enemigo(gordo_bolito).tscn")
var misiones: Node
var _enemigo_demo: Node
var _moneda_demo: Node
var _ultimo_camino := "Sin decisión observada"
var _historial_decisiones: Dictionary = {}
var _modo_demo := false
var _ultima_clave_log := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	misiones = get_parent().get_parent().get_node("MissionController")
	misiones.vista_cambio.connect(_actualizar)
	$Scroll/VBox/Bloqueada.pressed.connect(_intentar_bloqueada)
	$Scroll/VBox/Baja.pressed.connect(_demo_baja)
	$Scroll/VBox/Recoger.pressed.connect(_demo_recoger)
	$Scroll/VBox/Lejos.pressed.connect(func(): _preparar_decision("lejos"))
	$Scroll/VBox/Retirar.pressed.connect(func(): _preparar_decision("retroceder"))
	$Scroll/VBox/Atacar.pressed.connect(func(): _preparar_decision("atacar"))
	$Scroll/VBox/Esperar.pressed.connect(func(): _preparar_decision("esperar"))
	$Cerrar.pressed.connect(_cerrar)
	hide()
	_actualizar(misiones.obtener_vista())

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		if visible:
			_cerrar()
		else:
			_abrir()
		get_viewport().set_input_as_handled()

func _abrir() -> void:
	var mundo = get_tree().current_scene
	if mundo.get_node("MenuNivel").visible or mundo.get_node("HUD/PanelDerrota").visible:
		return
	show()
	$Scroll.scroll_vertical = 0
	_modo_demo = true
	mundo.get_node("GeneradorEnemigos").set_process(false)
	mundo.get_node("TaserRecursivo/Timer").stop()
	mundo.get_node("Jugador(Amado Neftali)/TimerEscopeta").stop()
	for enemigo in get_tree().get_nodes_in_group("enemigo"):
		enemigo.queue_free() # Limpieza administrativa: no emite muerte_real ni drop.
	_actualizar(misiones.obtener_vista())

func _cerrar() -> void:
	hide()
	_ultima_clave_log = ""
	if not _modo_demo:
		return
	_modo_demo = false
	_limpiar_enemigo()
	var mundo = get_tree().current_scene
	mundo.get_node("GeneradorEnemigos").set_process(true)
	mundo.get_node("TaserRecursivo/Timer").start()
	mundo.get_node("Jugador(Amado Neftali)/TimerEscopeta").start()

func _limpiar_enemigo() -> void:
	if is_instance_valid(_enemigo_demo):
		_enemigo_demo.queue_free()
	_enemigo_demo = null

func _crear_enemigo() -> Node:
	_limpiar_enemigo()
	_ultima_clave_log = ""
	var enemigo = EnemyScene.instantiate()
	get_tree().current_scene.add_child(enemigo)
	misiones.conectar_enemigo(enemigo)
	enemigo.moneda_creada.connect(func(moneda): _moneda_demo = moneda)
	enemigo.decision_tomada.connect(_on_decision)
	_enemigo_demo = enemigo
	return enemigo

func _intentar_bloqueada() -> void:
	misiones.intentar_completar("derrotar_5_bolitos")

func _demo_baja() -> void:
	if get_tree().paused:
		return
	var enemigo = _crear_enemigo()
	enemigo.global_position = get_tree().current_scene.get_node("Jugador(Amado Neftali)").global_position + Vector2(120, 0)
	enemigo.recibir_dano(enemigo.vida)
	_actualizar(misiones.obtener_vista())

func _demo_recoger() -> void:
	if get_tree().paused or not is_instance_valid(_moneda_demo) or not _moneda_demo.is_inside_tree():
		$Scroll/VBox/Estado.text = "Espera un instante tras la baja; debe existir la moneda real."
		return
	_moneda_demo._on_body_entered(get_tree().current_scene.get_node("Jugador(Amado Neftali)"))
	_moneda_demo = null
	if is_instance_valid(misiones):
		_actualizar(misiones.obtener_vista())

func _preparar_decision(caso: String) -> void:
	if get_tree().paused:
		return
	var enemigo = _crear_enemigo()
	var jugador = get_tree().current_scene.get_node("Jugador(Amado Neftali)")
	enemigo.global_position = jugador.global_position + Vector2(150 if caso == "lejos" else 40, 0)
	enemigo.vida = 15 if caso == "retroceder" else 30
	enemigo.cooldown_ataque_restante = 0.8 if caso == "esperar" else 0.0
	print("[ARBOL_BOLITO] id=%d evento=escenario origen=demo caso=%s accion=PENDIENTE" % [enemigo.get_instance_id(), caso])
	if caso == "atacar":
		jugador._contacto_proximo_en = 0.0
	_ultimo_camino = "MODO DEMO — preparando %s" % caso
	_actualizar(misiones.obtener_vista())

func _on_decision(enemigo: Node, resultado: Dictionary) -> void:
	if enemigo != _enemigo_demo:
		return
	var ruta: Array[String] = []
	var ids: Array = resultado["path_ids"]
	var respuestas: Array = resultado["answers"]
	for i in range(respuestas.size()):
		ruta.append("%s:%s" % [ids[i], "SI" if respuestas[i] else "NO"])
	var accion: String = str(resultado["action_id"])
	var clave := " > ".join(ruta) + "|" + accion
	if _modo_demo and clave != _ultima_clave_log:
		print("[ARBOL_BOLITO] id=%d evento=cambio origen=demo ruta=%s accion=%s" % [enemigo.get_instance_id(), " > ".join(ruta), accion.to_upper()])
		_ultima_clave_log = clave
	if _modo_demo and accion == "atacar":
		print("[ARBOL_BOLITO] id=%d evento=intento_ataque origen=demo dano_aplicado=%s" % [enemigo.get_instance_id(), "SI" if enemigo.ultimo_dano_aceptado else "NO"])
	var texto: String = " → ".join(resultado["path_ids"]) + " = " + str(resultado["action_id"])
	if resultado["action_id"] == "atacar":
		texto += " (daño %s)" % ("aceptado" if enemigo.ultimo_dano_aceptado else "bloqueado")
	_historial_decisiones[resultado["action_id"]] = texto
	if texto != _ultimo_camino:
		_ultimo_camino = texto
		_actualizar(misiones.obtener_vista())

# Resume el progreso usando el recorrido postorden del árbol de misiones.
# En postorden cada subárbol aparece completo y seguido justo antes de su raíz, así que
# al llegar a una misión de nivel 1 (una rama que sale de comenzar_turno) su tamaño es
# la cantidad de filas desde donde terminó la rama anterior, y total_rama_completada
# ya trae cuántas misiones de esa rama están completadas. La raíz (nivel 0) va al final.
func _progreso_por_rama(postorden: Array) -> Array[String]:
	var lineas: Array[String] = ["Progreso por rama (postorden):"]
	var inicio_rama := 0
	for i in range(postorden.size()):
		var fila: Dictionary = postorden[i]
		if fila["nivel"] == 1:
			var tamano_rama := i - inicio_rama + 1
			lineas.append("  %s: %d/%d" % [fila["nombre"], fila["total_rama_completada"], tamano_rama])
			inicio_rama = i + 1
		elif fila["nivel"] == 0:
			lineas.append("Turno completo: %d/%d" % [fila["total_rama_completada"], postorden.size()])
	return lineas

func _actualizar(vista: Dictionary) -> void:
	if not has_node("Scroll/VBox/Arbol"):
		return
	var lineas: Array[String] = []
	for fila in vista["filas"]:
		var estado := "✓" if fila["completada"] else ("○" if vista["disponibles"].has(fila["id"]) else "×")
		lineas.append(estado + " " + fila["texto"])
	var postorden: Array = vista.get("postorden", [])
	$Scroll/VBox/Arbol.text = "%d objetivos | altura %d | hojas %d\n" % [vista["filas"].size(), vista["altura"], vista["hojas"]] \
		+ "\n".join(lineas) + "\n\n" + "\n".join(_progreso_por_rama(postorden))
	var registros: Array[String] = []
	for accion in ["acercarse", "retroceder", "atacar", "esperar"]:
		if _historial_decisiones.has(accion):
			registros.append(_historial_decisiones[accion])
	$Scroll/VBox/Estado.text = "Bajas %d · monedas %d · mejoras %d\n%s\nÚltima: %s\n%s" % [vista["progreso"]["bajas"], vista["progreso"]["centavos"], vista["progreso"]["mejoras"], vista["mensaje"], _ultimo_camino, "\n".join(registros)]
