extends Node
## Cell: the three edition cards are not dealt until the launch question is answered.
## RED without the switch (cards drawn and pressable under the question), GREEN with it.

func _ready() -> void:
	Online.force_launch_prompt = true
	for i in 3:
		await get_tree().process_frame
	Game.open_launcher()
	for i in 12:
		await get_tree().process_frame
	var scr: Variant = Game._screen
	scr._show_online_launch_prompt()
	await get_tree().create_timer(0.3).timeout
	var point: Vector2 = scr._logos[0].position
	print("X1 question_up hit=%d logos_visible=%s" % [scr._hit(point), scr._logos[0].visible])
	scr._on_online_launch_choice(false)
	await get_tree().create_timer(0.3).timeout
	print("X2 answered hit=%d logos_visible=%s" % [scr._hit(point), scr._logos[0].visible])
	get_tree().quit()
