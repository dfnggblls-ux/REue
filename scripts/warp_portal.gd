extends Node2D


# ========================================
# WARP PORTAL SETTINGS (INTRA-STAGE)
# ========================================

@export var portal_label: String = "1A"
@export var destination_portal_path: NodePath
@export var prompt_text: String = "[E]"
@export var fade_duration: float = 0.22
@export var portal_color: Color = Color(0.68, 0.48, 0.94, 0.85)
@export var show_placeholder: bool = true

var player_in_range: CharacterBody2D = null
var is_warping: bool = false
var pulse_time: float = 0.0
var cooldown_left: float = 0.0


# ========================================
# NODE REFERENCES
# ========================================

@onready var interaction_area: Area2D = $InteractionArea
@onready var prompt_label: Label = $PromptLabel
@onready var code_label: Label = $CodeLabel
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

	code_label.text = portal_label
	code_label.visible = show_placeholder
	code_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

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

	if cooldown_left > 0.0:
		cooldown_left = maxf(cooldown_left - delta, 0.0)
		if cooldown_left <= 0.0:
			update_prompt_visibility()

	if can_interact() and Input.is_action_just_pressed("interact"):
		start_warp()


func can_interact() -> bool:
	if is_warping or cooldown_left > 0.0:
		return false

	if not is_instance_valid(player_in_range):
		return false

	if player_in_range.get("is_dead") == true:
		return false

	return true


func update_prompt_visibility() -> void:
	prompt_label.visible = can_interact()


func set_arrival_cooldown(seconds: float) -> void:
	cooldown_left = maxf(seconds, 0.3)
	prompt_label.visible = false


# ========================================
# WARP TRANSITION
# ========================================

func start_warp() -> void:
	if is_warping:
		return

	if destination_portal_path.is_empty():
		push_warning("WarpPortal: destination_portal_path is empty on " + name)
		return

	var target_node: Node2D = get_node_or_null(destination_portal_path) as Node2D
	if target_node == null:
		push_warning("WarpPortal: destination not found on " + name)
		return

	if not is_instance_valid(player_in_range):
		return

	var moving_player: CharacterBody2D = player_in_range
	is_warping = true
	prompt_label.visible = false

	fade_rect.visible = true
	fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)

	var half_duration: float = maxf(fade_duration, 0.05)
	var fade_in_tween: Tween = create_tween()
	fade_in_tween.tween_property(fade_rect, "color:a", 1.0, half_duration)
	await fade_in_tween.finished

	if is_instance_valid(moving_player) and is_instance_valid(target_node):
		# Geser sedikit ke atas agar kaki Yuza (y + 78) mendarat pas di pusat portal tujuan
		moving_player.global_position = target_node.global_position + Vector2(0.0, -54.0)
		moving_player.velocity = Vector2.ZERO

		var cam: Camera2D = moving_player.get_node_or_null("Camera2D") as Camera2D
		if cam != null:
			cam.reset_smoothing()

		if target_node.has_method("set_arrival_cooldown"):
			target_node.call("set_arrival_cooldown", 0.5)

		print("WarpPortal: ", portal_label, " -> ", target_node.name)

	var fade_out_tween: Tween = create_tween()
	fade_out_tween.tween_property(fade_rect, "color:a", 0.0, half_duration)
	await fade_out_tween.finished

	fade_rect.visible = false
	is_warping = false
	cooldown_left = 0.4
	update_prompt_visibility()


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
# PLACEHOLDER VISUAL (PORTAL UNGU)
# ========================================

func _draw() -> void:
	if not show_placeholder:
		return

	var pulse: float = 0.72 + 0.28 * sin(pulse_time * 3.0)

	var fill_color: Color = portal_color
	fill_color.a = 0.25 * pulse
	draw_circle(Vector2.ZERO, 26.0, fill_color)

	var ring_color: Color = portal_color
	ring_color.a = 0.9 * pulse
	draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 36, ring_color, 3.0, true)
	draw_arc(Vector2.ZERO, 15.0, 0.0, TAU, 24, ring_color, 2.0, true)
