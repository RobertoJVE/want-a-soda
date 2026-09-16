extends Node

var enemigo_escena = preload("res://enemigo(gordo_bolito).tscn")
var radio_spawn = 700 # Distancia para que nazcan fuera de la pantalla

func _on_timer_timeout():
	var jugador = get_tree().get_first_node_in_group("jugador")
	if jugador == null:
		return # Si Amado no está, no generamos enemigos
		
	var nuevo_enemigo = enemigo_escena.instantiate()
	
	# Calcular un ángulo aleatorio en un círculo de 360 grados
	var angulo_aleatorio = randf() * TAU 
	
	# Determinar el punto exacto alrededor del jugador usando trigonometría
	var direccion = Vector2(cos(angulo_aleatorio), sin(angulo_aleatorio))
	nuevo_enemigo.global_position = jugador.global_position + (direccion * radio_spawn)
	
	get_parent().add_child(nuevo_enemigo)
