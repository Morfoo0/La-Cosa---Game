extends CharacterBody3D

enum State { HIDDEN, AMBIENT, JUMPSCARE, PATROL, CHASE, HUNT }

@export var patrol_speed := 3.0
@export var chase_speed := 5.0
@export var hunt_speed := 7.0
@export var view_distance := 25.0
@export var view_angle := deg_to_rad(60.0)
@export var hear_distance := 15.0
@export var fade_duration := 1.5
@export var jumpscare_cooldown_min := 15.0
@export var jumpscare_cooldown_max := 30.0
@export var lose_player_time := 5.0

var current_state := State.HIDDEN

var player: CharacterBody3D
var player_camera: Camera3D

@onready var audio_player: AudioStreamPlayer3D = $AudioStreamPlayer3D
@onready var monster_detector: Area3D = $MonsterDetector

var mesh_instances: Array[MeshInstance3D]

var ambient_fade_out := false
var ambient_fade_progress := 0.0
var jumpscare_timer := 0.0
var jumpscare_progress := 0.0
var patrol_wait_timer := 0.0
var patrol_target: Vector3
var last_known_position: Vector3
var chase_timer := 0.0

signal game_over()

func _ready():
	ParanoiaSystem.threshold_reached.connect(_on_threshold_reached)
	add_to_group("monster")

	mesh_instances = [$Torso, $Cabeza, $Brazos, $Brazos2]

	for m in mesh_instances:
		if m.material_override:
			m.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_set_visibility(false)

func _set_visibility(value: bool):
	for m in mesh_instances:
		m.visible = value
	$CollisionShape3D.disabled = not value
	ParanoiaSystem.set_monster_visible(value)

func _on_threshold_reached(level: int):
	match level:
		ParanoiaSystem.Threshold.UNEASY:
			if current_state == State.HIDDEN:
				_change_state(State.AMBIENT)
		ParanoiaSystem.Threshold.FEARFUL:
			if current_state in [State.HIDDEN, State.AMBIENT]:
				_change_state(State.PATROL)
		ParanoiaSystem.Threshold.TERRIFIED:
			if current_state != State.HUNT:
				_change_state(State.HUNT)

func _change_state(new_state: State):
	current_state = new_state

	match new_state:
		State.HIDDEN:
			_set_visibility(false)
		State.AMBIENT:
			_set_visibility(true)
			_teleport_to_distant_position()
			ambient_fade_out = false
			ambient_fade_progress = 0.0
			_reset_mesh_alpha()
			_schedule_jumpscare()
		State.JUMPSCARE:
			_set_visibility(true)
			_position_near_player(6.0)
			jumpscare_progress = 0.0
		State.PATROL:
			_set_visibility(true)
			_pick_patrol_target()
			patrol_wait_timer = 0.0
		State.CHASE:
			_set_visibility(true)
			chase_timer = 0.0
			if player:
				last_known_position = player.global_position
		State.HUNT:
			_set_visibility(true)
			if player:
				last_known_position = player.global_position

func _physics_process(delta):
	if not player:
		player = get_tree().get_first_node_in_group("player")
	if not player:
		return

	if not player_camera:
		player_camera = get_viewport().get_camera_3d()

	if current_state in [State.PATROL, State.CHASE, State.HUNT]:
		global_position.y = 0.5

	match current_state:
		State.HIDDEN: _process_hidden(delta)
		State.AMBIENT: _process_ambient(delta)
		State.JUMPSCARE: _process_jumpscare(delta)
		State.PATROL: _process_patrol(delta)
		State.CHASE: _process_chase(delta)
		State.HUNT: _process_hunt(delta)

	move_and_slide()

	if current_state in [State.PATROL, State.CHASE, State.HUNT]:
		global_position.y = player.global_position.y

# -------- HIDDEN --------
func _process_hidden(_delta):
	if ParanoiaSystem.current_threshold >= ParanoiaSystem.Threshold.UNEASY:
		_change_state(State.AMBIENT)

# -------- AMBIENT --------
func _process_ambient(delta):
	if ParanoiaSystem.current_threshold < ParanoiaSystem.Threshold.UNEASY:
		_change_state(State.HIDDEN)
		return

	if ParanoiaSystem.current_threshold >= ParanoiaSystem.Threshold.FEARFUL:
		_change_state(State.PATROL)
		return

	if _player_is_looking_at_me():
		if not ambient_fade_out:
			ambient_fade_out = true
			ambient_fade_progress = 0.0

	if ambient_fade_out:
		ambient_fade_progress += delta / fade_duration
		var alpha = 1.0 - clampf(ambient_fade_progress, 0.0, 1.0)
		_set_mesh_alpha(alpha)
		if ambient_fade_progress >= 1.0:
			_teleport_to_distant_position()
			ambient_fade_out = false
			ambient_fade_progress = 0.0
			_reset_mesh_alpha()

	jumpscare_timer -= delta
	if jumpscare_timer <= 0.0:
		_change_state(State.JUMPSCARE)

# -------- JUMPSCARE --------
func _process_jumpscare(delta):
	jumpscare_progress += delta / 2.0

	if jumpscare_progress < 0.5:
		_set_mesh_alpha(jumpscare_progress / 0.5)
	else:
		_set_mesh_alpha(1.0 - (jumpscare_progress - 0.5) / 1.5)

	if jumpscare_progress >= 2.0:
		_reset_mesh_alpha()
		if ParanoiaSystem.current_threshold >= ParanoiaSystem.Threshold.FEARFUL:
			_change_state(State.PATROL)
		elif ParanoiaSystem.current_threshold >= ParanoiaSystem.Threshold.UNEASY:
			_change_state(State.AMBIENT)
		else:
			_change_state(State.HIDDEN)

# -------- PATROL --------
func _process_patrol(delta):
	if ParanoiaSystem.current_threshold < ParanoiaSystem.Threshold.FEARFUL:
		if ParanoiaSystem.current_threshold >= ParanoiaSystem.Threshold.UNEASY:
			_change_state(State.AMBIENT)
		else:
			_change_state(State.HIDDEN)
		return

	if patrol_wait_timer > 0.0:
		patrol_wait_timer -= delta
		return

	if not _move_toward(patrol_target, patrol_speed):
		_pick_patrol_target()
		patrol_wait_timer = randf_range(1.0, 3.0)
		return

	if _can_see_player():
		_change_state(State.CHASE)
		return
	if _can_hear_player():
		last_known_position = player.global_position
		_change_state(State.CHASE)

# -------- CHASE --------
func _process_chase(delta):
	if ParanoiaSystem.current_threshold < ParanoiaSystem.Threshold.FEARFUL:
		_change_state(State.PATROL)
		return

	if _can_see_player():
		chase_timer = 0.0
		last_known_position = player.global_position
	else:
		chase_timer += delta

	if chase_timer >= lose_player_time:
		_change_state(State.PATROL)
		return

	_move_toward(last_known_position, chase_speed)
	_check_caught_player()

# -------- HUNT --------
func _process_hunt(_delta):
	if ParanoiaSystem.current_threshold < ParanoiaSystem.Threshold.TERRIFIED:
		_change_state(State.CHASE)
		return

	last_known_position = player.global_position
	_move_toward(last_known_position, hunt_speed)
	_check_caught_player()

# ======== HELPERS ========

func _move_toward(target: Vector3, speed: float) -> bool:
	var diff = target - global_position
	var flat_dir = Vector3(diff.x, 0, diff.z)

	if flat_dir.length() > 0.5:
		flat_dir = flat_dir.normalized()
		velocity.x = flat_dir.x * speed
		velocity.z = flat_dir.z * speed
		look_at(global_position + flat_dir, Vector3.UP)
		return true

	velocity.x = 0
	velocity.z = 0
	return false

func _check_caught_player():
	var flat_dist = Vector2(global_position.x, global_position.z).distance_to(
		Vector2(player.global_position.x, player.global_position.z)
	)
	if flat_dist < 0.8:
		game_over.emit()
		_change_state(State.HIDDEN)

func _can_see_player() -> bool:
	if player.is_in_group("hiding"):
		return false
	var dist = global_position.distance_to(player.global_position)
	if dist > view_distance:
		return false

	var dir_to_player = (player.global_position - global_position).normalized()
	var forward = -global_transform.basis.z
	if forward.dot(dir_to_player) < cos(view_angle):
		return false

	var start = global_position + Vector3.UP * 1.0
	var end = player.global_position + Vector3.UP * 0.5
	var query = PhysicsRayQueryParameters3D.create(start, end)
	query.exclude = [get_rid()]
	var result = get_world_3d().direct_space_state.intersect_ray(query)
	return result and result.collider.is_in_group("player")

func _can_hear_player() -> bool:
	if not ParanoiaSystem.is_moving:
		return false
	return global_position.distance_to(player.global_position) <= hear_distance

func _player_is_looking_at_me() -> bool:
	if not player_camera:
		return false

	var cam_pos = player_camera.global_position
	var cam_forward = -player_camera.global_transform.basis.z
	var dir_to_me = (global_position - cam_pos).normalized()

	if cam_forward.dot(dir_to_me) < cos(deg_to_rad(15.0)):
		return false

	var query = PhysicsRayQueryParameters3D.create(cam_pos, global_position)
	query.exclude = [player.get_rid()]
	var result = get_world_3d().direct_space_state.intersect_ray(query)
	return result and result.collider == self

func _teleport_to_distant_position():
	var angle = randf_range(0, TAU)
	var dist = randf_range(20.0, 40.0)
	global_position = Vector3(
		player.global_position.x + cos(angle) * dist,
		player.global_position.y,
		player.global_position.z + sin(angle) * dist
	)
	look_at(player.global_position, Vector3.UP)

func _position_near_player(distance: float = 6.0):
	var angle = randf_range(0, TAU)
	global_position = Vector3(
		player.global_position.x + cos(angle) * distance,
		player.global_position.y,
		player.global_position.z + sin(angle) * distance
	)
	look_at(player.global_position, Vector3.UP)

func _pick_patrol_target():
	patrol_target = Vector3(
		randf_range(-140.0, 140.0),
		player.global_position.y,
		randf_range(-140.0, 140.0)
	)

func _schedule_jumpscare():
	jumpscare_timer = randf_range(jumpscare_cooldown_min, jumpscare_cooldown_max)

func _set_mesh_alpha(alpha: float):
	for m in mesh_instances:
		if m.material_override:
			var c = m.material_override.albedo_color
			m.material_override.albedo_color = Color(c.r, c.g, c.b, alpha)

func _reset_mesh_alpha():
	for m in mesh_instances:
		if m.material_override:
			var c = m.material_override.albedo_color
			m.material_override.albedo_color = Color(c.r, c.g, c.b, 1.0)
