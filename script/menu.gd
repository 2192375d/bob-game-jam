extends CanvasLayer


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	for button in get_children():
		if button is BaseButton:
			button.mouse_entered.connect(Global.hoover.bind(button))
			button.mouse_exited.connect(Global.revers_hoover.bind(button))
			button.pressed.connect(Global.click.bind(button))

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_button_pressed() -> void:
	await get_tree().create_timer(0.5).timeout
	get_tree().change_scene_to_file("res://scene/game.tscn")


func _on_quit_pressed() -> void:
	await get_tree().create_timer(0.5).timeout
	get_tree().quit()





func _on_credits_pressed() -> void:
	await get_tree().create_timer(0.5).timeout
	get_tree().change_scene_to_file("res://scene/credits.tscn")
