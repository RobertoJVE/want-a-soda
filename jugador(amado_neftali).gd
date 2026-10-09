extends CharacterBody2D

var speed = 300.0
var vida = 100 
var vida_maxima = 100 
var bala_escena = preload("res://bala.tscn")

# Variables de XP y Nivel con tu fórmula oficial
var xp_actual = 0
var nivel_actual = 1
var xp_para_siguiente_nivel = 5 # Nivel 1 -> 2 pide 5 XP iniciales

func _ready():
	$BarraVida.max_value = vida_maxima
	$BarraVida.value = vida
	actualizar_hud_xp()

func _physics_process(delta):
	var direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	
	velocity = direction * speed
	move_and_slide()
	
	# Poder de empuje a los enemigos
	for i in get_slide_collision_count():
		var colision = get_slide_collision(i)
		var cuerpo_chocado = colision.get_collider()
		
		if cuerpo_chocado and cuerpo_chocado.is_in_group("enemigo"):
			cuerpo_chocado.global_position -= colision.get_normal() * (speed * 0.8) * delta

	if direction.length() > 0:
		$AnimatedSprite2D.play("caminar")
		if direction.x != 0:
			$AnimatedSprite2D.flip_h = direction.x < 0
	else:
		$AnimatedSprite2D.stop()
		$AnimatedSprite2D.frame = 0

func recibir_dano(cantidad):
	vida -= cantidad
	$BarraVida.value = vida
	
	$AnimatedSprite2D.modulate = Color(1, 0, 0)
	var tween = create_tween()
	tween.tween_property($AnimatedSprite2D, "modulate", Color(1, 1, 1), 0.2)
	
	if vida <= 0:
		print("¡Amado Neftalí fue derrotado!")

# --- SISTEMA DE EXPERIENCIA Y FÓRMULA OFICIAL ---
func ganar_xp(cantidad):
	xp_actual += cantidad
	actualizar_hud_xp()
	
	if xp_actual >= xp_para_siguiente_nivel:
		subir_nivel()

func subir_nivel():
	nivel_actual += 1
	xp_actual = 0 
	
	# Opción C: Progresión Multiplicativa (aumenta 50% cada nivel)
	# Usamos int() para que no nos pida "7.5 monedas", sino números enteros.
	xp_para_siguiente_nivel = int(xp_para_siguiente_nivel * 1.5)
	
	print("🎉 ¡SUBISTE DE NIVEL! Nivel actual: ", nivel_actual, " | XP requerida: ", xp_para_siguiente_nivel)
	actualizar_hud_xp()
	
	# Congelamos el tiempo para que los bolitos no te coman mientras eliges
	get_tree().paused = true 
	
	# Hacemos que el menú calcule las 3 opciones al azar
	$"../MenuNivel".generar_opciones() 
	
	# Hacemos que el menú aparezca en pantalla
	$"../MenuNivel".show()

func actualizar_hud_xp():
	var barra_xp = get_tree().current_scene.get_node_or_null("HUD/BarraXP")
	if barra_xp:
		barra_xp.max_value = xp_para_siguiente_nivel
		barra_xp.value = xp_actual
		
	var texto_nivel = get_tree().current_scene.get_node_or_null("HUD/TextoNivel")
	if texto_nivel:
		texto_nivel.text = "Nivel: " + str(nivel_actual)

func _on_timer_escopeta_timeout():
	var enemigos = get_tree().get_nodes_in_group("enemigo")
	if enemigos.size() == 0:
		return 
	
	var enemigo_cercano = enemigos[0]
	var distancia_minima = global_position.distance_to(enemigo_cercano.global_position)
	
	for enemigo in enemigos:
		var distancia = global_position.distance_to(enemigo.global_position)
		if distancia < distancia_minima:
			enemigo_cercano = enemigo
			distancia_minima = distancia
			
	var nueva_bala = bala_escena.instantiate()
	get_parent().add_child(nueva_bala)
	
	nueva_bala.global_position = global_position
	nueva_bala.direction = global_position.direction_to(enemigo_cercano.global_position)
	nueva_bala.objetivo = enemigo_cercano
