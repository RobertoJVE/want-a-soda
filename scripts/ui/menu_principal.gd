extends Control

const ESCENA_JUEGO := "res://mundo.tscn"
const ESCENA_HAPPY_HOUR := "res://happy_hour.tscn"

@onready var fondo: Control = $Fondo
@onready var centro: CenterContainer = $Centro
@onready var titulo: Label = $Centro/Contenedor/Titulo
@onready var subtitulo: Label = $Centro/Contenedor/Subtitulo
@onready var boton_jugar: Button = $Centro/Contenedor/BotonJugar
@onready var boton_salir: Button = $Centro/Contenedor/BotonSalir

var _capa_pixel: ColorRect
var _material_pixel: ShaderMaterial
var _logo_box: VBoxContainer
var _fuente_retro: SystemFont
var boton_happy_hour: Button

func _ready() -> void:
	get_tree().paused = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_crear_fuente_retro()
	_configurar_fondo()
	_armar_logo_vampire()
	_armar_botones_arcade()
	_crear_transicion_pixelada()

	boton_jugar.pressed.connect(_on_jugar_pressed)
	boton_happy_hour.pressed.connect(_on_happy_hour_pressed)
	boton_salir.pressed.connect(_on_salir_pressed)
	for boton in [boton_jugar, boton_happy_hour, boton_salir]:
		boton.mouse_entered.connect(boton.grab_focus)
		boton.focus_entered.connect(_actualizar_flechas)

	boton_jugar.grab_focus()
	_actualizar_flechas()
	_animar_entrada_pixelada()
	_animar_flotacion_logo()

func _crear_fuente_retro() -> void:
	# Tipografía serif clásica con bordes nítidos estilo pixel-gótico
	_fuente_retro = SystemFont.new()
	_fuente_retro.font_names = PackedStringArray([
		"Palatino Linotype",
		"Book Antiqua",
		"Georgia",
		"Times New Roman"
	])
	_fuente_retro.font_weight = 700
	_fuente_retro.antialiasing = TextServer.FONT_ANTIALIASING_NONE

func _configurar_fondo() -> void:
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if fondo is TextureRect:
		fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED

func _armar_logo_vampire() -> void:
	# Posicionado sobre la luna roja sin cajas ni cintas extra
	_logo_box = VBoxContainer.new()
	_logo_box.anchor_left = 0.28
	_logo_box.anchor_right = 0.80
	_logo_box.anchor_top = 0.05
	_logo_box.anchor_bottom = 0.36
	_logo_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_logo_box.add_theme_constant_override("separation", -4)
	add_child(_logo_box)

	# Línea 1: WANT A SODA?
	titulo.reparent(_logo_box)
	titulo.text = "WANT A SODA?"
	_aplicar_estilo_titulo(titulo, 56, 12)

	# Línea 2: AMADO Y PELIGROSO (mismo diseño apilado debajo)
	subtitulo.reparent(_logo_box)
	subtitulo.text = "AMADO Y PELIGROSO"
	_aplicar_estilo_titulo(subtitulo, 32, 9)

func _aplicar_estilo_titulo(etiqueta: Label, tamano: int, grosor_borde: int) -> void:
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.add_theme_font_override("font", _fuente_retro)
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", Color("#f59e0b"))
	etiqueta.add_theme_color_override("font_outline_color", Color("#2b0505"))
	etiqueta.add_theme_constant_override("outline_size", grosor_borde)
	etiqueta.add_theme_color_override("font_shadow_color", Color(0.05, 0.0, 0.0, 0.95))
	etiqueta.add_theme_constant_override("shadow_offset_x", 4)
	etiqueta.add_theme_constant_override("shadow_offset_y", 5)

func _armar_botones_arcade() -> void:
	var botones_box := VBoxContainer.new()
	botones_box.anchor_left = 0.69
	botones_box.anchor_right = 0.96
	botones_box.anchor_top = 0.62
	botones_box.anchor_bottom = 0.93
	botones_box.alignment = BoxContainer.ALIGNMENT_CENTER
	botones_box.add_theme_constant_override("separation", 14)
	add_child(botones_box)

	boton_jugar.reparent(botones_box)
	# Modo Happy Hour (1 minuto, más intenso): botón creado aquí para no tocar la escena.
	boton_happy_hour = Button.new()
	boton_happy_hour.name = "BotonHappyHour"
	botones_box.add_child(boton_happy_hour)
	boton_salir.reparent(botones_box)
	centro.visible = false

	_estilizar_boton(boton_jugar, Color("#991b1b"), Color("#dc2626"), Color("#f59e0b"), 56, 25)
	_estilizar_boton(boton_happy_hour, Color("#7c2d12"), Color("#ea580c"), Color("#fbbf24"), 52, 22)
	_estilizar_boton(boton_salir, Color("#0f172a"), Color("#1e293b"), Color("#ca8a04"), 48, 21)

func _estilizar_boton(boton: Button, bg_normal: Color, bg_activo: Color, borde: Color, alto: int, tam_fuente: int) -> void:
	boton.custom_minimum_size = Vector2(265, alto)
	boton.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	boton.add_theme_font_override("font", _fuente_retro)
	boton.add_theme_font_size_override("font_size", tam_fuente)
	boton.add_theme_color_override("font_color", Color("#ffffff"))
	boton.add_theme_color_override("font_hover_color", Color("#fef08a"))
	boton.add_theme_color_override("font_focus_color", Color("#fef08a"))
	boton.add_theme_color_override("font_outline_color", Color("#1a0303"))
	boton.add_theme_constant_override("outline_size", 6)

	var normal := StyleBoxFlat.new()
	normal.bg_color = bg_normal
	normal.set_border_width_all(3)
	normal.border_width_bottom = 6
	normal.border_color = borde
	normal.set_corner_radius_all(6)
	normal.shadow_color = Color(0, 0, 0, 0.75)
	normal.shadow_size = 6
	normal.shadow_offset = Vector2(0, 4)

	var activo := normal.duplicate()
	activo.bg_color = bg_activo
	activo.border_color = Color("#fef08a")

	boton.add_theme_stylebox_override("normal", normal)
	boton.add_theme_stylebox_override("hover", activo)
	boton.add_theme_stylebox_override("focus", activo)
	boton.add_theme_stylebox_override("pressed", normal)

func _crear_transicion_pixelada() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float pixel_size : hint_range(1.0, 128.0) = 72.0;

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
	_material_pixel = ShaderMaterial.new()
	_material_pixel.shader = shader
	_material_pixel.set_shader_parameter("pixel_size", 72.0)

	_capa_pixel = ColorRect.new()
	_capa_pixel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_capa_pixel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa_pixel.material = _material_pixel
	add_child(_capa_pixel)

func _animar_entrada_pixelada() -> void:
	_capa_pixel.visible = true
	_material_pixel.set_shader_parameter("pixel_size", 72.0)

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_EXPO)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_method(
		func(val: float): _material_pixel.set_shader_parameter("pixel_size", val),
		72.0,
		1.0,
		1.15
	)
	tween.tween_callback(func(): _capa_pixel.visible = false)

func _animar_flotacion_logo() -> void:
	var base_y := _logo_box.position.y
	var tween := create_tween().set_loops()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_logo_box, "position:y", base_y - 5.0, 1.4)
	tween.tween_property(_logo_box, "position:y", base_y + 3.0, 1.4)

func _actualizar_flechas() -> void:
	boton_jugar.text = "▶  JUGAR  ◀" if boton_jugar.has_focus() else "JUGAR"
	boton_happy_hour.text = "▶  HAPPY HOUR  ◀" if boton_happy_hour.has_focus() else "HAPPY HOUR"
	boton_salir.text = "▶  SALIR  ◀" if boton_salir.has_focus() else "SALIR"

func _on_jugar_pressed() -> void:
	_iniciar_escena(ESCENA_JUEGO)

func _on_happy_hour_pressed() -> void:
	_iniciar_escena(ESCENA_HAPPY_HOUR)

func _iniciar_escena(ruta_escena: String) -> void:
	boton_jugar.disabled = true
	boton_happy_hour.disabled = true
	boton_salir.disabled = true
	_capa_pixel.visible = true

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_IN)
	tween.tween_method(
		func(val: float): _material_pixel.set_shader_parameter("pixel_size", val),
		1.0,
		64.0,
		0.35
	)
	tween.tween_callback(func(): get_tree().change_scene_to_file(ruta_escena))

func _on_salir_pressed() -> void:
	get_tree().quit()
