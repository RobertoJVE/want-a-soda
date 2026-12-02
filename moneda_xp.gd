extends Area2D

signal moneda_recogida(id: int)

var valor_xp = 1 # Moneda de un centavo = 1 XP
var recogida := false

func _ready():
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	if recogida:
		return
	var jugador := get_tree().get_first_node_in_group("jugador") as Node2D
	if jugador == null or jugador.derrotado or jugador.mult_imanes <= 1.0:
		return
	if global_position.distance_to(jugador.global_position) <= 48.0 * jugador.mult_imanes:
		global_position = global_position.move_toward(jugador.global_position, 240.0 * delta)

func _on_body_entered(body):
	if recogida or not body.is_in_group("jugador"):
		return
	if body.has_method("ganar_xp"):
		recogida = true
		moneda_recogida.emit(get_instance_id())
		body.ganar_xp(valor_xp)
		queue_free()
