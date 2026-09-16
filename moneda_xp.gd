extends Area2D

var valor_xp = 1 # Moneda de un centavo = 1 XP

func _ready():
	body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	if body.is_in_group("jugador"):
		if body.has_method("ganar_xp"):
			body.ganar_xp(valor_xp)
		queue_free()
