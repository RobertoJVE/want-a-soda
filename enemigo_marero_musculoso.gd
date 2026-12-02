extends CharacterBody2D

signal muerte_real(id: int)
signal moneda_creada(moneda: Node)
signal decision_tomada(enemigo: Node, resultado: Dictionary)

const DecisionTreeScript = preload("res://scripts/algorithms/enemy_decision_tree.gd")
const CONTACTO := 50.0
const COOLDOWN_ATAQUE := 1.0
const DURACION_RETROCESO := 0.25

var speed: float = 57.5
var vida: int = 60
var dano: int = 8
var player: Node2D = null
var derrotado: bool = false
var vida_maxima: int = 60
var cooldown_ataque_restante: float = 0.0
var retroceso_restante: float = 0.0
var _direccion_retroceso: Vector2 = Vector2.RIGHT
var _sentido_deslizamiento: float = 0.0
var arbol_decision = DecisionTreeScript.new()
var ultima_decision: Dictionary = {}
var ultimo_dano_aceptado: bool = false

var moneda_escena: PackedScene = preload("res://moneda_xp.tscn")

func _ready() -> void:
	add_to_group("enemigo")
	player = get_tree().get_first_node_in_group("jugador") as Node2D

func _physics_process(delta: float) -> void:
	if derrotado:
		return

	if not is_instance_valid(player) or player.derrotado:
		velocity = Vector2.ZERO
		return

	cooldown_ataque_restante = maxf(0.0, cooldown_ataque_restante - delta)
	if retroceso_restante > 0.0:
		retroceso_restante = maxf(0.0, retroceso_restante - delta)
		velocity = _direccion_retroceso * speed
		move_and_slide()
		return

	var distancia: float = global_position.distance_to(player.global_position)
	var resultado: Dictionary = arbol_decision.decidir(arbol_decision.raiz, {
		"en_contacto": distancia <= CONTACTO,
		"vida": vida,
		"vida_maxima": vida_maxima,
		"cooldown": cooldown_ataque_restante
	})
	ultima_decision = resultado
	ultimo_dano_aceptado = false

	match resultado["action_id"]:
		"acercarse":
			var dir_objetivo: Vector2 = global_position.direction_to(player.global_position)
			velocity = dir_objetivo * speed
			move_and_slide()

			var choco_obstaculo: bool = false
			for i in range(get_slide_collision_count()):
				var col: KinematicCollision2D = get_slide_collision(i)
				if col.get_collider() is StaticBody2D:
					choco_obstaculo = true
					var normal: Vector2 = col.get_normal()
					var tangente := Vector2(-normal.y, normal.x)
					if _sentido_deslizamiento == 0.0:
						_sentido_deslizamiento = 1.0 if tangente.dot(dir_objetivo) >= 0.0 else -1.0
					velocity = (tangente * _sentido_deslizamiento - normal * 0.15).normalized() * speed
					move_and_slide()
					break
			if not choco_obstaculo:
				_sentido_deslizamiento = 0.0

			var sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
			if sprite != null:
				if velocity.x != 0.0:
					sprite.flip_h = velocity.x < 0.0
				if sprite.sprite_frames != null and sprite.sprite_frames.has_animation("default"):
					sprite.play("default")

		"retroceder":
			_direccion_retroceso = player.global_position.direction_to(global_position)
			if _direccion_retroceso == Vector2.ZERO:
				_direccion_retroceso = Vector2.RIGHT
			retroceso_restante = DURACION_RETROCESO
			velocity = _direccion_retroceso * speed
			move_and_slide()

		"atacar":
			velocity = Vector2.ZERO
			cooldown_ataque_restante = COOLDOWN_ATAQUE
			if player.has_method("recibir_dano_contacto") and distancia <= CONTACTO:
				ultimo_dano_aceptado = player.recibir_dano_contacto(dano)

		"esperar":
			velocity = Vector2.ZERO

	decision_tomada.emit(self, resultado)

func recibir_dano(cantidad: int, _empujo: Vector2 = Vector2.ZERO) -> void:
	if derrotado:
		return
	vida -= cantidad

	var sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite != null:
		sprite.modulate = Color(1, 0, 0)
		var tween := create_tween()
		tween.tween_property(sprite, "modulate", Color(1, 1, 1), 0.2)

	if vida <= 0:
		derrotado = true
		muerte_real.emit(get_instance_id())
		var nueva_moneda = moneda_escena.instantiate()
		nueva_moneda.global_position = global_position
		moneda_creada.emit(nueva_moneda)
		get_tree().current_scene.call_deferred("add_child", nueva_moneda)
		queue_free()
