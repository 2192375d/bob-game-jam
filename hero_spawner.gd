extends Node2D
var hero_scene = preload("res://scene/hero/hero.tscn")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func spawn():
	var new_hero = hero_scene.instantiate()
	new_hero.global_position = $Marker2D.global_position
	var game = get_parent()
	game.add_child(new_hero)
	return new_hero
