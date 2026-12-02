extends CharacterBody2D

<<<<<<< Updated upstream
var speed = 300.0
var vida = 100 
var vida_maxima = 100 
var bala_escena = preload("res://bala.tscn")
=======
signal murio
signal mejora_confirmada(id: int)
var _confirmaciones_mejora: int = 0

const ActionHistoryStackScript = preload("res://scripts/algorithms/action_history_stack.gd")

const RUTAS_BUSQUEDA_COMBAT: Array[String] = [
	"res://assets/sprites/combat/",
	"res://assets/sprites/",
	"res://assets/maps/want_a_soda_sprites_godot4_2x-v2/",
	"res://assets/maps/"
]

# Configuración exacta por tira según el manifiesto 2x (V = 1)
const SPEC_TIRAS := {
	"anim_machete.png": {
		"hframes": 4, "fps": 15.0, "loop": false, "scale_1x": 0.5, "orienta_dir": true, "glow": true
	},
	"anim_taser.png": {
		"hframes": 4, "fps": 16.0, "loop": true, "scale_1x": 0.5, "orienta_dir": false, "glow": true
	},
	"anim_garrafon.png": {
		"hframes": 4, "fps": 11.0, "loop": false, "scale_1x": 0.5, "orienta_dir": false, "glow": false
	},
	"anim_botella_cana.png": {
		"hframes": 4, "fps": 11.0, "loop": true, "scale_1x": 0.5, "orienta_dir": false, "glow": false
	},
	"anim_explosion_cana.png": {
		"hframes": 4, "fps": 13.0, "loop": false, "scale_1x": 0.5, "orienta_dir": false, "glow": true
	},
	"anim_piedra.png": {
		"hframes": 4, "fps": 13.0, "loop": true, "scale_1x": 0.5, "orienta_dir": true, "glow": false
	},
	"anim_capirucho.png": {
		"hframes": 4, "fps": 11.0, "loop": true, "scale_1x": 0.5, "orienta_dir": false, "glow": false
	},
	"anim_bala_escopeta.png": {
		"hframes": 2, "fps": 14.0, "loop": true, "scale_1x": 0.5, "orienta_dir": true, "glow": true
	}
}

const CAPACIDAD_MAXIMA: int = 10
const LIMITE_ARMAS: int = 5
const LIMITE_PASIVOS: int = 5

var speed: float = 300.0
var vida: int = 100
var vida_maxima: int = 100
var derrotado: bool = false
@export var intervalo_dano_contacto: float = 0.4
var _contacto_proximo_en: float = 0.0
var bala_escena: PackedScene = preload("res://bala.tscn")
var dano_escopeta: int = 15
var recarga_escopeta: float = 2.0
@export var alcance_escopeta: float = 500.0

var historial_build = ActionHistoryStackScript.new()
var ultimo_mensaje_build: String = "Escopeta base activa | Armas: 0/5"
var elecciones_pendientes: int = 0
const NIVEL_MAXIMO: int = 20
>>>>>>> Stashed changes

# --- INVENTARIO DEL JUGADOR (Escopeta es base; máx 5 armas extra + 5 pasivos) ---
var armas_equipadas: Array[String] = []
var pasivos_equipados: Array[String] = []
var niveles_items: Dictionary = {"escopeta": 1}

# Multiplicadores globales de los pasivos
var mult_dano: float = 1.0
var mult_recarga: float = 1.0
var mult_area: float = 1.0
var mult_xp: float = 1.0
var reduccion_dano: float = 0.0
var prob_critico: float = 0.05
var regen_vida_seg: float = 0.0
var _acumulador_regen: float = 0.0

# Temporizadores y nodos de las armas adicionales
var _cd_machete: float = 0.0
var _cd_taser: float = 0.0
var _cd_garrafon: float = 0.0
var _cd_cana_rica: float = 0.0
var _cd_resortera: float = 0.0
var _ultima_direccion: Vector2 = Vector2.RIGHT

var _pivote_capirucho: Node2D
var _angulo_capirucho: float = 0.0
var _cd_golpe_capirucho: Dictionary = {}
var _cache_texturas_armas: Dictionary = {}

# Variables de XP y Nivel
var xp_actual: int = 0
var nivel_actual: int = 1
var xp_para_siguiente_nivel: int = 5

func _ready() -> void:
	add_to_group("jugador")
	_desactivar_armas_preinstaladas()

	$BarraVida.max_value = vida_maxima
	$BarraVida.value = vida
<<<<<<< Updated upstream
=======
	$TimerEscopeta.wait_time = recarga_escopeta * mult_recarga

	_pivote_capirucho = Node2D.new()
	_pivote_capirucho.name = "PivoteCapirucho"
	add_child(_pivote_capirucho)

	var menu: Node = get_node_or_null("../MenuNivel")
	if menu:
		menu.mejora_seleccionada.connect(_on_mejora_seleccionada)
		menu.deshacer_solicitado.connect(deshacer_ultima_mejora)

>>>>>>> Stashed changes
	actualizar_hud_xp()

<<<<<<< Updated upstream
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
=======
func _cargar_textura_arma(nombre_archivo: String) -> Texture2D:
	if _cache_texturas_armas.has(nombre_archivo):
		return _cache_texturas_armas[nombre_archivo]

	var tex: Texture2D = null
	for carpeta in RUTAS_BUSQUEDA_COMBAT:
		var ruta := carpeta + nombre_archivo
		if ResourceLoader.exists(ruta):
			tex = load(ruta) as Texture2D
			break

	_cache_texturas_armas[nombre_archivo] = tex
	return tex

func _crear_sprite_tira(nombre_archivo: String, multiplicador_escala: float = 1.0) -> Sprite2D:
	var tex := _cargar_textura_arma(nombre_archivo)
	if tex == null:
		return null

	var spec: Dictionary = SPEC_TIRAS.get(nombre_archivo, {
		"hframes": 4, "fps": 12.0, "loop": true, "scale_1x": 0.5, "orienta_dir": false, "glow": false
	})

	var sp := Sprite2D.new()
	sp.texture = tex
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.hframes = int(spec.get("hframes", 4))
	sp.vframes = 1
	sp.frame = 0

	var base_scale: float = float(spec.get("scale_1x", 0.5)) * multiplicador_escala
	sp.scale = Vector2(base_scale, base_scale)

	if bool(spec.get("glow", false)):
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		sp.material = mat

	sp.set_meta("archivo_tira", nombre_archivo)
	sp.set_meta("fps", float(spec.get("fps", 12.0)))
	sp.set_meta("loop", bool(spec.get("loop", true)))
	sp.set_meta("timer_frame", 0.0)
	sp.set_meta("terminado", false)
	return sp

func _reproducir_tira_una_vez(sp: Sprite2D) -> void:
	if sp == null or not is_instance_valid(sp):
		return
	var fps: float = float(sp.get_meta("fps", 12.0))
	var total: int = maxi(1, sp.hframes)
	var duracion_cuadro: float = 1.0 / maxf(1.0, fps)

	var tw := sp.create_tween()
	for f in range(1, total):
		tw.tween_interval(duracion_cuadro)
		tw.tween_property(sp, "frame", f, 0.0)
	tw.tween_interval(duracion_cuadro)
	tw.tween_callback(sp.queue_free)

func _avanzar_tira_en_loop(sp: Sprite2D, delta: float) -> void:
	if sp == null or not is_instance_valid(sp):
		return
	var fps: float = float(sp.get_meta("fps", 12.0))
	var total: int = maxi(1, sp.hframes)
	if total <= 1:
		return
	var t: float = float(sp.get_meta("timer_frame", 0.0)) + delta
	var paso: float = 1.0 / maxf(1.0, fps)
	while t >= paso:
		t -= paso
		sp.frame = (sp.frame + 1) % total
	sp.set_meta("timer_frame", t)

func _desactivar_armas_preinstaladas() -> void:
	var raiz_escena: Node = get_parent()
	if raiz_escena == null:
		raiz_escena = self

	var pila: Array[Node] = [raiz_escena]
	while pila.size() > 0:
		var nodo: Node = pila.pop_back()
		for hijo in nodo.get_children():
			pila.append(hijo)

		if nodo == self or nodo == raiz_escena:
			continue

		var nombre_bajo: String = nodo.name.to_lower()
		if "taser" in nombre_bajo or "laser" in nombre_bajo or "lazer" in nombre_bajo:
			if nodo is CanvasItem:
				nodo.visible = false
			nodo.process_mode = Node.PROCESS_MODE_DISABLED
			for sub in nodo.get_children():
				if sub is Timer:
					sub.stop()

func _physics_process(delta: float) -> void:
	_contacto_proximo_en = maxf(0.0, _contacto_proximo_en - delta)
	if derrotado:
		return

	var direction: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if direction.length() > 0.05:
		_ultima_direccion = direction.normalized()

	velocity = direction * speed
	move_and_slide()
>>>>>>> Stashed changes

	if direction.length() > 0:
		$AnimatedSprite2D.play("caminar")
		if direction.x != 0:
			$AnimatedSprite2D.flip_h = direction.x < 0
	else:
		$AnimatedSprite2D.stop()
		$AnimatedSprite2D.frame = 0

<<<<<<< Updated upstream
func recibir_dano(cantidad):
	vida -= cantidad
	$BarraVida.value = vida
	
=======
	_procesar_regeneracion(delta)
	_procesar_armas_extra(delta)

func _procesar_regeneracion(delta: float) -> void:
	if regen_vida_seg <= 0.0 or vida >= vida_maxima:
		return
	_acumulador_regen += regen_vida_seg * delta
	if _acumulador_regen >= 1.0:
		var curacion: int = int(_acumulador_regen)
		_acumulador_regen -= float(curacion)
		vida = mini(vida_maxima, vida + curacion)
		$BarraVida.value = vida
		actualizar_hud_vida()

func _procesar_armas_extra(delta: float) -> void:
	if "machete" in armas_equipadas:
		_cd_machete -= delta
		if _cd_machete <= 0.0:
			var nv: int = int(niveles_items.get("machete", 1))
			_cd_machete = maxf(0.45, 1.35 * mult_recarga)
			_atacar_machete(nv)

	if "taser" in armas_equipadas:
		_cd_taser -= delta
		if _cd_taser <= 0.0:
			var nv: int = int(niveles_items.get("taser", 1))
			_cd_taser = maxf(0.55, 1.75 * mult_recarga)
			_atacar_taser(nv)

	if "garrafon" in armas_equipadas:
		_cd_garrafon -= delta
		if _cd_garrafon <= 0.0:
			var nv: int = int(niveles_items.get("garrafon", 1))
			_cd_garrafon = maxf(0.80, 2.35 * mult_recarga)
			_atacar_garrafon(nv)

	if "cana_rica" in armas_equipadas:
		_cd_cana_rica -= delta
		if _cd_cana_rica <= 0.0:
			var nv: int = int(niveles_items.get("cana_rica", 1))
			_cd_cana_rica = maxf(0.50, 1.45 * mult_recarga)
			_atacar_cana_rica(nv)

	if "resortera" in armas_equipadas:
		_cd_resortera -= delta
		if _cd_resortera <= 0.0:
			var nv: int = int(niveles_items.get("resortera", 1))
			_cd_resortera = maxf(0.32, 0.90 * mult_recarga)
			_atacar_resortera(nv)

	if "capirucho" in armas_equipadas:
		var nv: int = int(niveles_items.get("capirucho", 1))
		_procesar_capirucho(delta, nv)

# ===========================================================================
# IMPLEMENTACIÓN REAL DE LAS NUEVAS ARMAS CON TIRAS DE SPRITES 2X
# ===========================================================================

func _atacar_machete(nv: int) -> void:
	var rango: float = (135.0 + float(nv) * 18.0) * mult_area
	var dano: int = _calcular_dano_final(18 + (nv - 1) * 8)
	var objetivo: Node2D = _buscar_enemigo_cercano(rango * 1.4)
	var dir: Vector2 = _ultima_direccion
	if objetivo != null:
		dir = global_position.direction_to(objetivo.global_position)

	var esc_tajo: float = (1.35 + float(nv - 1) * 0.14) * mult_area
	var visual_machete := _crear_sprite_tira("anim_machete.png", esc_tajo)
	if visual_machete != null:
		visual_machete.global_position = global_position + dir * 46.0
		visual_machete.rotation = dir.angle()
		get_parent().add_child(visual_machete)
		_reproducir_tira_una_vez(visual_machete)

	for enemigo in get_tree().get_nodes_in_group("enemigo"):
		if not is_instance_valid(enemigo) or enemigo.is_queued_for_deletion():
			continue
		var dist: float = global_position.distance_to(enemigo.global_position)
		if dist <= rango:
			var hacia_enemigo: Vector2 = global_position.direction_to(enemigo.global_position)
			if dir.dot(hacia_enemigo) >= 0.15 or dist <= 55.0:
				_aplicar_dano_enemigo(enemigo, dano, hacia_enemigo * 26.0)

func _atacar_taser(nv: int) -> void:
	var rango_salto: float = 280.0 * mult_area
	var max_saltos: int = 2 + nv
	var dano: int = _calcular_dano_final(12 + (nv - 1) * 5)

	var actual: Node2D = _buscar_enemigo_cercano(rango_salto * 1.3)
	if actual == null:
		return

	var golpeados: Array[Node] = []
	var origen: Vector2 = global_position

	for _i in range(max_saltos):
		if actual == null or not is_instance_valid(actual):
			break
		golpeados.append(actual)
		_dibujar_rayo_taser(origen, actual.global_position)
		_aplicar_dano_enemigo(actual, dano, Vector2.ZERO)
		origen = actual.global_position

		var siguiente: Node2D = null
		var mejor_dist: float = rango_salto
		for candidato in get_tree().get_nodes_in_group("enemigo"):
			if candidato in golpeados or not is_instance_valid(candidato) or candidato.is_queued_for_deletion():
				continue
			var d: float = origen.distance_to(candidato.global_position)
			if d < mejor_dist:
				mejor_dist = d
				siguiente = candidato
		actual = siguiente

func _dibujar_rayo_taser(desde: Vector2, hasta: Vector2) -> void:
	var linea: Line2D = Line2D.new()
	linea.width = 4.0
	linea.default_color = Color("#38bdf8")
	var medio: Vector2 = (desde + hasta) * 0.5 + Vector2(randf_range(-16.0, 16.0), randf_range(-16.0, 16.0))
	linea.add_point(desde)
	linea.add_point(medio)
	linea.add_point(hasta)
	get_parent().add_child(linea)

	var destello := _crear_sprite_tira("anim_taser.png", 1.1)
	if destello != null:
		destello.global_position = hasta
		destello.rotation = desde.direction_to(hasta).angle()
		get_parent().add_child(destello)
		_reproducir_tira_una_vez(destello)

	var tw: Tween = linea.create_tween()
	tw.tween_property(linea, "modulate:a", 0.0, 0.20)
	tw.tween_callback(linea.queue_free)

func _atacar_garrafon(nv: int) -> void:
	var radio: float = (145.0 + float(nv) * 24.0) * mult_area
	var dano: int = _calcular_dano_final(15 + (nv - 1) * 7)

	# Sube este multiplicador visual para que cubra mejor el radio real de daño
	var esc_ola: float = (3.4 + float(nv - 1) * 0.35) * mult_area
	var sprite_garrafon := _crear_sprite_tira("anim_garrafon.png", esc_ola)
	if sprite_garrafon != null:
		sprite_garrafon.global_position = global_position
		get_parent().add_child(sprite_garrafon)
		_reproducir_tira_una_vez(sprite_garrafon)

	for enemigo in get_tree().get_nodes_in_group("enemigo"):
		if not is_instance_valid(enemigo) or enemigo.is_queued_for_deletion():
			continue
		var dist: float = global_position.distance_to(enemigo.global_position)
		if dist <= radio:
			var empuje: Vector2 = global_position.direction_to(enemigo.global_position) * 34.0
			_aplicar_dano_enemigo(enemigo, dano, empuje)

func _atacar_cana_rica(nv: int) -> void:
	var objetivo: Node2D = _buscar_enemigo_cercano(460.0 * mult_area)
	if objetivo == null:
		return

	var dano: int = _calcular_dano_final(16 + (nv - 1) * 7)
	var radio_explosion: float = 85.0 * mult_area
	var destino: Vector2 = objetivo.global_position

	var botella := _crear_sprite_tira("anim_botella_cana.png", 1.05)
	if botella == null:
		return

	botella.global_position = global_position
	get_parent().add_child(botella)

	var tw: Tween = botella.create_tween()
	tw.tween_property(botella, "global_position", destino, 0.26)
	tw.tween_callback(_on_botella_impacta.bind(botella, destino, radio_explosion, dano))

	var anim_tw := botella.create_tween().set_loops(3)
	for f in range(4):
		anim_tw.tween_property(botella, "frame", f, 0.0)
		anim_tw.tween_interval(0.06)

func _on_botella_impacta(botella: Node2D, destino: Vector2, radio_explosion: float, dano: int) -> void:
	if is_instance_valid(botella):
		botella.queue_free()
	_explotar_cana_rica(destino, radio_explosion, dano)

func _explotar_cana_rica(centro_exp: Vector2, radio: float, dano: int) -> void:
	if not is_inside_tree() or get_parent() == null:
		return

	var sprite_exp := _crear_sprite_tira("anim_explosion_cana.png", 1.35 * mult_area)
	if sprite_exp != null:
		sprite_exp.global_position = centro_exp
		get_parent().add_child(sprite_exp)
		_reproducir_tira_una_vez(sprite_exp)

	for enemigo in get_tree().get_nodes_in_group("enemigo"):
		if not is_instance_valid(enemigo) or enemigo.is_queued_for_deletion():
			continue
		if centro_exp.distance_to(enemigo.global_position) <= radio:
			_aplicar_dano_enemigo(enemigo, dano, centro_exp.direction_to(enemigo.global_position) * 18.0)

func _atacar_resortera(nv: int) -> void:
	var objetivo: Node2D = _buscar_enemigo_cercano(620.0 * mult_area)
	if objetivo == null:
		return

	var dano: int = _calcular_dano_final(11 + (nv - 1) * 5, 0.25)
	var piedra := _crear_sprite_tira("anim_piedra.png", 1.15)
	if piedra == null:
		return

	piedra.global_position = global_position
	piedra.rotation = global_position.direction_to(objetivo.global_position).angle()
	get_parent().add_child(piedra)

	var tw: Tween = piedra.create_tween()
	tw.tween_property(piedra, "global_position", objetivo.global_position, 0.14)
	tw.tween_callback(_on_piedra_impacta.bind(piedra, objetivo, dano))

	var anim_tw := piedra.create_tween().set_loops(2)
	for f in range(4):
		anim_tw.tween_property(piedra, "frame", f, 0.0)
		anim_tw.tween_interval(0.05)

func _on_piedra_impacta(piedra: Node2D, objetivo: Node2D, dano: int) -> void:
	if is_instance_valid(piedra):
		piedra.queue_free()
	if is_instance_valid(objetivo) and not objetivo.is_queued_for_deletion():
		var emp: Vector2 = global_position.direction_to(objetivo.global_position) * 20.0
		_aplicar_dano_enemigo(objetivo, dano, emp)

func _procesar_capirucho(delta: float, nv: int) -> void:
	var cantidad: int = mini(5, 1 + nv)
	if _pivote_capirucho.get_child_count() != cantidad:
		for c in _pivote_capirucho.get_children():
			c.queue_free()
		for i in range(cantidad):
			var cap := _crear_sprite_tira("anim_capirucho.png", 1.2)
			if cap != null:
				cap.frame = i % 4
				cap.set_meta("timer_frame", float(i) * 0.04)
				_pivote_capirucho.add_child(cap)

	_angulo_capirucho += delta * 4.5
	var radio_orbita: float = 96.0 * mult_area
	var dano: int = _calcular_dano_final(10 + (nv - 1) * 5)
	var ahora: float = Time.get_ticks_msec() / 1000.0

	var hijos: Array[Node] = _pivote_capirucho.get_children()
	for i in range(hijos.size()):
		var cap: Node2D = hijos[i] as Node2D
		var ang: float = _angulo_capirucho + (TAU * float(i) / float(hijos.size()))
		cap.position = Vector2.from_angle(ang) * radio_orbita
		cap.rotation = ang + PI * 0.5

		if cap is Sprite2D:
			_avanzar_tira_en_loop(cap as Sprite2D, delta)

		for enemigo in get_tree().get_nodes_in_group("enemigo"):
			if not is_instance_valid(enemigo) or enemigo.is_queued_for_deletion():
				continue
			if cap.global_position.distance_to(enemigo.global_position) <= 32.0:
				var id_en: int = enemigo.get_instance_id()
				var ultimo: float = float(_cd_golpe_capirucho.get(id_en, 0.0))
				if ahora - ultimo >= 0.45:
					_cd_golpe_capirucho[id_en] = ahora
					_aplicar_dano_enemigo(enemigo, dano, global_position.direction_to(enemigo.global_position) * 14.0)

func _buscar_enemigo_cercano(rango_max: float) -> Node2D:
	var cercano: Node2D = null
	var min_dist: float = rango_max
	for enemigo in get_tree().get_nodes_in_group("enemigo"):
		if not is_instance_valid(enemigo) or enemigo.is_queued_for_deletion():
			continue
		var d: float = global_position.distance_to(enemigo.global_position)
		if d < min_dist:
			min_dist = d
			cercano = enemigo
	return cercano

func _calcular_dano_final(base: int, bonus_crit: float = 0.0) -> int:
	var total: float = float(base) * mult_dano
	if randf() < (prob_critico + bonus_crit):
		total *= 2.0
	return maxi(1, int(round(total)))

func _aplicar_dano_enemigo(enemigo: Node2D, cantidad: int, empuje: Vector2) -> void:
	if not is_instance_valid(enemigo) or enemigo.is_queued_for_deletion():
		return

	if empuje.length() > 0.0:
		enemigo.global_position += empuje

	for metodo in ["recibir_dano", "take_damage", "recibir_danio", "danar"]:
		if enemigo.has_method(metodo):
			enemigo.call(metodo, cantidad)
			return

	for prop in ["vida", "hp", "salud"]:
		var val = enemigo.get(prop)
		if val is int or val is float:
			enemigo.set(prop, max(0, val - cantidad))
			if val - cantidad <= 0:
				enemigo.queue_free()
			return

# ===========================================================================
# DAÑO RECIBIDO, EXPERIENCIA E INVENTARIO DE MEJORAS
# ===========================================================================

func recibir_dano_contacto(cantidad: int) -> bool:
	if derrotado or cantidad <= 0 or _contacto_proximo_en > 0.0:
		return false
	_contacto_proximo_en = maxf(intervalo_dano_contacto, 0.01)
	recibir_dano(cantidad)
	return true

func recibir_dano(cantidad: int) -> void:
	if derrotado or cantidad <= 0:
		return
	var dano_final: int = maxi(1, int(round(float(cantidad) * (1.0 - reduccion_dano))))
	vida = maxi(0, vida - dano_final)
	$BarraVida.value = vida
	actualizar_hud_vida()

>>>>>>> Stashed changes
	$AnimatedSprite2D.modulate = Color(1, 0, 0)
	var tween: Tween = create_tween()
	tween.tween_property($AnimatedSprite2D, "modulate", Color(1, 1, 1), 0.2)

	if vida <= 0:
		print("¡Amado Neftalí fue derrotado!")

<<<<<<< Updated upstream
# --- SISTEMA DE EXPERIENCIA Y FÓRMULA OFICIAL ---
func ganar_xp(cantidad):
	xp_actual += cantidad
=======
func ganar_xp(cantidad: int) -> void:
	if derrotado or cantidad <= 0 or nivel_actual >= NIVEL_MAXIMO:
		return
	var xp_ganada: int = maxi(1, int(round(float(cantidad) * mult_xp)))
	xp_actual += xp_ganada
	while nivel_actual < NIVEL_MAXIMO and xp_actual >= xp_para_siguiente_nivel:
		xp_actual -= xp_para_siguiente_nivel
		subir_nivel()
	if nivel_actual >= NIVEL_MAXIMO:
		xp_actual = 0
>>>>>>> Stashed changes
	actualizar_hud_xp()
	
	if xp_actual >= xp_para_siguiente_nivel:
		subir_nivel()

func subir_nivel() -> void:
	nivel_actual += 1
<<<<<<< Updated upstream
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
=======
	elecciones_pendientes += 1
	xp_para_siguiente_nivel = 5 + 10 * (nivel_actual - 1)
	actualizar_hud_xp()

func _abrir_mejora_pendiente() -> void:
	if elecciones_pendientes <= 0 or not is_inside_tree():
		return
	var menu: Node = get_node_or_null("../MenuNivel")
	if menu == null or menu.visible:
		return
	var panel_arboles: Node = get_node_or_null("../HUD/PanelArboles")
	if panel_arboles != null and panel_arboles.visible:
		panel_arboles._cerrar()
	menu.abrir(recarga_escopeta > 0.5)
	_establecer_pausa_mejora(true)

func _on_mejora_seleccionada(tipo: String) -> void:
	if elecciones_pendientes <= 0 or not aplicar_mejora(tipo):
		return
	elecciones_pendientes -= 1
	_confirmaciones_mejora += 1
	mejora_confirmada.emit(_confirmaciones_mejora)
	var menu: Node = get_node_or_null("../MenuNivel")
	if menu == null:
		return
	if elecciones_pendientes > 0:
		menu.abrir(recarga_escopeta > 0.5)
	else:
		menu.hide()
		_establecer_pausa_mejora(false)

func _establecer_pausa_mejora(activa: bool) -> void:
	var controlador: Node = get_node_or_null("../CheckpointController")
	if controlador != null:
		controlador.establecer_pausa_mejora(activa)
	else:
		get_tree().paused = activa

func obtener_build() -> Dictionary:
	return {
		"dano_escopeta": dano_escopeta,
		"recarga_escopeta": recarga_escopeta,
		"speed": speed,
		"vida_maxima": vida_maxima,
		"mult_dano": mult_dano,
		"mult_recarga": mult_recarga,
		"mult_area": mult_area,
		"mult_xp": mult_xp,
		"reduccion_dano": reduccion_dano,
		"prob_critico": prob_critico,
		"regen_vida_seg": regen_vida_seg,
		"armas_equipadas": armas_equipadas.duplicate(),
		"pasivos_equipados": pasivos_equipados.duplicate(),
		"niveles_items": niveles_items.duplicate(true)
	}

func aplicar_mejora(tipo: String) -> bool:
	if tipo == "dano":
		tipo = "escopeta"
	elif tipo == "recarga":
		tipo = "raptor"
	elif tipo == "velocidad":
		tipo = "botas"

	var armas_extra_catalogo: Array[String] = ["machete", "taser", "garrafon", "cana_rica", "resortera", "capirucho"]
	var pasivos_catalogo: Array[String] = ["rancheras", "botas", "chaleco", "bufanda", "raptor", "placa", "jugo_naranja", "billete_2", "libreta"]

	var es_escopeta_base: bool = (tipo == "escopeta")
	var es_arma_extra: bool = tipo in armas_extra_catalogo
	var es_pasivo: bool = tipo in pasivos_catalogo

	if not es_escopeta_base and not es_arma_extra and not es_pasivo:
		ultimo_mensaje_build = "Mejora desconocida: " + tipo
		actualizar_hud_build()
		return false

	if es_arma_extra and not (tipo in armas_equipadas) and armas_equipadas.size() >= LIMITE_ARMAS:
		ultimo_mensaje_build = "Ya tienes el máximo de 5 armas adicionales"
		actualizar_hud_build()
		return false
	if es_pasivo and not (tipo in pasivos_equipados) and pasivos_equipados.size() >= LIMITE_PASIVOS:
		ultimo_mensaje_build = "Ya tienes el máximo de 5 pasivos"
		actualizar_hud_build()
		return false

	historial_build.push(obtener_build())

	if es_arma_extra and not (tipo in armas_equipadas):
		armas_equipadas.append(tipo)
	if es_pasivo and not (tipo in pasivos_equipados):
		pasivos_equipados.append(tipo)

	var nv_nuevo: int = int(niveles_items.get(tipo, 0)) + 1
	niveles_items[tipo] = nv_nuevo

	match tipo:
		"escopeta":
			if nv_nuevo > 1:
				dano_escopeta += 6
			ultimo_mensaje_build = "Escopeta base Nv.%d (Daño: %d)" % [nv_nuevo, dano_escopeta]
		"machete":
			_cd_machete = 0.0
			ultimo_mensaje_build = "Machete Nv.%d equipado" % nv_nuevo
		"taser":
			_cd_taser = 0.0
			ultimo_mensaje_build = "Taser Nv.%d equipado" % nv_nuevo
		"garrafon":
			_cd_garrafon = 0.0
			ultimo_mensaje_build = "Garrafón de Agua Nv.%d equipado" % nv_nuevo
		"cana_rica":
			_cd_cana_rica = 0.0
			ultimo_mensaje_build = "Caña Rica Nv.%d equipada" % nv_nuevo
		"resortera":
			_cd_resortera = 0.0
			ultimo_mensaje_build = "Resortera Nv.%d equipada" % nv_nuevo
		"capirucho":
			ultimo_mensaje_build = "Un Capirucho Nv.%d equipado" % nv_nuevo
		"rancheras":
			mult_dano += 0.20 if nv_nuevo == 1 else 0.15
			ultimo_mensaje_build = "Rancheras Nv.%d (Daño x%.2f)" % [nv_nuevo, mult_dano]
		"botas":
			speed *= 1.20 if nv_nuevo == 1 else 1.15
			ultimo_mensaje_build = "Botas Timberland Nv.%d (Vel: %.0f)" % [nv_nuevo, speed]
		"chaleco":
			var extra_hp: int = 30 if nv_nuevo == 1 else 25
			vida_maxima += extra_hp
			vida = mini(vida_maxima, vida + extra_hp)
			reduccion_dano = minf(0.65, reduccion_dano + 0.08)
			$BarraVida.max_value = vida_maxima
			$BarraVida.value = vida
			actualizar_hud_vida()
			ultimo_mensaje_build = "Chaleco Nv.%d (Vida Máx: %d)" % [nv_nuevo, vida_maxima]
		"bufanda":
			mult_xp += 0.25 if nv_nuevo == 1 else 0.20
			mult_area += 0.10
			ultimo_mensaje_build = "Bufanda del FAS Nv.%d (XP x%.2f)" % [nv_nuevo, mult_xp]
		"raptor":
			mult_recarga = maxf(0.35, mult_recarga * (0.82 if nv_nuevo == 1 else 0.88))
			recarga_escopeta = maxf(0.45, recarga_escopeta * 0.85)
			$TimerEscopeta.wait_time = recarga_escopeta * mult_recarga
			ultimo_mensaje_build = "Raptor Nv.%d (Recarga x%.2f)" % [nv_nuevo, mult_recarga]
		"placa":
			reduccion_dano = minf(0.70, reduccion_dano + (0.20 if nv_nuevo == 1 else 0.12))
			ultimo_mensaje_build = "Placa de vigilante Nv.%d (-%d%% daño)" % [nv_nuevo, int(reduccion_dano * 100)]
		"jugo_naranja":
			vida = mini(vida_maxima, vida + 35)
			regen_vida_seg += 2.0 if nv_nuevo == 1 else 1.5
			$BarraVida.value = vida
			actualizar_hud_vida()
			ultimo_mensaje_build = "Caña Rica + Naranja Nv.%d (+%.1f HP/s)" % [nv_nuevo, regen_vida_seg]
		"billete_2":
			mult_xp += 0.25
			prob_critico = minf(0.80, prob_critico + 0.15)
			ultimo_mensaje_build = "Billete de $2 Nv.%d (Crítico %d%%)" % [nv_nuevo, int(prob_critico * 100)]
		"libreta":
			mult_area += 0.25 if nv_nuevo == 1 else 0.20
			ultimo_mensaje_build = "Libreta de invitados Nv.%d (Área x%.2f)" % [nv_nuevo, mult_area]

	var mundo: Node = get_parent()
	if mundo != null and "estado" in mundo and mundo.estado != null:
		mundo.estado.jugador["build"] = obtener_build()
	actualizar_hud_build()
	return true

func deshacer_ultima_mejora() -> bool:
	var previo: Dictionary = historial_build.pop()
	if previo.is_empty():
		ultimo_mensaje_build = "Undo: historial vacío (sin cambios)"
		actualizar_hud_build()
		return false

	dano_escopeta = int(previo["dano_escopeta"])
	recarga_escopeta = float(previo["recarga_escopeta"])
	speed = float(previo["speed"])
	vida_maxima = int(previo.get("vida_maxima", vida_maxima))
	vida = mini(vida, vida_maxima)
	mult_dano = float(previo.get("mult_dano", 1.0))
	mult_recarga = float(previo.get("mult_recarga", 1.0))
	mult_area = float(previo.get("mult_area", 1.0))
	mult_xp = float(previo.get("mult_xp", 1.0))
	reduccion_dano = float(previo.get("reduccion_dano", 0.0))
	prob_critico = float(previo.get("prob_critico", 0.05))
	regen_vida_seg = float(previo.get("regen_vida_seg", 0.0))

	armas_equipadas.assign(previo.get("armas_equipadas", []))
	pasivos_equipados.assign(previo.get("pasivos_equipados", []))
	niveles_items = previo.get("niveles_items", {"escopeta": 1}).duplicate(true)

	$BarraVida.max_value = vida_maxima
	$BarraVida.value = vida
	$TimerEscopeta.wait_time = recarga_escopeta * mult_recarga
	ultimo_mensaje_build = "Undo LIFO: build anterior restaurado"

	var mundo: Node = get_parent()
	if mundo != null and "estado" in mundo and mundo.estado != null:
		mundo.estado.jugador["build"] = obtener_build()
	actualizar_hud_build()
	actualizar_hud_vida()
	return true

func actualizar_hud_build() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var texto_build: Node = get_tree().current_scene.get_node_or_null("HUD/PanelCheckpoint/TextoBuild")
	if texto_build:
		texto_build.text = "ESCOPETA BASE + ARMAS (%d/5): %s | PASIVOS (%d/5): %s\n%s" % [
			armas_equipadas.size(),
			", ".join(armas_equipadas) if armas_equipadas.size() > 0 else "Ninguna",
			pasivos_equipados.size(),
			", ".join(pasivos_equipados) if pasivos_equipados.size() > 0 else "Ninguno",
			ultimo_mensaje_build
		]

func actualizar_hud_xp() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var barra_xp: Node = get_tree().current_scene.get_node_or_null("HUD/BarraXP")
>>>>>>> Stashed changes
	if barra_xp:
		barra_xp.max_value = xp_para_siguiente_nivel
		barra_xp.value = xp_actual
	var texto_nivel: Node = get_tree().current_scene.get_node_or_null("HUD/TextoNivel")
	if texto_nivel:
		texto_nivel.text = "Nivel: " + str(nivel_actual)

<<<<<<< Updated upstream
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
=======
func actualizar_hud_vida() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var texto_vida: Node = get_tree().current_scene.get_node_or_null("HUD/TextoVida")
	if texto_vida:
		texto_vida.text = "Vida: %d/%d" % [vida, vida_maxima]

func _on_timer_escopeta_timeout() -> void:
	if derrotado:
		return
	var enemigo_cercano: Node2D = _buscar_enemigo_cercano(alcance_escopeta * mult_area)
	if enemigo_cercano == null:
		return

	var nv_escopeta: int = int(niveles_items.get("escopeta", 1))
	var perdigones: int = 1 if nv_escopeta == 1 else (2 if nv_escopeta <= 3 else 3)
	var dir_base: Vector2 = global_position.direction_to(enemigo_cercano.global_position)
	var dano_bala: int = _calcular_dano_final(dano_escopeta)

	for i in range(perdigones):
		var offset_ang: float = 0.0
		if perdigones > 1:
			offset_ang = -0.14 + (0.28 * float(i) / float(perdigones - 1))
		var nueva_bala = bala_escena.instantiate()
		nueva_bala.dano = dano_bala
		get_parent().add_child(nueva_bala)
		nueva_bala.global_position = global_position
		nueva_bala.direction = dir_base.rotated(offset_ang)
		nueva_bala.objetivo = enemigo_cercano
>>>>>>> Stashed changes
