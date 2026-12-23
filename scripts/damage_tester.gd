
extends Area2D


@export var damage: int = 25


func _ready() -> void:

	area_entered.connect(_on_area_entered)

	queue_redraw()



func _on_area_entered(area: Area2D) -> void:

	if area.has_method("take_damage"):

		area.call(
			"take_damage",
			damage,
			global_position
		)



func _draw() -> void:

	# Area berbahaya berwarna merah
	draw_rect(
		Rect2(-50, -50, 100, 100),
		Color(0.8, 0.1, 0.1, 0.25)
	)

	# Outline area
	draw_rect(
		Rect2(-50, -50, 100, 100),
		Color("#d65353"),
		false,
		2.0
	)

	# Tanda silang
	draw_line(
		Vector2(-40, -40),
		Vector2(40, 40),
		Color("#d65353"),
		2.0
	)

	draw_line(
		Vector2(40, -40),
		Vector2(-40, 40),
		Color("#d65353"),
		2.0
	)
