
extends Node2D


# ========================================
# POPUP SETTINGS
# ========================================

@export var float_distance: float = 40.0
@export var lifetime: float = 0.55

@export var normal_font_size: int = 18
@export var heavy_font_size: int = 26

@export var normal_color: Color = Color.WHITE
@export var heavy_color: Color = Color("#ffd17b")

var damage_amount: int = 0
var is_heavy_hit: bool = false
var spawn_position: Vector2 = Vector2.ZERO


# ========================================
# NODE REFERENCES
# ========================================

@onready var damage_label: Label = $Label


# ========================================
# SETUP
# ========================================

func setup(
	amount: int,
	heavy: bool,
	spawn_point: Vector2
) -> void:

	damage_amount = amount
	is_heavy_hit = heavy
	spawn_position = spawn_point


# ========================================
# READY
# ========================================

func _ready() -> void:

	global_position = spawn_position

	z_index = 20

	setup_label()
	play_popup_animation()


# ========================================
# LABEL APPEARANCE
# ========================================

func setup_label() -> void:

	damage_label.text = str(damage_amount)

	damage_label.position = Vector2(-60, -16)
	damage_label.size = Vector2(120, 32)

	damage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	damage_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	damage_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	damage_label.add_theme_color_override(
		"font_outline_color",
		Color("#202020")
	)

	damage_label.add_theme_constant_override(
		"outline_size", 4
	)

	if is_heavy_hit:

		damage_label.text += "!"

		damage_label.add_theme_font_size_override(
			"font_size", heavy_font_size
		)

		damage_label.add_theme_color_override(
			"font_color", heavy_color
		)

	else:

		damage_label.add_theme_font_size_override(
			"font_size", normal_font_size
		)

		damage_label.add_theme_color_override(
			"font_color", normal_color
		)


# ========================================
# POPUP ANIMATION
# ========================================

func play_popup_animation() -> void:

	var target_position := global_position + Vector2(
		0, -float_distance
	)

	var tween := create_tween()

	tween.set_parallel(true)

	# Angka bergerak ke atas
	tween.tween_property(
		self,
		"global_position",
		target_position,
		lifetime
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Angka perlahan menghilang
	tween.tween_property(
		self,
		"modulate:a",
		0.0,
		lifetime * 0.6
	).set_delay(lifetime * 0.4)

	# Hapus popup setelah animasi selesai
	tween.chain().tween_callback(queue_free)
