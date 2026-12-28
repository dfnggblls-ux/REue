extends Node2D


# ========================================
# STAGE 5 SETTINGS (FATHER — FINAL CONFRONTATION)
# ========================================

@export var use_camera_limits: bool = true
@export var camera_limit_left: int = 64
@export var camera_limit_top: int = 64
@export var camera_limit_right: int = 2048
@export var camera_limit_bottom: int = 1152

@export var phase1_modulate: Color = Color(0.84, 0.80, 0.82, 1.0)
@export var phase2_modulate: Color = Color(0.68, 0.48, 0.50, 1.0)
@export var aftermath_modulate: Color = Color(0.92, 0.90, 0.86, 1.0)

var glowing_door_unlocked: bool = false
var glow_time: float = 0.0


# ========================================
# NODE REFERENCES
# ========================================

@onready var stage_modulate: CanvasModulate = get_node_or_null("StageModulate") as CanvasModulate
@onready var boss_music_player: AudioStreamPlayer = get_node_or_null("BossMusicPlayer") as AudioStreamPlayer
@onready var aftermath_ambience_player: AudioStreamPlayer = get_node_or_null("AftermathAmbiencePlayer") as AudioStreamPlayer
@onready var player_node: Node = get_node_or_null("Player")
@onready var father_boss: Node = get_node_or_null("FatherBoss")
@onready var glowing_door: Node2D = get_node_or_null("GlowingDoorPortal") as Node2D
@onready var post_cutscene: Node = get_node_or_null("PostBossCutscene")


# ========================================
# READY
# ========================================

func _ready() -> void:
	apply_camera_limits()
	setup_stage_start()
	setup_boss_signals()


func _process(delta: float) -> void:
	if glowing_door_unlocked:
		glow_time += delta
		queue_redraw()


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
	player_camera.zoom = Vector2.ONE
	player_camera.reset_smoothing()


func setup_stage_start() -> void:
	if stage_modulate != null:
		stage_modulate.color = phase1_modulate

	if glowing_door != null:
		glowing_door.visible = false
		glowing_door.process_mode = Node.PROCESS_MODE_DISABLED


func setup_boss_signals() -> void:
	if father_boss == null:
		return

	if father_boss.has_signal("boss_activated"):
		father_boss.connect("boss_activated", _on_boss_activated)

	if father_boss.has_signal("phase_changed"):
		father_boss.connect("phase_changed", _on_boss_phase_changed)

	if father_boss.has_signal("boss_defeated"):
		father_boss.connect("boss_defeated", _on_boss_defeated)


# ========================================
# BOSS EVENTS -> PINTU BERSINAR TERBUKA
# ========================================

func _on_boss_activated() -> void:
	if boss_music_player != null and boss_music_player.stream != null and not boss_music_player.playing:
		boss_music_player.play()


func _on_boss_phase_changed(phase: int) -> void:
	if phase >= 2 and stage_modulate != null:
		var tween: Tween = create_tween()
		tween.tween_property(stage_modulate, "color", phase2_modulate, 0.45)


func _on_boss_defeated() -> void:
	if boss_music_player != null and boss_music_player.playing:
		boss_music_player.stop()

	if aftermath_ambience_player != null and aftermath_ambience_player.stream != null and not aftermath_ambience_player.playing:
		aftermath_ambience_player.play()

	if stage_modulate != null:
		var tween: Tween = create_tween()
		tween.tween_property(stage_modulate, "color", aftermath_modulate, 1.2)

	glowing_door_unlocked = true
	if post_cutscene != null and post_cutscene.has_method("play_then_unlock_portal"):
		post_cutscene.call("play_then_unlock_portal", player_node, glowing_door)
	elif glowing_door != null:
		glowing_door.visible = true
		glowing_door.process_mode = Node.PROCESS_MODE_INHERIT
		print("Stage 5: Father defeated. Glowing Door to Ending UNLOCKED!")

	queue_redraw()


# ========================================
# CAHAYA PINTU BERSINAR (SAAT TERBUKA)
# ========================================

func _draw() -> void:
	if not glowing_door_unlocked or glowing_door == null:
		return

	var door_pos: Vector2 = glowing_door.position
	var pulse: float = 0.88 + 0.12 * sin(glow_time * 2.2)

	# Pancaran cahaya lembut dari pintu bercahaya menuntun Yuza ke kamar ayah
	draw_circle(door_pos, 185.0 * pulse, Color(1.0, 0.96, 0.84, 0.08))
	draw_circle(door_pos, 120.0 * pulse, Color(1.0, 0.97, 0.86, 0.14))
	draw_circle(door_pos, 68.0 * pulse, Color(1.0, 0.98, 0.90, 0.22))

	# Jalur cahaya tipis di lantai mengarah dari pintu ke kiri
	var beam: PackedVector2Array = PackedVector2Array([
		door_pos + Vector2(-24.0, -40.0),
		door_pos + Vector2(-340.0, -110.0),
		door_pos + Vector2(-340.0, 110.0),
		door_pos + Vector2(-24.0, 40.0)
	])
	draw_colored_polygon(beam, Color(1.0, 0.96, 0.84, 0.08 * pulse))
