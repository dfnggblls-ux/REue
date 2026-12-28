extends Area2D


# ========================================
# PROJECTILE SETTINGS
# ========================================

@export var speed: float = 340.0
@export var damage: int = 15
@export var lifetime: float = 3.2
@export var orb_radius: float = 13.0

var direction: Vector2 = Vector2.LEFT
var life_left: float = 3.2
var pulse_time: float = 0.0
var has_hit: bool = false


# ========================================
# SETUP & READY
# ========================================

func setup(
	move_dir: Vector2,
	proj_speed: float,
	proj_damage: int
) -> void:
	if move_dir.is_zero_approx():
		direction = Vector2.LEFT
	else:
		direction = move_dir.normalized()
	speed = proj_speed
	damage = proj_damage


func _ready() -> void:
	life_left = lifetime
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	queue_redraw()


# ========================================
# PHYSICS PROCESS
# ========================================

func _physics_process(delta: float) -> void:
	if has_hit:
		return

	global_position += direction * speed * delta
	life_left -= delta
	pulse_time += delta
	queue_redraw()

	if life_left <= 0.0:
		queue_free()


# ========================================
# COLLISION HANDLERS
# ========================================

func _on_area_entered(area: Area2D) -> void:
	if has_hit:
		return

	var parent_body: CharacterBody2D = area.get_parent() as CharacterBody2D
	if parent_body == null:
		return

	if not parent_body.is_in_group("player"):
		return

	if parent_body.get("is_dead") == true:
		return

	if not area.has_method("take_damage"):
		return

	has_hit = true
	area.call("take_damage", damage, global_position)
	queue_free()


func _on_body_entered(_body: Node2D) -> void:
	# Hancur saat menabrak dinding lorong (Layer 1)
	if has_hit:
		return
	has_hit = true
	queue_free()


# ========================================
# VISUAL (BOLA MATA TATAPAN MENGHAKIMI)
# ========================================

func _draw() -> void:
	var glow_scale: float = 1.0 + 0.12 * sin(pulse_time * 12.0)

	# Aura luar gelap-merah
	draw_circle(
		Vector2.ZERO,
		orb_radius * 1.35 * glow_scale,
		Color(0.85, 0.25, 0.35, 0.28)
	)

	# Bagian putih mata pucat
	draw_circle(
		Vector2.ZERO,
		orb_radius,
		Color(0.92, 0.88, 0.84, 0.96)
	)

	# Iris merah suram menghadap arah gerak
	var pupil_offset: Vector2 = direction * 3.5
	draw_circle(
		pupil_offset,
		orb_radius * 0.55,
		Color(0.78, 0.18, 0.24, 1.0)
	)

	# Pupil hitam
	draw_circle(
		pupil_offset,
		orb_radius * 0.26,
		Color(0.08, 0.05, 0.08, 1.0)
	)
