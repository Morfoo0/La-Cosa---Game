extends Area3D

func _ready():
	body_entered.connect(_entro)
	body_exited.connect(_salio)

func _entro(body):
	if body.is_in_group("player"):
		ParanoiaSystem.enter_dark_zone()

func _salio(body):
	if body.is_in_group("player"):
		ParanoiaSystem.exit_dark_zone()
