
extends Area2D


# ========================================
# HEALTH SETTINGS
# ========================================

@export var max_health: int = 300

var health: int


# ========================================
# HIT FLASH SETTINGS
# ========================================

@export var hit_flash_duration: float = 0.1

@export var normal_color: Color = Color("#b99b73")
@export var hit_color: Color = Color.WHITE

var flash_time_left: float = 0.0

# ========================================
# KNOCKBACK SETTINGS
# ========================================

@export var knockback_resistance: float = 0.0

var knockback_tween: Tween

# ========================================
# READY
# ========================================

func _ready() -> void:

	health = max_health
	queue_redraw()


# ========================================
# HIT FLASH TIMER
# ========================================

func _process(delta: float) -> void:

	if flash_time_left > 0.0:

		flash_time_left -= delta

		if flash_time_left <= 0.0:

			flash_time_left = 0.0
			queue_redraw()


# ========================================
# DAMAGE SYSTEM
# ========================================

func take_damage(amount: int) -> void:

	if health <= 0:
		return

	health = maxi(health - amount, 0)

	print("Dummy terkena damage: ", amount)
	print("Dummy HP: ", health, "/", max_health)

	play_hit_flash()

	if health <= 0:
		die()


# ========================================
# HIT FLASH EFFECT
# ========================================

func play_hit_flash() -> void:

	flash_time_left = hit_flash_duration

	queue_redraw()


# ========================================
# DEATH SYSTEM
# ========================================

func die() -> void:

	print("Training Dummy Defeated!")

	queue_free()


# ========================================
# DRAW DUMMY
# ========================================

func _draw() -> void:

	var current_color: Color = normal_color

	if flash_time_left > 0.0:

		current_color = hit_color

	# Tampilan dummy
	draw_rect(
		Rect2(-28, -28, 56, 56),
		current_color
	)

	# Background health bar
	draw_rect(
		Rect2(-30, -44, 60, 6),
		Color("#252525")
	)

	# Health bar
	var health_ratio := float(health) / maxf(float(max_health), 1.0)

	draw_rect(
		Rect2(-30, -44, 60 * health_ratio, 6),
		Color("#e05252")
	)

# ========================================
# KNOCKBACK SYSTEM
# ========================================

func apply_knockback(
	direction: Vector2,
	distance: float,
	duration: float
) -> void:

	if health <= 0:
		return

	var resistance := clampf(
		knockback_resistance, 0.0, 1.0
	)

	var final_distance := distance * (1.0 - resistance)

	if final_distance <= 0.0:
		return

	# Menghentikan knockback sebelumnya
	if knockback_tween and knockback_tween.is_valid():
		knockback_tween.kill()

	# Menentukan posisi tujuan
	var target_position := global_position + \
		direction.normalized() * final_distance

	# Membuat pergerakan knockback
	knockback_tween = create_tween()

	knockback_tween.set_process_mode(
		Tween.TWEEN_PROCESS_PHYSICS
	)

	knockback_tween.set_trans(Tween.TRANS_QUAD)
	knockback_tween.set_ease(Tween.EASE_OUT)

	knockback_tween.tween_property(
		self,
		"global_position",
		target_position,
		duration
	)

	print("Knockback: ", final_distance, " px")
