class_name JefeFinal
extends CharacterBody2D

## Jefe final (plan B). Se arma desde código reutilizando el sprite de un enemigo
## existente, más grande y teñido, así no hacen falta escenas ni arte nuevos.
## Comportamiento:
## - Persigue a Amado y le pega al contacto.
## - Cada cierto tiempo se detiene, parpadea (aviso) y embiste en línea recta.
## - Al bajar del 50 % de vida entra en fase 2: más rápido, embiste más seguido
##   y llama refuerzos una sola vez.
## Está en los grupos "enemigo" (las armas lo atacan) y "jefe".

signal muerte_real(id: int)
signal moneda_creada(moneda: Node)
signal vida_cambiada(jefe: Node, vida: int, vida_maxima: int)
signal fase_cambiada(jefe: Node, fase: int)

enum Estado { PERSEGUIR, AVISO, EMBESTIDA, RECUPERAR }

const CONTACTO := 70.0
const COOLDOWN_GOLPE := 0.8
const DURACION_AVISO := 0.8
const DURACION_EMBESTIDA := 0.55
const DURACION_RECUPERAR := 0.5
const CALLE_Y_MIN := 300.0
const CALLE_Y_MAX := 735.0
const MONEDAS_AL_MORIR := 8

var nombre := "Jefe"
var vida_maxima := 1500
var vida := 1500
var dano_contacto := 8
var dano_embestida := 15
var velocidad := 95.0
var velocidad_embestida := 520.0
var cada_cuanto_embiste := 4.0
var resistencia_empuje := 0.85 # 1.0 = no se mueve con los golpes
var escena_sprite := "res://enemigo(gordo_bolito).tscn"
var escala := 2.4
var tinte := Color(1.0, 0.55, 0.55)
var escena_refuerzo := "res://enemigo(gordo_bolito).tscn"
var refuerzos_fase_2 := 3

var fase := 1
var estado := Estado.PERSEGUIR
var derrotado := false
var player: Node2D = null

var _t_estado := 0.0
var _t_proxima_embestida := 0.0
var _t_golpe := 0.0
var _direccion_embestida := Vector2.RIGHT
var _empuje := Vector2.ZERO
var _sprite: AnimatedSprite2D
var _moneda_escena: PackedScene

func configurar(datos: Dictionary) -> JefeFinal:
	for clave in datos:
		if clave in self:
			set(clave, datos[clave])
	vida = vida_maxima
	return self

func _ready() -> void:
	add_to_group("enemigo")
	add_to_group("jefe")
	collision_layer = 4
	collision_mask = 5
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_armar_cuerpo()
	if ResourceLoader.exists("res://moneda_xp.tscn"):
		_moneda_escena = load("res://moneda_xp.tscn")
	player = get_tree().get_first_node_in_group("jugador") as Node2D
	_t_proxima_embestida = cada_cuanto_embiste * 0.6

## Copia el sprite y la colisión del enemigo base y los agranda.
func _armar_cuerpo() -> void:
	if not ResourceLoader.exists(escena_sprite):
		return
	var plantilla: Node = load(escena_sprite).instantiate()
	var spr := plantilla.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	var col := plantilla.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var escala_base: Vector2 = plantilla.scale if plantilla is Node2D else Vector2.ONE
	if spr != null:
		_sprite = spr.duplicate() as AnimatedSprite2D
		_sprite.scale *= escala_base * escala
		_sprite.position *= escala_base * escala
		_sprite.modulate = tinte
		add_child(_sprite)
		_sprite.play("default" if _sprite.sprite_frames.has_animation("default") else _sprite.animation)
	if col != null:
		var c := col.duplicate() as CollisionShape2D
		c.scale *= escala_base * escala
		c.position *= escala_base * escala
		add_child(c)
	plantilla.free()

func _physics_process(delta: float) -> void:
	if derrotado:
		return
	if not is_instance_valid(player) or ("derrotado" in player and player.derrotado):
		velocity = Vector2.ZERO
		return
	_t_estado += delta
	_t_golpe = maxf(0.0, _t_golpe - delta)
	_t_proxima_embestida -= delta
	_empuje = _empuje.move_toward(Vector2.ZERO, 900.0 * delta)
	var hacia_jugador := global_position.direction_to(player.global_position)

	match estado:
		Estado.PERSEGUIR:
			velocity = hacia_jugador * velocidad * (1.3 if fase == 2 else 1.0) + _empuje
			if _t_proxima_embestida <= 0.0:
				_cambiar_estado(Estado.AVISO)
		Estado.AVISO:
			# Telegrafía: se detiene y parpadea antes de embestir.
			velocity = _empuje
			_direccion_embestida = hacia_jugador
			if _sprite != null:
				_sprite.modulate = Color(1, 1, 1) if int(_t_estado * 12.0) % 2 == 0 else Color(1.0, 0.15, 0.15)
			if _t_estado >= DURACION_AVISO * (0.7 if fase == 2 else 1.0):
				if _sprite != null:
					_sprite.modulate = tinte
				_cambiar_estado(Estado.EMBESTIDA)
		Estado.EMBESTIDA:
			velocity = _direccion_embestida * velocidad_embestida
			if _t_estado >= DURACION_EMBESTIDA:
				_cambiar_estado(Estado.RECUPERAR)
		Estado.RECUPERAR:
			velocity = _empuje
			if _t_estado >= DURACION_RECUPERAR:
				_t_proxima_embestida = cada_cuanto_embiste * (0.6 if fase == 2 else 1.0)
				_cambiar_estado(Estado.PERSEGUIR)

	move_and_slide()
	global_position.y = clampf(global_position.y, CALLE_Y_MIN, CALLE_Y_MAX)
	if _sprite != null and absf(velocity.x) > 1.0:
		_sprite.flip_h = velocity.x < 0.0

	if global_position.distance_to(player.global_position) <= CONTACTO * escala / 2.4 and _t_golpe <= 0.0:
		var dano := dano_embestida if estado == Estado.EMBESTIDA else dano_contacto
		if player.has_method("recibir_dano_contacto"):
			player.recibir_dano_contacto(dano)
		elif player.has_method("recibir_dano"):
			player.recibir_dano(dano)
		_t_golpe = COOLDOWN_GOLPE

func _cambiar_estado(nuevo: Estado) -> void:
	estado = nuevo
	_t_estado = 0.0

## Las armas del jugador llaman recibir_dano(cantidad, empuje). El jefe resiste el empuje.
func recibir_dano(cantidad: int, empuje: Vector2 = Vector2.ZERO) -> void:
	if derrotado or cantidad <= 0:
		return
	vida = maxi(0, vida - cantidad)
	_empuje += empuje * (1.0 - resistencia_empuje)
	if _sprite != null and estado != Estado.AVISO:
		_sprite.modulate = Color(1, 1, 1)
		var tween := create_tween()
		tween.tween_property(_sprite, "modulate", tinte, 0.15)
	vida_cambiada.emit(self, vida, vida_maxima)
	if fase == 1 and vida * 2 <= vida_maxima:
		_entrar_fase_2()
	if vida <= 0:
		_morir()

func _entrar_fase_2() -> void:
	fase = 2
	fase_cambiada.emit(self, fase)
	_llamar_refuerzos()

func _llamar_refuerzos() -> void:
	if refuerzos_fase_2 <= 0 or not ResourceLoader.exists(escena_refuerzo) or not is_inside_tree():
		return
	var escena: PackedScene = load(escena_refuerzo)
	for i in range(refuerzos_fase_2):
		var refuerzo := escena.instantiate()
		var angulo := TAU * float(i) / float(refuerzos_fase_2)
		refuerzo.global_position = global_position + Vector2.from_angle(angulo) * 140.0
		get_parent().call_deferred("add_child", refuerzo)

func _morir() -> void:
	derrotado = true
	velocity = Vector2.ZERO
	remove_from_group("enemigo")
	muerte_real.emit(get_instance_id())
	if _moneda_escena != null and is_inside_tree():
		for i in range(MONEDAS_AL_MORIR):
			var moneda := _moneda_escena.instantiate()
			moneda.global_position = global_position + Vector2.from_angle(TAU * float(i) / float(MONEDAS_AL_MORIR)) * 50.0
			moneda_creada.emit(moneda)
			get_tree().current_scene.call_deferred("add_child", moneda)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)
