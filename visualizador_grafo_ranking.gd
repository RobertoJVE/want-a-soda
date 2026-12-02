extends CanvasLayer

# ============================================================================
# VISUALIZADOR EN VIVO DE RANKING (QUICKSORT O(n log n) + BÚSQUEDA BINARIA O(log n))
# Tecla K: Ranking en vivo
# ============================================================================

const RUTA_RANKING := "user://ranking_amado.json"

# --- ESTADO DE PARTIDA Y RANKING ---
var tiempo_partida: float = 0.0
var enemigos_eliminados: int = 0
var partida_registrada: bool = false
var ranking_datos: Array[Dictionary] = []
var _pausa_previa := false

# --- NODOS DE INTERFAZ ---
var panel_ranking: PanelContainer
var lbl_tabla_ranking: Label
var input_busqueda: LineEdit
var lbl_resultado_busqueda: Label

func _ready() -> void:
	# Happy Hour hereda el mundo y mantiene su propio puntaje.
	if get_parent().scene_file_path != "res://mundo.tscn":
		process_mode = Node.PROCESS_MODE_DISABLED
		queue_free()
		return
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cargar_ranking()
	_construir_ui()
	_conectar_enemigos_existentes()
	get_tree().node_added.connect(_on_node_added)
	call_deferred("_agregar_etiqueta_atajos_hud")

func _process(delta: float) -> void:
	if not is_inside_tree():
		return

	var jugador := get_tree().get_first_node_in_group("jugador")
	if jugador != null and is_instance_valid(jugador):
		var derrotado: bool = bool(jugador.get("derrotado")) if "derrotado" in jugador else false
		if not derrotado and not get_tree().paused:
			tiempo_partida += maxf(delta, 0.0)
		elif derrotado and not partida_registrada:
			partida_registrada = true
			if panel_ranking.visible:
				_cerrar(false)
			_registrar_partida_actual()

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_K and not (event.shift_pressed or event.ctrl_pressed or event.alt_pressed or event.meta_pressed):
		if panel_ranking.visible:
			_cerrar()
		elif get_viewport().gui_get_focus_owner() is LineEdit:
			return
		else:
			_abrir()
		get_viewport().set_input_as_handled()
	elif panel_ranking.visible and event.keycode == KEY_F3:
		get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	# El campo de búsqueda recibe las letras antes de bloquear el atajo de pausa.
	if panel_ranking.visible and event is InputEventKey and event.keycode == KEY_P:
		get_viewport().set_input_as_handled()

func _abrir() -> void:
	var mundo := get_parent()
	for ruta in ["MenuNivel", "HUD/PanelArboles", "HUD/PanelDerrota"]:
		var panel = mundo.get_node_or_null(ruta)
		if panel != null and panel.visible:
			return
	var menu_muerte = get_tree().get_first_node_in_group("menu_muerte")
	if partida_registrada or (menu_muerte != null and menu_muerte.visible):
		return
	_pausa_previa = get_tree().paused
	get_tree().paused = true
	panel_ranking.show()
	_actualizar_vista_ranking()

func _cerrar(restaurar_pausa: bool = true) -> void:
	input_busqueda.release_focus()
	panel_ranking.hide()
	if restaurar_pausa:
		get_tree().paused = _pausa_previa

# ============================================================================
# ORDENAMIENTO QUICKSORT O(n log n) Y BÚSQUEDA BINARIA O(log n)
# ============================================================================

func quicksort_ranking(lista: Array[Dictionary]) -> Array[Dictionary]:
	if lista.size() <= 1:
		return lista.duplicate()
	var pivote: Dictionary = lista[lista.size() / 2]
	var puntaje_pivote: int = int(pivote["puntaje"])
	var mayores: Array[Dictionary] = []
	var iguales: Array[Dictionary] = []
	var menores: Array[Dictionary] = []

	for item in lista:
		var pts: int = int(item["puntaje"])
		if pts > puntaje_pivote:
			mayores.append(item)
		elif pts < puntaje_pivote:
			menores.append(item)
		else:
			iguales.append(item)

	var resultado: Array[Dictionary] = []
	resultado.append_array(quicksort_ranking(mayores))
	resultado.append_array(iguales)
	resultado.append_array(quicksort_ranking(menores))
	return resultado

func busqueda_binaria_puntaje(lista_ordenada_desc: Array[Dictionary], objetivo: int) -> int:
	var izquierda: int = 0
	var derecha: int = lista_ordenada_desc.size() - 1
	while izquierda <= derecha:
		var medio: int = (izquierda + derecha) / 2
		var actual: int = int(lista_ordenada_desc[medio]["puntaje"])
		if actual == objetivo:
			return medio
		elif actual > objetivo:
			izquierda = medio + 1
		else:
			derecha = medio - 1
	return -1

func _fila_actual(nombre: String) -> Dictionary:
	var nivel_actual: int = 1
	var jugador := get_tree().get_first_node_in_group("jugador")
	if jugador != null and is_instance_valid(jugador) and "nivel_actual" in jugador:
		nivel_actual = int(jugador.get("nivel_actual"))
	return {
		"nombre": nombre,
		"puntaje": int(tiempo_partida * 10.0) + enemigos_eliminados * 25 + nivel_actual * 100,
		"tiempo_s": int(tiempo_partida),
		"bajas": enemigos_eliminados,
		"nivel": nivel_actual,
	}

func _registrar_partida_actual() -> void:
	ranking_datos.append(_fila_actual("Amado (Partida Actual)"))
	ranking_datos = quicksort_ranking(ranking_datos)
	_guardar_ranking()

func _actualizar_vista_ranking() -> void:
	var lista_completa: Array[Dictionary] = ranking_datos.duplicate()
	if not partida_registrada:
		lista_completa.append(_fila_actual("Amado (En Curso)"))
	var ordenada: Array[Dictionary] = quicksort_ranking(lista_completa)
	var lineas: Array[String] = [
		"POS  | JUGADOR                  | PUNTAJE | TIEMPO  | BAJAS | NIVEL",
		"----------------------------------------------------------------------"
	]
	var limite: int = mini(6, ordenada.size())
	for i in range(limite):
		var r: Dictionary = ordenada[i]
		var mins: int = int(r["tiempo_s"]) / 60
		var segs: int = int(r["tiempo_s"]) % 60
		lineas.append("#%-3d | %-24s | %-7d | %02d:%02d   | %5d | %d" % [
			i + 1,
			str(r["nombre"]).substr(0, 24),
			int(r["puntaje"]),
			mins,
			segs,
			int(r["bajas"]),
			int(r.get("nivel", 1))
		])
	lbl_tabla_ranking.text = "\n".join(lineas)

func _ejecutar_busqueda_ranking() -> void:
	var consulta: String = input_busqueda.text.strip_edges()
	if consulta.is_empty():
		lbl_resultado_busqueda.text = "⚠️ Caso límite: ingresa un puntaje numérico o nombre para buscar."
		return

	var lista_completa: Array[Dictionary] = ranking_datos.duplicate()
	if not partida_registrada:
		lista_completa.append(_fila_actual("Amado (En Curso)"))
	var ordenada: Array[Dictionary] = quicksort_ranking(lista_completa)

	if consulta.is_valid_int():
		var objetivo: int = int(consulta)
		if objetivo <= 0:
			lbl_resultado_busqueda.text = "⚠️ Caso límite: puntaje %d inválido o fuera de rango (> 0)." % objetivo
			return
		var idx: int = busqueda_binaria_puntaje(ordenada, objetivo)
		if idx != -1:
			lbl_resultado_busqueda.text = "✅ Búsqueda Binaria O(log n): Puntaje %d encontrado en puesto #%d (%s)." % [
				objetivo, idx + 1, ordenada[idx]["nombre"]
			]
		else:
			lbl_resultado_busqueda.text = "🔎 Búsqueda Binaria O(log n): El puntaje %d no existe en el ranking." % objetivo
	else:
		for i in range(ordenada.size()):
			if str(ordenada[i]["nombre"]).to_lower().find(consulta.to_lower()) != -1:
				lbl_resultado_busqueda.text = "✅ Jugador '%s' encontrado en puesto #%d con %d pts." % [
					ordenada[i]["nombre"], i + 1, int(ordenada[i]["puntaje"])
				]
				return
		lbl_resultado_busqueda.text = "🔎 Caso límite: el jugador '%s' no existe en el ranking." % consulta

# ============================================================================
# PERSISTENCIA Y CONEXIÓN CON ENEMIGOS
# ============================================================================

func _cargar_ranking() -> void:
	if FileAccess.file_exists(RUTA_RANKING):
		var file := FileAccess.open(RUTA_RANKING, FileAccess.READ)
		if file != null:
			var parsed = JSON.parse_string(file.get_as_text())
			if parsed is Array:
				ranking_datos.clear()
				for item in parsed:
					if item is Dictionary:
						ranking_datos.append(item)
				if not ranking_datos.is_empty():
					return

	ranking_datos = [
		{"nombre": "Roberto Villacorta", "puntaje": 3450, "tiempo_s": 285, "bajas": 42, "nivel": 9},
		{"nombre": "Carlos Mario", "puntaje": 2900, "tiempo_s": 240, "bajas": 35, "nivel": 8},
		{"nombre": "Guillermo Córdova", "puntaje": 2150, "tiempo_s": 180, "bajas": 26, "nivel": 6},
		{"nombre": "René Serrano", "puntaje": 1600, "tiempo_s": 135, "bajas": 19, "nivel": 5},
		{"nombre": "Javier Guzmán", "puntaje": 1150, "tiempo_s": 95, "bajas": 14, "nivel": 4}
	]
	_guardar_ranking()

func _guardar_ranking() -> void:
	var file := FileAccess.open(RUTA_RANKING, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(ranking_datos))

func _conectar_enemigos_existentes() -> void:
	for nodo in get_tree().get_nodes_in_group("enemigo"):
		_registrar_enemigo(nodo)

func _on_node_added(nodo: Node) -> void:
	if nodo.is_in_group("enemigo"):
		_registrar_enemigo(nodo)

func _registrar_enemigo(nodo: Node) -> void:
	if nodo.has_signal("muerte_real") and not nodo.muerte_real.is_connected(_on_enemigo_muerto):
		nodo.muerte_real.connect(_on_enemigo_muerto)

func _on_enemigo_muerto(_id: int) -> void:
	enemigos_eliminados += 1
	if panel_ranking.visible:
		_actualizar_vista_ranking()

# ============================================================================
# CONSTRUCCIÓN DE INTERFAZ DEL RANKING
# ============================================================================

func _agregar_etiqueta_atajos_hud() -> void:
	if get_tree().current_scene == null:
		return
	var hud := get_tree().current_scene.get_node_or_null("HUD")
	if hud == null:
		return
	var lbl := Label.new()
	lbl.name = "AtajosEstructuras"
	lbl.text = "K ranking (Ordenamiento/Búsqueda)"
	var texto_oleada := hud.get_node_or_null("TextoOleada") as Control
	if texto_oleada != null:
		lbl.position = Vector2(texto_oleada.position.x, texto_oleada.position.y + 28.0)
	else:
		lbl.position = Vector2(18, 122)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	lbl.add_theme_constant_override("outline_size", 4)
	hud.add_child(lbl)

func _construir_ui() -> void:
	panel_ranking = PanelContainer.new()
	panel_ranking.visible = false
	panel_ranking.position = Vector2(230, 110)
	panel_ranking.custom_minimum_size = Vector2(690, 390)
	var style_r := StyleBoxFlat.new()
	style_r.bg_color = Color(0.08, 0.10, 0.14, 0.94)
	style_r.border_color = Color(0.35, 0.82, 0.98)
	style_r.set_border_width_all(3)
	style_r.set_corner_radius_all(8)
	style_r.set_content_margin_all(14)
	panel_ranking.add_theme_stylebox_override("panel", style_r)
	add_child(panel_ranking)

	var vbox_r := VBoxContainer.new()
	vbox_r.add_theme_constant_override("separation", 8)
	panel_ranking.add_child(vbox_r)

	var titulo_r := Label.new()
	titulo_r.text = "RANKING DE VIGILANTES — QUICKSORT O(n log n) Y BÚSQUEDA BINARIA O(log n) [Tecla K]"
	titulo_r.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0))
	vbox_r.add_child(titulo_r)

	lbl_tabla_ranking = Label.new()
	lbl_tabla_ranking.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))
	vbox_r.add_child(lbl_tabla_ranking)

	var hbox_busq := HBoxContainer.new()
	hbox_busq.add_theme_constant_override("separation", 8)
	vbox_r.add_child(hbox_busq)

	input_busqueda = LineEdit.new()
	input_busqueda.text_submitted.connect(func(_consulta: String): _ejecutar_busqueda_ranking())
	input_busqueda.placeholder_text = "Buscar puntaje (ej. 2900 o 9999) o nombre..."
	input_busqueda.custom_minimum_size = Vector2(430, 32)
	hbox_busq.add_child(input_busqueda)

	var btn_buscar := Button.new()
	btn_buscar.text = "Buscar en Ranking"
	btn_buscar.pressed.connect(_ejecutar_busqueda_ranking)
	hbox_busq.add_child(btn_buscar)

	lbl_resultado_busqueda = Label.new()
	lbl_resultado_busqueda.text = "Ingresa un puntaje o nombre y presiona Buscar para probar O(log n) y casos límite."
	lbl_resultado_busqueda.autowrap_mode = TextServer.AUTOWRAP_WORD
	lbl_resultado_busqueda.add_theme_color_override("font_color", Color(1.0, 0.9, 0.45))
	vbox_r.add_child(lbl_resultado_busqueda)
