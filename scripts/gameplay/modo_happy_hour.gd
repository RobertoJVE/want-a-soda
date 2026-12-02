class_name ModoHappyHour
extends Node

## Modo Happy Hour: partida de 1 minuto, más rápida y más intensa.
## Vive en su propia escena (happy_hour.tscn hereda de mundo.tscn) y solo
## ajusta valores de los nodos existentes, sin modificar sus scripts.

signal happy_hour_terminado(puntaje: int, motivo: String)

const RUTA_RECORD := "user://happy_hour.cfg"
const ESCENA_MENU := "res://menu_principal.tscn"
const RankingHappyHourScript = preload("res://scripts/gameplay/ranking_happy_hour.gd")
const PUESTOS_VISIBLES := 5

@export var duracion_s: float = 60.0
@export var mult_velocidad_jugador: float = 1.5
@export var mult_dano_jugador: float = 2.0
@export var mult_recarga_jugador: float = 0.6
@export var mult_dano_enemigos: float = 2.0
@export var mult_velocidad_enemigos: float = 1.15
@export var segundos_entre_oleadas: float = 2.5
## Con el generador que escala el tope de enemigos por minuto (20 + 10 por minuto),
## Happy Hour arranca como si fuera este minuto: 3 -> tope de 50 enemigos.
@export var minuto_dificultad_inicial: int = 3
@export_range(0.0, 1.0, 0.05) var probabilidad_tenchis: float = 0.35
## Amado empieza con el Taser recursivo: así la recursión siempre se ve en la partida.
@export var taser_inicial := true
## En 1 minuto no hay tiempo para menús: al subir de nivel se elige una mejora al azar.
@export var mejora_automatica := true

const PUNTOS_BAJA := 10
const PUNTOS_MONEDA := 5
const PUNTOS_CAJA := 50
const VENTANA_COMBO_S := 2.0
const BAJAS_POR_NIVEL_COMBO := 5
const MULT_COMBO_MAXIMO := 3.0

var tiempo_restante: float
var puntaje := 0
var bajas := 0
var monedas := 0
var cajas := 0
var racha := 0
var record := 0
var terminado := false

var _tiempo_desde_baja := 999.0
var _vida_anterior := -1
var _vida_barra := 0.0
var _dano_por_senal := false
var _cajas_vistas := 0
var _puntaje_mostrado := 0.0
var _oleada := 0

var _jugador: Node = null
var _generador: Node = null
var _mundo: Node = null

var _capa: CanvasLayer
var _label_reloj: Label
var _label_puntaje: Label
var _label_combo: Label
var _label_record: Label
var _label_aviso: Label
var _tween_aviso: Tween
var _panel_final: ColorRect
var _label_final: Label
var _caja_ranking: VBoxContainer
var _label_pedir_nombre: Label
var _entrada_nombre: LineEdit
var _label_error_nombre: Label
var _label_tabla: Label
var _label_controles_final: Label
var _ranking: RankingHappyHour
var _puesto_guardado := 0
## Último resultado al guardar en el ranking (RankingHappyHour.Resultado), -1 si no se intentó.
var ultimo_resultado_ranking := -1
## Ruta del ranking; las pruebas la cambian para no tocar el ranking real.
var ruta_ranking := RankingHappyHourScript.RUTA_POR_DEFECTO

func _ready() -> void:
	# Corre aun en pausa para poder cerrar el menú de mejora por su cuenta;
	# el reloj se respeta manualmente (ver _process).
	process_mode = Node.PROCESS_MODE_ALWAYS
	tiempo_restante = duracion_s
	record = _cargar_record()
	_mundo = get_parent()
	_jugador = _mundo.get_node_or_null("Jugador(Amado Neftali)")
	_generador = _mundo.get_node_or_null("GeneradorEnemigos")
	_crear_hud()
	# Los hermanos ya están listos; aplicamos los ajustes al final del frame
	# para no competir con sus _ready().
	call_deferred("_aplicar_reglas")

func _aplicar_reglas() -> void:
	if _jugador != null:
		_jugador.speed *= mult_velocidad_jugador
		_jugador.dano_escopeta = int(round(_jugador.dano_escopeta * mult_dano_jugador))
		_jugador.recarga_escopeta = maxf(0.5, _jugador.recarga_escopeta * mult_recarga_jugador)
		var timer_escopeta = _jugador.get_node_or_null("TimerEscopeta")
		if timer_escopeta != null:
			timer_escopeta.wait_time = _jugador.recarga_escopeta
		_vida_anterior = _jugador.vida
		_conectar_dano_jugador()
		_equipar_taser_inicial()
		if _jugador.has_signal("murio"):
			_jugador.murio.connect(_on_jugador_murio)
		if _jugador.has_method("actualizar_hud_build"):
			_jugador.actualizar_hud_build()
		if _mundo != null and "estado" in _mundo and _mundo.estado != null and _jugador.has_method("obtener_build"):
			_mundo.estado.jugador["build"] = _jugador.obtener_build()
	# El jugador recalcula taser.dano en cada disparo; el x2 va en un multiplicador
	# propio del Taser que nadie más sobrescribe (en la partida normal vale 1.0).
	var taser = _mundo.get_node_or_null("TaserRecursivo")
	if taser != null and "multiplicador_dano" in taser:
		taser.multiplicador_dano = mult_dano_jugador
	elif taser != null and "dano" in taser:
		taser.dano = int(round(taser.dano * mult_dano_jugador))
	if _generador != null:
		# Las oleadas las programa Happy Hour: no esperamos a que mueran todos.
		_generador.modo_continuo = false
		if "_tiempo_partida_s" in _generador:
			_generador._tiempo_partida_s = maxf(_generador._tiempo_partida_s, minuto_dificultad_inicial * 60.0)
		_generador.enemigo_creado.connect(_on_enemigo_creado)
		for enemigo in get_tree().get_nodes_in_group("enemigo"):
			_on_enemigo_creado(enemigo)
		_programar_oleada()

func _equipar_taser_inicial() -> void:
	# Solo con el inventario de armas de la integración final; con el jugador
	# anterior (sin armas) no hace nada.
	if not taser_inicial or not "armas_equipadas" in _jugador or not _jugador.has_method("aplicar_mejora"):
		return
	if _jugador.armas_equipadas.has("taser"):
		return
	if _jugador.aplicar_mejora("taser"):
		# El Taser inicial no cuenta como mejora elegida: no se puede deshacer.
		if "historial_build" in _jugador:
			_jugador.historial_build.pop()
		_jugador.ultimo_mensaje_build = "Happy Hour: Taser equipado desde el inicio"
		if _jugador.has_method("actualizar_hud_build"):
			_jugador.actualizar_hud_build()

func _process(delta: float) -> void:
	if terminado:
		# Si alguien quita la pausa (P) con la partida cerrada, se vuelve a pausar.
		get_tree().paused = true
		return
	if _elegir_mejora_automatica():
		return
	if get_tree().paused:
		return # Pausa con P: el reloj se detiene.
	tiempo_restante = maxf(0.0, tiempo_restante - delta)
	_tiempo_desde_baja += delta
	if racha > 0 and _tiempo_desde_baja > VENTANA_COMBO_S:
		racha = 0
	if not _dano_por_senal:
		_revisar_dano_recibido()
	_revisar_cajas()
	if _generador != null and _generador.pendientes() == 0 \
			and _generador.obtener_tiempo_s() >= segundos_entre_oleadas:
		_programar_oleada()
	_actualizar_hud(delta)
	if tiempo_restante <= 0.0:
		_terminar("¡Se acabó el Happy Hour!")

func _input(event: InputEvent) -> void:
	# Con la pantalla final abierta, P (pausa) y F3 (árboles) no deben actuar:
	# solo R reinicia. Este nodo va después del HUD, así que recibe la tecla primero.
	if not terminado:
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if _escribiendo_nombre():
		# Las letras van a la caja de texto (R, P o M no reinician ni salen).
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_omitir_ranking()
		elif event.keycode == KEY_F3:
			get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_P or event.keycode == KEY_F3:
		get_viewport().set_input_as_handled()
	elif (event.keycode == KEY_M or event.keycode == KEY_ESCAPE) and ResourceLoader.exists(ESCENA_MENU):
		get_viewport().set_input_as_handled()
		get_tree().paused = false
		get_tree().change_scene_to_file(ESCENA_MENU)

func _elegir_mejora_automatica() -> bool:
	if not mejora_automatica or _mundo == null:
		return false
	var menu = _mundo.get_node_or_null("MenuNivel")
	if menu == null or not menu.visible or not menu.has_method("seleccionar_mejora"):
		return false
	var nombre := ""
	if "opciones_actuales" in menu and not menu.opciones_actuales.is_empty():
		nombre = str(menu.opciones_actuales[0].get("nombre", ""))
	# Las opciones del menú ya vienen barajadas: la primera es una mejora al azar.
	if menu.seleccionar_mejora(0):
		_mostrar_aviso("¡MEJORA! " + nombre)
		return true
	return false

func _mostrar_aviso(texto: String) -> void:
	_label_aviso.text = texto
	_label_aviso.modulate.a = 1.0
	_pulso(_label_aviso, 1.3)
	if _tween_aviso != null and _tween_aviso.is_valid():
		_tween_aviso.kill()
	_tween_aviso = _label_aviso.create_tween()
	_tween_aviso.tween_interval(1.2)
	_tween_aviso.tween_property(_label_aviso, "modulate:a", 0.0, 0.5)

# --- Oleadas: más enemigos, más seguido, sin esperar a limpiar la pantalla ---
func _programar_oleada() -> void:
	_oleada += 1
	var cantidad := mini(2 + floori(_oleada / 2.0), 6)
	var eventos: Array[Dictionary] = []
	for i in range(6):
		var evento := {
			"id": "HH%02d-%02d" % [_oleada, i + 1],
			"sequence": i + 1,
			"time_s": float(i) * 0.4,
			"type": "warning_spawn" if i == 0 else "spawn",
			"count": cantidad,
			"angle": float(i) * TAU / 6.0 + float(_oleada) * 0.37,
			# Campos del generador nuevo (el anterior los ignora): enemigos alrededor
			# de Amado y mezcla de Tenchis con Gordito Bolito.
			"random_angle": true,
			"enemy": "tenchis" if (i == 3 or randf() < probabilidad_tenchis) else "bolito",
		}
		if i == 0:
			evento["message"] = "¡Happy Hour! Oleada %d" % _oleada
		eventos.append(evento)
	_generador.numero_oleada = _oleada
	_generador.programar_eventos(eventos)

func _on_enemigo_creado(enemigo: Node) -> void:
	if enemigo == null or enemigo.has_meta("happy_hour"):
		return
	enemigo.set_meta("happy_hour", true)
	if "dano" in enemigo:
		enemigo.dano = int(round(enemigo.dano * mult_dano_enemigos))
	if "speed" in enemigo:
		enemigo.speed *= mult_velocidad_enemigos
	if enemigo.has_signal("muerte_real"):
		enemigo.muerte_real.connect(_on_enemigo_muerto.bind(enemigo))
	if enemigo.has_signal("moneda_creada"):
		enemigo.moneda_creada.connect(_on_moneda_creada)

# --- Puntaje ---
func _on_enemigo_muerto(_id: int, enemigo: Node) -> void:
	if terminado:
		return
	bajas += 1
	racha += 1
	_tiempo_desde_baja = 0.0
	var puntos := _sumar(PUNTOS_BAJA)
	if is_instance_valid(enemigo):
		_texto_flotante(enemigo.global_position, "+%d" % puntos, Color(1.0, 0.85, 0.2))

func _on_moneda_creada(moneda: Node) -> void:
	if moneda.has_signal("moneda_recogida"):
		moneda.moneda_recogida.connect(_on_moneda_recogida.bind(moneda))

func _on_moneda_recogida(_id: int, moneda: Node) -> void:
	if terminado:
		return
	monedas += 1
	var puntos := _sumar(PUNTOS_MONEDA)
	if is_instance_valid(moneda):
		_texto_flotante(moneda.global_position, "+%d" % puntos, Color(0.5, 1.0, 0.5))

func _revisar_cajas() -> void:
	if _mundo == null or not "cigarros_recogidos" in _mundo:
		return
	var actuales: int = _mundo.cigarros_recogidos
	while _cajas_vistas < actuales:
		_cajas_vistas += 1
		cajas += 1
		var puntos := _sumar(PUNTOS_CAJA)
		if _jugador != null:
			_texto_flotante(_jugador.global_position + Vector2(0, -60), "CAJA +%d" % puntos, Color(1.0, 0.4, 0.4))

## La racha se reinicia en el momento exacto del daño, no al final del frame:
## la barra de vida del jugador cambia dentro de recibir_dano(), así que su señal
## llega antes de cualquier baja o moneda que ocurra después en el mismo frame.
func _conectar_dano_jugador() -> void:
	var barra = _jugador.get_node_or_null("BarraVida")
	if barra == null or not barra.has_signal("value_changed"):
		return
	_vida_barra = barra.value
	barra.value_changed.connect(_on_barra_vida_cambiada)
	_dano_por_senal = true

func _on_barra_vida_cambiada(nueva_vida: float) -> void:
	if nueva_vida < _vida_barra and not terminado:
		racha = 0
	_vida_barra = nueva_vida

## Respaldo si el jugador no tuviera barra de vida: revisa la vida cada frame.
func _revisar_dano_recibido() -> void:
	if _jugador == null:
		return
	if _vida_anterior >= 0 and _jugador.vida < _vida_anterior:
		racha = 0 # Recibir daño rompe el combo.
	_vida_anterior = _jugador.vida

func multiplicador_combo() -> float:
	return minf(1.0 + 0.5 * float(floori(float(racha) / BAJAS_POR_NIVEL_COMBO)), MULT_COMBO_MAXIMO)

func _sumar(base: int) -> int:
	var puntos := int(round(base * multiplicador_combo()))
	puntaje += puntos
	_pulso(_label_puntaje, 1.35)
	return puntos

# --- Final de la partida ---
func _on_jugador_murio() -> void:
	_terminar("Te tumbaron antes de tiempo")

func _terminar(motivo: String) -> void:
	if terminado:
		return
	terminado = true
	var es_record := puntaje > record
	if es_record:
		record = puntaje
		_guardar_record(record)
	var derrota = _mundo.get_node_or_null("HUD/PanelDerrota")
	if derrota != null:
		derrota.hide()
	get_tree().paused = true
	var texto_estado = _mundo.get_node_or_null("HUD/PanelCheckpoint/TextoEstado")
	if texto_estado != null:
		texto_estado.text = "Estado: HAPPY HOUR TERMINADO | R jugar otra vez"
	var texto_controles = _mundo.get_node_or_null("HUD/TextoControles")
	if texto_controles != null:
		texto_controles.text = "FIN — R jugar otra vez"
	_label_final.text = "%s\n\nPUNTAJE: %d%s\nBajas: %d   Monedas: %d   Cajas: %d   Récord: %d" % [
		motivo, puntaje, "   ¡NUEVO RÉCORD!" if es_record else "",
		bajas, monedas, cajas, record,
	]
	_panel_final.show()
	_pedir_nombre()
	_actualizar_hud(0.0)
	happy_hour_terminado.emit(puntaje, motivo)

# --- Ranking de Happy Hour (QuickSort + búsqueda binaria) ---
func _pedir_nombre() -> void:
	_ranking = RankingHappyHourScript.new(ruta_ranking)
	_puesto_guardado = 0
	_label_pedir_nombre.show()
	_entrada_nombre.show()
	_entrada_nombre.text = ""
	_label_error_nombre.text = ""
	_entrada_nombre.grab_focus()
	_mostrar_tabla()
	_label_controles_final.text = "Enter — guardar en el ranking     Esc — no guardar"

func _escribiendo_nombre() -> bool:
	return _entrada_nombre != null and _entrada_nombre.visible

func _on_nombre_enviado(texto: String) -> void:
	var error := RankingHappyHourScript.validar_nombre(texto)
	if not error.is_empty():
		_label_error_nombre.text = error
		_pulso(_label_error_nombre, 1.2)
		_entrada_nombre.grab_focus()
		return
	var resultado: Dictionary = _ranking.agregar(texto, puntaje, bajas)
	_puesto_guardado = int(resultado["puesto"])
	_cerrar_entrada_nombre()
	match int(resultado["resultado"]):
		RankingHappyHourScript.Resultado.GUARDADO:
			_label_pedir_nombre.text = "¡Guardado! Puesto #%d de %d" % [_puesto_guardado, _ranking.entradas.size()]
			_label_pedir_nombre.label_settings.font_color = Color(1.0, 0.85, 0.2)
		RankingHappyHourScript.Resultado.FUERA_DE_TABLA:
			_label_pedir_nombre.text = "%d pts no entra en el top %d: no se guardó" % [puntaje, RankingHappyHourScript.MAXIMO_ENTRADAS]
			_label_pedir_nombre.label_settings.font_color = Color(1.0, 0.65, 0.3)
		_:
			_label_pedir_nombre.text = "No se pudo guardar el ranking (error al escribir el archivo)"
			_label_pedir_nombre.label_settings.font_color = Color(1.0, 0.4, 0.4)
	ultimo_resultado_ranking = int(resultado["resultado"])
	_label_pedir_nombre.show()
	_mostrar_tabla()

func _omitir_ranking() -> void:
	_cerrar_entrada_nombre()
	_label_pedir_nombre.text = "Partida sin guardar en el ranking"
	_label_pedir_nombre.show()

func _cerrar_entrada_nombre() -> void:
	_entrada_nombre.release_focus()
	_entrada_nombre.hide()
	_label_error_nombre.text = ""
	_label_controles_final.text = "R — jugar otra vez%s" % ("     M — menú principal" if ResourceLoader.exists(ESCENA_MENU) else "")

func _mostrar_tabla() -> void:
	var lineas: Array[String] = ["— RANKING HAPPY HOUR —"]
	var mejores := _ranking.top(PUESTOS_VISIBLES)
	if mejores.is_empty():
		lineas.append("(todavía no hay partidas)")
	for entrada in mejores:
		var puesto := _ranking.puesto_de(int(entrada["puntaje"]))
		var marca := "  ◀ TÚ" if _puesto_guardado > 0 and puesto == _puesto_guardado and int(entrada["puntaje"]) == puntaje else "      "
		lineas.append("%2d. %-12s %6d pts%s" % [puesto, entrada["nombre"], int(entrada["puntaje"]), marca])
	if _puesto_guardado > PUESTOS_VISIBLES:
		lineas.append("...")
		lineas.append("%2d. %-12s %6d pts  ◀ TÚ" % [_puesto_guardado, "(tú)", puntaje])
	_label_tabla.text = "\n".join(lineas)

func _cargar_record() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA_RECORD) != OK:
		return 0
	return int(cfg.get_value("happy_hour", "record", 0))

func _guardar_record(valor: int) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("happy_hour", "record", valor)
	cfg.save(RUTA_RECORD)

# --- HUD ---
func _crear_hud() -> void:
	_capa = CanvasLayer.new()
	_capa.layer = 100
	_capa.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_capa)

	_label_reloj = _crear_label(52, Color(1, 1, 1))
	_label_reloj.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_label_reloj.offset_left = -160
	_label_reloj.offset_right = 160
	_label_reloj.offset_top = 84
	_label_reloj.offset_bottom = 150
	_label_reloj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_label_puntaje = _crear_label(44, Color(1.0, 0.85, 0.2))
	_label_puntaje.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_label_puntaje.offset_left = -420
	_label_puntaje.offset_right = -16
	_label_puntaje.offset_top = 44
	_label_puntaje.offset_bottom = 104
	_label_puntaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_label_combo = _crear_label(28, Color(1.0, 0.45, 0.9))
	_label_combo.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_label_combo.offset_left = -420
	_label_combo.offset_right = -16
	_label_combo.offset_top = 104
	_label_combo.offset_bottom = 144
	_label_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_label_record = _crear_label(18, Color(0.85, 0.85, 0.85))
	_label_record.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_label_record.offset_left = -420
	_label_record.offset_right = -16
	_label_record.offset_top = 144
	_label_record.offset_bottom = 170
	_label_record.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var titulo := _crear_label(22, Color(1.0, 0.6, 0.2))
	titulo.text = "🍺 HAPPY HOUR"
	titulo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	titulo.offset_left = -160
	titulo.offset_right = 160
	titulo.offset_top = 146
	titulo.offset_bottom = 174
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_label_aviso = _crear_label(30, Color(0.4, 1.0, 1.0))
	_label_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_label_aviso.offset_left = -400
	_label_aviso.offset_right = 400
	_label_aviso.offset_top = 180
	_label_aviso.offset_bottom = 220
	_label_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_aviso.modulate.a = 0.0

	_panel_final = ColorRect.new()
	_panel_final.color = Color(0.05, 0.02, 0.1, 0.85)
	_panel_final.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel_final.hide()
	_capa.add_child(_panel_final)
	_label_final = _crear_label(28, Color(1, 1, 1), _panel_final)
	_label_final.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label_final.anchor_top = 0.04
	_label_final.anchor_bottom = 0.34
	_label_final.offset_top = 0
	_label_final.offset_bottom = 0
	_label_final.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_final.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	_caja_ranking = VBoxContainer.new()
	_caja_ranking.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_caja_ranking.anchor_left = 0.25
	_caja_ranking.anchor_right = 0.75
	_caja_ranking.anchor_top = 0.36
	_caja_ranking.anchor_bottom = 0.98
	_caja_ranking.offset_left = 0
	_caja_ranking.offset_right = 0
	_caja_ranking.offset_top = 0
	_caja_ranking.offset_bottom = 0
	_caja_ranking.add_theme_constant_override("separation", 6)
	_panel_final.add_child(_caja_ranking)
	_label_pedir_nombre = _crear_label(22, Color(1.0, 0.85, 0.2), _caja_ranking)
	_label_pedir_nombre.text = "Escribe tu nombre para el ranking:"
	_label_pedir_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_entrada_nombre = LineEdit.new()
	_entrada_nombre.placeholder_text = "Nombre (máx. %d)" % RankingHappyHourScript.LARGO_MAXIMO_NOMBRE
	_entrada_nombre.max_length = 24 # Deja pasar un poco más para poder avisar "muy largo".
	_entrada_nombre.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_entrada_nombre.add_theme_font_size_override("font_size", 22)
	_entrada_nombre.custom_minimum_size = Vector2(0, 40)
	_entrada_nombre.text_submitted.connect(_on_nombre_enviado)
	_caja_ranking.add_child(_entrada_nombre)
	_label_error_nombre = _crear_label(18, Color(1.0, 0.4, 0.4), _caja_ranking)
	_label_error_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_tabla = _crear_label(20, Color(0.9, 0.95, 1.0), _caja_ranking)
	_label_tabla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_tabla.label_settings.font = _fuente_monoespaciada()
	_label_controles_final = _crear_label(22, Color(1, 1, 1), _caja_ranking)
	_label_controles_final.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_actualizar_hud(0.0)

func _fuente_monoespaciada() -> Font:
	var fuente := SystemFont.new()
	fuente.font_names = PackedStringArray(["DejaVu Sans Mono", "Consolas", "Menlo", "Courier New", "monospace"])
	return fuente

func _crear_label(tamano: int, color: Color, padre: Node = null) -> Label:
	var label := Label.new()
	var ajustes := LabelSettings.new()
	ajustes.font_size = tamano
	ajustes.font_color = color
	ajustes.outline_size = maxi(4, floori(tamano / 6.0))
	ajustes.outline_color = Color(0, 0, 0)
	label.label_settings = ajustes
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(padre if padre != null else _capa).add_child(label)
	return label

func _actualizar_hud(delta: float) -> void:
	# El número sube rápido hasta el puntaje real: se siente "en vivo".
	_puntaje_mostrado = move_toward(_puntaje_mostrado, float(puntaje), maxf(delta * 600.0, 1.0) if delta > 0.0 else 1e9)
	_label_puntaje.text = "%d pts" % int(_puntaje_mostrado)
	var segundos := int(ceil(tiempo_restante))
	_label_reloj.text = "0:%02d" % segundos if segundos < 60 else "%d:%02d" % [floori(segundos / 60.0), segundos % 60]
	var urgente := tiempo_restante <= 10.0
	_label_reloj.label_settings.font_color = Color(1.0, 0.25, 0.25) if urgente else Color(1, 1, 1)
	if urgente and not terminado:
		var latido := 1.0 + 0.12 * absf(sin(tiempo_restante * PI * 2.0))
		_label_reloj.pivot_offset = _label_reloj.size / 2.0
		_label_reloj.scale = Vector2(latido, latido)
	var mult := multiplicador_combo()
	_label_combo.text = "COMBO x%.1f  (%d)" % [mult, racha] if mult > 1.0 else ("Racha: %d" % racha if racha > 0 else "")
	_label_record.text = "Récord: %d" % record

func _pulso(control: Control, escala: float) -> void:
	if control == null:
		return
	control.pivot_offset = control.size / 2.0
	# Los textos alineados a la derecha crecen hacia adentro de la pantalla.
	if control is Label and control.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		control.pivot_offset.x = control.size.x
	control.scale = Vector2(escala, escala)
	var tween := control.create_tween()
	tween.tween_property(control, "scale", Vector2.ONE, 0.18)

func _texto_flotante(posicion: Vector2, texto: String, color: Color) -> void:
	if _mundo == null or not is_inside_tree():
		return
	var label := Label.new()
	var ajustes := LabelSettings.new()
	ajustes.font_size = 26
	ajustes.font_color = color
	ajustes.outline_size = 5
	ajustes.outline_color = Color(0, 0, 0)
	label.label_settings = ajustes
	label.text = texto
	label.z_index = 50
	label.position = posicion + Vector2(-20, -40)
	# Puede llamarse desde un callback de física (muerte por bala): se agrega
	# diferido y la animación arranca hasta que la etiqueta ya está en el árbol.
	call_deferred("_animar_texto_flotante", label)

func _animar_texto_flotante(label: Label) -> void:
	if _mundo == null or not is_instance_valid(_mundo) or not _mundo.is_inside_tree():
		label.free()
		return
	_mundo.add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 50.0, 0.7)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.7)
	tween.tween_callback(label.queue_free)
