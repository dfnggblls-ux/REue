extends Node2D


# ========================================
# PORTAL SETTINGS
# ========================================

@export_file("*.tscn") var target_scene_path: String = ""
@export var prompt_text: String = "[E]"
@export var fade_duration: float = 0.6

@export var show_placeholder: bool = true
@export var portal_color: Color = Color(0.66, 0.72, 0.84, 0.8)

var player_in_range: CharacterBody2D = null
var is_transitioning: bool = false
var pulse_time: float = 0.0


# ========================================
# NODE REFERENCES
# ========================================

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var interaction_area: Area2D = $InteractionArea
@onready var prompt_label: Label = $PromptLabel
@onready var fade_rect: ColorRect = $TransitionLayer/FadeRect


# ========================================
# READY
# ========================================

func _ready() -> void:
	interaction_area.body_entered.connect(_on_interaction_body_entered)
	interaction_area.body_exited.connect(_on_interaction_body_exited)

	prompt_label.text = prompt_text
	prompt_label.visible = false
	prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	fade_rect.visible = false
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	queue_redraw()


# ========================================
# PROCESS
# ========================================

func _process(delta: float) -> void:
	if show_placeholder:
		pulse_time += delta
		queue_redraw()

	if can_interact() and Input.is_action_just_pressed("interact"):
		start_transition()


func can_interact() -> bool:
	if is_transitioning:
		return false

	if not is_instance_valid(player_in_range):
		return false

	if player_in_range.get("is_dead") == true:
		return false

	return true


func update_prompt_visibility() -> void:
	prompt_label.visible = can_interact()


# ========================================
# STAGE TRANSITION
# ========================================

func start_transition() -> void:
	if is_transitioning:
		return

	if target_scene_path.is_empty():
		push_warning("StagePortal: target_scene_path is empty.")
		return

	if not ResourceLoader.exists(target_scene_path):
		push_error("StagePortal: Target scene not found: " + target_scene_path)
		return

	is_transitioning = true
	prompt_label.visible = false

	print("StagePortal: Moving to ", target_scene_path)

	fade_rect.visible = true
	fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)

	var tween: Tween = create_tween()
	tween.tween_property(
		fade_rect,
		"color:a",
		1.0,
		maxf(fade_duration, 0.05)
	)

	await tween.finished

	var change_error: Error = get_tree().change_scene_to_file(target_scene_path)
	if change_error != OK:
		is_transitioning = false
		fade_rect.visible = false
		update_prompt_visibility()
		push_error("StagePortal: Failed to change scene to " + target_scene_path)


# ========================================
# DETECTION SIGNALS
# ========================================

func _on_interaction_body_entered(body: Node2D) -> void:
	var candidate: CharacterBody2D = body as CharacterBody2D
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
# PLACEHOLDER VISUAL (PINTU / PORTAL)
# ========================================

func _draw() -> void:
	if not show_placeholder:
		return

	var pulse: float = 0.72 + 0.28 * sin(pulse_time * 2.2)

	# Bingkai pintu sederhana
	draw_rect(
		Rect2(-24, -46, 48, 92),
		Color(0.11, 0.12, 0.16, 0.95)
	)

	# Cahaya celah pintu yang redup
	var inner_color: Color = portal_color
	inner_color.a = portal_color.a * 0.25 * pulse
	draw_rect(
		Rect2(-18, -40, 36, 80),
		inner_color
	)

	# Garis pinggir pintu
	var border_color: Color = portal_color
	border_color.a = portal_color.a * pulse
	draw_rect(
		Rect2(-24, -46, 48, 92),
		border_color,
		false,
		2.0
	)
