extends CharacterBody3D

@export var speed := 4.0
@export var mouse_sensitivity := 0.002
@export var camera_smoothness := 10.0


# HEAD BOB

@export var bob_frequency := 6.0
@export var bob_amplitude := 0.05

var bob_time := 0.0
var original_camera_position := Vector3.ZERO


# pasos

@export var footstep_sounds: Array[AudioStream]
@export var footstep_volume_db := -8.0

var step_phase := 0


# base

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var camera_pivot = $CameraPivot
@onready var step_audio: AudioStreamPlayer3D = $StepAudio

var target_rotation_x := 0.0
var escondido := false
var esconder_offset := 0.0

func _ready():
	
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	add_to_group("player")
	original_camera_position = camera_pivot.position

func toggle_esconder():
	escondido = not escondido
	if escondido:
		add_to_group("hiding")
		esconder_offset = -0.7
	else:
		remove_from_group("hiding")
		esconder_offset = 0.0

# INPUT

func _input(event):
	if event is InputEventMouseMotion:

		rotate_y(-event.relative.x * mouse_sensitivity)

		target_rotation_x -= event.relative.y * mouse_sensitivity

		target_rotation_x = clamp(target_rotation_x, deg_to_rad(-80), deg_to_rad(80))

# Físicas

func _physics_process(delta):
	
	
	# GRAVEDAD
	
	if not is_on_floor():
		velocity.y -= gravity * delta

	# INPUT

	var input_dir = Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_back"
	)

	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	# Movimiento

	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	move_and_slide()

	# Rotación de la cámara 

	camera_pivot.rotation.x = lerp(
		camera_pivot.rotation.x,
		target_rotation_x,
		delta * camera_smoothness
	)
	ParanoiaSystem.set_moving(input_dir.length() > 0 and is_on_floor())
	
	# HEAD BOB + pasos sincronizados
	
	var is_moving = input_dir.length() > 0 and is_on_floor()

	if is_moving:
		bob_time += delta * bob_frequency

		handle_footsteps() # 👈 sincronización aquí

		var bob_offset = Vector3(
			cos(bob_time) * bob_amplitude,
			abs(sin(bob_time)) * bob_amplitude,
			0
		)

		camera_pivot.position = original_camera_position + bob_offset + Vector3(0, esconder_offset, 0)
	else:
		# Reset importante para evitar pasos fantasma
		step_phase = 0
		bob_time = 0.0

		var target_pos = original_camera_position + Vector3(0, esconder_offset, 0)
		camera_pivot.position = camera_pivot.position.lerp(
			target_pos,
			delta * 5.0
		)

	# NO MOVERSE mientras escondido
	if escondido:
		velocity.x = 0
		velocity.z = 0

# Lógica de los pasos

func handle_footsteps():
	var wave = sin(bob_time)

	# Paso izquierdo
	if wave < -0.9 and step_phase == 0:
		play_footstep()
		step_phase = 1

	# Paso derecho
	elif wave > 0.9 and step_phase == 1:
		play_footstep()
		step_phase = 0


func play_footstep():
	if footstep_sounds.is_empty():
		return

	step_audio.stream = footstep_sounds[randi() % footstep_sounds.size()]
	step_audio.stop()
	step_audio.volume_db = footstep_volume_db
	step_audio.pitch_scale = randf_range(0.96, 1.04)
	step_audio.play()
