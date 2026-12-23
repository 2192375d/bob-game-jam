class_name Hero
extends CharacterBody2D
signal hit

var PV = 10

@export var state_machine: HeroStateMachine
@export var intent_machine: HeroIntentMachine
@export var threat_reader: ThreatReader

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	state_machine.start()
	intent_machine.start()

func _process(delta: float) -> void:
	intent_machine.process(delta)
	state_machine.process(delta)

func _physics_process(delta: float) -> void:
	intent_machine.physics_process(delta)
	state_machine.physics_process(delta)
	move_and_slide()

func take_damage(damage):
	PV -= damage

func _on_area_2d_area_entered(area: Area2D) -> void:
	if area.is_in_group("Attack"):
		hit_animation()
		take_damage(area.damages)
		if PV <= 0:
			queue_free()

func hit_animation():
	emit_signal("hit")
	var tween = create_tween()
	tween.tween_property($AnimatedSprite2D , "modulate" , Color.RED , 0.1)
	tween.tween_property($AnimatedSprite2D , "modulate" , Color.WHITE , 0.2)
