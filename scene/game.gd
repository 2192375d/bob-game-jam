extends Node2D

var grid_size = Vector2(64 , 64)
var arena_size = Vector2(749, 311)
var thunder_scene = preload("res://scene/thunder.tscn")
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func get_grid_position(pos):
	return (pos / grid_size).floor() * grid_size

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index ==  MOUSE_BUTTON_LEFT and Global.buy(3):
			var pos = get_grid_position(get_global_mouse_position())
			var thunder = thunder_scene.instantiate()
			thunder.global_position = pos
			add_child(thunder)


func _on_elexir_timer_timeout() -> void:
	if Global.elexir < 10:
		Global.elexir += 1
