extends Area3D

var recogida := false

func _ready():
	body_entered.connect(_al_tocar)

func _al_tocar(body):
	if recogida:
		return
	if body.is_in_group("player"):
		recogida = true
		print("Flor recogida!")
		queue_free()
