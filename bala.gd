extends Area2D

var speed = 400.0
var direction = Vector2.ZERO
var dano = 15
var objetivo = null # <--- Nueva variable para saber a quién perseguimos
var _impacto_resuelto := false
const TIRA_ESCOPETA = preload("res://assets/sprites/combat/anim_bala_escopeta.png")

func _physics_process(delta):
	# La bala avanza en su dirección y rota
	position += direction * speed * delta
	rotation = direction.angle()
	
	# <--- NUEVA LÓGICA DE DISTANCIA --->
	# Verificamos si el bolito todavía existe (por si ya lo matamos)
	if is_instance_valid(objetivo):
		var distancia = global_position.distance_to(objetivo.global_position)
		
		# Si la bala está a menos de 100 píxeles y todavía no se ha animado...
		if distancia < 150 and not $AnimatedSprite2D.is_playing():
			$AnimatedSprite2D.play("default") # ¡Que se abra en pedazos!

func _on_body_entered(body):
	if _impacto_resuelto:
		return
	print("💥 La bala chocó físicamente contra: ", body.name)
	
	if body.is_in_group("enemigo"):
		_impacto_resuelto = true
		print("🎯 ¡Es un enemigo! Haciendo daño y destruyendo la bala...")
		body.recibir_dano(dano)
		queue_free()
		
func _ready():
	var fotogramas := SpriteFrames.new()
	fotogramas.set_animation_speed("default", 14.0)
	var ancho := TIRA_ESCOPETA.get_width() / 2.0
	for indice in range(2):
		var fotograma := AtlasTexture.new()
		fotograma.atlas = TIRA_ESCOPETA
		fotograma.region = Rect2(indice * ancho, 0, ancho, TIRA_ESCOPETA.get_height())
		fotogramas.add_frame("default", fotograma)
	$AnimatedSprite2D.sprite_frames = fotogramas
	$AnimatedSprite2D.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	$AnimatedSprite2D.scale = Vector2.ONE * 0.5
	# Si la bala no choca con nada en 2 segundos, se autodestruye para no dar lag
	await get_tree().create_timer(2.0, false).timeout
	queue_free()
