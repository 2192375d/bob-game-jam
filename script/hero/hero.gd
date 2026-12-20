class_name Hero
extends CharacterBody2D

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
