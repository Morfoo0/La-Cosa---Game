extends Node

signal paranoia_changed(value: float)
signal threshold_reached(level: int)

enum Threshold { CALM = 0, UNEASY = 1, FEARFUL = 2, TERRIFIED = 3 }

var paranoia := 0.0:
	set(value):
		paranoia = clamp(value, 0.0, 1.0)
		paranoia_changed.emit(paranoia)
		check_thresholds()

var current_threshold := Threshold.CALM

var decay_rate := 0.001
var dark_areas_mult := 0.008
var movement_mult := 0.0005
var monster_sight_mult := 0.002
var time_mult := 0.001

var dark_zone_count := 0
var is_moving := false
var monster_visible := false

func _process(delta):
	var change := 0.0

	if dark_zone_count > 0:
		change += dark_areas_mult * delta
	if is_moving:
		change += movement_mult * delta
	if monster_visible:
		change += monster_sight_mult * delta

	change += time_mult * delta

	if change == 0.0 and paranoia > 0.0:
		change -= decay_rate * delta

	paranoia += change

func enter_dark_zone():
	dark_zone_count += 1

func exit_dark_zone():
	dark_zone_count -= 1
	if dark_zone_count < 0:
		dark_zone_count = 0

func set_moving(value: bool):
	is_moving = value

func set_monster_visible(value: bool):
	monster_visible = value

func add_paranoia(amount: float):
	paranoia += amount

func reduce_paranoia(amount: float):
	paranoia -= amount

func check_thresholds():
	if paranoia >= 0.9 and current_threshold < Threshold.TERRIFIED:
		current_threshold = Threshold.TERRIFIED
		threshold_reached.emit(Threshold.TERRIFIED)
	elif paranoia >= 0.6 and current_threshold < Threshold.FEARFUL:
		current_threshold = Threshold.FEARFUL
		threshold_reached.emit(Threshold.FEARFUL)
	elif paranoia >= 0.3 and current_threshold < Threshold.UNEASY:
		current_threshold = Threshold.UNEASY
		threshold_reached.emit(Threshold.UNEASY)
