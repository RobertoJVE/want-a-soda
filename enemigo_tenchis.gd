extends CharacterBody2D

signal muerte_real(id: int)
signal moneda_creada(moneda: Node)
signal decision_tomada(enemigo: Node, resultado: Dictionary)

const DecisionTreeScript = preload("res://scripts/algorithms/enemy_decision_tree.gd")
const CONTACTO := 46.0
const COOLDOWN_ATAQUE := 0.85
const DURACION_RETROCESO := 0.25

# -20% de velocidad (230 -> 184, sigue siendo el doble que Bolito) y 12 HP (muere de 1 escopetazo de 15 daño)
var speed: float = 184.0
var vida: int = 12
var dano: int = 1
var player: Node2D = null
var derrotado: bool = false
var vida_maxima: int = 12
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
			_abrir_paso_entre_enemigos(dir_objetivo, delta)

			velocity = dir_objetivo * speed
			move_and_slide()

			var choco_obstaculo: bool = false
			for i in range(get_slide_collision_count()):
				var col: KinematicCollision2D = get_slide_collision(i)
				var chocador: Object = col.get_collider()
				if chocador is PhysicsBody2D and (chocador as Node).is_in_group("enemigo"):
					add_collision_exception_with(chocador as PhysicsBody2D)
				elif chocador is StaticBody2D:
					choco_obstaculo = true
					var normal: Vector2 = col.get_normal()
					var tangente: Vector2 = Vector2(-normal.y, normal.x)
					if _sentido_deslizamiento == 0.0:
						_sentido_deslizamiento = 1.0 if tangente.dot(dir_objetivo) >= 0.0 else -1.0
					velocity = (tangente * _sentido_deslizamiento - normal * 0.15).normalized() * speed
					move_and_slide()
					break
			if not choco_obstaculo:
				_sentido_deslizamiento = 0.0

			if velocity.x != 0.0:
				$AnimatedSprite2D.flip_h = velocity.x < 0.0
			$AnimatedSprite2D.play("default")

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

func _abrir_paso_entre_enemigos(dir_avance: Vector2, delta: float) -> void:
	var perpendicular: Vector2 = Vector2(-dir_avance.y, dir_avance.x)
	for otro in get_tree().get_nodes_in_group("enemigo"):
		if otro == self or not is_instance_valid(otro) or otro.is_queued_for_deletion():
			continue
		if not (otro is Node2D):
			continue
		var otro_node := otro as Node2D
		var dist: float = global_position.distance_to(otro_node.global_position)
		if dist < 56.0:
			if otro is PhysicsBody2D:
				add_collision_exception_with(otro as PhysicsBody2D)
			var hacia_otro: Vector2 = otro_node.global_position - global_position
			var lado: float = 1.0 if perpendicular.dot(hacia_otro) >= 0.0 else -1.0
			otro_node.global_position += perpendicular * lado * 145.0 * delta
			otro_node.global_position.y = clampf(otro_node.global_position.y, 355.0, 735.0)

func recibir_dano(cantidad: int) -> void:
	if derrotado:
		return
	vida -= cantidad

	$AnimatedSprite2D.modulate = Color(1, 0, 0)
	var tween: Tween = create_tween()
	tween.tween_property($AnimatedSprite2D, "modulate", Color(1, 1, 1), 0.2)

	if vida <= 0:
		derrotado = true
		muerte_real.emit(get_instance_id())
		var nueva_moneda = moneda_escena.instantiate()
		nueva_moneda.global_position = global_position
		moneda_creada.emit(nueva_moneda)
		get_tree().current_scene.call_deferred("add_child", nueva_moneda)
		queue_free()
