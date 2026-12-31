class_name Obrando
extends Node
## Conta pesada em segundo plano: `fazer` roda fora do quadro, `acabar` no jogo quando ela termina.

var fazer: Callable
var acabar: Callable
var _t := -1

func _ready() -> void: _t = WorkerThreadPool.add_task(fazer)

func _process(_d: float) -> void:
	if _t < 0 or not WorkerThreadPool.is_task_completed(_t): return
	WorkerThreadPool.wait_for_task_completion(_t); _t = -1
	acabar.call(); queue_free()

func _exit_tree() -> void:
	if _t >= 0: WorkerThreadPool.wait_for_task_completion(_t); _t = -1
