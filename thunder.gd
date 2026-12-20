extends Area2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	$damage.set_deferred("disabled" , true)
	$Timer.start()




func _on_timer_timeout() -> void:
	$damage.set_deferred("disabled" , false)
	queue_free()
