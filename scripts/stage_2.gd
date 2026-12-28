extends Node2D


# ========================================
# STAGE 2 CAMERA SETTINGS (LORONG PANJANG)
# ========================================

@export var use_camera_limits: bool = true
@export var camera_limit_left: int = 64
@export var camera_limit_top: int = 0
@export var camera_limit_right: int = 3136
@export var camera_limit_bottom: int = 800


# ========================================
# NODE REFERENCES
# ========================================

@onready var player_node: Node = get_node_or_null("Player")
@onready var boss: Node = get_node_or_null("HermitCrabBoss")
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

	if boss != null and boss.has_signal("boss_defeated"):
		# Kunci pintu keluar sampai Boss Stage 2 dikalahkan
		exit_portal.visible = false
		exit_portal.process_mode = Node.PROCESS_MODE_DISABLED
		boss.connect("boss_defeated", _on_boss_defeated)


func _on_boss_defeated() -> void:
	if post_cutscene != null and post_cutscene.has_method("play_then_unlock_portal"):
		post_cutscene.call("play_then_unlock_portal", player_node, exit_portal)
	elif exit_portal != null:
		exit_portal.visible = true
		exit_portal.process_mode = Node.PROCESS_MODE_INHERIT
		print("Stage 2: Exit Portal UNLOCKED!")
