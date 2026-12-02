extends Node

## Director de música (autoload "Musica").
## - Menú principal: su canción desde el inicio, en loop.
## - Partida normal y Happy Hour: la canción de partida empieza en un punto al azar
##   (cada partida suena distinto) y vuelve a empezar si llega al final.
## - Happy Hour la toca a x1.25.
## Detecta la escena actual por su ruta, así no hace falta modificar las escenas del juego.
## N silencia o vuelve a activar la música. Con el juego en pausa baja el volumen.
## La música va por su propio bus ("Musica"): el menú de pausa ajusta su volumen
## aparte del volumen general (Master).

const MUSICA_MENU := "res://assets/audio/musica/menu_principal.mp3"
const MUSICA_PARTIDA := "res://assets/audio/musica/partida.mp3"

const ESCENA_MENU := "res://menu_principal.tscn"
const ESCENAS_PARTIDA := {
	"res://mundo.tscn": 1.0,
	"res://happy_hour.tscn": 1.25,
}

const BUS_MUSICA := "Musica"
const VOLUMEN_DB := -6.0
const VOLUMEN_PAUSA_DB := -16.0
const SILENCIO_DB := -60.0
const DURACION_FADE := 0.8
## No arrancar tan cerca del final: deja al menos este margen antes de dar la vuelta.
const MARGEN_FINAL_S := 20.0

var silenciada := false
var pista_actual := ""
var velocidad_actual := 1.0
var ultimo_inicio_s := 0.0

var _reproductor: AudioStreamPlayer
var _saliente: AudioStreamPlayer
var _escena_vista: Node = null
var _tween: Tween
## Fade de salida pendiente por reproductor: se cancela si ese reproductor se vuelve a usar.
var _fades_salida := {}
var _streams := {}
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_crear_bus_musica()
	_reproductor = _crear_reproductor("MusicaA")
	_saliente = _crear_reproductor("MusicaB")

func _crear_bus_musica() -> void:
	if AudioServer.get_bus_index(BUS_MUSICA) >= 0:
		return
	AudioServer.add_bus()
	var indice := AudioServer.bus_count - 1
	AudioServer.set_bus_name(indice, BUS_MUSICA)
	AudioServer.set_bus_send(indice, "Master")

## Volumen de un bus en escala 0.0–1.0 (lineal). 0 equivale a silencio.
static func establecer_volumen_bus(nombre_bus: String, lineal: float) -> void:
	var indice := AudioServer.get_bus_index(nombre_bus)
	if indice >= 0:
		AudioServer.set_bus_volume_db(indice, -80.0 if lineal <= 0.001 else linear_to_db(clampf(lineal, 0.0, 1.0)))

func _crear_reproductor(nombre: String) -> AudioStreamPlayer:
	var r := AudioStreamPlayer.new()
	r.name = nombre
	r.volume_db = SILENCIO_DB
	r.process_mode = Node.PROCESS_MODE_ALWAYS
	r.bus = BUS_MUSICA
	add_child(r)
	return r

func _process(_delta: float) -> void:
	var escena := get_tree().current_scene
	if escena != _escena_vista:
		_escena_vista = escena
		if escena != null:
			_on_escena_cambiada(escena.scene_file_path)
	_actualizar_volumen_pausa()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_N:
		alternar_silencio()
		get_viewport().set_input_as_handled()

## Elige la música según la escena. Cada escena nueva de partida (también al
## reiniciar con R) vuelve a sortear el punto de inicio.
func _on_escena_cambiada(ruta: String) -> void:
	if ruta == ESCENA_MENU:
		reproducir_menu()
	elif ESCENAS_PARTIDA.has(ruta):
		reproducir_partida(float(ESCENAS_PARTIDA[ruta]))

func reproducir_menu() -> void:
	if pista_actual == MUSICA_MENU and _reproductor.playing:
		return # Volver al menú desde el menú no la reinicia.
	_cambiar_a(MUSICA_MENU, 0.0, 1.0)

func reproducir_partida(velocidad: float = 1.0) -> void:
	var stream := _cargar(MUSICA_PARTIDA)
	if stream == null:
		return
	_cambiar_a(MUSICA_PARTIDA, inicio_aleatorio(stream.get_length()), velocidad)

## Punto de inicio al azar dentro de la canción, dejando margen antes del final.
func inicio_aleatorio(duracion_s: float) -> float:
	var maximo := maxf(0.0, duracion_s - MARGEN_FINAL_S)
	return _rng.randf_range(0.0, maximo)

func detener() -> void:
	_fade_salida(_reproductor)
	pista_actual = ""

signal silencio_cambiado(silenciada: bool)

func alternar_silencio() -> void:
	establecer_silencio(not silenciada)

## Silencia solo la música (el volumen general no cambia).
func establecer_silencio(valor: bool) -> void:
	silenciada = valor
	var indice := AudioServer.get_bus_index(BUS_MUSICA)
	if indice >= 0:
		AudioServer.set_bus_mute(indice, silenciada)
	silencio_cambiado.emit(silenciada)

func _cambiar_a(ruta: String, inicio_s: float, velocidad: float) -> void:
	var stream := _cargar(ruta)
	if stream == null:
		return
	# Cruce suave: la canción actual se apaga mientras entra la nueva.
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var anterior := _reproductor
	_reproductor = _saliente
	_saliente = anterior
	_fade_salida(_saliente)

	_cancelar_fade_salida(_reproductor)
	_reproductor.stream = stream
	_reproductor.pitch_scale = velocidad
	_reproductor.volume_db = SILENCIO_DB
	_reproductor.play(inicio_s)
	pista_actual = ruta
	velocidad_actual = velocidad
	ultimo_inicio_s = inicio_s
	_tween = create_tween()
	_tween.tween_property(_reproductor, "volume_db", _volumen_objetivo(), DURACION_FADE)

func _fade_salida(reproductor: AudioStreamPlayer) -> void:
	_cancelar_fade_salida(reproductor)
	if not reproductor.playing:
		return
	var tween := create_tween()
	tween.tween_property(reproductor, "volume_db", SILENCIO_DB, DURACION_FADE)
	tween.tween_callback(reproductor.stop)
	_fades_salida[reproductor] = tween

func _cancelar_fade_salida(reproductor: AudioStreamPlayer) -> void:
	var tween: Tween = _fades_salida.get(reproductor)
	if tween != null and tween.is_valid():
		tween.kill()
	_fades_salida.erase(reproductor)

func _volumen_objetivo() -> float:
	return VOLUMEN_PAUSA_DB if get_tree().paused else VOLUMEN_DB

func _actualizar_volumen_pausa() -> void:
	if not _reproductor.playing or (_tween != null and _tween.is_running()):
		return
	_reproductor.volume_db = move_toward(_reproductor.volume_db, _volumen_objetivo(), 0.5)

## Carga la canción una sola vez y la deja en loop. Si falta el archivo, no truena.
func _cargar(ruta: String) -> AudioStream:
	if _streams.has(ruta):
		return _streams[ruta]
	if not ResourceLoader.exists(ruta):
		push_warning("Musica: no se encontró " + ruta)
		return null
	var stream := load(ruta) as AudioStream
	if stream == null:
		return null
	if "loop" in stream:
		stream.loop = true
	_streams[ruta] = stream
	return stream
