extends Node2D


# ========================================
# STAGE 1 CAMERA SETTINGS
# ========================================

@export var use_camera_limits: bool = true
@export var camera_limit_left: int = -128
@export var camera_limit_top: int = -896
@export var camera_limit_right: int = 9472
@export var camera_limit_bottom: int = 7360


# ========================================
# READY
# ========================================

func _ready() -> void:
	apply_camera_limits()
	start_ambience()


func apply_camera_limits() -> void:
	if not use_camera_limits:
		return

	var player_camera: Camera2D = get_node_or_null("Player/Camera2D") as Camera2D

	if player_camera == null:
		return

	player_camera.limit_left = camera_limit_left
	player_camera.limit_top = camera_limit_top
	player_camera.limit_right = camera_limit_right
	player_camera.limit_bottom = camera_limit_bottom
	player_camera.reset_smoothing()


func start_ambience() -> void:
	var ambience: AudioStreamPlayer = get_node_or_null("AmbiencePlayer") as AudioStreamPlayer
	if ambience != null and ambience.stream != null and not ambience.playing:
		ambience.play()
