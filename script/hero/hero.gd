class_name Hero
extends CharacterBody2D

var PV = 10
@export var state_machine: HeroStateMachine
@export var intent_machine: HeroIntentMachine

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
	print("1")
	if area.is_in_group("Attack"):
		print("2")
		take_damage(area.damages)
		print(PV)
		if PV <= 0:
			queue_free()
