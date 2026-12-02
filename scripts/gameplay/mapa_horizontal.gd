extends Node2D

const IMAGENES := [
	preload("res://assets/maps/colonia_a.png"),
	preload("res://assets/maps/colonia_b.png"),
	preload("res://assets/maps/colonia_c.png"),
	preload("res://assets/maps/colonia_d.png"),
]
const ESCENAS_TRAMOS := [
	"res://assets/maps/tramo_a.tscn",
	"res://assets/maps/tramo_b.tscn",
	"res://assets/maps/tramo_c.tscn",
	"res://assets/maps/tramo_d.tscn",
]

const RUTA_SPRITE_OBSTRUCCION := "res://assets/maps/Gemini_Generated_Image_kykoo6kykoo6kyko.png"
const TAMANO_OBSTRUCCION := Vector2(150.0, 150.0)

const ANCHO := 1600.0
const ALTO := 893.0
const BORDE_SUPERIOR := 225.0
const BORDE_INFERIOR := 770.0
const LIMITE_CAMARA_TOP := 60
const LIMITE_CAMARA_BOTTOM := 855

var _tramos: Dictionary = {}
var _centro_actual := 2147483647
var _camara: Camera2D = null

func _ready() -> void:
	z_index = -100
	call_deferred("_configurar_camara_limites")
	_actualizar_tramos()

func _process(_delta: float) -> void:
	_actualizar_tramos()
	_seguir_jugador_con_camara()

func _configurar_camara_limites() -> void:
	var jugador := get_tree().get_first_node_in_group("jugador") as Node2D
	if jugador == null:
		return

	for cam in get_tree().current_scene.find_children("*", "Camera2D", true, false):
		if cam is Camera2D:
			_camara = cam as Camera2D
			break

	if _camara == null:
		_camara = Camera2D.new()
		_camara.name = "CamaraAmado"
		get_tree().current_scene.add_child(_camara)

	_camara.enabled = true
	_camara.limit_enabled = true
	_camara.limit_top = LIMITE_CAMARA_TOP
	_camara.limit_bottom = LIMITE_CAMARA_BOTTOM
	_camara.limit_left = -10000000
	_camara.limit_right = 10000000
	_camara.global_position = jugador.global_position
	_camara.make_current()

func _seguir_jugador_con_camara() -> void:
	if _camara == null or not is_instance_valid(_camara):
		return
	var jugador := get_tree().get_first_node_in_group("jugador") as Node2D
	if jugador == null or not is_instance_valid(jugador):
		return

	var alto_viewport: float = get_viewport_rect().size.y
	var mitad_y: float = alto_viewport * 0.5
	var min_y: float = float(LIMITE_CAMARA_TOP) + mitad_y
	var max_y: float = float(LIMITE_CAMARA_BOTTOM) - mitad_y
	var y_objetivo: float = jugador.global_position.y
	if max_y >= min_y:
		y_objetivo = clampf(y_objetivo, min_y, max_y)
	else:
		y_objetivo = (float(LIMITE_CAMARA_TOP) + float(LIMITE_CAMARA_BOTTOM)) * 0.5

	var destino := Vector2(jugador.global_position.x, y_objetivo)
	_camara.global_position = _camara.global_position.lerp(destino, 0.25)
	if not _camara.is_current():
		_camara.make_current()

func _actualizar_tramos() -> void:
	var jugador = get_tree().get_first_node_in_group("jugador")
	if jugador == null:
		return
	var centro := floori(jugador.global_position.x / ANCHO)
	if centro == _centro_actual:
		return
	_centro_actual = centro
	# Recursión acotada: solo genera tres tramos alrededor del jugador.
	_crear_tramos_recursivo(centro - 1, 3)
	for indice in _tramos.keys():
		if absi(int(indice) - centro) > 1:
			_tramos[indice].queue_free()
			_tramos.erase(indice)

func _crear_tramos_recursivo(indice: int, restantes: int) -> void:
	if restantes <= 0:
		return
	if not _tramos.has(indice):
		var tramo := Node2D.new()
		tramo.name = "Tramo_%d" % indice
		tramo.position.x = float(indice) * ANCHO
		add_child(tramo)

		var tipo := posmod(indice, IMAGENES.size())
		var textura: Texture2D = IMAGENES[tipo]
		var tamano: Vector2 = textura.get_size()
		var ruta_escena: String = ESCENAS_TRAMOS[tipo]

		if ResourceLoader.exists(ruta_escena):
			var escena: PackedScene = load(ruta_escena)
			var instancia := escena.instantiate()
			instancia.scale = Vector2(ANCHO / tamano.x, ALTO / tamano.y)
			tramo.add_child(instancia)
		else:
			var fondo := Sprite2D.new()
			fondo.name = "Fondo"
			fondo.texture = textura
			fondo.position = Vector2(ANCHO / 2.0, ALTO / 2.0)
			fondo.scale = Vector2(ANCHO / tamano.x, ALTO / tamano.y)
			fondo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tramo.add_child(fondo)

		_crear_barrera(tramo, "BordeSuperior", BORDE_SUPERIOR)
		_crear_barrera(tramo, "BordeInferior", BORDE_INFERIOR)
		_generar_obstrucciones_aleatorias(tramo)
		_tramos[indice] = tramo
	_crear_tramos_recursivo(indice + 1, restantes - 1)

func _generar_obstrucciones_aleatorias(tramo: Node2D) -> void:
	if RUTA_SPRITE_OBSTRUCCION == "" or not ResourceLoader.exists(RUTA_SPRITE_OBSTRUCCION):
		return

	var textura: Texture2D = load(RUTA_SPRITE_OBSTRUCCION)
	var jugador = get_tree().get_first_node_in_group("jugador")
	var cantidad := randi_range(1, 2)

	var ocupadas: Array[Vector2] = []
	for col in tramo.find_children("*", "CollisionShape2D", true, false):
		ocupadas.append(col.global_position)

	for i in range(cantidad):
		var pos_valida := Vector2.ZERO
		var encontro := false

		for intento in range(15):
			var pos_local := Vector2(randf_range(220.0, ANCHO - 220.0), randf_range(385.0, 695.0))
			var pos_global := tramo.position + pos_local

			if jugador != null and pos_global.distance_to(jugador.global_position) < 220.0:
				continue

			var choca := false
			for p in ocupadas:
				if pos_global.distance_to(p) < 160.0:
					choca = true
					break
			if not choca:
				pos_valida = pos_local
				ocupadas.append(pos_global)
				encontro = true
				break

		if not encontro:
			continue

		var cuerpo := StaticBody2D.new()
		cuerpo.name = "ObstruccionExtra_%d" % i
		cuerpo.position = pos_valida
		tramo.add_child(cuerpo)

		var sprite := Sprite2D.new()
		sprite.texture = textura
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var tam_tex := textura.get_size()
		if tam_tex.x > 0 and tam_tex.y > 0:
			sprite.scale = Vector2(TAMANO_OBSTRUCCION.x / tam_tex.x, TAMANO_OBSTRUCCION.y / tam_tex.y)
		cuerpo.add_child(sprite)

		var colision := CollisionShape2D.new()
		var forma := CapsuleShape2D.new()
		forma.radius = minf(TAMANO_OBSTRUCCION.x, TAMANO_OBSTRUCCION.y) / 2.0
		forma.height = maxf(TAMANO_OBSTRUCCION.x, TAMANO_OBSTRUCCION.y)
		if TAMANO_OBSTRUCCION.x >= TAMANO_OBSTRUCCION.y:
			colision.rotation = PI / 2.0
		colision.shape = forma
		cuerpo.add_child(colision)

func _crear_barrera(tramo: Node2D, nombre: String, altura: float) -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.name = nombre
	cuerpo.position = Vector2(ANCHO / 2.0, altura)
	tramo.add_child(cuerpo)
	var forma := CollisionShape2D.new()
	var rectangulo := RectangleShape2D.new()
	rectangulo.size = Vector2(ANCHO, 20.0)
	forma.shape = rectangulo
	cuerpo.add_child(forma)
