extends CanvasLayer

signal mejora_seleccionada(tipo: String)
signal deshacer_solicitado

const RUTAS_BUSQUEDA_ICONOS: Array[String] = [
	"res://assets/sprites/icons/",
	"res://assets/sprites/",
	"res://assets/maps/want_a_soda_sprites_godot4_2x-v2/",
	"res://assets/maps/"
]

# --- Íconos opcionales en el Inspector ---
@export_group("Iconos Armas")
@export var icono_escopeta: Texture2D
@export var icono_machete: Texture2D
@export var icono_taser: Texture2D
@export var icono_garrafon: Texture2D
@export var icono_cana_rica: Texture2D
@export var icono_resortera: Texture2D
@export var icono_capirucho: Texture2D

@export_group("Iconos Pasivos")
@export var icono_rancheras: Texture2D
@export var icono_botas: Texture2D
@export var icono_chaleco: Texture2D
@export var icono_bufanda: Texture2D
@export var icono_raptor: Texture2D
@export var icono_placa: Texture2D
@export var icono_jugo_naranja: Texture2D
@export var icono_billete_2: Texture2D
@export var icono_libreta: Texture2D

const ARCHIVOS_ICONOS := {
	"escopeta": "icono_escopeta.png",
	"machete": "icono_machete.png",
	"taser": "icono_taser.png",
	"garrafon": "icono_garrafon.png",
	"cana_rica": "icono_cana_rica.png",
	"resortera": "icono_resortera.png",
	"capirucho": "icono_capirucho.png",
	"rancheras": "icono_rancheras.png",
	"botas": "icono_botas.png",
	"chaleco": "icono_chaleco.png",
	"bufanda": "icono_bufanda.png",
	"raptor": "icono_raptor.png",
	"placa": "icono_placa.png",
	"jugo_naranja": "icono_jugo_naranja.png",
	"billete_2": "icono_billete_2.png",
	"libreta": "icono_libreta.png"
}

const CATALOGO_ITEMS: Array[Dictionary] = [
	# --- ESCOPETA BASE (No ocupa espacio en los 5 slots de armas) ---
	{
		"id": "escopeta",
		"categoria": "arma_base",
		"nombre": "Escopeta",
		"desc_nueva": "Arma inicial de Amado. Dispara perdigones de alto impacto.",
		"desc_mejora": "Mejora el arma base: +6 de daño y dispara perdigones extra."
	},

	# --- 6 ARMAS EQUIPABLES (Máx 5 espacios en inventario) ---
	{
		"id": "machete",
		"categoria": "arma",
		"nombre": "Machete",
		"desc_nueva": "Un corvo afilado que corta y empuja enemigos en arco.",
		"desc_mejora": "Aumenta el tamaño del tajo y +8 de daño cortante."
	},
	{
		"id": "taser",
		"categoria": "arma",
		"nombre": "Taser",
		"desc_nueva": "Dispara rayos eléctricos que saltan en cadena entre enemigos.",
		"desc_mejora": "Salta a +1 enemigo adicional y sube +5 el daño eléctrico."
	},
	{
		"id": "garrafon",
		"categoria": "arma",
		"nombre": "Garrafón de Agua",
		"desc_nueva": "Libera una onda de agua en área que daña y aleja la horda.",
		"desc_mejora": "Expande el radio de la ola y aumenta +7 el daño en área."
	},
	{
		"id": "cana_rica",
		"categoria": "arma",
		"nombre": "Caña Rica",
		"desc_nueva": "Lanza botellas de Caña Rica que estallan al impactar.",
		"desc_mejora": "Lanza botellas más seguido y aumenta +7 el daño explosivo."
	},
	{
		"id": "resortera",
		"categoria": "arma",
		"nombre": "Resortera",
		"desc_nueva": "Dispara piedras rápidas a larga distancia con golpes críticos.",
		"desc_mejora": "Aumenta +5 el daño y sube la probabilidad de crítico doble."
	},
	{
		"id": "capirucho",
		"categoria": "arma",
		"nombre": "Un Capirucho",
		"desc_nueva": "Orbita alrededor de Amado golpeando a todo el que se acerque.",
		"desc_mejora": "Añade +1 capirucho orbitando y aumenta +5 su daño."
	},

	# --- 9 PASIVOS DISPONIBLES (Máx 5 espacios en inventario) ---
	{
		"id": "rancheras",
		"categoria": "pasivo",
		"nombre": "Rancheras / Corridos Tumbados",
		"desc_nueva": "Sube el ánimo: +20% de daño en todas tus armas.",
		"desc_mejora": "Más volumen: otro +15% de daño global en todas tus armas."
	},
	{
		"id": "botas",
		"categoria": "pasivo",
		"nombre": "Botas de vigilante Timberland",
		"desc_nueva": "Amado camina un +20% más rápido por la colonia.",
		"desc_mejora": "Paso firme: otro +15% adicional de velocidad de movimiento."
	},
	{
		"id": "chaleco",
		"categoria": "pasivo",
		"nombre": "Chaleco anti-balas",
		"desc_nueva": "+30 de Vida Máxima, te cura +30 HP y reduce el daño recibido.",
		"desc_mejora": "+25 de Vida Máxima adicional y +25 HP de curación."
	},
	{
		"id": "bufanda",
		"categoria": "pasivo",
		"nombre": "Bufanda del FAS",
		"desc_nueva": "Orgullo santaneco: +25% de XP ganada y +10% de alcance.",
		"desc_mejora": "Otro +20% de XP ganada al recoger monedas."
	},
	{
		"id": "raptor",
		"categoria": "pasivo",
		"nombre": "Raptor",
		"desc_nueva": "Pura energía: todas las armas recargan un 18% más rápido.",
		"desc_mejora": "Más cafeína: reduce otro 12% el tiempo de recarga."
	},
	{
		"id": "placa",
		"categoria": "pasivo",
		"nombre": "Placa de vigilante",
		"desc_nueva": "Autoridad nocturna: reduce un 20% el daño de los enemigos.",
		"desc_mejora": "Blindaje extra: reduce otro 12% el daño recibido."
	},
	{
		"id": "jugo_naranja",
		"categoria": "pasivo",
		"nombre": "Caña Rica con Jugo de Naranja",
		"desc_nueva": "Cura +35 HP al instante y regenera +2 HP cada segundo.",
		"desc_mejora": "Cura +35 HP y aumenta +1.5 HP/s la regeneración."
	},
	{
		"id": "billete_2",
		"categoria": "pasivo",
		"nombre": "Un billete de $2",
		"desc_nueva": "Buena suerte: +25% de XP y +15% de probabilidad de crítico.",
		"desc_mejora": "Suerte doble: otro +15% de probabilidad de golpe crítico."
	},
	{
		"id": "libreta",
		"categoria": "pasivo",
		"nombre": "Libreta de invitados",
		"desc_nueva": "Aumenta un +25% el área y alcance de todas tus armas.",
		"desc_mejora": "Expande otro +20% el área y alcance de tus ataques."
	}
]

var opciones_actuales: Array[Dictionary] = []
var _lbl_inventario: Label
var _cache_iconos: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cargar_iconos_desde_pack()
	_preparar_botones()
	_crear_etiqueta_inventario()
	hide()

func _cargar_iconos_desde_pack() -> void:
	var inspectores: Dictionary = {
		"escopeta": icono_escopeta,
		"machete": icono_machete,
		"taser": icono_taser,
		"garrafon": icono_garrafon,
		"cana_rica": icono_cana_rica,
		"resortera": icono_resortera,
		"capirucho": icono_capirucho,
		"rancheras": icono_rancheras,
		"botas": icono_botas,
		"chaleco": icono_chaleco,
		"bufanda": icono_bufanda,
		"raptor": icono_raptor,
		"placa": icono_placa,
		"jugo_naranja": icono_jugo_naranja,
		"billete_2": icono_billete_2,
		"libreta": icono_libreta
	}

	for id in ARCHIVOS_ICONOS.keys():
		var tex_insp: Texture2D = inspectores.get(id, null)
		if tex_insp != null:
			_cache_iconos[id] = tex_insp
			continue

		var nombre_archivo: String = String(ARCHIVOS_ICONOS[id])
		for carpeta in RUTAS_BUSQUEDA_ICONOS:
			var ruta := carpeta + nombre_archivo
			if ResourceLoader.exists(ruta):
				_cache_iconos[id] = load(ruta) as Texture2D
				break

func _preparar_botones() -> void:
	var callbacks: Array[Callable] = [
		_on_boton_1_pressed,
		_on_boton_2_pressed,
		_on_boton_3_pressed
	]
	for i in range(3):
		var boton: Button = get_node_or_null("VBoxContainer/Boton%d" % (i + 1)) as Button
		if boton == null:
			continue
		if not boton.pressed.is_connected(callbacks[i]):
			boton.pressed.connect(callbacks[i])
		_ignorar_mouse_en_hijos(boton)

func _crear_etiqueta_inventario() -> void:
	var vbox: Node = get_node_or_null("VBoxContainer")
	if vbox == null:
		return
	_lbl_inventario = Label.new()
	_lbl_inventario.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_inventario.add_theme_font_size_override("font_size", 16)
	_lbl_inventario.add_theme_color_override("font_color", Color("#facc15"))
	vbox.add_child(_lbl_inventario)
	vbox.move_child(_lbl_inventario, 0)

func _ignorar_mouse_en_hijos(nodo: Node) -> void:
	for hijo in nodo.get_children():
		if hijo is Control:
			hijo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignorar_mouse_en_hijos(hijo)

func _obtener_jugador() -> Node:
	var grupo: Array[Node] = get_tree().get_nodes_in_group("jugador")
	if grupo.size() > 0:
		return grupo[0]
	if get_parent() != null:
		return get_parent().find_child("*Jugador*", true, false)
	return null

func abrir(_permitir_recarga: bool = true) -> void:
	var jugador: Node = _obtener_jugador()
	var armas_eq: Array[String] = []
	var pasivos_eq: Array[String] = []
	var niveles: Dictionary = {"escopeta": 1}

	if jugador != null:
		if "armas_equipadas" in jugador:
			armas_eq = jugador.armas_equipadas
		if "pasivos_equipados" in jugador:
			pasivos_eq = jugador.pasivos_equipados
		if "niveles_items" in jugador:
			niveles = jugador.niveles_items

	if _lbl_inventario != null:
		_lbl_inventario.text = "INVENTARIO (Escopeta base) — Armas: %d/5  |  Pasivos: %d/5  |  Total: %d/10" % [
			armas_eq.size(),
			pasivos_eq.size(),
			armas_eq.size() + pasivos_eq.size()
		]

	var candidatos: Array[Dictionary] = []
	for item in CATALOGO_ITEMS:
		var id: String = String(item["id"])
		var cat: String = String(item["categoria"])
		var nivel_actual: int = int(niveles.get(id, 0))

		if cat == "arma" and nivel_actual == 0 and armas_eq.size() >= 5:
			continue
		if cat == "pasivo" and nivel_actual == 0 and pasivos_eq.size() >= 5:
			continue

		var copia: Dictionary = item.duplicate(true)
		copia["nivel_actual"] = nivel_actual
		candidatos.append(copia)

	candidatos.shuffle()
	opciones_actuales.clear()
	for i in range(mini(3, candidatos.size())):
		opciones_actuales.append(candidatos[i])

	for i in range(3):
		var boton: Button = get_node("VBoxContainer/Boton%d" % (i + 1)) as Button
		boton.visible = i < opciones_actuales.size()
		if not boton.visible:
			continue

		var op: Dictionary = opciones_actuales[i]
		var id: String = String(op["id"])
		var cat: String = String(op["categoria"])
		var nv: int = int(op["nivel_actual"])

		var titulo_texto: String = ""
		var desc_texto: String = ""
		if cat == "arma_base":
			titulo_texto = "%s  [ARMA BASE Nv.%d]" % [String(op["nombre"]), nv + 1]
			desc_texto = String(op["desc_mejora"])
		elif nv == 0:
			var etiqueta_nueva: String = "ARMA NUEVA" if cat == "arma" else "PASIVO NUEVO"
			titulo_texto = "%s  [%s]" % [String(op["nombre"]), etiqueta_nueva]
			desc_texto = String(op["desc_nueva"])
		else:
			var etiqueta_nv: String = "ARMA" if cat == "arma" else "PASIVO"
			titulo_texto = "%s  [%s Nv.%d]" % [String(op["nombre"]), etiqueta_nv, nv + 1]
			desc_texto = String(op["desc_mejora"])

		boton.get_node("HBoxContainer/VBoxContainer/Titulo").text = titulo_texto
		boton.get_node("HBoxContainer/VBoxContainer/Desc").text = desc_texto
		_asignar_icono_boton(boton, id, cat)

	show()
	$VBoxContainer/Boton1.grab_focus()

func _asignar_icono_boton(boton: Button, id: String, categoria: String) -> void:
	var hbox: Node = boton.get_node_or_null("HBoxContainer")
	if hbox == null:
		return

	for hijo in hbox.get_children():
		if hijo is TextureRect:
			var tex: Texture2D = _cache_iconos.get(id, null)
			if tex != null:
				hijo.texture = tex
				hijo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				hijo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				hijo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				hijo.modulate = Color.WHITE
			else:
				hijo.modulate = Color("#fbbf24") if (categoria == "arma" or categoria == "arma_base") else Color("#38bdf8")
			break

func seleccionar_mejora(indice: int) -> bool:
	if not visible or indice < 0 or indice >= opciones_actuales.size():
		return false
	mejora_seleccionada.emit(String(opciones_actuales[indice]["id"]))
	return true

func _on_boton_1_pressed() -> void:
	seleccionar_mejora(0)

func _on_boton_2_pressed() -> void:
	seleccionar_mejora(1)

func _on_boton_3_pressed() -> void:
	seleccionar_mejora(2)

func _on_button_pressed() -> void:
	deshacer_solicitado.emit()
