extends Control

@onready var fill = $Barra_de_Paranoia/Paranoia_Fill

func _ready():
	ParanoiaSystem.paranoia_changed.connect(_actualizar)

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
