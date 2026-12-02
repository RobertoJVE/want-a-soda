extends ColorRect

# Panel F3 de árboles en modo lectura: abrirlo pausa la partida y muestra el árbol de
# misiones, el progreso por rama (postorden) y la última decisión real del bolito más
# cercano. No crea ni destruye enemigos y no toca oleadas, Taser ni escopeta, así que
# nunca altera la partida (ni a los jefes del minuto 5).

const BOTONES_DEMO_OCULTOS := ["Baja", "Recoger", "Lejos", "Retirar", "Atacar", "Esperar"]
const AVISO_PAUSA := "Cierra F3 para reanudar"
const TEXTO_CONTROLES_F3 := "PAUSA — F3 cerrar árboles | R reiniciar"

var misiones: Node
var _pausa_previa := false
var _aviso := ""
var _texto_controles_previo := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	misiones = get_parent().get_parent().get_node("MissionController")
	misiones.vista_cambio.connect(_actualizar)
	# Los textos viven en hud.tscn; se ajustan por código para no editar esa escena.
	$Scroll/VBox/Titulo.text = "ÁRBOLES · F3 · PAUSA · rueda ↓"
	$Cerrar.text = "Cerrar (F3)"
	for nombre in BOTONES_DEMO_OCULTOS:
		get_node("Scroll/VBox/" + nombre).hide()
	# "Intentar misión bloqueada" se conserva: no altera la partida y muestra BLOCKED en vivo.
	$Scroll/VBox/Bloqueada.pressed.connect(_intentar_bloqueada)
	$Cerrar.pressed.connect(_cerrar)
	hide()
	_actualizar(misiones.obtener_vista())

# _input corre antes que el _unhandled_input de CheckpointController, así que P nunca
# le llega mientras F3 está abierto: no puede reanudar ni pausar a medias.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P:
		get_viewport().set_input_as_handled()
		_aviso = AVISO_PAUSA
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
	# Al morir, el menú de muerte esconde PanelDerrota; F3 tampoco abre debajo del Game Over.
	var menu_muerte = get_tree().get_first_node_in_group("menu_muerte")
	if menu_muerte != null and menu_muerte.visible:
		return
	_pausa_previa = get_tree().paused
	get_tree().paused = true
	_aviso = ""
	# La línea inferior del HUD la escribe CheckpointController; F3 pausa sin pasar por él,
	# así que el panel guarda ese texto, avisa la pausa y lo devuelve al cerrar.
	var controles := _texto_controles()
	if controles != null:
		_texto_controles_previo = controles.text
		controles.text = TEXTO_CONTROLES_F3
	show()
	$Scroll.scroll_vertical = 0
	_actualizar(misiones.obtener_vista())

# Lo llaman también CheckpointController (al perder) y el jugador (al subir de nivel).
func _cerrar() -> void:
	if not visible:
		return
	hide()
	_aviso = ""
	get_tree().paused = _pausa_previa
	var controles := _texto_controles()
	if controles != null and controles.text == TEXTO_CONTROLES_F3:
		controles.text = _texto_controles_previo

func _texto_controles() -> Label:
	return get_parent().get_node_or_null("TextoControles") as Label

func _intentar_bloqueada() -> void:
	misiones.intentar_completar("derrotar_5_bolitos")

# Última decisión real del bolito más cercano a Amado, tal como la tomó su árbol de
# decisión (ruta de preguntas con SI/NO y acción). Solo lee; no modifica al enemigo.
func _decision_enemigo_cercano() -> String:
	var mundo = get_tree().current_scene
	var jugador = mundo.get_node_or_null("Jugador(Amado Neftali)") if mundo != null else null
	if jugador == null:
		return "Sin jugador"
	var cercano: Node2D = null
	var mejor := INF
	for enemigo in get_tree().get_nodes_in_group("enemigo"):
		if not is_instance_valid(enemigo) or enemigo.is_queued_for_deletion() or enemigo.ultima_decision.is_empty():
			continue
		var distancia: float = enemigo.global_position.distance_to(jugador.global_position)
		if distancia < mejor:
			mejor = distancia
			cercano = enemigo
	if cercano == null:
		return "Sin bolitos cerca: acércate a uno y abre F3"
	var resultado: Dictionary = cercano.ultima_decision
	var ruta: Array[String] = []
	var ids: Array = resultado.get("path_ids", [])
	var respuestas: Array = resultado.get("answers", [])
	for i in range(mini(ids.size(), respuestas.size())):
		ruta.append("%s:%s" % [ids[i], "SI" if respuestas[i] else "NO"])
	return "%s → %s (a %d px)" % [" > ".join(ruta), str(resultado.get("action_id", "?")).to_upper(), int(mejor)]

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
	var texto := "Bajas %d · monedas %d · mejoras %d\n%s" % [vista["progreso"]["bajas"], vista["progreso"]["centavos"], vista["progreso"]["mejoras"], vista["mensaje"]]
	if visible:
		texto += "\nÁrbol de decisión (bolito más cercano): " + _decision_enemigo_cercano()
	if not _aviso.is_empty():
		texto += "\n⏸ " + _aviso
	$Scroll/VBox/Estado.text = texto
