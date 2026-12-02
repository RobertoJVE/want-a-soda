extends CharacterBody2D

signal murio
signal mejora_confirmada(id: int)
var _confirmaciones_mejora := 0

const ActionHistoryStackScript = preload("res://scripts/algorithms/action_history_stack.gd")

const RUTAS_BUSQUEDA_COMBATE: Array[String] = [
	"res://assets/sprites/combat/",
	"res://assets/sprites/",
	"res://assets/maps/want_a_soda_sprites_godot4_2x-v2/",
	"res://assets/maps/"
]

# Configuración exacta por tira según el manifiesto 2x (V = 1)
const SPEC_TIRAS := {
	"anim_machete.png": {"cols": 4, "fps": 15.0, "loop": false, "esc": 1.35, "aditivo": false},
	"anim_taser.png": {"cols": 4, "fps": 16.0, "loop": false, "esc": 1.1, "aditivo": true},
	"anim_garrafon.png": {"cols": 4, "fps": 11.0, "loop": false, "esc": 1.0, "aditivo": false},
	"anim_botella_cana.png": {"cols": 4, "fps": 11.0, "loop": true, "esc": 1.05, "aditivo": false},
	"anim_explosion_cana.png": {"cols": 4, "fps": 13.0, "loop": false, "esc": 1.35, "aditivo": false},
	"anim_piedra.png": {"cols": 4, "fps": 13.0, "loop": true, "esc": 1.15, "aditivo": false},
	"anim_capirucho.png": {"cols": 4, "fps": 11.0, "loop": true, "esc": 1.2, "aditivo": false},
	"anim_bala_escopeta.png": {"cols": 2, "fps": 14.0, "loop": true, "esc": 1.0, "aditivo": false}
}

@export_group("Movimiento y Vida")
@export var speed: float = 300.0
var vida: int = 100
var vida_maxima: int = 100
var derrotado := false
@export var intervalo_dano_contacto: float = 0.4
var _contacto_proximo_en: float = 0.0

@export_group("Escopeta Base")
@export var bala_escena: PackedScene = preload("res://bala.tscn")
@export var dano_escopeta: int = 15
@export var recarga_escopeta: float = 2.0
@export var alcance_escopeta: float = 500.0

var historial_build = ActionHistoryStackScript.new()
var ultimo_mensaje_build: String = "Escopeta base activa | Armas: 0/5"
var elecciones_pendientes: int = 0
const NIVEL_MAXIMO: int = 20

# --- INVENTARIO DEL JUGADOR (Escopeta base + máx 5 armas extra + 5 pasivos) ---
var armas_equipadas: Array[String] = []
var niveles_armas: Dictionary = {}
var pasivos_equipados: Array[String] = []
var niveles_pasivos: Dictionary = {}

const LIMITE_ARMAS_EXTRA: int = 5
const LIMITE_PASIVOS: int = 5
const CAPACIDAD_MAXIMA: int = 10

# --- ESTADÍSTICAS DERIVADAS DE PASIVOS ---
var mult_dano: float = 1.0
var mult_cadencia: float = 1.0
var mult_area: float = 1.0
var mult_velocidad: float = 1.0
var mult_imanes: float = 1.0
var mult_recarga: float = 1.0
var prob_critico: float = 0.0
var mult_critico: float = 1.5
var regeneracion_vida: float = 0.0
var armadura_plana: int = 0

# --- TEMPORIZADORES Y ESTADO DE ARMAS EXTRA ---
var _cd_machete: float = 0.0
var _cd_taser: float = 0.0
var _cd_garrafon: float = 0.0
var _cd_cana_rica: float = 0.0
var _cd_resortera: float = 0.0
var _angulo_capirucho: float = 0.0
var _nodos_capirucho: Array[Dictionary] = []
var _contactos_capirucho: Dictionary = {}
var _pivote_capirucho: Node2D = null
var _regen_acum: float = 0.0
var _cache_texturas_armas: Dictionary = {}

# --- VARIABLES DE XP Y NIVEL CON FÓRMULA OFICIAL ---
var xp_actual: int = 0
var nivel_actual: int = 1
var xp_para_siguiente_nivel: int = 5 # Nivel 1 -> 2 pide 5 XP iniciales

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("jugador")
	_desactivar_armas_preinstaladas()

	if has_node("BarraVida"):
		$BarraVida.max_value = vida_maxima
		$BarraVida.value = vida

	if has_node("TimerEscopeta"):
		$TimerEscopeta.wait_time = recarga_escopeta
		if not $TimerEscopeta.timeout.is_connected(_on_timer_escopeta_timeout):
			$TimerEscopeta.timeout.connect(_on_timer_escopeta_timeout)
		if $TimerEscopeta.is_stopped():
			$TimerEscopeta.start()

	_pivote_capirucho = Node2D.new()
	_pivote_capirucho.name = "PivoteCapirucho"
	add_child(_pivote_capirucho)

	var menu = get_node_or_null("../MenuNivel")
	if menu != null:
		if menu.has_signal("mejora_seleccionada") and not menu.mejora_seleccionada.is_connected(_on_mejora_seleccionada):
			menu.mejora_seleccionada.connect(_on_mejora_seleccionada)
		if menu.has_signal("deshacer_solicitado") and not menu.deshacer_solicitado.is_connected(deshacer_ultima_mejora):
			menu.deshacer_solicitado.connect(deshacer_ultima_mejora)

	actualizar_hud_xp()
	actualizar_hud_build()
	actualizar_hud_vida()

func _physics_process(delta: float) -> void:
	_contacto_proximo_en = maxf(0.0, _contacto_proximo_en - delta)
	if derrotado:
		return

	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = direction * (speed * mult_velocidad)
	move_and_slide()

	if has_node("AnimatedSprite2D"):
		if direction.length() > 0:
			$AnimatedSprite2D.play("caminar")
			if direction.x != 0:
				$AnimatedSprite2D.flip_h = direction.x < 0
		else:
			$AnimatedSprite2D.stop()
			$AnimatedSprite2D.frame = 0

	if regeneracion_vida > 0.0 and vida < vida_maxima:
		_regen_acum += regeneracion_vida * delta
		if _regen_acum >= 1.0:
			var puntos_curar := int(floor(_regen_acum))
			_regen_acum -= float(puntos_curar)
			vida = mini(vida_maxima, vida + puntos_curar)
			if has_node("BarraVida"):
				$BarraVida.value = vida
			actualizar_hud_vida()

	_procesar_armas_automaticas(delta)
	_actualizar_capiruchos(delta)

func _desactivar_armas_preinstaladas() -> void:
	var nombres_preinstalados := ["Machete", "Taser", "Garrafon", "CanaRica", "Resortera", "Capirucho"]
	for nombre_nodo in nombres_preinstalados:
		var hijo := get_node_or_null(nombre_nodo)
		if hijo != null:
			hijo.visible = false
			hijo.process_mode = Node.PROCESS_MODE_DISABLED

# ============================================================================
# COMBATE, DAÑO Y CURACIÓN
# ============================================================================

func recibir_dano_contacto(cantidad: int) -> bool:
	if derrotado or cantidad <= 0 or _contacto_proximo_en > 0.0:
		return false
	_contacto_proximo_en = maxf(intervalo_dano_contacto, 0.01)
	recibir_dano(cantidad)
	return true

func recibir_dano(cantidad: int) -> void:
	if derrotado or cantidad <= 0:
		return
	var dano_reducido := maxi(1, cantidad - armadura_plana)
	vida = maxi(0, vida - dano_reducido)
	if has_node("BarraVida"):
		$BarraVida.max_value = vida_maxima
		$BarraVida.value = vida
	actualizar_hud_vida()

	if has_node("AnimatedSprite2D"):
		$AnimatedSprite2D.modulate = Color(1, 0, 0)
		var tween := create_tween()
		tween.tween_property($AnimatedSprite2D, "modulate", Color(1, 1, 1), 0.2)

	if vida <= 0:
		derrotado = true
		velocity = Vector2.ZERO
		if has_node("TimerEscopeta"):
			$TimerEscopeta.stop()
		print("¡Amado Neftalí fue derrotado!")
		murio.emit()

# Recompensa de misiones: la gaseosa cura sin pasar de la vida máxima.
func curar(cantidad: int) -> int:
	if derrotado or cantidad <= 0:
		return 0
	var antes: int = vida
	vida = mini(vida_maxima, vida + cantidad)
	if has_node("BarraVida"):
		$BarraVida.value = vida
	actualizar_hud_vida()
	return vida - antes

# ============================================================================
# CARGA Y RENDERIZADO DE TIRAS 2X (V = 1, ESCALA BASE 0.5, FILTRO NEAREST)
# ============================================================================

func _obtener_textura_tira(nombre_archivo: String) -> Texture2D:
	if _cache_texturas_armas.has(nombre_archivo):
		return _cache_texturas_armas[nombre_archivo] as Texture2D

	for carpeta in RUTAS_BUSQUEDA_COMBATE:
		var ruta := carpeta + nombre_archivo
		if ResourceLoader.exists(ruta):
			var tex := load(ruta) as Texture2D
			if tex != null:
				_cache_texturas_armas[nombre_archivo] = tex
				return tex
	return null

func _crear_sprite_tira(nombre_archivo: String, multiplicador_extra: float = 1.0) -> Sprite2D:
	var tex := _obtener_textura_tira(nombre_archivo)
	if tex == null:
		return null

	var spec: Dictionary = SPEC_TIRAS.get(nombre_archivo, {"cols": 4, "fps": 12.0, "loop": false, "esc": 1.0, "aditivo": false})
	var cols: int = max(1, int(spec.get("cols", 4)))
	var esc_spec: float = float(spec.get("esc", 1.0))

	var spr := Sprite2D.new()
	spr.texture = tex
	spr.hframes = cols
	spr.vframes = 1
	spr.frame = 0
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2.ONE * (0.5 * esc_spec * multiplicador_extra)

	if bool(spec.get("aditivo", false)):
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		spr.material = mat

	return spr

func _reproducir_tira_una_vez(spr: Sprite2D) -> void:
	if spr == null or not is_instance_valid(spr):
		return
	var total_frames: int = max(1, spr.hframes * spr.vframes)
	var nombre_tex: String = spr.texture.resource_path.get_file() if spr.texture != null else ""
	var spec: Dictionary = SPEC_TIRAS.get(nombre_tex, {"fps": 14.0})
	var fps: float = maxf(4.0, float(spec.get("fps", 14.0)))
	var duracion_frame: float = 1.0 / fps

	_animar_cuadros_tira(spr, 0, total_frames, duracion_frame)

func _animar_cuadros_tira(spr: Sprite2D, indice: int, total_frames: int, duracion_frame: float) -> void:
	if not is_instance_valid(spr):
		return
	if indice >= total_frames:
		spr.queue_free()
		return

	spr.frame = indice
	var timer := get_tree().create_timer(duracion_frame, false)
	timer.timeout.connect(func() -> void:
		_animar_cuadros_tira(spr, indice + 1, total_frames, duracion_frame)
	)

func _avanzar_tira_en_loop(spr: Sprite2D, acum_ref: Array, delta: float, fps_base: float = 12.0) -> void:
	if spr == null or not is_instance_valid(spr):
		return
	var total_frames: int = max(1, spr.hframes * spr.vframes)
	if total_frames <= 1:
		spr.frame = 0
		return

	var fps: float = fps_base * clampf(mult_cadencia, 0.75, 1.8)
	acum_ref[0] = float(acum_ref[0]) + delta * fps
	if float(acum_ref[0]) >= 1.0:
		var pasos: int = int(floor(float(acum_ref[0])))
		acum_ref[0] = float(acum_ref[0]) - float(pasos)
		spr.frame = (spr.frame + pasos) % total_frames

# ============================================================================
# ARMAS AUTOMÁTICAS Y HABILIDADES
# ============================================================================

func _procesar_armas_automaticas(delta: float) -> void:
	var cad: float = maxf(0.25, mult_cadencia)

	if tiene_arma("machete"):
		_cd_machete -= delta * cad
		if _cd_machete <= 0.0:
			_cd_machete = maxf(0.45, 1.35 - (get_nivel_arma("machete") - 1) * 0.12)
			_atacar_machete(get_nivel_arma("machete"))

	if tiene_arma("taser"):
		_cd_taser -= delta * cad
		if _cd_taser <= 0.0:
			_cd_taser = maxf(0.55, 1.65 - (get_nivel_arma("taser") - 1) * 0.14)
			_atacar_taser(get_nivel_arma("taser"))

	if tiene_arma("garrafon"):
		_cd_garrafon -= delta * cad
		if _cd_garrafon <= 0.0:
			_cd_garrafon = maxf(0.8, 2.2 - (get_nivel_arma("garrafon") - 1) * 0.16)
			_atacar_garrafon(get_nivel_arma("garrafon"))

	if tiene_arma("cana_rica"):
		_cd_cana_rica -= delta * cad
		if _cd_cana_rica <= 0.0:
			_cd_cana_rica = maxf(0.75, 2.0 - (get_nivel_arma("cana_rica") - 1) * 0.15)
			_atacar_cana_rica(get_nivel_arma("cana_rica"))

	if tiene_arma("resortera"):
		_cd_resortera -= delta * cad
		if _cd_resortera <= 0.0:
			_cd_resortera = maxf(0.4, 1.15 - (get_nivel_arma("resortera") - 1) * 0.10)
			_atacar_resortera(get_nivel_arma("resortera"))

func _atacar_machete(nv: int) -> void:
	var objetivo: Node2D = _buscar_enemigo_cercano(260.0 * mult_area)
	var dir: Vector2 = Vector2.RIGHT if objetivo == null else global_position.direction_to(objetivo.global_position)
	if dir.length_squared() < 0.001:
		dir = Vector2.RIGHT
	dir = dir.normalized()

	var alcance: float = (105.0 + nv * 14.0) * mult_area
	var dano: int = _calcular_dano_final(22 + (nv - 1) * 9)

	var spr_tajo := _crear_sprite_tira("anim_machete.png", 1.0 * mult_area)
	if spr_tajo != null:
		spr_tajo.global_position = global_position + dir * minf(48.0, alcance * 0.42)
		spr_tajo.rotation = dir.angle()
		get_parent().add_child(spr_tajo)
		_reproducir_tira_una_vez(spr_tajo)

	for nodo in get_tree().get_nodes_in_group("enemigo"):
		if nodo is Node2D and is_instance_valid(nodo):
			var en := nodo as Node2D
			var hacia_en: Vector2 = en.global_position - global_position
			var dist: float = hacia_en.length()
			if dist <= alcance and dist > 0.001:
				if dir.dot(hacia_en.normalized()) >= 0.25:
					_aplicar_dano_a_enemigo(en, dano, hacia_en.normalized() * 180.0)

func _atacar_taser(nv: int) -> void:
	var taser := get_node_or_null("../TaserRecursivo") as TaserRecursivo
	if taser == null:
		return
	taser.max_targets = mini(TaserRecursivo.MAX_TARGETS, 2 + nv)
	taser.alcance_salto = (175.0 + nv * 20.0) * mult_area
	taser.alcance_inicial = taser.alcance_salto * 1.35
	taser.dano = _calcular_dano_final(14 + (nv - 1) * 6)
	var origen: Vector2 = global_position
	for objetivo in taser.disparar(0.82):
		if not is_instance_valid(objetivo):
			continue
		var destino: Vector2 = objetivo.global_position
		var spr_chispa := _crear_sprite_tira("anim_taser.png", 1.0 * mult_area)
		if spr_chispa != null:
			get_parent().add_child(spr_chispa)
			spr_chispa.global_position = destino
			spr_chispa.rotation = origen.angle_to_point(destino)
			_reproducir_tira_una_vez(spr_chispa)
		origen = destino

func _atacar_garrafon(nv: int) -> void:
	var radio: float = (145.0 + float(nv) * 24.0) * mult_area
	var dano: int = _calcular_dano_final(15 + (nv - 1) * 7)

	var esc_ola: float = (3.4 + float(nv - 1) * 0.35) * mult_area
	var sprite_garrafon := _crear_sprite_tira("anim_garrafon.png", esc_ola)
	if sprite_garrafon != null:
		sprite_garrafon.global_position = global_position
		get_parent().add_child(sprite_garrafon)
		_reproducir_tira_una_vez(sprite_garrafon)

	for nodo in get_tree().get_nodes_in_group("enemigo"):
		if nodo is Node2D and is_instance_valid(nodo):
			var en := nodo as Node2D
			var dist: float = global_position.distance_to(en.global_position)
			if dist <= radio:
				var dir_emp: Vector2 = global_position.direction_to(en.global_position)
				_aplicar_dano_a_enemigo(en, dano, dir_emp * 240.0)

func _atacar_cana_rica(nv: int) -> void:
	var objetivo: Node2D = _buscar_enemigo_cercano(420.0 * mult_area)
	var dir: Vector2 = Vector2.RIGHT if objetivo == null else global_position.direction_to(objetivo.global_position)
	if dir.length_squared() < 0.001:
		dir = Vector2.RIGHT
	dir = dir.normalized()

	var destino: Vector2 = objetivo.global_position if objetivo != null else (global_position + dir * 240.0)
	var radio_exp: float = (95.0 + nv * 16.0) * mult_area
	var dano_exp: int = _calcular_dano_final(28 + (nv - 1) * 11)

	var botella := _crear_sprite_tira("anim_botella_cana.png", 1.0)
	if botella == null:
		_explotar_cana_rica(destino, radio_exp, dano_exp)
		return

	botella.global_position = global_position
	get_parent().add_child(botella)

	var acum_botella: Array = [0.0]
	var tiempo_vuelo: float = clampf(global_position.distance_to(destino) / 520.0, 0.14, 0.55)
	var elapsed: float = 0.0

	while elapsed < tiempo_vuelo and is_instance_valid(botella):
		if get_tree().paused:
			await get_tree().process_frame
			continue
		var dt: float = get_process_delta_time()
		elapsed += dt
		var t: float = clampf(elapsed / tiempo_vuelo, 0.0, 1.0)
		botella.global_position = global_position.lerp(destino, t) + Vector2(0.0, -sin(t * PI) * 28.0)
		_avanzar_tira_en_loop(botella, acum_botella, dt, 11.0)
		await get_tree().process_frame

	if is_instance_valid(botella):
		botella.queue_free()

	_explotar_cana_rica(destino, radio_exp, dano_exp)

func _explotar_cana_rica(centro: Vector2, radio_exp: float, dano_exp: int) -> void:
	var spr_exp := _crear_sprite_tira("anim_explosion_cana.png", 1.0 * mult_area)
	if spr_exp != null:
		spr_exp.global_position = centro
		get_parent().add_child(spr_exp)
		_reproducir_tira_una_vez(spr_exp)

	for nodo in get_tree().get_nodes_in_group("enemigo"):
		if nodo is Node2D and is_instance_valid(nodo):
			var en := nodo as Node2D
			if centro.distance_to(en.global_position) <= radio_exp:
				var dir_emp: Vector2 = centro.direction_to(en.global_position)
				_aplicar_dano_a_enemigo(en, dano_exp, dir_emp * 220.0)

func _atacar_resortera(nv: int) -> void:
	var cantidad: int = 1 + int(nv / 2)
	var dano: int = _calcular_dano_final(16 + (nv - 1) * 6)
	var base_objetivo: Node2D = _buscar_enemigo_cercano(460.0)
	var dir_base: Vector2 = Vector2.RIGHT if base_objetivo == null else global_position.direction_to(base_objetivo.global_position)
	if dir_base.length_squared() < 0.001:
		dir_base = Vector2.RIGHT
	dir_base = dir_base.normalized()

	for i in range(cantidad):
		var offset_ang: float = 0.0
		if cantidad > 1:
			offset_ang = lerpf(-0.22, 0.22, float(i) / float(cantidad - 1))
		var dir_piedra: Vector2 = dir_base.rotated(offset_ang)

		var piedra := _crear_sprite_tira("anim_piedra.png", 1.0)
		if piedra == null:
			continue

		piedra.global_position = global_position
		piedra.rotation = dir_piedra.angle()
		get_parent().add_child(piedra)

		_mover_piedra_resortera(piedra, dir_piedra, dano, 620.0, 0.85)

func _mover_piedra_resortera(piedra: Sprite2D, dir: Vector2, dano: int, vel: float, duracion: float) -> void:
	var acum_piedra: Array = [0.0]
	var golpeados: Dictionary = {}
	var transcurrido: float = 0.0

	while transcurrido < duracion and is_instance_valid(piedra):
		if get_tree().paused:
			await get_tree().process_frame
			continue
		var dt: float = get_process_delta_time()
		transcurrido += dt
		piedra.global_position += dir * vel * dt
		_avanzar_tira_en_loop(piedra, acum_piedra, dt, 13.0)

		for nodo in get_tree().get_nodes_in_group("enemigo"):
			if nodo is Node2D and is_instance_valid(nodo):
				var en := nodo as Node2D
				var id_en: int = en.get_instance_id()
				if not golpeados.has(id_en) and piedra.global_position.distance_to(en.global_position) <= (28.0 * mult_area):
					golpeados[id_en] = true
					_aplicar_dano_a_enemigo(en, dano, dir * 130.0)
					piedra.queue_free()
					return

		await get_tree().process_frame

	if is_instance_valid(piedra):
		piedra.queue_free()

func _actualizar_capiruchos(delta: float) -> void:
	if _pivote_capirucho == null:
		return

	if not tiene_arma("capirucho"):
		_pivote_capirucho.visible = false
		for entrada in _nodos_capirucho:
			entrada["sprite"].queue_free()
		_nodos_capirucho.clear()
		_contactos_capirucho.clear()
		return

	_pivote_capirucho.visible = true
	var nv: int = get_nivel_arma("capirucho")
	var deseados: int = mini(6, 1 + nv)

	while _nodos_capirucho.size() < deseados:
		var spr := _crear_sprite_tira("anim_capirucho.png", 1.0)
		if spr == null:
			break
		_pivote_capirucho.add_child(spr)
		_nodos_capirucho.append({"sprite": spr, "acum": 0.0})

	while _nodos_capirucho.size() > deseados:
		var item: Dictionary = _nodos_capirucho.pop_back()
		var spr_old := item.get("sprite") as Node
		if spr_old != null and is_instance_valid(spr_old):
			spr_old.queue_free()

	_angulo_capirucho += delta * (2.6 + nv * 0.25) * clampf(mult_cadencia, 0.8, 1.6)
	var radio_orbita: float = (84.0 + nv * 6.0) * mult_area
	var dano_cap: int = _calcular_dano_final(12 + (nv - 1) * 5)
	var contactos: Dictionary = {}

	for i in range(_nodos_capirucho.size()):
		var entry: Dictionary = _nodos_capirucho[i]
		var spr := entry.get("sprite") as Sprite2D
		if spr == null or not is_instance_valid(spr):
			continue

		var ang: float = _angulo_capirucho + (TAU * float(i) / float(max(1, _nodos_capirucho.size())))
		var pos_orb: Vector2 = Vector2(cos(ang), sin(ang)) * radio_orbita
		spr.position = pos_orb
		spr.rotation = ang + PI * 0.5

		var acum_arr: Array = [float(entry.get("acum", 0.0))]
		_avanzar_tira_en_loop(spr, acum_arr, delta, 11.0)
		entry["acum"] = float(acum_arr[0])

		var mundo_pos: Vector2 = spr.global_position
		for nodo in get_tree().get_nodes_in_group("enemigo"):
			if nodo is Node2D and is_instance_valid(nodo):
				var en := nodo as Node2D
				if mundo_pos.distance_to(en.global_position) <= (28.0 * mult_area):
					var id := en.get_instance_id()
					if not contactos.has(id) and not _contactos_capirucho.has(id):
						_aplicar_dano_a_enemigo(en, dano_cap, pos_orb.normalized() * 110.0)
					contactos[id] = true
	_contactos_capirucho = contactos

func _calcular_dano_final(dano_base: int) -> int:
	var total: float = float(dano_base) * mult_dano
	if prob_critico > 0.0 and randf() < prob_critico:
		total *= mult_critico
	return max(1, int(round(total)))

func _aplicar_dano_a_enemigo(enemigo: Node2D, cantidad: int, empuje: Vector2 = Vector2.ZERO) -> void:
	if enemigo == null or not is_instance_valid(enemigo):
		return
	if enemigo.has_method("recibir_dano"):
		if enemigo.get_method_list().any(func(m): return m.name == "recibir_dano" and m.args.size() >= 2):
			enemigo.call("recibir_dano", cantidad, empuje)
		else:
			enemigo.call("recibir_dano", cantidad)
	elif enemigo.has_method("aplicar_dano"):
		enemigo.call("aplicar_dano", cantidad)

func _buscar_enemigo_cercano(rango_max: float, excluir: Array[Node2D] = []) -> Node2D:
	return _buscar_enemigo_cercano_desde(global_position, rango_max, excluir)

func _buscar_enemigo_cercano_desde(origen: Vector2, rango_max: float, excluir: Array[Node2D] = []) -> Node2D:
	var mejor: Node2D = null
	var mejor_dist: float = rango_max
	for nodo in get_tree().get_nodes_in_group("enemigo"):
		if nodo is Node2D and is_instance_valid(nodo):
			var en := nodo as Node2D
			if excluir.has(en):
				continue
			var d: float = origen.distance_to(en.global_position)
			if d <= mejor_dist:
				mejor_dist = d
				mejor = en
	return mejor

func tiene_arma(id_arma: String) -> bool:
	return armas_equipadas.has(id_arma)

func get_nivel_arma(id_arma: String) -> int:
	return int(niveles_armas.get(id_arma, 0))

# ============================================================================
# SISTEMA DE EXPERIENCIA Y FÓRMULA OFICIAL
# ============================================================================

func ganar_xp(cantidad: int) -> void:
	if derrotado or cantidad <= 0 or nivel_actual >= NIVEL_MAXIMO:
		return
	xp_actual += cantidad
	while nivel_actual < NIVEL_MAXIMO and xp_actual >= xp_para_siguiente_nivel:
		xp_actual -= xp_para_siguiente_nivel
		subir_nivel()
	if nivel_actual >= NIVEL_MAXIMO:
		xp_actual = 0
	actualizar_hud_xp()
	_abrir_mejora_pendiente()

func subir_nivel() -> void:
	nivel_actual += 1
	elecciones_pendientes += 1
	# Fórmula oficial: XP necesaria = 5 + 10(n - 1)
	xp_para_siguiente_nivel = 5 + 10 * (nivel_actual - 1)
	print("🎉 ¡SUBISTE DE NIVEL! Nivel actual: ", nivel_actual, " | XP requerida: ", xp_para_siguiente_nivel)
	actualizar_hud_xp()

func _abrir_mejora_pendiente() -> void:
	if elecciones_pendientes <= 0 or not is_inside_tree():
		return
	var menu = get_node_or_null("../MenuNivel")
	if menu == null or menu.visible:
		return
	var panel_arboles = get_node_or_null("../HUD/PanelArboles")
	if panel_arboles != null and panel_arboles.visible:
		panel_arboles._cerrar()
	if menu.has_method("abrir_mejoras"):
		menu.abrir_mejoras(self)
	else:
		menu.abrir(recarga_escopeta > 0.35)
	_establecer_pausa_mejora(true)

func _on_mejora_seleccionada(tipo: String) -> void:
	if derrotado or elecciones_pendientes <= 0:
		return
	if not aplicar_mejora(tipo):
		_abrir_mejora_pendiente()
		return
	elecciones_pendientes -= 1
	_confirmaciones_mejora += 1
	mejora_confirmada.emit(_confirmaciones_mejora)
	var menu = get_node_or_null("../MenuNivel")
	if menu == null:
		return
	if elecciones_pendientes > 0:
		if menu.has_method("abrir_mejoras"):
			menu.abrir_mejoras(self)
		else:
			menu.abrir(recarga_escopeta > 0.35)
	else:
		menu.hide()
		_establecer_pausa_mejora(false)

func _establecer_pausa_mejora(activa: bool) -> void:
	var controlador = get_node_or_null("../CheckpointController")
	if controlador != null:
		controlador.establecer_pausa_mejora(activa)
	else:
		get_tree().paused = activa

func obtener_build() -> Dictionary:
	return {
		"dano_escopeta": dano_escopeta,
		"recarga_escopeta": recarga_escopeta,
		"speed": speed,
		"armas_equipadas": armas_equipadas.duplicate(),
		"niveles_armas": niveles_armas.duplicate(true),
		"pasivos_equipados": pasivos_equipados.duplicate(),
		"niveles_pasivos": niveles_pasivos.duplicate(true),
	}

func aplicar_mejora(tipo: String) -> bool:
	var armas_validas := ["machete", "taser", "garrafon", "cana_rica", "resortera", "capirucho"]
	var pasivos_validos := ["cafe_cargado", "botas_rapidas", "guantes_box", "lente_mira", "iman_chafa", "gorra_visera", "chaleco_carton", "soda_energetica", "pan_dulce"]

	var es_recarga := tipo == "recarga" or tipo == "escopeta_recarga"
	if es_recarga and recarga_escopeta <= 0.35:
		ultimo_mensaje_build = "Recarga ya está en el mínimo"
		actualizar_hud_build()
		return false

	if armas_validas.has(tipo):
		if int(niveles_armas.get(tipo, 0)) >= 8 or (not armas_equipadas.has(tipo) and armas_equipadas.size() >= LIMITE_ARMAS_EXTRA):
			return false
	elif pasivos_validos.has(tipo):
		if int(niveles_pasivos.get(tipo, 0)) >= 5 or (not pasivos_equipados.has(tipo) and pasivos_equipados.size() >= LIMITE_PASIVOS):
			return false
	elif not es_recarga and tipo not in ["dano", "escopeta_dano", "velocidad"]:
		ultimo_mensaje_build = "Mejora desconocida: " + tipo
		actualizar_hud_build()
		return false

	historial_build.push(obtener_build())

	if armas_validas.has(tipo):
		if not armas_equipadas.has(tipo):
			armas_equipadas.append(tipo)
			niveles_armas[tipo] = 1
		else:
			niveles_armas[tipo] = int(niveles_armas.get(tipo, 1)) + 1
		ultimo_mensaje_build = "Arma equipada: %s (NV %d)" % [tipo, niveles_armas[tipo]]

	elif pasivos_validos.has(tipo):
		if not pasivos_equipados.has(tipo):
			pasivos_equipados.append(tipo)
			niveles_pasivos[tipo] = 1
		else:
			niveles_pasivos[tipo] = int(niveles_pasivos.get(tipo, 1)) + 1
		ultimo_mensaje_build = "Pasivo equipado: %s (NV %d)" % [tipo, niveles_pasivos[tipo]]

	elif tipo == "dano" or tipo == "escopeta_dano":
		dano_escopeta += 5
		ultimo_mensaje_build = "Mejora aplicada: daño +5"

	elif tipo == "recarga" or tipo == "escopeta_recarga":
		recarga_escopeta = maxf(0.35, recarga_escopeta - 0.25)
		if has_node("TimerEscopeta"):
			$TimerEscopeta.wait_time = recarga_escopeta
		ultimo_mensaje_build = "Mejora aplicada: recarga -0.25 s"

	elif tipo == "velocidad":
		speed *= 1.2
		ultimo_mensaje_build = "Mejora aplicada: velocidad +20%"

	_recalcular_estadisticas_pasivos()
	if tipo == "pan_dulce":
		curar(10)
	var mundo = get_parent()
	if mundo != null and "estado" in mundo and mundo.estado != null:
		mundo.estado.jugador["build"] = obtener_build()
	actualizar_hud_build()
	return true

func _recalcular_estadisticas_pasivos() -> void:
	mult_dano = 1.0
	mult_cadencia = 1.0
	mult_area = 1.0
	mult_velocidad = 1.0
	mult_imanes = 1.0
	mult_recarga = 1.0
	prob_critico = 0.0
	mult_critico = 1.5
	regeneracion_vida = 0.0
	armadura_plana = 0
	vida_maxima = 100

	for p in pasivos_equipados:
		var nv: int = int(niveles_pasivos.get(p, 1))
		match p:
			"cafe_cargado":
				mult_cadencia += 0.12 * nv
				mult_recarga = maxf(0.45, 1.0 - 0.08 * nv)
			"botas_rapidas":
				mult_velocidad += 0.12 * nv
			"guantes_box":
				mult_dano += 0.15 * nv
			"lente_mira":
				prob_critico = minf(0.75, 0.12 * nv)
				mult_critico += 0.15 * nv
			"iman_chafa":
				mult_imanes += 0.25 * nv
			"gorra_visera":
				mult_area += 0.14 * nv
			"chaleco_carton":
				armadura_plana += 2 * nv
			"soda_energetica":
				mult_velocidad += 0.07 * nv
				mult_cadencia += 0.07 * nv
			"pan_dulce":
				regeneracion_vida += 0.8 * nv
				vida_maxima = 100 + (10 * nv)
	vida = mini(vida, vida_maxima)
	if regeneracion_vida == 0.0:
		_regen_acum = 0.0

	if has_node("TimerEscopeta"):
		$TimerEscopeta.wait_time = maxf(0.25, recarga_escopeta * mult_recarga)
	if has_node("BarraVida"):
		$BarraVida.max_value = vida_maxima
		$BarraVida.value = vida
	actualizar_hud_vida()

func deshacer_ultima_mejora() -> bool:
	var previo: Dictionary = historial_build.pop()
	if previo.is_empty():
		ultimo_mensaje_build = "Undo: historial vacío (sin cambios)"
		actualizar_hud_build()
		return false
	dano_escopeta = int(previo["dano_escopeta"])
	recarga_escopeta = float(previo["recarga_escopeta"])
	speed = float(previo["speed"])
	if previo.has("armas_equipadas"):
		armas_equipadas.assign(previo["armas_equipadas"])
	if previo.has("niveles_armas"):
		niveles_armas = previo["niveles_armas"].duplicate(true)
	if not tiene_arma("taser"):
		_cd_taser = 0.0
	if previo.has("pasivos_equipados"):
		pasivos_equipados.assign(previo["pasivos_equipados"])
	if previo.has("niveles_pasivos"):
		niveles_pasivos = previo["niveles_pasivos"].duplicate(true)
	_recalcular_estadisticas_pasivos()
	ultimo_mensaje_build = "Undo LIFO: build anterior restaurado"
	var mundo = get_parent()
	if mundo != null and "estado" in mundo and mundo.estado != null:
		mundo.estado.jugador["build"] = obtener_build()
	actualizar_hud_build()
	return true

func actualizar_hud_build() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var texto_build = get_tree().current_scene.get_node_or_null("HUD/PanelCheckpoint/TextoBuild")
	if texto_build:
		texto_build.text = "BUILD — Daño: %d | Recarga: %.2f s | Vel: %.0f | Armas: %d/5 | Historial: %d\n%s" % [
			dano_escopeta,
			recarga_escopeta * mult_recarga,
			speed * mult_velocidad,
			armas_equipadas.size(),
			historial_build._data.size(),
			ultimo_mensaje_build,
		]

func actualizar_hud_xp() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var barra_xp = get_tree().current_scene.get_node_or_null("HUD/BarraXP")
	if barra_xp:
		barra_xp.max_value = xp_para_siguiente_nivel
		barra_xp.value = xp_actual

	var texto_nivel = get_tree().current_scene.get_node_or_null("HUD/TextoNivel")
	if texto_nivel:
		texto_nivel.text = "Nivel: " + str(nivel_actual)

func actualizar_hud_vida() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var texto_vida = get_tree().current_scene.get_node_or_null("HUD/TextoVida")
	if texto_vida:
		texto_vida.text = "Vida: %d/%d" % [vida, vida_maxima]

func _on_timer_escopeta_timeout() -> void:
	if derrotado:
		return
	var enemigos = get_tree().get_nodes_in_group("enemigo")
	if enemigos.size() == 0:
		return

	var enemigo_cercano = null
	var distancia_minima = alcance_escopeta

	for enemigo in enemigos:
		if not is_instance_valid(enemigo) or enemigo.is_queued_for_deletion():
			continue
		var distancia = global_position.distance_to(enemigo.global_position)
		if distancia < distancia_minima:
			enemigo_cercano = enemigo
			distancia_minima = distancia
	if enemigo_cercano == null:
		return

	var nueva_bala = bala_escena.instantiate()
	nueva_bala.dano = _calcular_dano_final(dano_escopeta)
	get_parent().add_child(nueva_bala)

	nueva_bala.global_position = global_position
	nueva_bala.direction = global_position.direction_to(enemigo_cercano.global_position)
	nueva_bala.objetivo = enemigo_cercano
