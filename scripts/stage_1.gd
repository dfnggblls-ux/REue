extends Node2D


# ========================================
# STAGE 1 CAMERA SETTINGS
# ========================================

@export var use_camera_limits: bool = true
@export var camera_limit_left: int = -128
@export var camera_limit_top: int = -896
@export var camera_limit_right: int = 9472
@export var camera_limit_bottom: int = 7360


@onready var player_node: Node = get_node_or_null("Player")
@onready var mini_boss: Node = get_node_or_null("Enemies/ToyAirPlaneBoss")
@onready var exit_portal: Node2D = get_node_or_null("ExitPortal") as Node2D
@onready var post_cutscene: Node = get_node_or_null("PostBossCutscene")


# ========================================
# READY
# ========================================

func _ready() -> void:
	apply_camera_limits()
	start_ambience()
	setup_boss_exit_lock()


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


func setup_boss_exit_lock() -> void:
	if exit_portal == null:
		return

	if mini_boss != null and mini_boss.has_signal("enemy_defeated"):
		exit_portal.visible = false
		exit_portal.process_mode = Node.PROCESS_MODE_DISABLED
		mini_boss.connect("enemy_defeated", _on_boss_defeated)


func _on_boss_defeated() -> void:
	if post_cutscene != null and post_cutscene.has_method("play_then_unlock_portal"):
		post_cutscene.call("play_then_unlock_portal", player_node, exit_portal)
	elif exit_portal != null:
		exit_portal.visible = true
		exit_portal.process_mode = Node.PROCESS_MODE_INHERIT
		print("Stage 1: Exit Portal UNLOCKED!")
