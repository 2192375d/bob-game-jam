extends Area2D
var damages = 3
var price = 2

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	$damage.set_deferred("disabled" , true)
	$Timer.start()




func _on_timer_timeout() -> void:
	$damage.set_deferred("disabled" , false)
	await get_tree().create_timer(0.5).timeout
	queue_free()
