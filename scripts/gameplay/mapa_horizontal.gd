extends Node2D

const IMAGENES := [
	preload("res://assets/maps/colonia_a.png"),
	preload("res://assets/maps/colonia_b.png"),
	preload("res://assets/maps/colonia_c.png"),
	preload("res://assets/maps/colonia_d.png"),
]
const ANCHO := 1600.0
const ALTO := 893.0
const BORDE_SUPERIOR := 320.0
const BORDE_INFERIOR := 770.0

var _tramos: Dictionary = {}
var _centro_actual := 2147483647

func _ready() -> void:
	z_index = -100
	_actualizar_tramos()

func _process(_delta: float) -> void:
	_actualizar_tramos()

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
		var fondo := Sprite2D.new()
		fondo.name = "Fondo"
		fondo.texture = IMAGENES[posmod(indice, IMAGENES.size())]
		fondo.position = Vector2(ANCHO / 2.0, ALTO / 2.0)
		var tamano: Vector2 = fondo.texture.get_size()
		fondo.scale = Vector2(ANCHO / tamano.x, ALTO / tamano.y)
		fondo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tramo.add_child(fondo)
		_crear_barrera(tramo, "BordeSuperior", BORDE_SUPERIOR)
		_crear_barrera(tramo, "BordeInferior", BORDE_INFERIOR)
		_tramos[indice] = tramo
	_crear_tramos_recursivo(indice + 1, restantes - 1)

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
