extends CanvasLayer

const ESCENA_MENU_PRINCIPAL := "res://menu_principal.tscn"

var _raiz: Control
var _fondo_rojo: ColorRect
var _mat_rojo: ShaderMaterial
var _lbl_game_over: Label
var _boton_salir: Button
var _lbl_reiniciar: Label
var _capa_pixel: ColorRect
var _mat_pixel: ShaderMaterial
var _fuente_retro: SystemFont

var _ya_mostrado: bool = false
var _jugador: Node = null

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("menu_muerte")
	visible = false

	_crear_fuente_retro()
	_construir_interfaz()
	_crear_transicion_pixelada()
	_vincular_jugador()

func _process(_delta: float) -> void:
	if _ya_mostrado:
		return

	if not is_instance_valid(_jugador):
		_vincular_jugador()
		return

	for prop in ["vida", "vida_actual", "salud", "hp"]:
		var valor = _jugador.get(prop)
		if (valor is int or valor is float) and valor <= 0:
			mostrar_game_over()
			return

func _vincular_jugador() -> void:
	var grupo: Array[Node] = get_tree().get_nodes_in_group("jugador")
	if grupo.size() > 0:
		_jugador = grupo[0]
	elif get_parent():
		_jugador = get_parent().find_child("*Jugador*", true, false)

	if is_instance_valid(_jugador):
		for senal in ["murio", "died", "jugador_murio", "sin_vida"]:
			if _jugador.has_signal(senal) and not _jugador.is_connected(senal, mostrar_game_over):
				_jugador.connect(senal, mostrar_game_over)

func _crear_fuente_retro() -> void:
	_fuente_retro = SystemFont.new()
	_fuente_retro.font_names = PackedStringArray([
		"Palatino Linotype",
		"Book Antiqua",
		"Georgia",
		"Times New Roman"
	])
	_fuente_retro.font_weight = 700
	_fuente_retro.antialiasing = TextServer.FONT_ANTIALIASING_NONE

func _construir_interfaz() -> void:
	_raiz = Control.new()
	_raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_raiz)

	var shader_rojo := Shader.new()
	shader_rojo.code = """
shader_type canvas_item;

uniform float intensidad : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	float foco = 1.0 - smoothstep(0.10, 0.78, distance(uv, vec2(0.5, 0.30)));
	float vineta = smoothstep(0.35, 0.95, distance(uv, vec2(0.5, 0.5)));

	vec3 rojo_base = vec3(0.42, 0.02, 0.04);
	vec3 rojo_brillo = vec3(0.75, 0.06, 0.08);
	vec3 color = mix(rojo_base, rojo_brillo, foco * 0.65);
	color = mix(color, vec3(0.10, 0.0, 0.01), vineta * 0.55);

	float alfa = clamp((0.52 + foco * 0.14 + vineta * 0.16) * intensidad, 0.0, 0.85);
	COLOR = vec4(color, alfa);
}
"""
	_mat_rojo = ShaderMaterial.new()
	_mat_rojo.shader = shader_rojo
	_mat_rojo.set_shader_parameter("intensidad", 0.0)

	_fondo_rojo = ColorRect.new()
	_fondo_rojo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fondo_rojo.material = _mat_rojo
	_raiz.add_child(_fondo_rojo)

	_lbl_game_over = Label.new()
	_lbl_game_over.text = "GAME OVER"
	_lbl_game_over.anchor_left = 0.0
	_lbl_game_over.anchor_right = 1.0
	_lbl_game_over.anchor_top = 0.24
	_lbl_game_over.anchor_bottom = 0.42
	_lbl_game_over.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_game_over.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_game_over.modulate.a = 0.0

	_lbl_game_over.add_theme_font_override("font", _fuente_retro)
	_lbl_game_over.add_theme_font_size_override("font_size", 68)
	_lbl_game_over.add_theme_color_override("font_color", Color("#f59e0b"))
	_lbl_game_over.add_theme_color_override("font_outline_color", Color("#2b0505"))
	_lbl_game_over.add_theme_constant_override("outline_size", 12)
	_lbl_game_over.add_theme_color_override("font_shadow_color", Color(0.05, 0.0, 0.0, 0.95))
	_lbl_game_over.add_theme_constant_override("shadow_offset_x", 4)
	_lbl_game_over.add_theme_constant_override("shadow_offset_y", 5)

	_lbl_game_over.resized.connect(_ajustar_pivote_titulo)
	_raiz.add_child(_lbl_game_over)

	var caja_boton := CenterContainer.new()
	caja_boton.anchor_left = 0.0
	caja_boton.anchor_right = 1.0
	caja_boton.anchor_top = 0.56
	caja_boton.anchor_bottom = 0.72
	_raiz.add_child(caja_boton)

	_boton_salir = Button.new()
	_boton_salir.text = "SALIR"
	_boton_salir.custom_minimum_size = Vector2(265, 56)
	_boton_salir.modulate.a = 0.0
	_boton_salir.disabled = true

	_boton_salir.add_theme_font_override("font", _fuente_retro)
	_boton_salir.add_theme_font_size_override("font_size", 26)
	_boton_salir.add_theme_color_override("font_color", Color("#ffffff"))
	_boton_salir.add_theme_color_override("font_hover_color", Color("#fef08a"))
	_boton_salir.add_theme_color_override("font_focus_color", Color("#fef08a"))
	_boton_salir.add_theme_color_override("font_outline_color", Color("#1a0303"))
	_boton_salir.add_theme_constant_override("outline_size", 6)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#b91c1c")
	normal.set_border_width_all(3)
	normal.border_width_bottom = 6
	normal.border_color = Color("#f59e0b")
	normal.set_corner_radius_all(8)
	normal.shadow_color = Color(0, 0, 0, 0.8)
	normal.shadow_size = 6
	normal.shadow_offset = Vector2(0, 4)

	var activo: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	activo.bg_color = Color("#dc2626")
	activo.border_color = Color("#fef08a")

	_boton_salir.add_theme_stylebox_override("normal", normal)
	_boton_salir.add_theme_stylebox_override("hover", activo)
	_boton_salir.add_theme_stylebox_override("focus", activo)
	_boton_salir.add_theme_stylebox_override("pressed", normal)

	_boton_salir.mouse_entered.connect(_boton_salir.grab_focus)
	_boton_salir.focus_entered.connect(_on_boton_focus)
	_boton_salir.focus_exited.connect(_on_boton_unfocus)
	_boton_salir.pressed.connect(_on_salir_pressed)
	caja_boton.add_child(_boton_salir)

	# Aviso de R (lo atiende CheckpointController). Va después de _fondo_rojo en _raiz,
	# así se dibuja encima de la capa roja; usa la misma fuente y colores que SALIR.
	_lbl_reiniciar = Label.new()
	_lbl_reiniciar.text = "R  REINICIAR"
	_lbl_reiniciar.anchor_left = 0.0
	_lbl_reiniciar.anchor_right = 1.0
	_lbl_reiniciar.anchor_top = 0.72
	_lbl_reiniciar.anchor_bottom = 0.80
	_lbl_reiniciar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_reiniciar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_reiniciar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_reiniciar.modulate.a = 0.0
	_lbl_reiniciar.add_theme_font_override("font", _fuente_retro)
	_lbl_reiniciar.add_theme_font_size_override("font_size", 26)
	_lbl_reiniciar.add_theme_color_override("font_color", Color("#fef08a"))
	_lbl_reiniciar.add_theme_color_override("font_outline_color", Color("#1a0303"))
	_lbl_reiniciar.add_theme_constant_override("outline_size", 6)
	_raiz.add_child(_lbl_reiniciar)

func _ajustar_pivote_titulo() -> void:
	_lbl_game_over.pivot_offset = _lbl_game_over.size * 0.5

func _on_boton_focus() -> void:
	_boton_salir.text = "▶  SALIR  ◀"

func _on_boton_unfocus() -> void:
	_boton_salir.text = "SALIR"

func _crear_transicion_pixelada() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float pixel_size : hint_range(1.0, 128.0) = 1.0;

void fragment() {
	if (pixel_size <= 1.05) {
		COLOR = texture(screen_texture, SCREEN_UV);
	} else {
		vec2 screen_res = 1.0 / SCREEN_PIXEL_SIZE;
		vec2 grid = max(floor(screen_res / pixel_size), vec2(1.0));
		vec2 snapped_uv = (floor(SCREEN_UV * grid) + 0.5) / grid;
		COLOR = texture(screen_texture, snapped_uv);
	}
}
"""
	_mat_pixel = ShaderMaterial.new()
	_mat_pixel.shader = shader
	_mat_pixel.set_shader_parameter("pixel_size", 1.0)

	_capa_pixel = ColorRect.new()
	_capa_pixel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_capa_pixel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa_pixel.material = _mat_pixel
	_capa_pixel.visible = false
	_raiz.add_child(_capa_pixel)

func _ocultar_ui_derrota_anterior() -> void:
	# Se llama también diferido: si en ese frame se reinició la escena, ya no hay árbol.
	if not is_inside_tree():
		return
	var escena: Node = get_tree().current_scene
	if escena == null:
		return

	var pila: Array[Node] = [escena]
	while pila.size() > 0:
		var nodo: Node = pila.pop_back()
		if nodo == self or is_ancestor_of(nodo):
			continue

		for hijo in nodo.get_children():
			pila.append(hijo)

		if not (nodo is CanvasItem):
			continue

		var nombre_bajo: String = nodo.name.to_lower()
		if "derrota" in nombre_bajo:
			nodo.visible = false
			continue

		var texto = nodo.get("text")
		if texto is String:
			var t: String = String(texto).to_lower()
			if "derrotado" in t or "vigilante" in t or t.strip_edges() == "reintentar":
				nodo.visible = false
				var padre: Node = nodo.get_parent()
				if padre is CanvasItem and padre.name != "HUD" and padre != escena:
					padre.visible = false

func mostrar_game_over() -> void:
	if _ya_mostrado:
		return
	_ya_mostrado = true

	_ocultar_ui_derrota_anterior()
	call_deferred("_ocultar_ui_derrota_anterior")

	visible = true
	get_tree().paused = true

	_lbl_game_over.pivot_offset = _lbl_game_over.size * 0.5
	_lbl_game_over.scale = Vector2(1.18, 1.18)

	var tween := create_tween()
	tween.set_parallel(true)

	tween.tween_method(_actualizar_rojo, 0.0, 1.0, 0.90).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_lbl_game_over, "modulate:a", 1.0, 0.75).set_delay(0.15)
	tween.tween_property(_lbl_game_over, "scale", Vector2.ONE, 0.75).set_delay(0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_boton_salir, "modulate:a", 1.0, 0.55).set_delay(0.45)
	tween.tween_property(_lbl_reiniciar, "modulate:a", 1.0, 0.55).set_delay(0.45)

	tween.chain().tween_callback(_activar_boton_salir)

func _actualizar_rojo(val: float) -> void:
	_mat_rojo.set_shader_parameter("intensidad", val)

func _activar_boton_salir() -> void:
	_boton_salir.disabled = false
	_boton_salir.grab_focus()

func _on_salir_pressed() -> void:
	_boton_salir.disabled = true
	_capa_pixel.visible = true

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_IN)
	tween.tween_method(_actualizar_pixel, 1.0, 64.0, 0.38)
	tween.tween_callback(_volver_al_menu)

func _actualizar_pixel(val: float) -> void:
	_mat_pixel.set_shader_parameter("pixel_size", val)

func _volver_al_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(ESCENA_MENU_PRINCIPAL)
