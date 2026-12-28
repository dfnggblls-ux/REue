extends Area2D


# ========================================
# BOTTLE PROJECTILE SETTINGS (STAGE 3)
# ========================================

@export var speed: float = 420.0
@export var damage: int = 15
@export var lifetime: float = 2.6
@export var spin_speed: float = 11.0

var direction: Vector2 = Vector2.LEFT
var life_left: float = 2.6
var spin_angle: float = 0.0
var is_shattered: bool = false
var shatter_time_left: float = 0.0


# ========================================
# SETUP & READY
# ========================================

func setup(
	move_dir: Vector2,
	throw_speed: float,
	hit_damage: int
) -> void:
	if move_dir.is_zero_approx():
		direction = Vector2.LEFT
	else:
		direction = move_dir.normalized()
	speed = throw_speed
	damage = hit_damage


func _ready() -> void:
	life_left = lifetime
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	queue_redraw()


# ========================================
# PHYSICS PROCESS
# ========================================

func _physics_process(delta: float) -> void:
	if is_shattered:
		shatter_time_left -= delta
		queue_redraw()
		if shatter_time_left <= 0.0:
			queue_free()
		return

	global_position += direction * speed * delta
	spin_angle += spin_speed * delta
	life_left -= delta
	queue_redraw()

	if life_left <= 0.0:
		shatter()


# ========================================
# COLLISION HANDLERS
# ========================================

func _on_area_entered(area: Area2D) -> void:
	if is_shattered:
		return

	var parent_body: CharacterBody2D = area.get_parent() as CharacterBody2D
	if parent_body == null or not parent_body.is_in_group("player"):
		return

	if parent_body.get("is_dead") == true:
		return

	if not area.has_method("take_damage"):
		return

	area.call("take_damage", damage, global_position)
	shatter()


func _on_body_entered(_body: Node2D) -> void:
	if is_shattered:
		return
	shatter()


func shatter() -> void:
	if is_shattered:
		return
	is_shattered = true
	shatter_time_left = 0.28
	set_deferred("monitoring", false)
	queue_redraw()


# ========================================
# VISUAL (BOTOL KACA BERPUTAR & PECAH)
# ========================================

func _draw() -> void:
	if is_shattered:
		var alpha: float = clampf(shatter_time_left / 0.28, 0.0, 1.0)
		var shard_color: Color = Color(0.55, 0.72, 0.56, alpha * 0.9)
		var spread: float = (1.0 - alpha) * 24.0
		draw_rect(Rect2(-4 - spread, -4 - spread * 0.5, 6, 4), shard_color)
		draw_rect(Rect2(2 + spread * 0.8, -6 - spread * 0.3, 5, 5), shard_color)
		draw_rect(Rect2(-2 - spread * 0.4, 4 + spread * 0.9, 6, 4), shard_color)
		draw_rect(Rect2(4 + spread * 0.6, 3 + spread * 0.6, 5, 4), shard_color)
		return

	draw_set_transform(Vector2.ZERO, spin_angle, Vector2.ONE)

	# Badan botol kaca hijau-gelap
	draw_rect(Rect2(-6, -12, 12, 18), Color(0.24, 0.44, 0.28, 0.95))
	# Leher botol
	draw_rect(Rect2(-3, -20, 6, 8), Color(0.32, 0.56, 0.36, 0.95))
	# Label kertas usang di tengah botol
	draw_rect(Rect2(-5, -6, 10, 7), Color(0.84, 0.78, 0.66, 0.9))
	# Kilau kaca tipis
	draw_rect(Rect2(-4, -10, 2, 12), Color(0.75, 0.9, 0.78, 0.45))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
