extends CharacterBody2D
@export var damage_shape: CollisionShape2D
@export var timer: Timer
var damages = 3

const SPEED = 100.0
var cible: Hero
var can_hunt = false
var price = 3
var active: bool = false
var active_duration: float = 10
func _ready() -> void:
	$detection/CollisionShape2D.set_deferred("disabled" , true)
	$damage/CollisionShape2D.set_deferred("disabled" , true)
	timer.start()
func _physics_process(delta: float) -> void:
	# Add the gravity.
	if can_hunt and cible != null:
		velocity = global_position.direction_to(cible.global_position) * SPEED



	move_and_slide()


func _on_warning_timer_timeout() -> void:
	if active:
		queue_free()
		return
	active = true
	damage_shape.set_deferred("disabled", false)
	timer.start(active_duration)
	$detection/CollisionShape2D.set_deferred("disabled" , false)



func _on_dispawn_timer_timeout() -> void:
	can_hunt = false
	queue_free()


func _on_detection_body_entered(body: Node2D) -> void:
	if body.is_in_group("hero"):
		can_hunt = true
		cible = body


func _on_damage_body_entered(body: Node2D) -> void:
	can_hunt = false
	queue_free()

func get_threat_data() -> Dictionary:
	var threat_velocity = Vector2.ZERO
	if cible != null and is_instance_valid(cible):
		global_position.direction_to(cible.global_position) * SPEED
	var delay: float = 0.0 if active else timer.time_left
	return {
		"shape": damage_shape.shape,
		"transform": damage_shape.global_transform,
		"velocity": threat_velocity,
		"delay": delay,
		"end": timer.time_left if active else delay + active_duration,
		"damage": damages
	}
