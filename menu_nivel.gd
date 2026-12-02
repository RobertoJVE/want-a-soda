extends CanvasLayer

signal mejora_seleccionada(tipo: String)
signal deshacer_solicitado

const RUTA_ICONS := "res://assets/sprites/icons/"

const CATALOGO_MEJORAS: Array[Dictionary] = [
	# --- ARMAS NUEVAS ---
	{
		"id": "machete",
		"tipo": "arma",
		"nombre": "Machete Corvo",
		"desc": "Tajo frontal cuerpo a cuerpo que barre enemigos cercanos.",
		"icono": "icono_machete.png",
	},
	{
		"id": "taser",
		"tipo": "arma",
		"nombre": "Taser de Vigilante",
		"desc": "Descarga eléctrica que salta entre varios enemigos.",
		"icono": "icono_taser.png",
	},
	{
		"id": "garrafon",
		"tipo": "arma",
		"nombre": "Garrafón de Agua",
		"desc": "Onda expansiva circular que empuja y daña alrededor.",
		"icono": "icono_garrafon.png",
	},
	{
		"id": "cana_rica",
		"tipo": "arma",
		"nombre": "Botella de Caña Rica",
		"desc": "Lanza una botella explosiva con daño en área.",
		"icono": "icono_cana_rica.png",
	},
	{
		"id": "resortera",
		"tipo": "arma",
		"nombre": "Resortera",
		"desc": "Dispara piedras rápidas hacia el enemigo más cercano.",
		"icono": "icono_resortera.png",
	},
	{
		"id": "capirucho",
		"tipo": "arma",
		"nombre": "Capirucho Orbital",
		"desc": "Capiruchos girando alrededor de Amado que golpean al contacto.",
		"icono": "icono_capirucho.png",
	},
	# --- MEJORAS ESCOPETA BASE ---
	{
		"id": "escopeta_dano",
		"tipo": "escopeta",
		"nombre": "Cartuchos Reforzados",
		"desc": "Escopeta base: +5 de daño por disparo.",
		"icono": "icono_escopeta.png",
	},
	{
		"id": "escopeta_recarga",
		"tipo": "escopeta",
		"nombre": "Raptor Fría",
		"desc": "Escopeta base: −0.25 s de recarga, hasta 0.35 s.",
		"icono": "icono_raptor.png",
	},
	# --- PASIVOS ---
	{
		"id": "botas_rapidas",
		"tipo": "pasivo",
		"nombre": "Botas Todo Terreno",
		"desc": "+12% velocidad de movimiento para esquivar hordas.",
		"icono": "icono_botas.png",
	},
	{
		"id": "chaleco_carton",
		"tipo": "pasivo",
		"nombre": "Chaleco Reforzado",
		"desc": "+2 de armadura plana contra golpes de enemigos.",
		"icono": "icono_chaleco.png",
	},
	{
		"id": "soda_energetica",
		"tipo": "pasivo",
		"nombre": "Jugo de Naranja",
		"desc": "+7% velocidad de movimiento y +7% cadencia de ataque.",
		"icono": "icono_jugo_naranja.png",
	},
	{
		"id": "pan_dulce",
		"tipo": "pasivo",
		"nombre": "Rancheras",
		"desc": "+10 vida máxima, cura 10 HP y regenera vida por segundo.",
		"icono": "icono_rancheras.png",
	},
	{
		"id": "guantes_box",
		"tipo": "pasivo",
		"nombre": "Placa de Vigilante",
		"desc": "+15% daño global en todas tus armas.",
		"icono": "icono_placa.png",
	},
	{
		"id": "gorra_visera",
		"tipo": "pasivo",
		"nombre": "Bufanda de Barrio",
		"desc": "+14% área y alcance de tus ataques.",
		"icono": "icono_bufanda.png",
	},
	{
		"id": "iman_chafa",
		"tipo": "pasivo",
		"nombre": "Billete de a $2",
		"desc": "+25% radio de atracción para recoger monedas XP.",
		"icono": "icono_billete_2.png",
	},
	{
		"id": "lente_mira",
		"tipo": "pasivo",
		"nombre": "Libreta Táctica",
		"desc": "+12% probabilidad de golpe crítico y +15% daño crítico.",
		"icono": "icono_libreta.png",
	},
	{
		"id": "cafe_cargado",
		"tipo": "pasivo",
		"nombre": "Café Cargado",
		"desc": "+12% de cadencia y −8% de recarga de escopeta por nivel.",
		"icono": "icono_raptor.png",
	},
]

var opciones_actuales: Array[Dictionary] = []

# Con varias elecciones pendientes el menú se reabre en el mismo frame y Boton1 queda bajo
# el cursor: el segundo clic de un doble clic elegía también en el menú nuevo. Se descartan
# los clics de mouse de los primeros ms tras abrir (Time avanza aunque el juego esté en
# pausa) y, siempre, los que Godot marca como double_click (un segundo clic lento, por
# ejemplo a 400 ms, ya pasa la guarda de tiempo). Se filtra en _input, antes que la GUI, y
# solo el mouse: seleccionar_mejora() y pressed.emit() (Happy Hour, pruebas) y el teclado
# no pasan por aquí.
const GUARDA_CLIC_MS := 350
var _abierto_en_ms := -GUARDA_CLIC_MS

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	hide()

func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventMouseButton) or not event.pressed:
		return
	if event.double_click or Time.get_ticks_msec() - _abierto_en_ms < GUARDA_CLIC_MS:
		get_viewport().set_input_as_handled()

func abrir_mejoras(jugador: Node = null) -> void:
	_generar_opciones(jugador, jugador == null or jugador.recarga_escopeta > 0.35)

func abrir(permitir_recarga: bool = true) -> void:
	var jugador := get_tree().get_first_node_in_group("jugador")
	_generar_opciones(jugador, permitir_recarga)

func _generar_opciones(jugador: Node, permitir_recarga: bool) -> void:
	opciones_actuales.clear()

	var armas_eq: Array = jugador.get("armas_equipadas") if jugador != null and "armas_equipadas" in jugador else []
	var pasivos_eq: Array = jugador.get("pasivos_equipados") if jugador != null and "pasivos_equipados" in jugador else []
	var niveles_a: Dictionary = jugador.get("niveles_armas") if jugador != null and "niveles_armas" in jugador else {}
	var niveles_p: Dictionary = jugador.get("niveles_pasivos") if jugador != null and "niveles_pasivos" in jugador else {}

	var candidatas: Array[Dictionary] = []
	for item in CATALOGO_MEJORAS:
		var id: String = str(item["id"])
		var tipo: String = str(item["tipo"])
		if not permitir_recarga and id == "escopeta_recarga":
			continue

		if tipo == "arma":
			var ya_tiene := armas_eq.has(id)
			if not ya_tiene and armas_eq.size() >= 5:
				continue
			var nv_actual := int(niveles_a.get(id, 0))
			if nv_actual >= 8:
				continue
			var copia := item.duplicate(true)
			copia["titulo_final"] = "%s (NV %d → %d)" % [item["nombre"], nv_actual, nv_actual + 1] if ya_tiene else "%s [NUEVA ARMA]" % item["nombre"]
			candidatas.append(copia)

		elif tipo == "pasivo":
			var ya_tiene_p := pasivos_eq.has(id)
			if not ya_tiene_p and pasivos_eq.size() >= 5:
				continue
			var nv_p := int(niveles_p.get(id, 0))
			if nv_p >= 5:
				continue
			var copia_p := item.duplicate(true)
			copia_p["titulo_final"] = "%s (NV %d → %d)" % [item["nombre"], nv_p, nv_p + 1] if ya_tiene_p else "%s [PASIVO]" % item["nombre"]
			candidatas.append(copia_p)

		else:
			var copia_e := item.duplicate(true)
			copia_e["titulo_final"] = str(item["nombre"])
			candidatas.append(copia_e)

	candidatas.shuffle()
	# Restar las elecciones pendientes también reconoce la primera si se ganan varios niveles juntos.
	if jugador != null and "nivel_actual" in jugador and "elecciones_pendientes" in jugador \
			and jugador.elecciones_pendientes > 0 and jugador.nivel_actual - jugador.elecciones_pendientes == 1 \
			and not armas_eq.has("taser"):
		var indice_taser := candidatas.find_custom(func(opcion): return opcion["id"] == "taser")
		if indice_taser >= 0:
			candidatas.push_front(candidatas.pop_at(indice_taser))
	for i in range(mini(3, candidatas.size())):
		opciones_actuales.append(candidatas[i])

	_pintar_tarjetas()
	_abierto_en_ms = Time.get_ticks_msec()
	show()
	var btn1 := get_node_or_null("VBoxContainer/Boton1") as Control
	if btn1 != null and btn1.visible:
		btn1.grab_focus()

func _obtener_texture_rect_boton(hbox: Node) -> TextureRect:
	for hijo in hbox.get_children():
		if hijo is TextureRect:
			return hijo as TextureRect
	var nuevo := TextureRect.new()
	nuevo.name = "TextureRect"
	hbox.add_child(nuevo)
	hbox.move_child(nuevo, 0)
	return nuevo

func _pintar_tarjetas() -> void:
	for i in range(3):
		var boton := get_node_or_null("VBoxContainer/Boton%d" % (i + 1)) as Control
		if boton == null:
			continue
		boton.visible = i < opciones_actuales.size()
		if not boton.visible:
			continue

		var op: Dictionary = opciones_actuales[i]
		var lbl_titulo := boton.get_node_or_null("HBoxContainer/VBoxContainer/Titulo") as Label
		var lbl_desc := boton.get_node_or_null("HBoxContainer/VBoxContainer/Desc") as Label
		if lbl_titulo != null:
			lbl_titulo.text = str(op.get("titulo_final", op["nombre"]))
		if lbl_desc != null:
			lbl_desc.text = str(op["desc"])

		var hbox := boton.get_node_or_null("HBoxContainer")
		if hbox != null:
			var icon_rect := _obtener_texture_rect_boton(hbox)
			icon_rect.custom_minimum_size = Vector2(72, 72)
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var ruta_tex := RUTA_ICONS + str(op.get("icono", ""))
			icon_rect.texture = load(ruta_tex) as Texture2D if ResourceLoader.exists(ruta_tex) else null

func seleccionar_mejora(indice: int) -> bool:
	if not visible or indice < 0 or indice >= opciones_actuales.size():
		return false
	var id_elegido: String = str(opciones_actuales[indice]["id"])
	hide()
	mejora_seleccionada.emit(id_elegido)
	return true

func _on_boton_1_pressed() -> void:
	seleccionar_mejora(0)

func _on_boton_2_pressed() -> void:
	seleccionar_mejora(1)

func _on_boton_3_pressed() -> void:
	seleccionar_mejora(2)

func _on_button_pressed() -> void:
	deshacer_solicitado.emit()
