extends CharacterBody2D

signal muerte_real(id: int)
signal moneda_creada(moneda: Node)
signal decision_tomada(enemigo: Node, resultado: Dictionary)

const DecisionTreeScript = preload("res://scripts/algorithms/enemy_decision_tree.gd")
const CONTACTO := 50.0
const COOLDOWN_ATAQUE := 1.0
const DURACION_RETROCESO := 0.35

var speed = 115.0
var vida = 30
var dano = 2
var player = null
var derrotado := false
var vida_maxima := 30
var cooldown_ataque_restante := 0.0
var retroceso_restante := 0.0
var _direccion_retroceso := Vector2.RIGHT
var _sentido_deslizamiento := 0.0
var arbol_decision = DecisionTreeScript.new()
var ultima_decision: Dictionary = {}
var ultimo_dano_aceptado := false

# Precargamos la escena de la moneda de un centavo
var moneda_escena = preload("res://moneda_xp.tscn")

func _ready():
	player = get_tree().get_first_node_in_group("jugador")

func _physics_process(delta):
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
	var distancia := global_position.distance_to(player.global_position)
	var resultado: Dictionary = arbol_decision.decidir(arbol_decision.raiz, {
		"en_contacto": distancia <= CONTACTO, "vida": vida,
		"vida_maxima": vida_maxima, "cooldown": cooldown_ataque_restante})
	ultima_decision = resultado
	ultimo_dano_aceptado = false
	match resultado["action_id"]:
		"acercarse":
			var dir_objetivo := global_position.direction_to(player.global_position)
			velocity = dir_objetivo * speed
			move_and_slide()

			# Si choca contra un obstáculo fijo, se desliza por la orilla estilo Vampire Survivors
			var choco_obstaculo := false
			for i in range(get_slide_collision_count()):
				var col := get_slide_collision(i)
				if col.get_collider() is StaticBody2D:
					choco_obstaculo = true
					var normal := col.get_normal()
					var tangente := Vector2(-normal.y, normal.x)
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

func recibir_dano(cantidad):
	if derrotado:
		return
	vida -= cantidad
	
	$AnimatedSprite2D.modulate = Color(1, 0, 0)
	var tween = create_tween()
	tween.tween_property($AnimatedSprite2D, "modulate", Color(1, 1, 1), 0.2)
	
	if vida <= 0:
		derrotado = true
		muerte_real.emit(get_instance_id())
		# DD-013: cada enemigo derrotado suelta exactamente un centavo (1 XP).
		var nueva_moneda = moneda_escena.instantiate()
		nueva_moneda.global_position = global_position
		moneda_creada.emit(nueva_moneda)
		# Collision callbacks run while physics queries are flushing.
		get_tree().current_scene.call_deferred("add_child", nueva_moneda)
		queue_free()
