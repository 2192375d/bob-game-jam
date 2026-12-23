extends Node2D

var grid_size = Vector2(64 , 64)
var arena_size = Vector2(749, 311)
var thunder_scene = preload("res://scene/thunder.tscn")
var saw_scene = preload("res://scene/left_to_right.tscn")
var traps = [thunder_scene , saw_scene]
var selected_traps = traps[0]
func _ready() -> void:
	$spells_ui.animation($spells_ui/BoxContainer/first)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func get_grid_position(pos):
	return (pos / grid_size).floor() * grid_size

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("first_slot") and selected_traps != traps[0]:
		selected_traps = traps[0]
		for spells in $spells_ui/BoxContainer.get_children():
			$spells_ui.reverse_animation(spells)
		$spells_ui.animation($spells_ui/BoxContainer/first)
	elif event.is_action_pressed("second_slot") and selected_traps != traps[1]:
		for spells in $spells_ui/BoxContainer.get_children():
			$spells_ui.reverse_animation(spells)
		$spells_ui.animation($spells_ui/BoxContainer/second)
		selected_traps = traps[1]
	if event is InputEventMouseButton:
		var verifie = selected_traps.instantiate()
		if event.pressed and event.button_index ==  MOUSE_BUTTON_LEFT and buy(verifie.price):
			spawn_trap()
		else :
			verifie.queue_free()
func spawn_trap():
	var pos = get_grid_position(get_global_mouse_position())
	var trap = selected_traps.instantiate()
	trap.global_position = pos
	add_child(trap)

func _on_elexir_timer_timeout() -> void:
	if Global.elexir < 10:
		Global.elexir += 1
		$spells_ui/Label.text = str(Global.elexir)
		$spells_ui/ProgressBar.value = Global.elexir
func buy(price):
	if Global.elexir >= price:
		Global.elexir -= price
		$spells_ui/Label.text = str(Global.elexir)
		$spells_ui/ProgressBar.value = Global.elexir
		return true
	else:
		return false


func _on_hero_hit() -> void:
	var cam = $Camera2D.position
	var tween = create_tween()
	tween.tween_property($Camera2D, "position", cam + Vector2(8, -5), 0.04)
	tween.tween_property($Camera2D, "position", cam + Vector2(-7, 4), 0.04)
	tween.tween_property($Camera2D, "position", cam + Vector2(4, 2), 0.04)
	tween.tween_property($Camera2D, "position", cam, 0.04)
