class_name CervezaParabolica
extends Node2D

const TEXTURA_BOTELLA := preload("res://assets/sprites/combat/item_regia_chola.png")

var origen: Vector2 = Vector2.ZERO
var destino: Vector2 = Vector2.ZERO
var duracion_vuelo: float = 3.0
var radio_impacto: float = 28.0
var dano: int = 2
var altura_parabola: float = 190.0

var _tiempo: float = 0.0
var _sprite_botella: Sprite2D
var _sombra: Polygon2D
var _anillo_alerta: Line2D
var _relleno_alerta: Polygon2D

func configurar(pos_inicio: Vector2, pos_objetivo: Vector2, tiempo_caida: float = 3.0, radio: float = 28.0, dano_impacto: int = 2) -> void:
	origen = pos_inicio
	destino = pos_objetivo
	duracion_vuelo = maxf(0.1, tiempo_caida)
	radio_impacto = radio
	dano = dano_impacto

func _ready() -> void:
	global_position = origen
	z_index = 18
	_crear_indicador_suelo()
	_crear_sprite_botella()

func _crear_indicador_suelo() -> void:
	var puntos := PackedVector2Array()
	for i in range(32):
		var ang := TAU * float(i) / 32.0
		puntos.append(Vector2(cos(ang) * radio_impacto, sin(ang) * radio_impacto * 0.65))

	_relleno_alerta = Polygon2D.new()
	_relleno_alerta.polygon = puntos
	_relleno_alerta.color = Color(0.95, 0.15, 0.1, 0.18)
	_relleno_alerta.scale = Vector2(0.15, 0.15)
	_relleno_alerta.z_index = -2
	add_child(_relleno_alerta)

	_anillo_alerta = Line2D.new()
	_anillo_alerta.width = 2.5
	_anillo_alerta.default_color = Color(1.0, 0.85, 0.15, 0.95)
	_anillo_alerta.z_index = -1
	for p in puntos:
		_anillo_alerta.add_point(p)
	_anillo_alerta.add_point(puntos[0])
	add_child(_anillo_alerta)

func _crear_sprite_botella() -> void:
	_sombra = Polygon2D.new()
	var pts_sombra := PackedVector2Array()
	for i in range(16):
		var a := TAU * float(i) / 16.0
		pts_sombra.append(Vector2(cos(a) * 10.0, sin(a) * 6.0))
	_sombra.polygon = pts_sombra
	_sombra.color = Color(0, 0, 0, 0.45)
	add_child(_sombra)

	_sprite_botella = Sprite2D.new()
	_sprite_botella.texture = TEXTURA_BOTELLA
	_sprite_botella.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite_botella.scale = Vector2(1.15, 1.15)
	add_child(_sprite_botella)

func _process(delta: float) -> void:
	_tiempo += delta
	var t := clampf(_tiempo / duracion_vuelo, 0.0, 1.0)

	var pos_suelo := origen.lerp(destino, t)
	var altura := 4.0 * altura_parabola * t * (1.0 - t)

	global_position = pos_suelo
	_sprite_botella.position = Vector2(0.0, -altura)
	_sprite_botella.rotation += 11.0 * delta

	var offset_destino := destino - pos_suelo
	_anillo_alerta.position = offset_destino
	_relleno_alerta.position = offset_destino
	var progreso := lerpf(0.15, 1.0, t)
	_relleno_alerta.scale = Vector2(progreso, progreso)
	_relleno_alerta.color = Color(1.0, 0.12, 0.08, lerpf(0.16, 0.55, t))

	if t >= 1.0:
		_impactar()

func _impactar() -> void:
	var jugador := get_tree().get_first_node_in_group("jugador") as Node2D
	if jugador != null and is_instance_valid(jugador):
		var derrotado: bool = bool(jugador.get("derrotado")) if "derrotado" in jugador else false
		if not derrotado and jugador.global_position.distance_to(destino) <= radio_impacto + 10.0:
			if jugador.has_method("recibir_dano_contacto"):
				jugador.recibir_dano_contacto(dano)
			elif jugador.has_method("recibir_dano"):
				jugador.recibir_dano(dano)
	queue_free()
