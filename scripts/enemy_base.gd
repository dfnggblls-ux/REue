extends CharacterBody2D

signal enemy_defeated


# ========================================
# ENEMY HEALTH SETTINGS
# ========================================

@export var max_health: int = 75

var health: int = 75
var is_dead: bool = false


# ========================================
# PLACEHOLDER SETTINGS
# ========================================

@export var show_placeholder: bool = true

# ========================================
# GROUND SHADOW SETTINGS
# ========================================

@export var shadow_enabled: bool = true
@export var shadow_offset: Vector2 = Vector2(0.0, 44.0)
@export var shadow_width: float = 52.0
@export var shadow_color: Color = Color(0.0, 0.0, 0.0, 0.45)


# ========================================
# HIT REACTION SETTINGS
# ========================================

@export var hit_flash_duration: float = 0.1
@export var hitstun_duration: float = 0.15

var hit_flash_time_left: float = 0.0
var hitstun_time_left: float = 0.0

var normal_sprite_color: Color = Color.WHITE


# ========================================
# KNOCKBACK SETTINGS
# ========================================

@export_range(0.0, 1.0, 0.05)
var knockback_resistance: float = 0.0

var knockback_direction: Vector2 = Vector2.ZERO
var knockback_distance: float = 0.0
var knockback_duration: float = 0.0
var knockback_time_left: float = 0.0


# ========================================
# PLAYER DETECTION SETTINGS
# ========================================

@export var show_detection_debug: bool = true

var target_player: CharacterBody2D = null
var target_hurtbox: Area2D = null

# ========================================
# ENEMY MOVEMENT SETTINGS
# ========================================

@export var chase_speed: float = 160.0
@export var stopping_distance: float = 90.0

const ATTACK_RANGE_TOLERANCE: float = 4.0

# ========================================
# ENEMY ATTACK SETTINGS
# ========================================

enum AttackType {
	NONE,
	MELEE,
	CHARGE
}

enum AttackState {
	NONE,
	WINDUP,
	MELEE_ACTIVE,
	CHARGE,
	RECOVERY
}

# CHARGE ATTACK SETTINGS
@export var charge_enabled: bool = true
@export var charge_cooldown: float = 3.0
@export var attack_windup_duration: float = 0.65
@export var charge_speed: float = 520.0
@export var attack_charge_duration: float = 0.32
@export var attack_recovery_duration: float = 0.75

# BASIC MELEE ATTACK SETTINGS
@export var melee_damage: int = 10
@export var melee_range: float = 68.0
@export var melee_windup_duration: float = 0.4
@export var melee_active_duration: float = 0.16
@export var melee_recovery_duration: float = 0.55
@export var melee_hitbox_offset: float = 28.0

# ENEMY ATTACK DAMAGE SETTINGS

@export var charge_damage: int = 20
@export var charge_hitbox_offset: float = 12.0
@export var show_attack_debug: bool = true

var has_hit_player: bool = false

var current_attack_type: AttackType = AttackType.NONE
var attack_state: AttackState = AttackState.NONE

var attack_time_left: float = 0.0
var charge_cooldown_left: float = 0.0
var attack_direction: Vector2 = Vector2.ZERO
var facing_direction: Vector2 = Vector2.DOWN

# ========================================
# NODE REFERENCES
# ========================================

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D

@onready var detection_area: Area2D = $DetectionArea

@onready var detection_shape: CollisionShape2D = $DetectionArea/CollisionShape2D

@onready var enemy_attack_hitbox: Area2D = $EnemyAttackHitbox

@onready var enemy_attack_shape: CollisionShape2D = $EnemyAttackHitbox/CollisionShape2D


# ========================================
# READY
# ========================================

func _ready() -> void:

	health = max_health

	normal_sprite_color = animated_sprite_2d.self_modulate

	# PLAYER DETECTION SIGNALS
	detection_area.area_entered.connect(
		_on_detection_area_entered
	)

	detection_area.area_exited.connect(
		_on_detection_area_exited
	)

	play_enemy_animation("idle", facing_direction)

	queue_redraw()


# ========================================
# PHYSICS PROCESS
# ========================================

func _physics_process(delta: float) -> void:

	if is_dead:
		return

	update_hit_reaction(delta)

	# Kurangi cooldown charge secara bertahap (tidak direset tiap frame)
	if charge_cooldown_left > 0.0:

		charge_cooldown_left = maxf(
			charge_cooldown_left - delta, 0.0
		)

	# Jalankan knockback
	if knockback_time_left > 0.0:

		process_knockback(delta)
		update_enemy_animation()
		return

	# Hentikan AI ketika hitstun
	if hitstun_time_left > 0.0:

		velocity = Vector2.ZERO
		update_enemy_animation()
		return

	# Jalankan attack state
	if attack_state != AttackState.NONE:

		process_enemy_attack(delta)
		update_enemy_animation()
		return

	# Jalankan enemy movement
	process_enemy_movement(delta)
	update_enemy_animation()

# ========================================
# ENEMY TAKE DAMAGE
# ========================================

func take_damage(amount: int) -> void:

	if is_dead or amount <= 0:
		return

	health = maxi(health - amount, 0)

	print(name, " HP: ", health, "/", max_health)

	queue_redraw()

	if health <= 0:

		die()
		return

	play_hit_reaction()


# ========================================
# ENEMY HIT REACTION
# ========================================

func play_hit_reaction() -> void:

	# Batalkan serangan jika terkena hit
	if (
		attack_state == AttackState.WINDUP
		or attack_state == AttackState.MELEE_ACTIVE
		or attack_state == AttackState.CHARGE
	):

		start_attack_recovery()

	hit_flash_time_left = maxf(
		hit_flash_duration, 0.0
	)

	hitstun_time_left = maxf(
		hitstun_duration, 0.0
	)

	velocity = Vector2.ZERO

	# Efek warna ketika sprite terkena hit
	if hit_flash_time_left > 0.0:

		animated_sprite_2d.self_modulate = (
			normal_sprite_color *
			Color(1.0, 0.55, 0.55, 1.0)
		)

	queue_redraw()

	print(name, " Hit Reaction: ACTIVE")


func update_hit_reaction(delta: float) -> void:

	hitstun_time_left = maxf(
		hitstun_time_left - delta, 0.0
	)

	if hit_flash_time_left > 0.0:

		hit_flash_time_left = maxf(
			hit_flash_time_left - delta, 0.0
		)

		if hit_flash_time_left <= 0.0:

			animated_sprite_2d.self_modulate = normal_sprite_color

			queue_redraw()


# ========================================
# ENEMY KNOCKBACK
# ========================================

func apply_knockback(
	direction: Vector2,
	distance: float,
	duration: float
) -> void:

	if is_dead:
		return

	if direction.is_zero_approx():
		return

	if distance <= 0.0 or duration <= 0.0:
		return

	knockback_direction = direction.normalized()

	knockback_distance = distance * (
		1.0 - knockback_resistance
	)

	if knockback_distance <= 0.0:
		return

	knockback_duration = duration
	knockback_time_left = duration

	print(name, " Knockback: ACTIVE")


func process_knockback(delta: float) -> void:

	var duration := maxf(
		knockback_duration, 0.001
	)

	# Progress sebelumnya
	var previous_progress := clampf(
		1.0 - knockback_time_left / duration,
		0.0,
		1.0
	)

	knockback_time_left = maxf(
		knockback_time_left - delta, 0.0
	)

	# Progress sekarang
	var current_progress := clampf(
		1.0 - knockback_time_left / duration,
		0.0,
		1.0
	)

	# Ease out
	var previous_ease := previous_progress * (
		2.0 - previous_progress
	)

	var current_ease := current_progress * (
		2.0 - current_progress
	)

	# Hitung jarak knockback
	var movement := knockback_direction * (
		knockback_distance *
		(current_ease - previous_ease)
	)

	# Gerakkan enemy dengan collision
	var collision := move_and_collide(movement)

	# Berhenti jika mengenai body lain
	if collision != null:

		knockback_time_left = 0.0

	# Selesaikan knockback
	if knockback_time_left <= 0.0:

		knockback_direction = Vector2.ZERO
		velocity = Vector2.ZERO

		print(name, " Knockback: FINISHED")


# ========================================
# ENEMY DEATH
# ========================================

func die() -> void:

	if is_dead:
		return

	is_dead = true

	velocity = Vector2.ZERO

	knockback_time_left = 0.0

	print(name, " Defeated!")

	enemy_defeated.emit()

	queue_free()


# ========================================
# ENEMY VISUAL & HEALTH BAR
# ========================================

func _draw() -> void:

	# DEBUG PLAYER DETECTION
	if show_detection_debug:

		var circle := detection_shape.shape as CircleShape2D

		if circle != null:

			var ring_color := Color(
				0.47, 0.66, 0.82, 0.45
			)

			if is_instance_valid(target_player):

				ring_color = Color(
					1.0, 0.65, 0.2, 0.8
				)

			draw_arc(
				Vector2.ZERO,
				circle.radius,
				0.0,
				TAU,
				96,
				ring_color,
				2.0,
				true
			)

	# ATTACK WARNING
	if attack_state == AttackState.WINDUP:

		if current_attack_type == AttackType.CHARGE:

			var warning_distance := (
				charge_speed *
				attack_charge_duration
			)

			draw_line(
				Vector2.ZERO,
				attack_direction * warning_distance,
				Color("#E16A68"),
				3.0,
				true
			)

		elif current_attack_type == AttackType.MELEE:

			var warning_circle := (
				enemy_attack_shape.shape as CircleShape2D
			)

			if warning_circle != null:

				draw_circle(
					enemy_attack_hitbox.position,
					warning_circle.radius,
					Color(1.0, 0.72, 0.25, 0.14)
				)

				draw_arc(
					enemy_attack_hitbox.position,
					warning_circle.radius,
					0.0,
					TAU,
					48,
					Color(1.0, 0.72, 0.25, 0.85),
					2.0,
					true
				)

	# BAYANGAN KAKI PIXEL-ART
	if shadow_enabled:
		var middle_width: float = maxf(shadow_width, 16.0)
		var edge_width: float = maxf(middle_width - 16.0, 8.0)
		var cx: float = shadow_offset.x
		var cy: float = shadow_offset.y
		if show_placeholder:
			cy = 20.0

		draw_rect(
			Rect2(cx - edge_width * 0.5, cy - 8.0, edge_width, 4.0),
			shadow_color
		)
		draw_rect(
			Rect2(cx - middle_width * 0.5, cy - 4.0, middle_width, 8.0),
			shadow_color
		)
		draw_rect(
			Rect2(cx - edge_width * 0.5, cy + 4.0, edge_width, 4.0),
			shadow_color
		)

	# Visual sementara
	if show_placeholder:

		var body_color := Color("#A9ACB8")

		if hit_flash_time_left > 0.0:

			body_color = Color.WHITE

		draw_rect(
			Rect2(-28, -18, 56, 36),
			body_color
		)

	# Health bar background (lebih tinggi jika sprite karakter aktif)
	var health_bar_y: float = -42.0
	if not show_placeholder:
		health_bar_y = -66.0

	draw_rect(
		Rect2(-30, health_bar_y, 60, 6),
		Color("#252525")
	)

	# Hitung persentase HP
	var health_ratio := clampf(
		float(health) / maxf(float(max_health), 1.0),
		0.0,
		1.0
	)

	# Health bar fill
	draw_rect(
		Rect2(-30, health_bar_y, 60 * health_ratio, 6),
		Color("#C65353")
	)

	# DEBUG ENEMY ATTACK HITBOX

	if show_attack_debug:

		var attack_circle := (
			enemy_attack_shape.shape as CircleShape2D
		)

		if attack_circle != null:

			if attack_state == AttackState.CHARGE:

				draw_circle(
					enemy_attack_hitbox.position,
					attack_circle.radius,
					Color(1.0, 0.25, 0.25, 0.25)
				)

			elif attack_state == AttackState.MELEE_ACTIVE:

				draw_circle(
					enemy_attack_hitbox.position,
					attack_circle.radius,
					Color(1.0, 0.5, 0.15, 0.35)
				)

				draw_arc(
					enemy_attack_hitbox.position,
					attack_circle.radius,
					0.0,
					TAU,
					48,
					Color(1.0, 0.35, 0.15, 0.9),
					2.0,
					true
				)

# ========================================
# PLAYER DETECTION SYSTEM
# ========================================

func _on_detection_area_entered(area: Area2D) -> void:

	if is_dead:
		return

	var candidate := area.get_parent() as CharacterBody2D

	if candidate == null:
		return

	if not candidate.is_in_group("player"):
		return

	# Simpan target
	target_player = candidate
	target_hurtbox = area

	queue_redraw()

	print(name, ": Player Detected!")


func _on_detection_area_exited(area: Area2D) -> void:

	if area != target_hurtbox:
		return

	# Hapus target
	target_player = null
	target_hurtbox = null

	queue_redraw()

	print(name, ": Player Lost!")
	
# ========================================
# ENEMY MOVEMENT SYSTEM
# ========================================

func process_enemy_movement(delta: float) -> void:

	# Tidak ada target
	if not is_instance_valid(target_player):

		velocity = Vector2.ZERO
		return

	if not is_instance_valid(target_hurtbox):

		velocity = Vector2.ZERO
		return

	# Jangan mengejar Player yang sudah mati
	if target_player.get("is_dead") == true:

		velocity = Vector2.ZERO
		return

	# Ambil posisi target
	var target_position := get_target_position()

	# Hitung arah menuju Player
	var direction := target_position - global_position

	# Hitung jarak dengan Player
	var distance := direction.length()

	var can_charge := (
		charge_enabled
		and charge_cooldown_left <= 0.0
	)

	# Prioritaskan melee jika Player berada dalam melee range
	if distance <= melee_range + ATTACK_RANGE_TOLERANCE:

		velocity = Vector2.ZERO

		start_enemy_attack(direction, AttackType.MELEE)

		return

	# Gunakan charge hanya jika aktif, cooldown selesai, dan dalam stopping distance
	if can_charge and distance <= stopping_distance + ATTACK_RANGE_TOLERANCE:

		velocity = Vector2.ZERO

		start_enemy_attack(direction, AttackType.CHARGE)

		return

	# Sesuaikan target jarak pengejaran dengan serangan yang tersedia
	var target_stop_distance := melee_range

	if can_charge:
		target_stop_distance = stopping_distance

	# Cegah enemy melewati target jarak pengejaran
	var remaining_distance := maxf(
		distance - target_stop_distance,
		0.0
	)

	var current_speed := minf(
		chase_speed,
		remaining_distance / maxf(delta, 0.001)
	)

	# Bergerak menuju Player
	velocity = direction.normalized() * current_speed

	move_and_slide()


# ========================================
# TARGET POSITION
# ========================================

func get_target_position() -> Vector2:

	var hurtbox_shape := target_hurtbox.get_node_or_null(
		"CollisionShape2D"
	) as CollisionShape2D

	if hurtbox_shape != null:

		return hurtbox_shape.global_position

	return target_hurtbox.global_position
	
# ========================================
# ENEMY ATTACK SYSTEM
# ========================================

func start_enemy_attack(
	direction: Vector2,
	attack_type: AttackType = AttackType.CHARGE
) -> void:

	if is_dead:
		return

	if attack_state != AttackState.NONE:
		return

	# Kunci jenis dan arah serangan saat windup
	current_attack_type = attack_type

	if direction.is_zero_approx():

		attack_direction = Vector2.RIGHT

	else:

		attack_direction = direction.normalized()

	# Reset target setiap serangan baru
	has_hit_player = false

	velocity = Vector2.ZERO

	attack_state = AttackState.WINDUP

	if current_attack_type == AttackType.MELEE:

		attack_time_left = maxf(
			melee_windup_duration, 0.01
		)

		enemy_attack_hitbox.position = (
			attack_direction * melee_hitbox_offset
		)

		facing_direction = attack_direction
		play_enemy_animation("attack", attack_direction, true)

		queue_redraw()

		print(name, " Melee Attack: WINDUP")

	else:

		# Mulai cooldown charge saat windup charge dimulai
		# agar tetap berlaku walau windup diinterupsi
		charge_cooldown_left = maxf(
			charge_cooldown, 0.0
		)

		attack_time_left = maxf(
			attack_windup_duration, 0.01
		)

		facing_direction = attack_direction
		play_enemy_animation("idle", attack_direction)

		queue_redraw()

		print(name, " Charge Attack: WINDUP")


func process_enemy_attack(delta: float) -> void:

	# Jangan menyerang target yang sudah mati
	if is_instance_valid(target_player):

		if target_player.get("is_dead") == true:

			finish_enemy_attack()
			return

	match attack_state:

		# Persiapan serangan
		AttackState.WINDUP:

			velocity = Vector2.ZERO

			attack_time_left = maxf(
				attack_time_left - delta, 0.0
			)

			if attack_time_left <= 0.0:

				if current_attack_type == AttackType.MELEE:

					start_enemy_melee()

				else:

					start_enemy_charge()

		# Serangan melee jarak dekat (tanpa dash/charge)
		AttackState.MELEE_ACTIVE:

			velocity = Vector2.ZERO

			check_enemy_attack_hit()

			attack_time_left = maxf(
				attack_time_left - delta, 0.0
			)

			if attack_time_left <= 0.0:

				start_attack_recovery()

		# Serangan meluncur
		AttackState.CHARGE:

			# Cek sebelum enemy bergerak
			check_enemy_attack_hit()

			var step_time := minf(
				delta, attack_time_left
			)

			var movement := (
				attack_direction *
				charge_speed *
				step_time
			)

			var collision := move_and_collide(movement)

			# Cek lagi setelah enemy bergerak
			check_enemy_attack_hit()

			attack_time_left = maxf(
				attack_time_left - step_time,
				0.0
			)

			if collision != null:

				start_attack_recovery()
				return

			if attack_time_left <= 0.0:

				start_attack_recovery()

		# Recovery setelah serangan
		AttackState.RECOVERY:

			velocity = Vector2.ZERO

			attack_time_left = maxf(
				attack_time_left - delta, 0.0
			)

			if attack_time_left <= 0.0:

				finish_enemy_attack()


func start_enemy_melee() -> void:

	attack_state = AttackState.MELEE_ACTIVE

	attack_time_left = maxf(
		melee_active_duration, 0.01
	)

	# Reset target setiap serangan baru
	has_hit_player = false

	# Posisikan hitbox melee di depan enemy sesuai arah yang terkunci
	enemy_attack_hitbox.position = (
		attack_direction * melee_hitbox_offset
	)

	queue_redraw()

	print(name, " Melee Attack: ACTIVE")


func start_enemy_charge() -> void:

	attack_state = AttackState.CHARGE

	attack_time_left = maxf(
		attack_charge_duration, 0.01
	)

	# Reset target setiap serangan baru
	has_hit_player = false

	# Posisikan hitbox di depan enemy
	enemy_attack_hitbox.position = (
		attack_direction * charge_hitbox_offset
	)

	facing_direction = attack_direction
	play_enemy_animation("attack", attack_direction, true)

	queue_redraw()

	print(name, " Attack: CHARGE")


func start_attack_recovery() -> void:

	attack_state = AttackState.RECOVERY

	if current_attack_type == AttackType.MELEE:

		attack_time_left = maxf(
			melee_recovery_duration, 0.01
		)

	else:

		attack_time_left = maxf(
			attack_recovery_duration, 0.01
		)

	velocity = Vector2.ZERO

	queue_redraw()

	print(name, " Attack: RECOVERY")


func finish_enemy_attack() -> void:

	attack_state = AttackState.NONE
	current_attack_type = AttackType.NONE

	attack_time_left = 0.0
	attack_direction = Vector2.ZERO
	enemy_attack_hitbox.position = Vector2.ZERO

	velocity = Vector2.ZERO

	queue_redraw()

	print(name, " Attack: FINISHED")
	
# ========================================
# ENEMY ATTACK DAMAGE SYSTEM
# ========================================

func check_enemy_attack_hit() -> void:

	if is_dead:
		return

	# Hanya memberikan damage saat charge atau melee active
	if (
		attack_state != AttackState.CHARGE
		and attack_state != AttackState.MELEE_ACTIVE
	):
		return

	# Satu serangan hanya mengenai player sekali
	if has_hit_player:
		return

	var damage_amount := charge_damage
	var attack_label := "Charge"

	if attack_state == AttackState.MELEE_ACTIVE:

		damage_amount = melee_damage
		attack_label = "Melee"

	# Membuat pengecekan collision
	var query := PhysicsShapeQueryParameters2D.new()

	query.shape = enemy_attack_shape.shape

	query.transform = (
		enemy_attack_shape.global_transform
	)

	query.collision_mask = (
		enemy_attack_hitbox.collision_mask
	)

	query.collide_with_areas = true
	query.collide_with_bodies = false

	var results := get_world_2d().direct_space_state.intersect_shape(
		query, 8
	)

	for result in results:

		var area := result["collider"] as Area2D

		if area == null:
			continue

		var player := area.get_parent() as CharacterBody2D

		if player == null:
			continue

		if not player.is_in_group("player"):
			continue

		if player.get("is_dead") == true:
			continue

		if not area.has_method("take_damage"):
			continue

		# Jangan mengenai player berkali-kali
		has_hit_player = true

		# Kirim damage melalui PlayerHurtbox
		area.call(
			"take_damage",
			damage_amount,
			global_position
		)

		print(name, " ", attack_label, " Hit Player!")

		return


# ========================================
# ENEMY ANIMATION SYSTEM
# ========================================

func update_enemy_animation() -> void:

	if animated_sprite_2d == null or animated_sprite_2d.sprite_frames == null:
		return

	if (
		attack_state == AttackState.MELEE_ACTIVE
		or attack_state == AttackState.CHARGE
		or (attack_state == AttackState.WINDUP and current_attack_type == AttackType.MELEE)
	):
		return

	if attack_state == AttackState.WINDUP or attack_state == AttackState.RECOVERY:
		if not attack_direction.is_zero_approx():
			facing_direction = attack_direction
		play_enemy_animation("idle", facing_direction)
		return

	if hitstun_time_left > 0.0 or knockback_time_left > 0.0:
		play_enemy_animation("idle", facing_direction)
		return

	if velocity.length_squared() > 1.0:
		facing_direction = velocity.normalized()
		play_enemy_animation("run", facing_direction)
	else:
		play_enemy_animation("idle", facing_direction)


func play_enemy_animation(
	prefix: String,
	dir: Vector2,
	restart: bool = false
) -> void:

	if animated_sprite_2d == null or animated_sprite_2d.sprite_frames == null:
		return

	var suffix: String = "down"

	if absf(dir.x) >= absf(dir.y) and not is_zero_approx(dir.x):
		# Sprite asli menghadap KIRI, jadi flip_h = true saat menghadap KANAN
		animated_sprite_2d.flip_h = dir.x > 0.0
		suffix = "left"
	elif dir.y < 0.0:
		animated_sprite_2d.flip_h = false
		suffix = "up"
	else:
		animated_sprite_2d.flip_h = false
		suffix = "down"

	var animation_name: String = prefix + "_" + suffix

	if not animated_sprite_2d.sprite_frames.has_animation(animation_name):
		return

	if restart:
		animated_sprite_2d.stop()
		animated_sprite_2d.play(animation_name)
	elif animated_sprite_2d.animation != animation_name or not animated_sprite_2d.is_playing():
		animated_sprite_2d.play(animation_name)
