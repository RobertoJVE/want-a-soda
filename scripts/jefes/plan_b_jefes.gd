extends Node

## Autoload del plan B de jefes: cuando se carga la partida normal (mundo.tscn),
## le agrega un nodo FaseJefes. Así no hace falta modificar mundo.tscn.
## Happy Hour (1 minuto) no tiene jefes. Si la escena ya trae su propio nodo en el
## grupo "fase_jefes" (por ejemplo, los jefes de Guille), no agrega nada.

const ESCENA_PARTIDA := "res://mundo.tscn"

var _escena_vista: Node = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(_delta: float) -> void:
	var escena := get_tree().current_scene
	if escena == _escena_vista:
		return
	_escena_vista = escena
	if escena == null or escena.scene_file_path != ESCENA_PARTIDA:
		return
	if not get_tree().get_nodes_in_group("fase_jefes").is_empty():
		return
	var fase := FaseJefes.new()
	fase.name = "FaseJefes"
	escena.add_child(fase)
