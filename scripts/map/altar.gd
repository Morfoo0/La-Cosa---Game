extends Area3D

@export var flores_necesarias := 10

func _ready():
	body_entered.connect(_al_tocar)

func _al_tocar(body):
	if not body.is_in_group("player"):
		return
	if GameManager.flores >= flores_necesarias:
		print("¡Victoria! Has reunido todas las flores.")
		GameManager.declarar_victoria()
	else:
		var faltan = flores_necesarias - GameManager.flores
		print("Te faltan %d flores para el altar..." % faltan)
