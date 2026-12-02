class_name JefeFinal
extends CharacterBody2D

signal muerte_real(id: int)
signal moneda_creada(moneda: Node)
signal jefe_derrotado(jefe: Node)

const CervezaParabolicaScript = preload("res://scripts/gameplay/cerveza_parabolica.gd")

@export var nombre_jefe: String = "CARLOS MARIO VAMPIRO"
@export var vida_maxima: int = 4400
@export var speed: float = 115.0
@export var dano_cerveza: int = 2
@export var cooldown_lanzamiento: float = 1.0
@export var tiempo_caida_cerveza: float = 2.0
@export var radio_impacto_cerveza: float = 28.0
@export var indice_barra_hud: int = 0

var vida: int = 4400
var player: Node2D = null
var derrotado: bool = false
var _cooldown_restante: float = 1.0
var _atacando: bool = false
var _barra_hud: ProgressBar

var moneda_escena: PackedScene = preload("res://moneda_xp.tscn")

func _ready() -> void:
	vida = vida_maxima
	_cooldown_restante = 1.0
	add_to_group("enemigo")
	add_to_group("jefe")
	player = get_tree().get_first_node_in_group("jugador") as Node2D
	_crear_barra_vida_hud()

	var sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite != null:
		sprite.animation_finished.connect(_on_animacion_terminada)
		if sprite.sprite_frames != null and sprite.sprite_frames.has_animation("default"):
			sprite.play("default")

func _exit_tree() -> void:
	if is_instance_valid(_barra_hud) and is_instance_valid(_barra_hud.get_parent()):
		_barra_hud.get_parent().queue_free()

func _physics_process(delta: float) -> void:
	if derrotado:
		return

	if not is_instance_valid(player) or player.derrotado:
		velocity = Vector2.ZERO
		return

	_cooldown_restante -= delta
	if _cooldown_restante <= 0.0:
		_cooldown_restante = cooldown_lanzamiento
		_lanzar_cerveza_cadejo()

	var vector_hacia_jugador := player.global_position - global_position
	var distancia := vector_hacia_jugador.length()
	var direccion := Vector2.ZERO

	if distancia > 340.0:
		direccion = vector_hacia_jugador.normalized()
	elif distancia < 210.0:
		direccion = -vector_hacia_jugador.normalized()
	else:
		direccion = Vector2(-vector_hacia_jugador.y, vector_hacia_jugador.x).normalized() * 0.55

	velocity = direccion * speed
	move_and_slide()
	global_position.y = clampf(global_position.y, 330.0, 735.0)

	var sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite != null:
		sprite.flip_h = vector_hacia_jugador.x < 0.0
		if not _atacando and sprite.sprite_frames != null and sprite.sprite_frames.has_animation("default"):
			if sprite.animation != "default" or not sprite.is_playing():
				sprite.play("default")

func _lanzar_cerveza_cadejo() -> void:
	if not is_instance_valid(player):
		return

	var sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation("atacar"):
		_atacando = true
		sprite.play("atacar")

	var objetivo := player.global_position + Vector2(randf_range(-18.0, 18.0), randf_range(-14.0, 14.0))
	objetivo.y = clampf(objetivo.y, 310.0, 740.0)

	var cerveza := CervezaParabolicaScript.new()
	cerveza.configurar(
		global_position + Vector2(0.0, -32.0),
		objetivo,
		tiempo_caida_cerveza,
		radio_impacto_cerveza,
		dano_cerveza
	)
	if get_tree().current_scene != null:
		get_tree().current_scene.add_child(cerveza)
	elif get_parent() != null:
		get_parent().add_child(cerveza)

func _on_animacion_terminada() -> void:
	var sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite != null and sprite.animation == "atacar":
		_atacando = false
		if sprite.sprite_frames != null and sprite.sprite_frames.has_animation("default"):
			sprite.play("default")

func recibir_dano(cantidad: int, _empujo: Vector2 = Vector2.ZERO) -> void:
	if derrotado or cantidad <= 0:
		return
	vida = maxi(0, vida - cantidad)
	if is_instance_valid(_barra_hud):
		_barra_hud.value = vida

	var sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite != null:
		sprite.modulate = Color(1.4, 0.25, 0.25)
		var tween := create_tween()
		tween.tween_property(sprite, "modulate", Color(1, 1, 1), 0.16)

	if vida <= 0:
		derrotado = true
		muerte_real.emit(get_instance_id())
		var nueva_moneda = moneda_escena.instantiate()
		nueva_moneda.global_position = global_position
		moneda_creada.emit(nueva_moneda)
		if get_tree().current_scene != null:
			get_tree().current_scene.call_deferred("add_child", nueva_moneda)
		jefe_derrotado.emit(self)
		queue_free()

func _crear_barra_vida_hud() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var hud := get_tree().current_scene.get_node_or_null("HUD")
	if hud == null:
		return

	var contenedor := VBoxContainer.new()
	contenedor.name = "BarraJefe_%d" % get_instance_id()
	contenedor.anchor_left = 0.22
	contenedor.anchor_right = 0.78
	contenedor.anchor_top = 0.08
	contenedor.anchor_bottom = 0.15
	contenedor.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var lbl := Label.new()
	lbl.text = "%s (%d HP)" % [nombre_jefe, vida_maxima]
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color("#fef08a"))
	lbl.add_theme_color_override("font_outline_color", Color("#1a0303"))
	lbl.add_theme_constant_override("outline_size", 5)
	contenedor.add_child(lbl)

	_barra_hud = ProgressBar.new()
	_barra_hud.max_value = vida_maxima
	_barra_hud.value = vida
	_barra_hud.show_percentage = false
	_barra_hud.custom_minimum_size = Vector2(360, 20)

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.03, 0.03, 0.9)
	bg.set_border_width_all(2)
	bg.border_color = Color("#f59e0b")
	bg.set_corner_radius_all(6)

	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#dc2626")
	fill.set_corner_radius_all(4)

	_barra_hud.add_theme_stylebox_override("background", bg)
	_barra_hud.add_theme_stylebox_override("fill", fill)
	contenedor.add_child(_barra_hud)

	hud.add_child(contenedor)
