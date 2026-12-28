extends Node2D


# ========================================
# STAGE 4 SETTINGS (MOTHER — CALM -> CHAOS -> SILENCE)
# ========================================

enum StageMood {
	CALM,
	CHAOS,
	AFTERMATH
}

@export var use_camera_limits: bool = true
@export var camera_limit_left: int = 64
@export var camera_limit_top: int = 64
@export var camera_limit_right: int = 1856
@export var camera_limit_bottom: int = 1024

@export var calm_modulate: Color = Color(0.96, 0.95, 0.93, 1.0)
@export var chaos_low_modulate: Color = Color(0.58, 0.36, 0.38, 1.0)
@export var chaos_peak_modulate: Color = Color(0.32, 0.12, 0.16, 1.0)
@export var aftermath_modulate: Color = Color(0.56, 0.59, 0.65, 1.0)

var mood: StageMood = StageMood.CALM
var chaos_stress: float = 0.0
var chaos_time: float = 0.0
var beat_phase: float = 0.0
var beat_triggered_this_cycle: bool = false
var hit_spike: float = 0.0


# ========================================
# NODE REFERENCES
# ========================================

@onready var stage_modulate: CanvasModulate = get_node_or_null("StageModulate") as CanvasModulate
@onready var chaos_overlay: Control = get_node_or_null("ChaosOverlay/HeartbeatVignette") as Control
@onready var calm_ambience: AudioStreamPlayer = get_node_or_null("CalmAmbiencePlayer") as AudioStreamPlayer
@onready var chaos_ambience: AudioStreamPlayer = get_node_or_null("ChaosAmbiencePlayer") as AudioStreamPlayer
@onready var heartbeat_player: AudioStreamPlayer = get_node_or_null("HeartbeatPlayer") as AudioStreamPlayer
@onready var mother_figure: Node = get_node_or_null("MotherFigure")
@onready var exit_portal: Node2D = get_node_or_null("ExitPortal") as Node2D
@onready var player_camera: Camera2D = get_node_or_null("Player/Camera2D") as Camera2D


# ========================================
# READY
# ========================================

func _ready() -> void:
	apply_camera_limits()
	setup_calm_start()
	setup_mother_signals()


func apply_camera_limits() -> void:
	if not use_camera_limits:
		return

	if player_camera == null:
		return

	player_camera.limit_left = camera_limit_left
	player_camera.limit_top = camera_limit_top
	player_camera.limit_right = camera_limit_right
	player_camera.limit_bottom = camera_limit_bottom
	player_camera.zoom = Vector2.ONE
	player_camera.reset_smoothing()


func setup_calm_start() -> void:
	mood = StageMood.CALM
	chaos_stress = 0.0
	chaos_time = 0.0
	beat_phase = 0.0
	beat_triggered_this_cycle = false
	hit_spike = 0.0

	if stage_modulate != null:
		stage_modulate.color = calm_modulate

	if chaos_overlay != null and chaos_overlay.has_method("set_chaos_state"):
		chaos_overlay.call("set_chaos_state", 0.0, 0.0, 0.0)

	if calm_ambience != null and calm_ambience.stream != null and not calm_ambience.playing:
		calm_ambience.play()

	if exit_portal != null:
		exit_portal.visible = false
		exit_portal.process_mode = Node.PROCESS_MODE_DISABLED


func setup_mother_signals() -> void:
	if mother_figure == null:
		return

	if mother_figure.has_signal("proximity_triggered"):
		mother_figure.connect("proximity_triggered", _on_mother_proximity_triggered)

	if mother_figure.has_signal("health_changed"):
		mother_figure.connect("health_changed", _on_mother_health_changed)

	if mother_figure.has_signal("mother_defeated"):
		mother_figure.connect("mother_defeated", _on_mother_defeated)


# ========================================
# PROCESS (PSYCHO HEARTBEAT PULSE SAAT CHAOS)
# ========================================

func _process(delta: float) -> void:
	if mood != StageMood.CHAOS:
		return

	chaos_time += delta
	hit_spike = maxf(hit_spike - delta * 2.6, 0.0)

	# Detak jantung makin cepat saat HP Ibu makin menipis (~75 BPM -> ~143 BPM)
	var beat_period: float = lerpf(0.80, 0.42, chaos_stress)
	var prev_phase: float = beat_phase
	beat_phase = fposmod(beat_phase + delta / beat_period, 1.0)

	if beat_phase < prev_phase:
		beat_triggered_this_cycle = false

	if not beat_triggered_this_cycle and beat_phase >= 0.06:
		beat_triggered_this_cycle = true
		on_heartbeat_peak()

	var lub_dub: float = compute_heartbeat_pulse(beat_phase)
	var combined_pulse: float = clampf(maxf(lub_dub, hit_spike * 0.85), 0.0, 1.0)

	# 1. Update efek layar merah + vignette + static glitch
	if chaos_overlay != null and chaos_overlay.has_method("set_chaos_state"):
		chaos_overlay.call("set_chaos_state", chaos_stress, combined_pulse, chaos_time)

	# 2. Update warna ruangan berdenyut gelap-merah
	if stage_modulate != null:
		var tint_t: float = clampf(chaos_stress * 0.55 + combined_pulse * 0.45, 0.0, 1.0)
		stage_modulate.color = chaos_low_modulate.lerp(chaos_peak_modulate, tint_t)

	# 3. Kamera berdenyut zoom in-out seperti detak jantung psycho
	if is_instance_valid(player_camera):
		var target_zoom_val: float = 1.0 + chaos_stress * 0.025 + combined_pulse * (0.035 + chaos_stress * 0.045)
		var target_zoom: Vector2 = Vector2(target_zoom_val, target_zoom_val)
		player_camera.zoom = player_camera.zoom.lerp(target_zoom, clampf(delta * 16.0, 0.0, 1.0))


func compute_heartbeat_pulse(phase: float) -> float:
	var lub_dist: float = (phase - 0.08) / 0.045
	var lub: float = exp(-(lub_dist * lub_dist))
	var dub_dist: float = (phase - 0.24) / 0.050
	var dub: float = 0.72 * exp(-(dub_dist * dub_dist))
	return clampf(lub + dub, 0.0, 1.0)


func on_heartbeat_peak() -> void:
	if heartbeat_player != null and heartbeat_player.stream != null:
		heartbeat_player.play()

	# Getaran halus tiap detak jantung (jangan timpa heavy shake saat baru memukul)
	if hit_spike <= 0.35 and is_instance_valid(player_camera) and player_camera.has_method("shake"):
		player_camera.call("shake", 1.1 + chaos_stress * 1.9, 0.09)


# ========================================
# TRANSISI SUASANA (CALM -> CHAOS -> AFTERMATH)
# ========================================

func _on_mother_proximity_triggered() -> void:
	enter_chaos()


func enter_chaos() -> void:
	if mood != StageMood.CALM:
		return

	mood = StageMood.CHAOS
	chaos_stress = 0.25
	chaos_time = 0.0
	beat_phase = 0.0
	beat_triggered_this_cycle = false
	hit_spike = 0.85

	if calm_ambience != null and calm_ambience.playing:
		calm_ambience.stop()

	if chaos_ambience != null and chaos_ambience.stream != null and not chaos_ambience.playing:
		chaos_ambience.play()

	if heartbeat_player != null and heartbeat_player.stream != null:
		heartbeat_player.play()

	if is_instance_valid(player_camera) and player_camera.has_method("shake"):
		player_camera.call("shake", 4.5, 0.22)

	print("Stage 4: CALM -> CHAOS (Psycho Heartbeat Active)")


func _on_mother_health_changed(current_hp: int, max_hp: int) -> void:
	if mood == StageMood.CALM:
		enter_chaos()

	var ratio: float = clampf(float(current_hp) / maxf(float(max_hp), 1.0), 0.0, 1.0)
	var missing: float = 1.0 - ratio
	chaos_stress = clampf(0.25 + missing * 0.75, 0.25, 1.0)
	hit_spike = 1.0


func _on_mother_defeated() -> void:
	mood = StageMood.AFTERMATH

	if calm_ambience != null and calm_ambience.playing:
		calm_ambience.stop()

	if chaos_ambience != null and chaos_ambience.playing:
		chaos_ambience.stop()

	if heartbeat_player != null and heartbeat_player.playing:
		heartbeat_player.stop()

	if chaos_overlay != null and chaos_overlay.has_method("set_chaos_state"):
		chaos_overlay.call("set_chaos_state", 0.0, 0.0, 0.0)

	if stage_modulate != null:
		stage_modulate.color = aftermath_modulate

	if is_instance_valid(player_camera):
		var zoom_tween: Tween = create_tween()
		zoom_tween.set_trans(Tween.TRANS_QUAD)
		zoom_tween.set_ease(Tween.EASE_OUT)
		zoom_tween.tween_property(player_camera, "zoom", Vector2.ONE, 0.55)

	var post_cutscene: Node = get_node_or_null("PostBossCutscene")
	var player_node: Node = get_node_or_null("Player")
	if post_cutscene != null and post_cutscene.has_method("play_then_unlock_portal"):
		post_cutscene.call("play_then_unlock_portal", player_node, exit_portal)
	elif exit_portal != null:
		exit_portal.visible = true
		exit_portal.process_mode = Node.PROCESS_MODE_INHERIT
		print("Stage 4: Silence returns. Exit Portal UNLOCKED!")
