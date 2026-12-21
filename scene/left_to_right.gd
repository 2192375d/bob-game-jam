extends Area2D
var speed = 500
var damages = 6
var price = 4
var can_move = false
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	$damage.set_deferred("disabled" , true)
	$warning_timer.start()

func _physics_process(delta: float) -> void:
	var direction = $RayCast2D.target_position
	if can_move:
		global_position += direction.normalized() * speed * delta


func _on_warning_timer_timeout() -> void:
	$damage.set_deferred("disabled" , false)
	can_move = true
	$despawn_timer.start()


func _on_despawn_timer_timeout() -> void:
	queue_free()
