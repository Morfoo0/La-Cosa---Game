extends CanvasLayer

@onready var reintentar_btn: Button = $ColorRect/VBoxContainer/Reintentar
@onready var salir_btn: Button = $ColorRect/VBoxContainer/Salir

func _ready():
	process_mode = PROCESS_MODE_WHEN_PAUSED
	call_deferred("_connect_monster")

	reintentar_btn.pressed.connect(_on_reintentar_pressed)
	salir_btn.pressed.connect(_on_salir_pressed)

	hide()

func _connect_monster():
	var cosa = get_tree().get_first_node_in_group("monster")
	if cosa and cosa.has_signal("game_over"):
		cosa.game_over.connect(_on_game_over)

func _on_game_over():
	show()
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _on_reintentar_pressed():
	get_tree().paused = false
	ParanoiaSystem.paranoia = 0.0
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	get_tree().reload_current_scene()

func _on_salir_pressed():
	get_tree().quit()
