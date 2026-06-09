extends Area3D

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body):
	if body.is_in_group("player"):
		body.set_meta("near_hiding_spot", true)
		var hud = get_tree().get_first_node_in_group("hud")
		if hud:
			hud.mostrar_boton_esconder(true)

func _on_body_exited(body):
	if body.is_in_group("player"):
		body.set_meta("near_hiding_spot", false)
		var hud = get_tree().get_first_node_in_group("hud")
		if hud:
			hud.mostrar_boton_esconder(false)
