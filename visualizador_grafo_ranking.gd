extends CanvasLayer

# ============================================================================
# VISUALIZADOR EN VIVO DE RANKING (QUICKSORT O(n log n) + BÚSQUEDA BINARIA O(log n))
# Tecla K: Ranking en vivo
# ============================================================================

const RUTAS_RANKING := {"normal": "user://ranking_normal.json", "happy_hour": "user://ranking_happy_hour.json"}
var _bajas_vistas: Dictionary = {}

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
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cargar_ranking()
	_construir_ui()
	_conectar_enemigos_existentes()
	get_tree().node_added.connect(_on_node_added)
	_agregar_etiqueta_atajos_hud()

func _process(delta: float) -> void:
	if not is_inside_tree():
		return

	var jugador := get_tree().get_first_node_in_group("jugador")
	if jugador != null and is_instance_valid(jugador):
		var derrotado: bool = bool(jugador.get("derrotado")) if "derrotado" in jugador else false
		if not derrotado and not get_tree().paused:
			tiempo_partida += maxf(delta, 0.0)


func _input(event: InputEvent) -> void:
	if not panel_ranking.visible or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_K and not event.shift_pressed:
		_cerrar_ranking()
	elif event.keycode != KEY_F3:
		return
	get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	# El buscador puede escribir P antes de bloquear el atajo de pausa.
	if panel_ranking.visible and event is InputEventKey and event.keycode == KEY_P:
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return

	if key_event.keycode == KEY_K:
		if panel_ranking.visible:
			_cerrar_ranking()
		else:
			_pausa_previa = get_tree().paused
			get_tree().paused = true
			panel_ranking.show()
			_actualizar_vista_ranking()
		get_viewport().set_input_as_handled()
		return

	var foco := get_viewport().gui_get_focus_owner()
	if foco is LineEdit:
		if key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER:
			_ejecutar_busqueda_ranking()
			get_viewport().set_input_as_handled()
		return

func _cerrar_ranking() -> void:
	input_busqueda.release_focus()
	panel_ranking.hide()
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

func _calcular_puntaje_actual() -> int:
	var nivel_actual: int = 1
	var jugador := get_tree().get_first_node_in_group("jugador")
	if jugador != null and is_instance_valid(jugador) and "nivel_actual" in jugador:
		nivel_actual = int(jugador.get("nivel_actual"))
	return int(tiempo_partida * 10.0) + (enemigos_eliminados * 25) + (nivel_actual * 100)

func registrar_partida_normal() -> void:
	if partida_registrada:
		return
	partida_registrada = true
	var nivel_actual: int = 1
	var jugador := get_tree().get_first_node_in_group("jugador")
	if jugador != null and is_instance_valid(jugador) and "nivel_actual" in jugador:
		nivel_actual = int(jugador.get("nivel_actual"))

	registrar_puntaje("normal", {
		"nombre": "Amado",
		"puntaje": _calcular_puntaje_actual(),
		"tiempo_s": int(tiempo_partida),
		"bajas": enemigos_eliminados,
		"nivel": nivel_actual
	})

func _actualizar_vista_ranking() -> void:
	var lista_completa: Array[Dictionary] = ranking_datos.duplicate()
	if not partida_registrada:
		lista_completa.append({
			"nombre": "Amado (En Curso)",
			"puntaje": _calcular_puntaje_actual(),
			"tiempo_s": int(tiempo_partida),
			"bajas": enemigos_eliminados,
			"nivel": 1
		})
	var ordenada: Array[Dictionary] = quicksort_ranking(lista_completa)
	var lineas: Array[String] = [
		"POS  | JUGADOR                  | PUNTAJE | TIEMPO  | BAJAS",
		"--------------------------------------------------------------"
	]
	var limite: int = mini(6, ordenada.size())
	for i in range(limite):
		var r: Dictionary = ordenada[i]
		var mins: int = int(r["tiempo_s"]) / 60
		var segs: int = int(r["tiempo_s"]) % 60
		lineas.append("#%-3d | %-24s | %-7d | %02d:%02d   | %d" % [
			i + 1,
			str(r["nombre"]).substr(0, 24),
			int(r["puntaje"]),
			mins,
			segs,
			int(r["bajas"])
		])
	lbl_tabla_ranking.text = "\n".join(lineas)

func _ejecutar_busqueda_ranking() -> void:
	var consulta: String = input_busqueda.text.strip_edges()
	if consulta.is_empty():
		lbl_resultado_busqueda.text = "⚠️ Caso límite: ingresa un puntaje numérico o nombre para buscar."
		return

	var lista_completa: Array[Dictionary] = ranking_datos.duplicate()
	if not partida_registrada:
		lista_completa.append({
			"nombre": "Amado (En Curso)",
			"puntaje": _calcular_puntaje_actual(),
			"tiempo_s": int(tiempo_partida),
			"bajas": enemigos_eliminados,
			"nivel": 1
		})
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
	ranking_datos = _leer_tabla("normal")

func _leer_tabla(modo: String) -> Array[Dictionary]:
	var datos: Array[Dictionary] = []
	var archivo := FileAccess.open(RUTAS_RANKING[modo], FileAccess.READ)
	if archivo == null:
		return datos
	var filas = JSON.parse_string(archivo.get_as_text())
	if filas is Array:
		for fila in filas:
			if fila is Dictionary and _fila_valida(fila):
				datos.append(fila)
	return quicksort_ranking(datos)

func _fila_valida(fila: Dictionary) -> bool:
	var nombre = fila.get("nombre")
	if not nombre is String or nombre.strip_edges().is_empty() or nombre.length() > 64:
		return false
	for clave in ["puntaje", "tiempo_s", "bajas", "nivel"]:
		var valor = fila.get(clave)
		if not (valor is int or valor is float) or not is_finite(float(valor)) or valor < 0 or valor > 2147483647 or valor != floorf(valor):
			return false
	return true

func registrar_puntaje(modo: String, fila: Dictionary) -> bool:
	if not RUTAS_RANKING.has(modo) or not _fila_valida(fila):
		return false
	var tabla := _leer_tabla(modo)
	tabla.append(fila.duplicate(true))
	tabla = quicksort_ranking(tabla)
	if modo == "normal":
		ranking_datos = tabla
		if panel_ranking.visible:
			_actualizar_vista_ranking()
	var archivo := FileAccess.open(RUTAS_RANKING[modo], FileAccess.WRITE)
	if archivo == null:
		push_warning("No se pudo guardar el ranking %s" % modo)
		return false
	archivo.store_string(JSON.stringify(tabla))
	return archivo.get_error() == OK

func _conectar_enemigos_existentes() -> void:
	for nodo in get_tree().get_nodes_in_group("enemigo"):
		_registrar_enemigo(nodo)

func _on_node_added(nodo: Node) -> void:
	if nodo.is_in_group("enemigo"):
		_registrar_enemigo(nodo)

func _registrar_enemigo(nodo: Node) -> void:
	if nodo.has_signal("muerte_real") and not nodo.muerte_real.is_connected(_on_enemigo_muerto):
		nodo.muerte_real.connect(_on_enemigo_muerto)

func _on_enemigo_muerto(id: int) -> void:
	if partida_registrada or _bajas_vistas.has(id):
		return
	_bajas_vistas[id] = true
	enemigos_eliminados += 1
	if panel_ranking.visible:
		_actualizar_vista_ranking()

# ============================================================================
# CONSTRUCCIÓN DE INTERFAZ DEL RANKING
# ============================================================================

func _agregar_etiqueta_atajos_hud() -> void:
	var hud := get_parent().get_node_or_null("HUD")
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
	titulo_r.text = "RANKING DE VIGILANTES — QUICKSORT O(n log n) Y BÚSQUEDA BINARIA O(log n) [Tecla R]"
	titulo_r.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0))
	vbox_r.add_child(titulo_r)

	lbl_tabla_ranking = Label.new()
	lbl_tabla_ranking.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))
	vbox_r.add_child(lbl_tabla_ranking)

	var hbox_busq := HBoxContainer.new()
	hbox_busq.add_theme_constant_override("separation", 8)
	vbox_r.add_child(hbox_busq)

	input_busqueda = LineEdit.new()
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
