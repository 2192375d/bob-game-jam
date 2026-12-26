extends Area2D

@export var damage_shape: CollisionShape2D
@export var warning_timer: Timer
@export var despawn_timer: Timer
@export var direction_ray: RayCast2D
var speed = 500
var damages: int = 5
var price = 4
var can_move = false
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	damage_shape.set_deferred("disabled" , true)
	warning_timer.start()

func _physics_process(delta: float) -> void:
	var direction = direction_ray.target_position
	if can_move:
		global_position += direction.normalized() * speed * delta


func _on_warning_timer_timeout() -> void:
	$sound.play()
	damage_shape.set_deferred("disabled" , false)
	can_move = true
	despawn_timer.start()


func _on_despawn_timer_timeout() -> void:
	queue_free()

func get_threat_data() -> Dictionary:
	var delay: float = 0.0 if can_move else warning_timer.time_left
	return {
		"movement": ThreatReader.Movement.STRAIGHT,
		"shape": damage_shape.shape,
		"transform": damage_shape.global_transform,
		"velocity": direction_ray.target_position.normalized() * speed,
		"delay": delay,
		"end": despawn_timer.time_left if can_move else delay + despawn_timer.wait_time,
		"damage": damages
	}
