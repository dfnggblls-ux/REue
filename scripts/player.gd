
extends CharacterBody2D

signal death_finished


# ========================================
# PLAYER SETTINGS
# ========================================

const SPEED = 300.0

var last_direction: Vector2 = Vector2.RIGHT
var is_attacking: bool = false
var hitbox_active: bool = false
@export var cutscene_mode: bool = false


# ========================================
# COMBO SETTINGS
# ========================================

@export var combo_window: float = 0.5
@export var finisher_recovery: float = 0.15

@export var attack_damage: int = 20
@export var attack_2_damage: int = 20
@export var attack_3_damage: int = 35

@export var attack_hit_frame: int = 3
@export var attack_2_hit_frame: int = 3
@export var attack_3_hit_frame: int = 3

var combo_step: int = 0
var combo_time_left: float = 0.0
var recovery_left: float = 0.0

var attack_buffered: bool = false
var hit_targets: Dictionary = {}

# ========================================
# KNOCKBACK SETTINGS
# ========================================

@export var attack_1_knockback: float = 6.0
@export var attack_2_knockback: float = 8.0
@export var attack_3_knockback: float = 36.0

@export var normal_knockback_duration: float = 0.1
@export var heavy_knockback_duration: float = 0.18

# ========================================
# DAMAGE POPUP SETTINGS
# ========================================

const DAMAGE_POPUP_SCENE = preload(
	"res://scene/damage_popup.tscn"
)

@export var damage_popup_enabled: bool = true

@export var damage_popup_offset: Vector2 = Vector2(0, -58)

# ========================================
# PLAYER HEALTH SETTINGS
# ========================================

@export var max_health: int = 100

var health: int = 100
var is_dead: bool = false

# ========================================
# PLAYER DEATH SETTINGS
# ========================================

@export var death_fallback_duration: float = 0.4

# ========================================
# PLAYER HIT REACTION SETTINGS
# ========================================

@export var hitstun_duration: float = 0.15
@export var invincibility_duration: float = 0.8
@export var player_hit_flash_duration: float = 0.1
@export var blink_interval: float = 0.08

var hitstun_time_left: float = 0.0
var invincibility_time_left: float = 0.0
var player_flash_time_left: float = 0.0

var is_invincible: bool = false

var normal_sprite_color: Color = Color.WHITE


# ========================================
# PLAYER KNOCKBACK SETTINGS
# ========================================

@export var player_knockback_distance: float = 32.0
@export var player_knockback_duration: float = 0.18

var player_knockback_direction: Vector2 = Vector2.ZERO
var player_knockback_time_left: float = 0.0


# ========================================
# DASH SETTINGS
# ========================================

@export var dash_speed: float = 750.0
@export var dash_duration: float = 0.18
@export var dash_cooldown: float = 0.5
@export var dash_invincibility: bool = true

var is_dashing: bool = false
var dash_direction: Vector2 = Vector2.ZERO

var dash_time_left: float = 0.0

var dash_cooldown_left: float = 0.0

# ========================================
# DASH AFTERIMAGE SETTINGS
# ========================================

@export var afterimage_enabled: bool = true
@export var afterimage_interval: float = 0.045
@export var afterimage_lifetime: float = 0.25

@export var afterimage_color: Color = Color(
	0.65, 0.75, 1.0, 0.45
)

var afterimage_time_left: float = 0.0

# ========================================
# PLAYER GROUND SHADOW SETTINGS
# ========================================

@export var shadow_enabled: bool = true
@export var shadow_offset: Vector2 = Vector2(0.0, 23.0)
@export var shadow_width: float = 14.0
@export var shadow_color: Color = Color(0.0, 0.0, 0.0, 0.48)

# ========================================
# NODE REFERENCES
# ========================================

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_hitbox: Area2D = $AttackHitbox

@onready var attack_sfx: AudioStreamPlayer = $AttackSFX
@onready var hit_sfx: AudioStreamPlayer = $HitSFX

@onready var combat_camera: Camera2D = $Camera2D
@onready var dash_sfx: AudioStreamPlayer = $DashSFX
@onready var player_hurt_sfx: AudioStreamPlayer = $PlayerHurtSFX

@onready var player_hud: CanvasLayer = $PlayerHUD
@onready var health_bar: ProgressBar = $PlayerHUD/HealthBar
@onready var health_text: Label = $PlayerHUD/HealthText

@onready var dash_bar: ProgressBar = $PlayerHUD/DashBar
@onready var dash_text: Label = $PlayerHUD/DashText

@onready var game_over: Control = $PlayerHUD/GameOver
@onready var retry_button: Button = $PlayerHUD/GameOver/CenterContainer/VBoxContainer/RetryButton


# ========================================
# READY
# ========================================

func _ready() -> void:
	add_to_group("player")
	attack_hitbox.monitoring = false

	animated_sprite_2d.frame_changed.connect(
		update_attack_hitbox
	)

	animated_sprite_2d.animation_finished.connect(
		_on_attack_animation_finished
	)

	attack_hitbox.area_entered.connect(
		_on_attack_hitbox_area_entered
	)

	update_hitbox_position()

# PLAYER HEALTH
	health = max_health
	setup_health_ui()
	update_health_ui()
	
	
	
	normal_sprite_color = animated_sprite_2d.self_modulate

	# GAME OVER SETUP
	game_over.hide()

	death_finished.connect(show_game_over)

# RETRY BUTTON SETUP
	retry_button.disabled = true
	retry_button.pressed.connect(restart_game)
	
	# DASH HUD SETUP
	setup_dash_ui()
	update_dash_ui()

	# GROUND SHADOW
	queue_redraw()

	if cutscene_mode:
		set_cutscene_mode(true)


func set_cutscene_mode(enabled: bool) -> void:
	cutscene_mode = enabled
	if player_hud != null:
		player_hud.visible = not enabled
	if enabled:
		velocity = Vector2.ZERO
		set_hitbox_active(false)
		animated_sprite_2d.speed_scale = 1.0
	else:
		animated_sprite_2d.speed_scale = 1.0


func set_cutscene_pose(dir: Vector2, walking: bool, anim_speed: float = 0.72) -> void:
	if not dir.is_zero_approx():
		last_direction = dir.normalized()
	animated_sprite_2d.speed_scale = anim_speed if walking else 1.0
	play_animation("run" if walking else "idle", last_direction)


func _physics_process(delta: float) -> void:

	if cutscene_mode:
		velocity = Vector2.ZERO
		return

	# PLAYER DEATH
	if is_dead:
		velocity = Vector2.ZERO
		return

	# UPDATE TIMERS
	update_hit_reaction(delta)

	dash_cooldown_left = maxf(
		dash_cooldown_left - delta, 0.0
	)

	# PLAYER KNOCKBACK
	if player_knockback_time_left > 0.0:

		process_player_knockback(delta)
		return

	# PLAYER HITSTUN
	if hitstun_time_left > 0.0:

		velocity = Vector2.ZERO
		return

	# DASH MOVEMENT
	if is_dashing:

		process_dash(delta)
		return

	# DASH INPUT (mendukung Dash-Cancel saat menyerang / finisher recovery)
	if Input.is_action_just_pressed("dash"):

		if dash_cooldown_left <= 0.0:

			if is_attacking or recovery_left > 0.0:
				cancel_attack_for_dash()

			start_dash()

			if is_dashing:
				process_dash(delta)
				return

	# ATTACK & INPUT BUFFER
	if is_attacking:

		velocity = Vector2.ZERO

		if Input.is_action_just_pressed("attack"):
			if combo_step < 3:
				attack_buffered = true

		return

	# FINISHER RECOVERY
	if recovery_left > 0.0:

		recovery_left -= delta
		velocity = Vector2.ZERO

		process_animation()
		return

	# COMBO WINDOW
	if combo_time_left > 0.0 and not attack_buffered:

		combo_time_left -= delta

		if combo_time_left <= 0.0:

			combo_step = 0
			print("Combo Reset")

	# MOVEMENT & ATTACK
	process_movement()

	update_hitbox_position()

	if attack_buffered or Input.is_action_just_pressed("attack"):

		process_attack()
		return

	move_and_slide()

	process_animation()




# ========================================
# MOVEMENT
# ========================================

func process_movement() -> void:

	var direction := Input.get_vector(
		"left", "right", "up", "down"
	)

	if direction != Vector2.ZERO:

		velocity = direction * SPEED
		last_direction = direction

	else:

		velocity = Vector2.ZERO


# ========================================
# MOVEMENT ANIMATION
# ========================================

func process_animation() -> void:

	if velocity != Vector2.ZERO:

		play_animation("run", last_direction)

	else:

		play_animation("idle", last_direction)


# ========================================
# COMBO ATTACK
# ========================================

func process_attack() -> void:

	combo_step += 1

	if combo_step > 3:
		combo_step = 1

	attack_buffered = false
	combo_time_left = 0.0
	velocity = Vector2.ZERO

	hit_targets.clear()

	update_hitbox_position()

	# Reset animasi sebelum serangan berikutnya
	animated_sprite_2d.stop()

	is_attacking = true

	match combo_step:

		1:
			play_animation("attack", last_direction)

		2:
			play_animation("attack2", last_direction)

		3:
			play_animation("attack3", last_direction)

	print("Combo Attack: ", combo_step)
	print("Attack Damage: ", get_attack_damage())

	update_attack_hitbox()


# ========================================
# ATTACK FINISHED
# ========================================

func _on_attack_animation_finished() -> void:

	if not is_attacking:
		return

	set_hitbox_active(false)
	is_attacking = false

	if combo_step == 3:

		combo_step = 0
		combo_time_left = 0.0
		attack_buffered = false
		recovery_left = finisher_recovery

		print("Full Combo Finished!")

	else:

		combo_time_left = combo_window


# ========================================
# DIRECTIONAL ANIMATION
# ========================================

func play_animation(prefix: String, dir: Vector2) -> void:

	var suffix: String = "down"

	if dir.x != 0:

		animated_sprite_2d.flip_h = dir.x < 0
		suffix = "right"

	elif dir.y < 0:

		animated_sprite_2d.flip_h = false
		suffix = "up"

	elif dir.y > 0:

		animated_sprite_2d.flip_h = false
		suffix = "down"

	var animation_name: String = prefix + "_" + suffix

	# Gunakan animasi lama jika animasi combo
	# baru belum tersedia
	if prefix == "attack2" or prefix == "attack3":

		if not animated_sprite_2d.sprite_frames.has_animation(animation_name):

			animation_name = "attack_" + suffix

		elif animated_sprite_2d.sprite_frames.get_frame_count(animation_name) == 0:

			animation_name = "attack_" + suffix

	animated_sprite_2d.play(animation_name)


# ========================================
# HITBOX POSITION
# ========================================

func update_hitbox_position() -> void:

	if last_direction.x > 0:

		attack_hitbox.position = $AttackRight.position

	elif last_direction.x < 0:

		attack_hitbox.position = $AttackLeft.position

	elif last_direction.y < 0:

		attack_hitbox.position = $AttackUp.position

	elif last_direction.y > 0:

		attack_hitbox.position = $AttackDown.position


# ========================================
# ATTACK DAMAGE
# ========================================

func get_attack_damage() -> int:

	match combo_step:

		1:
			return attack_damage

		2:
			return attack_2_damage

		3:
			return attack_3_damage

	return attack_damage


# ========================================
# ATTACK HIT FRAME
# ========================================

func get_attack_hit_frame() -> int:

	var animation_name := String(
		animated_sprite_2d.animation
	)

	if animation_name.begins_with("attack2_"):

		return attack_2_hit_frame

	elif animation_name.begins_with("attack3_"):

		return attack_3_hit_frame

	return attack_hit_frame


# ========================================
# HITBOX ACTIVATION
# ========================================

func update_attack_hitbox() -> void:

	if not is_attacking:

		set_hitbox_active(false)
		return

	if not String(animated_sprite_2d.animation).begins_with("attack"):

		set_hitbox_active(false)
		return

	var frame_count := animated_sprite_2d.sprite_frames.get_frame_count(
		animated_sprite_2d.animation
	)

	var hit_frame := clampi(
		get_attack_hit_frame(),
		0,
		maxi(0, frame_count - 1)
	)

	set_hitbox_active(
		animated_sprite_2d.frame == hit_frame
	)


func set_hitbox_active(active: bool) -> void:

	if hitbox_active == active:
		return

	hitbox_active = active

	attack_hitbox.set_deferred("monitoring", active)

	if active:

		print("Attack Hitbox: ACTIVE")

		if attack_sfx.stream != null:

			attack_sfx.pitch_scale = randf_range(0.95, 1.05)

			attack_sfx.play()

	else:

		print("Attack Hitbox: INACTIVE")


# ========================================
# DAMAGE DETECTION
# ========================================



func _on_attack_hitbox_area_entered(area: Area2D) -> void:

	if not is_attacking or not hitbox_active:
		return

	if not area.has_method("take_damage"):
		return

	var target_id := area.get_instance_id()

	if hit_targets.has(target_id):
		return

	hit_targets[target_id] = true

	# ====================================
	# DAMAGE
	# ====================================

	area.call("take_damage", get_attack_damage())
	spawn_damage_popup(area, get_attack_damage())

	# ====================================
	# HIT SOUND
	# ====================================

	if hit_sfx.stream != null:

		if combo_step == 3:
			hit_sfx.pitch_scale = 0.85
		else:
			hit_sfx.pitch_scale = randf_range(0.95, 1.05)

		hit_sfx.play()

	# ====================================
	# KNOCKBACK
	# ====================================

	if not area.is_queued_for_deletion():

		if area.has_method("apply_knockback"):

			var knockback_duration := normal_knockback_duration

			if combo_step == 3:
				knockback_duration = heavy_knockback_duration

			area.call(
				"apply_knockback",
				get_knockback_direction(),
				get_knockback_distance(),
				knockback_duration
			)

	# ====================================
	# SCREEN SHAKE
	# ====================================

	combat_camera.call(
		"combat_shake",
		combo_step == 3
	)

	# ====================================
	# HITSTOP
	# ====================================

	if combo_step == 3:

		HitstopManager.freeze(0.09, 0.05)

	else:

		HitstopManager.freeze(0.05, 0.05)



# ========================================
# KNOCKBACK DIRECTION
# ========================================

func get_knockback_direction() -> Vector2:

	if last_direction.x > 0:
		return Vector2.RIGHT

	elif last_direction.x < 0:
		return Vector2.LEFT

	elif last_direction.y < 0:
		return Vector2.UP

	elif last_direction.y > 0:
		return Vector2.DOWN

	return Vector2.RIGHT


# ========================================
# KNOCKBACK DISTANCE
# ========================================

func get_knockback_distance() -> float:

	match combo_step:

		1:
			return attack_1_knockback

		2:
			return attack_2_knockback

		3:
			return attack_3_knockback

	return 0.0
	
	

# ========================================
# DAMAGE POPUP SYSTEM
# ========================================

func spawn_damage_popup(
	target: Area2D,
	amount: int
) -> void:

	if not damage_popup_enabled:
		return

	var popup := DAMAGE_POPUP_SCENE.instantiate()

	var popup_position := target.global_position + damage_popup_offset

	popup.call(
		"setup",
		amount,
		combo_step == 3,
		popup_position
	)

	get_tree().current_scene.call_deferred(
		"add_child",
		popup
	)


# ========================================
# PLAYER HEALTH UI
# ========================================

func setup_health_ui() -> void:

	health_bar.position = Vector2(20, 20)
	health_bar.size = Vector2(220, 18)

	health_bar.min_value = 0
	health_bar.max_value = max_health

	health_bar.show_percentage = false
	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Warna background HP
	var background := StyleBoxFlat.new()

	background.bg_color = Color("#252525")

	health_bar.add_theme_stylebox_override(
		"background", background
	)

	# Warna isi HP
	var fill := StyleBoxFlat.new()

	fill.bg_color = Color("#c65353")

	health_bar.add_theme_stylebox_override(
		"fill", fill
	)

	# Posisi dan tampilan teks HP
	health_text.position = Vector2(20, 43)

	health_text.add_theme_font_size_override(
		"font_size", 16
	)

	health_text.mouse_filter = Control.MOUSE_FILTER_IGNORE


func update_health_ui() -> void:

	health_bar.max_value = max_health
	health_bar.value = health

	health_text.text = "YUZA - %d / %d HP" % [
		health, max_health
	]




# ========================================
# PLAYER TAKE DAMAGE
# ========================================


func take_damage(
	amount: int,
	knockback_direction: Vector2 = Vector2.ZERO
) -> void:

	if is_dead or amount <= 0:
		return

	# Kekebalan selama dash
	if is_dashing and dash_invincibility:

		print("Damage Blocked: DASH")
		return

	# Kekebalan setelah menerima serangan
	if is_invincible:

		print("Damage Blocked: Player Invincible")
		return

	# Hentikan dash jika damage tidak ditolak
	if is_dashing:
		finish_dash()

	# Kurangi HP
	health = maxi(health - amount, 0)

	update_health_ui()
	
	# PLAYER HURT SOUND
	if player_hurt_sfx.stream != null:

		player_hurt_sfx.pitch_scale = randf_range(
			0.95, 1.05
		)

		player_hurt_sfx.play()

	print("Yuza terkena damage: ", amount)
	print("Player HP: ", health, "/", max_health)

	if health <= 0:

		animated_sprite_2d.self_modulate = normal_sprite_color

		die()
		return

	play_hit_reaction()

	start_player_knockback(knockback_direction)




# ========================================
# PLAYER DEATH
# ========================================

func die() -> void:

	if is_dead:
		return

	is_dead = true

	# Hentikan movement
	velocity = Vector2.ZERO

	# Hentikan seluruh combo
	is_attacking = false
	attack_buffered = false

	combo_step = 0
	combo_time_left = 0.0
	recovery_left = 0.0

	hit_targets.clear()

	# Nonaktifkan attack hitbox
	set_hitbox_active(false)

	# Hentikan dash
	is_dashing = false
	dash_time_left = 0.0
	dash_direction = Vector2.ZERO
	afterimage_time_left = 0.0

	# Hentikan knockback
	player_knockback_time_left = 0.0
	player_knockback_direction = Vector2.ZERO

	# Hentikan hit reaction
	is_invincible = false
	invincibility_time_left = 0.0
	hitstun_time_left = 0.0
	player_flash_time_left = 0.0

	# Kembalikan warna asli sprite
	animated_sprite_2d.self_modulate = normal_sprite_color

	# Hentikan suara movement dan attack
	dash_sfx.stop()
	attack_sfx.stop()

	print("Player Defeated!")

	# Jalankan death animation
	play_death_animation()

func play_death_animation() -> void:

	var suffix: String = "down"

	# Tentukan arah animasi
	if last_direction.x != 0:
		suffix = "right"

	elif last_direction.y < 0:
		suffix = "up"

	elif last_direction.y > 0:
		suffix = "down"

	var death_animation: String = "die_" + suffix

	var frames := animated_sprite_2d.sprite_frames

	animated_sprite_2d.stop()

	# Gunakan death animation jika tersedia
	if frames.has_animation(death_animation) and frames.get_frame_count(death_animation) > 0:

		play_animation("die", last_direction)

		print("Death Animation: ACTIVE")

		await animated_sprite_2d.animation_finished

	else:

		# Animasi sementara jika death sprite belum ada
		play_animation("hit", last_direction)

		print("Death Animation: FALLBACK")

		await get_tree().create_timer(
			death_fallback_duration
		).timeout

		animated_sprite_2d.pause()

		# Efek gelap sementara
		animated_sprite_2d.self_modulate = (
			normal_sprite_color *
			Color(0.55, 0.55, 0.55, 1.0)
		)

	print("Death Animation: FINISHED")

	death_finished.emit()

# ========================================
# PLAYER HIT REACTION
# ========================================

func play_hit_reaction() -> void:

	# Aktifkan hitstun
	hitstun_time_left = hitstun_duration

	# Aktifkan kekebalan sementara
	invincibility_time_left = invincibility_duration
	is_invincible = invincibility_time_left > 0.0

	# Aktifkan hit flash
	player_flash_time_left = player_hit_flash_duration

	# Hentikan movement
	velocity = Vector2.ZERO

	# Batalkan combo
	is_attacking = false
	attack_buffered = false

	combo_step = 0
	combo_time_left = 0.0
	recovery_left = 0.0

	hit_targets.clear()

	set_hitbox_active(false)

# Jalankan animasi ketika terluka
	animated_sprite_2d.stop()
	play_animation("hit", last_direction)

	# Ubah warna karakter menjadi merah
	animated_sprite_2d.self_modulate = normal_sprite_color

	print("Player Hit Reaction")

	if is_invincible:
		print("Invincibility: ACTIVE")


# ========================================
# UPDATE PLAYER HIT REACTION
# ========================================

func update_hit_reaction(delta: float) -> void:

	# Hitung durasi hitstun
	if hitstun_time_left > 0.0:

		hitstun_time_left = maxf(
			hitstun_time_left - delta, 0.0
		)

	# Hitung durasi hit flash
	if player_flash_time_left > 0.0:

		player_flash_time_left = maxf(
			player_flash_time_left - delta, 0.0
		)

	# Hitung durasi invincibility
	if invincibility_time_left > 0.0:

		invincibility_time_left = maxf(
			invincibility_time_left - delta, 0.0
		)

	# Nonaktifkan kekebalan
	if is_invincible and invincibility_time_left <= 0.0:

		is_invincible = false

		print("Invincibility: INACTIVE")

	# Efek merah ketika terluka
	if player_flash_time_left > 0.0:

		animated_sprite_2d.self_modulate = (
			normal_sprite_color * Color(1.0, 0.35, 0.35, 1.0)
		)

	
	# Pertahankan warna asli selama Hit Animation
	if hitstun_time_left > 0.0:

		animated_sprite_2d.self_modulate = normal_sprite_color

	# Berkedip setelah Hit Animation selesai
	elif is_invincible:

		var interval := maxf(blink_interval, 0.01)

		var blink_phase := int(
			invincibility_time_left / interval
		)

		var blink_color := normal_sprite_color

		if blink_phase % 2 == 0:

			blink_color.a = normal_sprite_color.a * 0.3

		animated_sprite_2d.self_modulate = blink_color

	# Kembalikan warna normal
	else:

		animated_sprite_2d.self_modulate = normal_sprite_color


# ========================================
# PLAYER KNOCKBACK SYSTEM
# ========================================

func start_player_knockback(direction: Vector2) -> void:

	if direction.is_zero_approx():
		return

	if player_knockback_distance <= 0.0:
		return

	if player_knockback_duration <= 0.0:
		return

	player_knockback_direction = direction.normalized()

	player_knockback_time_left = player_knockback_duration

	print("Player Knockback: ACTIVE")


func process_player_knockback(delta: float) -> void:

	var duration := maxf(
		player_knockback_duration, 0.001
	)

	# Progress knockback sebelumnya
	var previous_progress := clampf(
		1.0 - player_knockback_time_left / duration,
		0.0,
		1.0
	)

	# Kurangi durasi knockback
	player_knockback_time_left = maxf(
		player_knockback_time_left - delta,
		0.0
	)

	# Progress knockback sekarang
	var current_progress := clampf(
		1.0 - player_knockback_time_left / duration,
		0.0,
		1.0
	)

	# Ease Out: cepat di awal, lambat di akhir
	var previous_ease := 1.0 - pow(
		1.0 - previous_progress, 2.0
	)

	var current_ease := 1.0 - pow(
		1.0 - current_progress, 2.0
	)

	# Hitung jarak pergerakan
	var movement := player_knockback_direction * (
		player_knockback_distance *
		(current_ease - previous_ease)
	)

	# Gerakkan Player dengan collision
	var collision := move_and_collide(movement)

	# Hentikan knockback jika mengenai dinding
	if collision != null:

		player_knockback_time_left = 0.0

		print("Player Knockback: Wall Collision")

	# Akhiri knockback
	if player_knockback_time_left <= 0.0:

		player_knockback_direction = Vector2.ZERO

		velocity = Vector2.ZERO

		print("Player Knockback: FINISHED")
		
		

# ========================================
# DASH SYSTEM
# ========================================

func cancel_attack_for_dash() -> void:

	is_attacking = false
	attack_buffered = false
	combo_step = 0
	combo_time_left = 0.0
	recovery_left = 0.0
	hit_targets.clear()
	set_hitbox_active(false)

	print("Attack Cancelled by Dash!")


func start_dash() -> void:

	if dash_cooldown_left > 0.0:
		return

	if dash_duration <= 0.0:
		return

	var direction := Input.get_vector(
		"left", "right", "up", "down"
	)

	# Jika tidak menekan tombol arah,
	# dash mengikuti arah hadap terakhir
	if direction == Vector2.ZERO:
		direction = last_direction

	dash_direction = direction.normalized()

	last_direction = dash_direction

	is_dashing = true
	dash_time_left = dash_duration
	afterimage_time_left = 0.0

	# Reset combo
	combo_step = 0
	combo_time_left = 0.0
	attack_buffered = false

	velocity = Vector2.ZERO

	# Gunakan animasi run sementara
	play_animation("run", dash_direction)
	
	if dash_sfx.stream != null:
		dash_sfx.pitch_scale = randf_range(0.9, 1.1)
		dash_sfx.play()

	print("Dash: ACTIVE")



func process_dash(delta: float) -> void:

	var step_time := minf(delta, dash_time_left)

	# Membuat bayangan selama dash
	if afterimage_enabled:

		if afterimage_time_left <= 0.0:

			spawn_afterimage()

			afterimage_time_left = maxf(
				afterimage_interval, 0.01
			)

		afterimage_time_left -= step_time

	# Pergerakan dash
	var motion := dash_direction * dash_speed * step_time

	var collision := move_and_collide(motion)

	dash_time_left = maxf(
		dash_time_left - step_time, 0.0
	)

	# Hentikan dash ketika menabrak dinding
	if collision != null:

		finish_dash()
		return

	if dash_time_left <= 0.0:

		finish_dash()



func finish_dash() -> void:

	is_dashing = false

	dash_time_left = 0.0
	dash_cooldown_left = dash_cooldown

	velocity = Vector2.ZERO

	print("Dash: FINISHED")


# ========================================
# DASH AFTERIMAGE SYSTEM
# ========================================

func spawn_afterimage() -> void:

	# Ambil gambar karakter yang sedang tampil
	var current_texture := animated_sprite_2d.sprite_frames.get_frame_texture(
		animated_sprite_2d.animation,
		animated_sprite_2d.frame
	)

	if current_texture == null:
		return

	# Buat sprite bayangan
	var ghost := Sprite2D.new()

	ghost.texture = current_texture

	# Salin pengaturan sprite asli
	ghost.centered = animated_sprite_2d.centered
	ghost.offset = animated_sprite_2d.offset
	ghost.flip_h = animated_sprite_2d.flip_h
	ghost.flip_v = animated_sprite_2d.flip_v

	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	ghost.modulate = afterimage_color

	# Tempatkan bayangan di belakang Player
	ghost.z_index = z_index

	var parent := get_parent()

	parent.add_child(ghost)
	parent.move_child(ghost, get_index())

	# Salin posisi, rotasi, dan scale sprite asli
	ghost.global_transform = animated_sprite_2d.global_transform

	# Hilangkan bayangan secara perlahan
	var tween := ghost.create_tween()

	tween.tween_property(
		ghost,
		"modulate:a",
		0.0,
		maxf(afterimage_lifetime, 0.01)
	)

	# Hapus bayangan setelah selesai
	tween.tween_callback(ghost.queue_free)
	
# ========================================
# GAME OVER SYSTEM
# ========================================

func show_game_over() -> void:

	if game_over.visible:
		return

		# Sembunyikan seluruh HUD gameplay
	health_bar.hide()
	health_text.hide()

	dash_bar.hide()
	dash_text.hide()

	# Nonaktifkan tombol selama fade in
	retry_button.disabled = true

	# Atur transparansi awal
	game_over.modulate.a = 0.0

	# Tampilkan Game Over
	game_over.show()

	# Efek fade in
	var tween := create_tween()

	tween.tween_property(
		game_over,
		"modulate:a",
		1.0,
		0.8
	)

	await tween.finished

	# Hentikan permainan
	get_tree().paused = true

	# Aktifkan tombol Retry
	retry_button.disabled = false
	retry_button.grab_focus()

	print("Game Over: ACTIVE")

# ========================================
# RESTART SYSTEM
# ========================================

func restart_game() -> void:

	retry_button.disabled = true

	print("Restarting Game...")

	# Nonaktifkan pause
	var tree := get_tree()
	tree.paused = false

	# Kembalikan kecepatan permainan
	Engine.time_scale = 1.0

	# Muat ulang scene yang sedang dimainkan
	var reload_error := tree.reload_current_scene()

	if reload_error != OK:

		tree.paused = true
		retry_button.disabled = false

		push_error("Failed to restart game.")
		
# ========================================
# DASH COOLDOWN HUD
# ========================================

func setup_dash_ui() -> void:

	# Pengaturan progress bar
	dash_bar.position = Vector2(20, 95)
	dash_bar.min_value = 0
	dash_bar.max_value = 100
	dash_bar.step = 0.0

	dash_bar.show_percentage = false
	dash_bar.size = Vector2(150, 12)

	dash_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Warna background
	var background := StyleBoxFlat.new()

	background.bg_color = Color("#35353b")

	dash_bar.add_theme_stylebox_override(
		"background",
		background
	)

	# Warna isi dash bar
	var fill := StyleBoxFlat.new()

	fill.bg_color = Color("#78A7D1")

	dash_bar.add_theme_stylebox_override(
		"fill",
		fill
	)

	# Pengaturan teks dash
	dash_text.position = Vector2(20, 70)

	dash_text.add_theme_font_size_override(
		"font_size",
		14
	)

	dash_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
func update_dash_ui() -> void:

	# Ketika player mati
	if is_dead:

		dash_bar.value = 0
		dash_text.text = "DASH [K / RMB] - DISABLED"
		return

	# Ketika sedang melakukan dash
	if is_dashing:

		dash_bar.value = 0
		dash_text.text = "DASH [K / RMB] - DASHING"
		return

	# Ketika dash sedang cooldown
	if dash_cooldown_left > 0.0:

		var cooldown_progress := clampf(
			1.0 - dash_cooldown_left /
			maxf(dash_cooldown, 0.001),
			0.0,
			1.0
		)

		dash_bar.value = cooldown_progress * 100.0

		dash_text.text = "DASH [K / RMB] - %.1fs" % (
			ceilf(dash_cooldown_left * 10.0) / 10.0
		)

		return

	# Cooldown selesai
	dash_bar.value = 100

	# Periksa apakah player sedang sibuk (hitstun / knockback tidak bisa di-cancel)
	if (
		hitstun_time_left > 0.0
		or player_knockback_time_left > 0.0
	):

		dash_text.text = "DASH [K / RMB] - BUSY"

	else:

		dash_text.text = "DASH [K / RMB] - READY"

func _process(_delta: float) -> void:

	update_dash_ui()


# ========================================
# PLAYER GROUND SHADOW
# ========================================

func _draw() -> void:

	if not shadow_enabled:
		return

	var middle_width: float = maxf(shadow_width, 4.0)
	var edge_width: float = maxf(middle_width - 4.0, 2.0)

	var cx: float = shadow_offset.x
	var cy: float = shadow_offset.y

	# Bayangan oval pixel-art (3 baris tanpa tumpang tindih agar transparansi rata)
	draw_rect(
		Rect2(cx - edge_width * 0.5, cy - 2.0, edge_width, 1.0),
		shadow_color
	)
	draw_rect(
		Rect2(cx - middle_width * 0.5, cy - 1.0, middle_width, 2.0),
		shadow_color
	)
	draw_rect(
		Rect2(cx - edge_width * 0.5, cy + 1.0, edge_width, 1.0),
		shadow_color
	)
