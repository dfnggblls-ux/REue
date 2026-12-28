extends CharacterBody2D

signal boss_activated
signal phase_changed(phase: int)
signal boss_defeated


# ========================================
# FINAL BOSS IDENTITY & HEALTH (STAGE 5: FATHER)
# ========================================

@export var boss_name: String = "FATHER"
@export var max_health: int = 520
@export var show_placeholder: bool = true

var health: int = 520
var is_dead: bool = false
var is_activated: bool = false
var phase_2_triggered: bool = false


# ========================================
# GROUND SHADOW SETTINGS
# ========================================

@export var shadow_enabled: bool = true
@export var shadow_offset: Vector2 = Vector2(0.0, 56.0)
@export var shadow_width: float = 78.0
@export var shadow_color: Color = Color(0.0, 0.0, 0.0, 0.48)


# ========================================
# HIT REACTION & KNOCKBACK RESISTANCE
# ========================================

@export var hit_flash_duration: float = 0.1
@export_range(0.0, 1.0, 0.05) var knockback_resistance: float = 0.85

var hit_flash_time_left: float = 0.0
var normal_sprite_color: Color = Color.WHITE

var knockback_direction: Vector2 = Vector2.ZERO
var knockback_distance: float = 0.0
var knockback_duration: float = 0.0
var knockback_time_left: float = 0.0


# ========================================
# FINAL BOSS ATTACK PATTERNS
# ========================================

@export var stalk_speed: float = 138.0
@export var phase2_stalk_speed: float = 168.0
@export var decision_cooldown: float = 0.65

# Pattern 1: Heavy Cleave (1 slash; Phase 2: 2-hit lunging cleave)
@export var cleave_length: float = 195.0
@export var cleave_width: float = 134.0
@export var cleave_damage: int = 25
@export var cleave_windup_duration: float = 0.72
@export var cleave_followup_windup: float = 0.48
@export var cleave_active_duration: float = 0.20
@export var cleave_lunge_speed: float = 340.0
@export var cleave_recovery_duration: float = 0.85

# Pattern 2: Rage Charge (fast corridor rush + end impact; Phase 2: 2 chained rushes)
@export var charge_speed: float = 640.0
@export var charge_damage: int = 25
@export var charge_windup_duration: float = 0.68
@export var charge_followup_windup: float = 0.46
@export var charge_active_duration: float = 0.40
@export var charge_impact_radius: float = 86.0
@export var charge_recovery_duration: float = 0.95

# Pattern 3: Shatter Ring (close shockwave + radial bottle shard burst)
@export var shatter_radius: float = 132.0
@export var shatter_damage: int = 20
@export var shatter_bottle_count: int = 6
@export var shatter_phase2_bottle_count: int = 8
@export var shatter_bottle_speed: float = 390.0
@export var shatter_bottle_damage: int = 15
@export var shatter_windup_duration: float = 0.82
@export var shatter_active_duration: float = 0.24
@export var shatter_recovery_duration: float = 1.05

const BOTTLE_SCENE: PackedScene = preload("res://scene/bottle_projectile.tscn")

enum FatherAttack {
	NONE,
	HEAVY_CLEAVE,
	RAGE_CHARGE,
	SHATTER_RING
}

enum FatherState {
	IDLE,
	STALK,
	WINDUP,
	ACTIVE,
	RECOVERY
}

var current_attack: FatherAttack = FatherAttack.NONE
var boss_state: FatherState = FatherState.IDLE
var state_time_left: float = 0.0
var state_total_duration: float = 1.0
var next_decision_left: float = 0.65
var attack_cycle_index: int = 0
var combo_hits_remaining: int = 0

var target_player: CharacterBody2D = null
var target_hurtbox: Area2D = null
var attack_direction: Vector2 = Vector2.LEFT
var cleave_center_global: Vector2 = Vector2.ZERO
var has_hit_player: bool = false
var shatter_burst_fired: bool = false

var anim_time: float = 0.0
var phase_banner_time_left: float = 0.0


# ========================================
# NODE REFERENCES
# ========================================

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var detection_area: Area2D = $DetectionArea
@onready var voice_sfx_player: AudioStreamPlayer = $VoiceSFXPlayer
@onready var boss_bar_root: Control = $BossHUD/BossBarRoot
@onready var boss_name_label: Label = $BossHUD/BossBarRoot/NameLabel
@onready var boss_hp_bar: ProgressBar = $BossHUD/BossBarRoot/HPBar
@onready var boss_status_label: Label = $BossHUD/BossBarRoot/StatusLabel


# ========================================
# READY
# ========================================

func _ready() -> void:
	health = max_health
	normal_sprite_color = animated_sprite_2d.self_modulate

	detection_area.area_entered.connect(_on_detection_area_entered)

	boss_name_label.text = boss_name
	boss_hp_bar.max_value = float(max_health)
	boss_hp_bar.value = float(health)
	boss_status_label.text = ""
	boss_bar_root.visible = false

	queue_redraw()


# ========================================
# PHYSICS PROCESS
# ========================================

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	anim_time += delta
	update_hit_flash(delta)
	update_phase_banner(delta)

	if not is_valid_player_target():
		velocity = Vector2.ZERO
		move_and_slide()
		queue_redraw()
		return

	if knockback_time_left > 0.0:
		process_knockback(delta)

	match boss_state:
		FatherState.IDLE:
			velocity = Vector2.ZERO
			if is_activated:
				boss_state = FatherState.STALK
		FatherState.STALK:
			process_stalk(delta)
		FatherState.WINDUP:
			process_windup(delta)
		FatherState.ACTIVE:
			process_active(delta)
		FatherState.RECOVERY:
			process_recovery(delta)

	queue_redraw()


# ========================================
# TARGET & PHASE HELPERS
# ========================================

func is_phase_2() -> bool:
	return health <= int(float(max_health) * 0.5)


func is_valid_player_target() -> bool:
	if not is_instance_valid(target_player):
		return false
	if target_player.get("is_dead") == true:
		return false
	return true


func get_target_position() -> Vector2:
	if is_instance_valid(target_hurtbox):
		return target_hurtbox.global_position
	if is_instance_valid(target_player):
		return target_player.global_position
	return global_position + Vector2.LEFT


func get_direction_to_player() -> Vector2:
	var to_target: Vector2 = get_target_position() - global_position
	if to_target.is_zero_approx():
		return Vector2.LEFT
	return to_target.normalized()


func _on_detection_area_entered(area: Area2D) -> void:
	if is_dead or is_activated:
		return

	var candidate: CharacterBody2D = area.get_parent() as CharacterBody2D
	if candidate == null or not candidate.is_in_group("player"):
		return

	activate_boss(candidate, area)


func activate_boss(player_node: CharacterBody2D, hurtbox_node: Area2D) -> void:
	if is_activated:
		return

	is_activated = true
	target_player = player_node
	target_hurtbox = hurtbox_node
	boss_state = FatherState.STALK
	next_decision_left = 0.55
	boss_bar_root.visible = true
	update_boss_hud()
	boss_activated.emit()
	print("Stage 5 Final Boss Activated: ", boss_name)


# ========================================
# STALK & PATTERN SELECTION
# ========================================

func process_stalk(delta: float) -> void:
	var to_target: Vector2 = get_target_position() - global_position
	var dist: float = to_target.length()
	var move_dir: Vector2 = get_direction_to_player()
	attack_direction = move_dir

	var speed: float = phase2_stalk_speed if is_phase_2() else stalk_speed
	if dist > 140.0:
		velocity = move_dir * speed
	elif dist < 90.0:
		velocity = -move_dir * (speed * 0.45)
	else:
		velocity = Vector2.ZERO

	move_and_slide()

	next_decision_left = maxf(next_decision_left - delta, 0.0)
	if next_decision_left <= 0.0:
		choose_next_attack(dist)


func choose_next_attack(dist_to_player: float) -> void:
	var chosen: FatherAttack = FatherAttack.HEAVY_CLEAVE

	if dist_to_player <= 165.0 and attack_cycle_index % 3 != 2:
		chosen = FatherAttack.HEAVY_CLEAVE
	else:
		var slot: int = attack_cycle_index % 3
		if slot == 0:
			chosen = FatherAttack.HEAVY_CLEAVE
		elif slot == 1:
			chosen = FatherAttack.RAGE_CHARGE
		else:
			chosen = FatherAttack.SHATTER_RING

	attack_cycle_index += 1
	start_attack(chosen)


func start_attack(attack_type: FatherAttack) -> void:
	current_attack = attack_type
	boss_state = FatherState.WINDUP
	has_hit_player = false
	shatter_burst_fired = false
	velocity = Vector2.ZERO

	attack_direction = get_direction_to_player()

	var speed_mult: float = 0.86 if is_phase_2() else 1.0

	match current_attack:
		FatherAttack.HEAVY_CLEAVE:
			combo_hits_remaining = 2 if is_phase_2() else 1
			cleave_center_global = global_position + attack_direction * (cleave_length * 0.5 + 20.0)
			state_total_duration = cleave_windup_duration * speed_mult
			state_time_left = state_total_duration
			boss_status_label.text = "HEAVY CLEAVE"
		FatherAttack.RAGE_CHARGE:
			combo_hits_remaining = 2 if is_phase_2() else 1
			state_total_duration = charge_windup_duration * speed_mult
			state_time_left = state_total_duration
			boss_status_label.text = "RAGE CHARGE"
		FatherAttack.SHATTER_RING:
			combo_hits_remaining = 1
			state_total_duration = shatter_windup_duration * speed_mult
			state_time_left = state_total_duration
			boss_status_label.text = "SHATTERING"

	play_voice_burst()


# ========================================
# WINDUP / ACTIVE / RECOVERY STATES
# ========================================

func process_windup(delta: float) -> void:
	velocity = Vector2.ZERO
	move_and_slide()

	# Sedikit tracking di awal windup lalu kunci arah di 45% terakhir supaya adil untuk Dash-Cancel
	var progress: float = 1.0 - (state_time_left / maxf(state_total_duration, 0.001))
	if progress < 0.55 and current_attack != FatherAttack.SHATTER_RING:
		attack_direction = get_direction_to_player()
		if current_attack == FatherAttack.HEAVY_CLEAVE:
			cleave_center_global = global_position + attack_direction * (cleave_length * 0.5 + 20.0)

	state_time_left = maxf(state_time_left - delta, 0.0)
	if state_time_left <= 0.0:
		enter_active_state()


func enter_active_state() -> void:
	boss_state = FatherState.ACTIVE
	has_hit_player = false

	match current_attack:
		FatherAttack.HEAVY_CLEAVE:
			state_total_duration = cleave_active_duration
			state_time_left = state_total_duration
			trigger_player_camera_shake(true)
			perform_cleave_hit()
		FatherAttack.RAGE_CHARGE:
			state_total_duration = charge_active_duration
			state_time_left = state_total_duration
			trigger_player_camera_shake(false)
		FatherAttack.SHATTER_RING:
			state_total_duration = shatter_active_duration
			state_time_left = state_total_duration
			trigger_player_camera_shake(true)
			perform_circle_hit(global_position, shatter_radius, shatter_damage)
			fire_shatter_ring_bottles()


func process_active(delta: float) -> void:
	match current_attack:
		FatherAttack.HEAVY_CLEAVE:
			velocity = attack_direction * cleave_lunge_speed
			move_and_slide()
			cleave_center_global = global_position + attack_direction * (cleave_length * 0.5 + 16.0)
			if not has_hit_player:
				perform_cleave_hit()
		FatherAttack.RAGE_CHARGE:
			var rush_speed: float = charge_speed * (1.1 if is_phase_2() else 1.0)
			velocity = attack_direction * rush_speed
			move_and_slide()
			if not has_hit_player:
				perform_circle_hit(global_position + attack_direction * 24.0, 52.0, charge_damage)
		FatherAttack.SHATTER_RING:
			velocity = Vector2.ZERO
			move_and_slide()

	state_time_left = maxf(state_time_left - delta, 0.0)
	if state_time_left <= 0.0:
		finish_active_step()


func finish_active_step() -> void:
	# Dampak benturan di ujung Rage Charge
	if current_attack == FatherAttack.RAGE_CHARGE:
		trigger_player_camera_shake(true)
		if not has_hit_player:
			perform_circle_hit(global_position, charge_impact_radius, charge_damage)

	combo_hits_remaining -= 1

	# Phase 2 follow-up strike untuk HEAVY_CLEAVE atau RAGE_CHARGE
	if combo_hits_remaining > 0 and is_valid_player_target():
		boss_state = FatherState.WINDUP
		has_hit_player = false
		velocity = Vector2.ZERO
		attack_direction = get_direction_to_player()

		if current_attack == FatherAttack.HEAVY_CLEAVE:
			cleave_center_global = global_position + attack_direction * (cleave_length * 0.5 + 20.0)
			state_total_duration = cleave_followup_windup
			state_time_left = state_total_duration
		elif current_attack == FatherAttack.RAGE_CHARGE:
			state_total_duration = charge_followup_windup
			state_time_left = state_total_duration
		return

	enter_recovery_state()


func enter_recovery_state() -> void:
	boss_state = FatherState.RECOVERY
	velocity = Vector2.ZERO

	var speed_mult: float = 0.85 if is_phase_2() else 1.0
	match current_attack:
		FatherAttack.HEAVY_CLEAVE:
			state_total_duration = cleave_recovery_duration * speed_mult
		FatherAttack.RAGE_CHARGE:
			state_total_duration = charge_recovery_duration * speed_mult
		FatherAttack.SHATTER_RING:
			state_total_duration = shatter_recovery_duration * speed_mult
		_:
			state_total_duration = 0.8

	state_time_left = state_total_duration
	if phase_banner_time_left <= 0.0:
		boss_status_label.text = ""


func process_recovery(delta: float) -> void:
	velocity = Vector2.ZERO
	move_and_slide()

	state_time_left = maxf(state_time_left - delta, 0.0)
	if state_time_left <= 0.0:
		current_attack = FatherAttack.NONE
		boss_state = FatherState.STALK
		next_decision_left = decision_cooldown * (0.78 if is_phase_2() else 1.0)


# ========================================
# ATTACK HIT QUERIES & BOTTLE RING
# ========================================

func perform_cleave_hit() -> void:
	if is_dead or has_hit_player:
		return

	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(cleave_length, cleave_width)

	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = rect
	query.transform = Transform2D(attack_direction.angle(), cleave_center_global)
	query.collision_mask = 8
	query.collide_with_areas = true
	query.collide_with_bodies = false

	apply_query_hit(query, cleave_damage, global_position)


func perform_circle_hit(center_global: Vector2, radius: float, amount: int) -> void:
	if is_dead or has_hit_player:
		return

	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius

	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, center_global)
	query.collision_mask = 8
	query.collide_with_areas = true
	query.collide_with_bodies = false

	apply_query_hit(query, amount, center_global)


func apply_query_hit(
	query: PhysicsShapeQueryParameters2D,
	amount: int,
	source_global: Vector2
) -> void:
	var results: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(query, 8)
	for result in results:
		var area: Area2D = result["collider"] as Area2D
		if area == null:
			continue

		var player: CharacterBody2D = area.get_parent() as CharacterBody2D
		if player == null or not player.is_in_group("player"):
			continue

		if player.get("is_dead") == true:
			continue

		if not area.has_method("take_damage"):
			continue

		has_hit_player = true
		area.call("take_damage", amount, source_global)
		print("FatherBoss Hit Player for ", amount)
		return


func fire_shatter_ring_bottles() -> void:
	if shatter_burst_fired:
		return
	shatter_burst_fired = true

	var spawn_parent: Node = get_parent()
	if spawn_parent == null:
		return

	var count: int = shatter_phase2_bottle_count if is_phase_2() else shatter_bottle_count
	var base_angle: float = get_direction_to_player().angle()

	for i in range(count):
		var angle: float = base_angle + (TAU / float(count)) * float(i)
		var dir: Vector2 = Vector2.RIGHT.rotated(angle)
		var bottle: Area2D = BOTTLE_SCENE.instantiate() as Area2D
		bottle.global_position = global_position + dir * 48.0
		bottle.call("setup", dir, shatter_bottle_speed, shatter_bottle_damage)
		spawn_parent.call_deferred("add_child", bottle)


func play_voice_burst() -> void:
	if voice_sfx_player != null and voice_sfx_player.stream != null:
		voice_sfx_player.pitch_scale = randf_range(0.84, 1.06)
		voice_sfx_player.play()


func trigger_player_camera_shake(is_heavy: bool) -> void:
	if not is_instance_valid(target_player):
		return
	var cam: Camera2D = target_player.get_node_or_null("Camera2D") as Camera2D
	if cam != null and cam.has_method("combat_shake"):
		cam.call("combat_shake", is_heavy)


# ========================================
# RECEIVE DAMAGE & KNOCKBACK
# ========================================

func take_damage(amount: int) -> void:
	if is_dead or amount <= 0:
		return

	if not is_activated:
		var players: Array[Node] = get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			var p: CharacterBody2D = players[0] as CharacterBody2D
			if p != null:
				var hb: Area2D = p.get_node_or_null("PlayerHurtbox") as Area2D
				activate_boss(p, hb)

	health = maxi(health - amount, 0)
	hit_flash_time_left = hit_flash_duration
	animated_sprite_2d.self_modulate = normal_sprite_color * Color(1.0, 0.55, 0.55, 1.0)

	if not phase_2_triggered and is_phase_2() and health > 0:
		phase_2_triggered = true
		phase_banner_time_left = 2.0
		boss_status_label.text = "PHASE II — UNRESTRAINED"
		trigger_player_camera_shake(true)
		play_voice_burst()
		phase_changed.emit(2)
		print("FatherBoss entered PHASE 2!")

	update_boss_hud()
	print("FatherBoss HP: ", health, "/", max_health)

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


func update_hit_flash(delta: float) -> void:
	if hit_flash_time_left > 0.0:
		hit_flash_time_left = maxf(hit_flash_time_left - delta, 0.0)
		if hit_flash_time_left <= 0.0:
			animated_sprite_2d.self_modulate = normal_sprite_color


func update_phase_banner(delta: float) -> void:
	if phase_banner_time_left > 0.0:
		phase_banner_time_left = maxf(phase_banner_time_left - delta, 0.0)
		if phase_banner_time_left <= 0.0 and boss_state == FatherState.STALK:
			boss_status_label.text = ""


func update_boss_hud() -> void:
	boss_hp_bar.value = float(health)


func die() -> void:
	if is_dead:
		return

	is_dead = true
	velocity = Vector2.ZERO
	boss_bar_root.visible = false
	print("Stage 5: FatherBoss defeated.")
	boss_defeated.emit()
	queue_free()


# ========================================
# VISUAL TELEGRAPHS & PLACEHOLDER SILHOUETTE
# ========================================

func _draw() -> void:
	# 1. Bayangan pixel di bawah kaki
	if shadow_enabled:
		var mid_w: float = maxf(shadow_width, 20.0)
		var edge_w: float = maxf(mid_w - 20.0, 10.0)
		var cx: float = shadow_offset.x
		var cy: float = shadow_offset.y
		draw_rect(Rect2(cx - edge_w * 0.5, cy - 10.0, edge_w, 5.0), shadow_color)
		draw_rect(Rect2(cx - mid_w * 0.5, cy - 5.0, mid_w, 10.0), shadow_color)
		draw_rect(Rect2(cx - edge_w * 0.5, cy + 5.0, edge_w, 5.0), shadow_color)

	# 2. Telegraph serangan (selalu digambar walaupun pakai custom sprite nanti)
	draw_attack_telegraphs()

	if not show_placeholder:
		return

	# 3. Aura tekanan halus (makin berat di Phase 2)
	if is_phase_2():
		var p2_pulse: float = 0.85 + 0.15 * sin(anim_time * 9.0)
		draw_circle(Vector2(0.0, -4.0), 74.0 * p2_pulse, Color(0.62, 0.12, 0.16, 0.16))
		draw_arc(Vector2(0.0, -4.0), 64.0 * p2_pulse, 0.0, TAU, 36, Color(0.82, 0.22, 0.24, 0.35), 2.5, true)

	var bob: float = sin(anim_time * 3.0) * 2.5
	var coat_color: Color = Color(0.14, 0.13, 0.17, 0.98)
	var shoulder_color: Color = Color(0.20, 0.18, 0.23, 0.98)
	var face_color: Color = Color(0.32, 0.28, 0.30, 1.0)
	var eye_color: Color = Color(0.88, 0.36, 0.32, 0.95) if is_phase_2() else Color(0.84, 0.72, 0.52, 0.85)

	if boss_state == FatherState.WINDUP:
		coat_color = Color(0.28, 0.14, 0.17, 0.98)
		shoulder_color = Color(0.38, 0.18, 0.20, 0.98)

	if hit_flash_time_left > 0.0:
		coat_color = Color(1.0, 0.82, 0.82, 1.0)
		shoulder_color = Color.WHITE
		face_color = Color.WHITE

	# Siluet sosok Ayah tinggi & berat
	draw_rect(Rect2(-26.0, -18.0 + bob, 52.0, 70.0), coat_color)
	draw_rect(Rect2(-34.0, -26.0 + bob, 68.0, 24.0), shoulder_color)
	draw_rect(Rect2(-15.0, -54.0 + bob, 30.0, 28.0), face_color)
	draw_rect(Rect2(-16.0, -60.0 + bob, 32.0, 10.0), Color(0.10, 0.09, 0.12, 1.0))

	# Dua sorot mata tajam di balik bayangan wajah
	draw_rect(Rect2(-9.0, -42.0 + bob, 5.0, 4.0), eye_color)
	draw_rect(Rect2(4.0, -42.0 + bob, 5.0, 4.0), eye_color)


func draw_attack_telegraphs() -> void:
	if boss_state != FatherState.WINDUP and boss_state != FatherState.ACTIVE:
		return

	var progress: float = 1.0 - (state_time_left / maxf(state_total_duration, 0.001))
	progress = clampf(progress, 0.0, 1.0)

	match current_attack:
		FatherAttack.HEAVY_CLEAVE:
			var local_center: Vector2 = cleave_center_global - global_position
			var dir: Vector2 = attack_direction.normalized()
			var perp: Vector2 = Vector2(-dir.y, dir.x)
			var hl: float = cleave_length * 0.5
			var hw: float = cleave_width * 0.5
			var pts: PackedVector2Array = PackedVector2Array([
				local_center - dir * hl - perp * hw,
				local_center + dir * hl - perp * hw,
				local_center + dir * hl + perp * hw,
				local_center - dir * hl + perp * hw
			])
			if boss_state == FatherState.WINDUP:
				var fill_alpha: float = 0.12 + progress * 0.28
				draw_colored_polygon(pts, Color(0.92, 0.24, 0.22, fill_alpha))
				var closed: PackedVector2Array = PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
				draw_polyline(closed, Color(1.0, 0.55, 0.35, 0.85), 2.5, true)
			else:
				draw_colored_polygon(pts, Color(1.0, 0.35, 0.28, 0.48))

		FatherAttack.RAGE_CHARGE:
			var dir_c: Vector2 = attack_direction.normalized()
			var perp_c: Vector2 = Vector2(-dir_c.y, dir_c.x)
			var lane_len: float = charge_speed * charge_active_duration
			var lane_hw: float = 34.0
			if boss_state == FatherState.WINDUP:
				var lane_pts: PackedVector2Array = PackedVector2Array([
					-perp_c * lane_hw,
					dir_c * lane_len - perp_c * lane_hw,
					dir_c * lane_len + perp_c * lane_hw,
					perp_c * lane_hw
				])
				draw_colored_polygon(lane_pts, Color(0.95, 0.22, 0.20, 0.14 + progress * 0.26))
				draw_line(Vector2.ZERO, dir_c * lane_len, Color(1.0, 0.62, 0.38, 0.85), 3.0, true)
				draw_arc(dir_c * lane_len, charge_impact_radius, 0.0, TAU, 32, Color(1.0, 0.45, 0.32, 0.65), 2.0, true)
			else:
				draw_circle(Vector2.ZERO, 52.0, Color(0.95, 0.28, 0.22, 0.28))

		FatherAttack.SHATTER_RING:
			if boss_state == FatherState.WINDUP:
				draw_circle(Vector2.ZERO, shatter_radius * progress, Color(0.92, 0.32, 0.24, 0.14 + progress * 0.22))
				draw_arc(Vector2.ZERO, shatter_radius, 0.0, TAU, 40, Color(1.0, 0.58, 0.35, 0.88), 3.0, true)
			else:
				draw_circle(Vector2.ZERO, shatter_radius, Color(1.0, 0.44, 0.30, 0.38))
				draw_arc(Vector2.ZERO, shatter_radius, 0.0, TAU, 40, Color(1.0, 0.85, 0.72, 0.9), 3.5, true)
