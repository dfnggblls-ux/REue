extends CharacterBody2D

signal proximity_triggered
signal health_changed(current_hp: int, max_hp: int)
signal mother_defeated


# ========================================
# MOTHER FIGURE SETTINGS (STAGE 4)
# Tidak menyerang, tidak berbicara, tidak melawan
# ========================================

@export var max_health: int = 200
@export var show_placeholder: bool = true
@export var hit_flash_duration: float = 0.12
@export_range(0.0, 1.0, 0.05) var knockback_resistance: float = 0.85

@export var shadow_enabled: bool = true
@export var shadow_offset: Vector2 = Vector2(0.0, 44.0)
@export var shadow_width: float = 52.0
@export var shadow_color: Color = Color(0.0, 0.0, 0.0, 0.42)

var health: int = 200
var is_dead: bool = false
var is_chaos_active: bool = false

var hit_flash_time_left: float = 0.0
var shudder_time_left: float = 0.0
var normal_sprite_color: Color = Color.WHITE

var knockback_direction: Vector2 = Vector2.ZERO
var knockback_distance: float = 0.0
var knockback_duration: float = 0.0
var knockback_time_left: float = 0.0
var anim_time: float = 0.0


# ========================================
# NODE REFERENCES
# ========================================

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var proximity_area: Area2D = $ProximityArea


# ========================================
# READY
# ========================================

func _ready() -> void:
	health = max_health
	normal_sprite_color = animated_sprite_2d.self_modulate
	proximity_area.area_entered.connect(_on_proximity_area_entered)
	queue_redraw()


# ========================================
# PHYSICS PROCESS
# ========================================

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	anim_time += delta

	if hit_flash_time_left > 0.0:
		hit_flash_time_left = maxf(hit_flash_time_left - delta, 0.0)
		if hit_flash_time_left <= 0.0:
			animated_sprite_2d.self_modulate = normal_sprite_color

	if shudder_time_left > 0.0:
		shudder_time_left = maxf(shudder_time_left - delta, 0.0)

	if knockback_time_left > 0.0:
		process_knockback(delta)

	# Tidak mengejar dan tidak menyerang balik — tetap diam di tempat
	velocity = Vector2.ZERO
	queue_redraw()


# ========================================
# PROXIMITY TRIGGER (CALM -> CHAOS)
# ========================================

func _on_proximity_area_entered(area: Area2D) -> void:
	if is_dead or is_chaos_active:
		return

	var candidate: CharacterBody2D = area.get_parent() as CharacterBody2D
	if candidate == null or not candidate.is_in_group("player"):
		return

	trigger_chaos()


func trigger_chaos() -> void:
	if is_chaos_active:
		return
	is_chaos_active = true
	proximity_triggered.emit()
	print("Stage 4: Atmosphere shifted -> CHAOS")


# ========================================
# RECEIVE DAMAGE (DIAM, TIDAK MELAWAN)
# ========================================

func take_damage(amount: int) -> void:
	if is_dead or amount <= 0:
		return

	if not is_chaos_active:
		trigger_chaos()

	health = maxi(health - amount, 0)
	hit_flash_time_left = hit_flash_duration
	shudder_time_left = 0.25
	animated_sprite_2d.self_modulate = normal_sprite_color * Color(1.0, 0.55, 0.55, 1.0)

	health_changed.emit(health, max_health)
	queue_redraw()

	print("MotherFigure HP: ", health, "/", max_health)

	if health <= 0:
		die()


func apply_knockback(direction: Vector2, distance: float, duration: float) -> void:
	if is_dead:
		return
	if direction.is_zero_approx() or distance <= 0.0 or duration <= 0.0:
		return

	knockback_direction = direction.normalized()
	knockback_distance = distance * (1.0 - knockback_resistance)
	if knockback_distance <= 0.0:
		return

	knockback_duration = duration
	knockback_time_left = duration


func process_knockback(delta: float) -> void:
	var dur: float = maxf(knockback_duration, 0.001)
	var prev_p: float = clampf(1.0 - knockback_time_left / dur, 0.0, 1.0)
	knockback_time_left = maxf(knockback_time_left - delta, 0.0)
	var curr_p: float = clampf(1.0 - knockback_time_left / dur, 0.0, 1.0)

	var prev_ease: float = prev_p * (2.0 - prev_p)
	var curr_ease: float = curr_p * (2.0 - curr_p)
	var movement: Vector2 = knockback_direction * (knockback_distance * (curr_ease - prev_ease))

	var col: KinematicCollision2D = move_and_collide(movement)
	if col != null:
		knockback_time_left = 0.0


func die() -> void:
	if is_dead:
		return

	is_dead = true
	velocity = Vector2.ZERO
	print("Stage 4: Mother figure fell silent.")
	mother_defeated.emit()
	queue_free()


# ========================================
# VISUAL PLACEHOLDER (SOSOK IBU YANG DIAM)
# ========================================

func _draw() -> void:
	# 1. Bayangan pixel di bawah kaki
	if shadow_enabled:
		var mid_w: float = maxf(shadow_width, 16.0)
		var edge_w: float = maxf(mid_w - 16.0, 8.0)
		var cx: float = shadow_offset.x
		var cy: float = shadow_offset.y
		draw_rect(Rect2(cx - edge_w * 0.5, cy - 8.0, edge_w, 4.0), shadow_color)
		draw_rect(Rect2(cx - mid_w * 0.5, cy - 4.0, mid_w, 8.0), shadow_color)
		draw_rect(Rect2(cx - edge_w * 0.5, cy + 4.0, edge_w, 4.0), shadow_color)

	# 2. Aura cahaya lembut saat CALM -> bergetar redup saat CHAOS
	if not is_chaos_active:
		var calm_pulse: float = 0.85 + 0.15 * sin(anim_time * 1.8)
		draw_circle(Vector2(0, -8), 72.0 * calm_pulse, Color(0.95, 0.94, 0.88, 0.12))
		draw_circle(Vector2(0, -8), 46.0 * calm_pulse, Color(0.98, 0.96, 0.90, 0.16))
	else:
		var stress: float = 1.0 - clampf(float(health) / maxf(float(max_health), 1.0), 0.0, 1.0)
		var ring_r: float = 54.0 + sin(anim_time * (10.0 + stress * 12.0)) * 6.0
		draw_arc(Vector2(0, -8), ring_r, 0.0, TAU, 36, Color(0.75, 0.18, 0.22, 0.25 + stress * 0.35), 2.0, true)

	if not show_placeholder:
		draw_quiet_health_bar()
		return

	var shake_x: float = 0.0
	if shudder_time_left > 0.0:
		shake_x = sin(anim_time * 55.0) * 3.5

	var dress_color: Color = Color(0.78, 0.77, 0.76, 0.96)
	var hair_color: Color = Color(0.18, 0.16, 0.19, 1.0)
	var face_color: Color = Color(0.86, 0.82, 0.78, 1.0)

	if is_chaos_active:
		dress_color = Color(0.56, 0.52, 0.54, 0.96)
		face_color = Color(0.72, 0.67, 0.66, 1.0)

	if hit_flash_time_left > 0.0:
		dress_color = Color(1.0, 0.82, 0.82, 1.0)
		face_color = Color.WHITE

	# Siluet gaun panjang diam
	draw_rect(Rect2(-18 + shake_x, -12, 36, 54), dress_color)
	# Rambut panjang jatuh di belakang bahu
	draw_rect(Rect2(-16 + shake_x, -44, 32, 34), hair_color)
	# Wajah pucat tanpa ekspresi / samar (sosok yang tidak dikenal Yuza)
	draw_rect(Rect2(-11 + shake_x, -40, 22, 22), face_color)
	draw_rect(Rect2(-12 + shake_x, -46, 24, 10), hair_color)

	draw_quiet_health_bar()


func draw_quiet_health_bar() -> void:
	# Bar HP tipis hanya muncul setelah fase chaos / terkena serangan
	if not is_chaos_active and health >= max_health:
		return

	var bar_y: float = -66.0
	var ratio: float = clampf(float(health) / maxf(float(max_health), 1.0), 0.0, 1.0)
	draw_rect(Rect2(-28, bar_y, 56, 5), Color(0.12, 0.10, 0.12, 0.9))
	draw_rect(Rect2(-28, bar_y, 56.0 * ratio, 5), Color(0.78, 0.22, 0.26, 0.95))
