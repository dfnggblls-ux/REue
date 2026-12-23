
extends Area2D


func take_damage(
	amount: int,
	source_position: Vector2 = Vector2.INF
) -> void:

	var player = get_parent()

	var direction := Vector2.ZERO

	# Hitung arah menjauhi sumber damage
	if source_position != Vector2.INF:

		var hurtbox_center: Vector2 = $CollisionShape2D.global_position

		direction = (
			hurtbox_center - source_position
		).normalized()

		if direction.is_zero_approx():
			direction = Vector2.DOWN

	# Teruskan damage dan arah knockback
	if player.has_method("take_damage"):

		player.call(
			"take_damage",
			amount,
			direction
		)
