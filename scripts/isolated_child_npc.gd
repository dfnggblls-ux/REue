extends Node2D


# ========================================
# PLACEHOLDER & ANIMATION SETTINGS
# ========================================

@export var show_placeholder: bool = true
@export var play_motion_speed: float = 2.6


# ========================================
# INTERACTION SETTINGS
# ========================================

@export var prompt_text: String = "[E]"
@export var silent_response_text: String = "..."
@export var response_duration: float = 1.6

var player_in_range: CharacterBody2D = null
var response_time_left: float = 0.0
var play_time: float = 0.0


# ========================================
# NODE REFERENCES
# ========================================

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var interaction_area: Area2D = $InteractionArea
@onready var prompt_label: Label = $PromptLabel
@onready var response_label: Label = $ResponseLabel


# ========================================
# READY
# ========================================

func _ready() -> void:
	interaction_area.body_entered.connect(_on_interaction_body_entered)
	interaction_area.body_exited.connect(_on_interaction_body_exited)

	setup_labels()
	update_prompt_visibility()
	queue_redraw()


func setup_labels() -> void:
	prompt_label.text = prompt_text
	prompt_label.visible = false
	prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	response_label.text = silent_response_text
	response_label.visible = false
	response_label.mouse_filter = Control.MOUSE_FILTER_IGNORE


# ========================================
# PROCESS
# ========================================

func _process(delta: float) -> void:
	# Gerakan bermain pelan terus berlanjut meski diajak interaksi
	if show_placeholder:
		play_time += delta
		queue_redraw()

	if response_time_left > 0.0:
		response_time_left = maxf(response_time_left - delta, 0.0)

		var fade_ratio := clampf(
			response_time_left / maxf(response_duration * 0.45, 0.01),
			0.0,
			1.0
		)
		response_label.modulate.a = fade_ratio

		if response_time_left <= 0.0:
			response_label.visible = false
			update_prompt_visibility()

	if can_interact() and Input.is_action_just_pressed("interact"):
		trigger_silent_interaction()


func can_interact() -> bool:
	if not is_instance_valid(player_in_range):
		return false

	if player_in_range.get("is_dead") == true:
		return false

	if response_time_left > 0.0:
		return false

	return true


func trigger_silent_interaction() -> void:
	# Anak kecil tidak menoleh, tidak menjawab, dan tetap bermain sendiri
	print("IsolatedChild: No response. Keeps playing.")

	if silent_response_text.is_empty():
		return

	response_label.text = silent_response_text
	response_label.modulate.a = 0.85
	response_label.visible = true
	response_time_left = maxf(response_duration, 0.2)

	prompt_label.visible = false


func update_prompt_visibility() -> void:
	prompt_label.visible = can_interact()


# ========================================
# DETECTION SIGNALS
# ========================================

func _on_interaction_body_entered(body: Node2D) -> void:
	var candidate := body as CharacterBody2D
	if candidate == null:
		return

	if not candidate.is_in_group("player"):
		return

	player_in_range = candidate
	update_prompt_visibility()


func _on_interaction_body_exited(body: Node2D) -> void:
	if body != player_in_range:
		return

	player_in_range = null
	update_prompt_visibility()


# ========================================
# PLACEHOLDER VISUAL (ANAK BERMAIN SENDIRI)
# ========================================

func _draw() -> void:
	if not show_placeholder:
		return

	var sway := sin(play_time * play_motion_speed) * 2.5
	var toy_bob := cos(play_time * play_motion_speed * 1.4) * 3.0

	# Bayangan lembut di lantai
	draw_circle(
		Vector2(0, 14),
		18.0,
		Color(0.0, 0.0, 0.0, 0.28)
	)

	# Tubuh kecil duduk (placeholder sampai sprite asli dibuat)
	draw_rect(
		Rect2(-12, -8, 24, 22),
		Color(0.32, 0.34, 0.40, 1.0)
	)

	# Kepala menunduk ke mainan
	draw_rect(
		Rect2(-10 + sway * 0.35, -24, 20, 16),
		Color(0.68, 0.60, 0.54, 1.0)
	)

	# Rambut gelap
	draw_rect(
		Rect2(-11 + sway * 0.35, -26, 22, 8),
		Color(0.16, 0.14, 0.16, 1.0)
	)

	# Mainan kecil di lantai yang digerakkan pelan
	draw_rect(
		Rect2(-6 + toy_bob, 16, 12, 7),
		Color(0.55, 0.45, 0.44, 1.0)
	)
