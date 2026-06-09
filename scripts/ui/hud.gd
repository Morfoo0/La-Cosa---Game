extends Control

@onready var fill = $Barra_de_Paranoia/Paranoia_Fill
@onready var btn_esconder = $BtnEsconderse

func _ready():
	add_to_group("hud")
	ParanoiaSystem.paranoia_changed.connect(_actualizar)
	btn_esconder.pressed.connect(_on_esconder_pressed)

func _actualizar(valor: float):
	fill.offset_right = 200 * valor

	if valor >= 0.9:
		fill.color = Color.RED
	elif valor >= 0.6:
		fill.color = Color.ORANGE
	elif valor >= 0.3:
		fill.color = Color.YELLOW
	else:
		fill.color = Color.GREEN

func mostrar_boton_esconder(visible: bool):
	btn_esconder.visible = visible

func _on_esconder_pressed():
	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("toggle_esconder"):
		player.toggle_esconder()
		btn_esconder.text = "SALIR" if player.escondido else "ESCONDERSE"
