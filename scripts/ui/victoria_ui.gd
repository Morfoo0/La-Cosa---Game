extends CanvasLayer

@onready var continuar_btn = $ColorRect/VBoxContainer/Continuar

func _ready():
	process_mode = PROCESS_MODE_WHEN_PAUSED
	GameManager.victoria.connect(_on_victoria)
	continuar_btn.pressed.connect(_on_continuar_pressed)
	hide()

func _on_victoria():
	show()
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _on_continuar_pressed():
	get_tree().paused = false
	get_tree().reload_current_scene()
