extends Area2D

@export var damage_shape: CollisionShape2D
@export var timer: Timer

@export var damages: int = 3
@export var price: int = 3
@export var active_duration: float = 0.5
var active: bool = false

func _ready() -> void:
	damage_shape.set_deferred("disabled", true)
	timer.start()

func _on_timer_timeout() -> void:
	if active:
		queue_free()
		return
	active = true
	damage_shape.set_deferred("disabled", false)
	$animation.play("default")
	$sound.play()
	timer.start(active_duration)

func get_threat_data() -> Dictionary:
	var delay: float = 0.0 if active else timer.time_left
	return {
		"movement": ThreatReader.Movement.STATIONARY,
		"shape": damage_shape.shape,
		"transform": damage_shape.global_transform,
		"velocity": Vector2.ZERO,
		"delay": delay,
		"end": timer.time_left if active else delay + active_duration,
		"damage": damages
	}
