@abstract
class_name Intent
extends Node

enum IntentId { NONE, WANDER, DODGE }

signal exit_requested(next_intent: IntentId)

var intent_machine: HeroIntentMachine
var state_machine: HeroStateMachine

func has_nearby_threat(distance: float) -> bool:
	return state_machine.hero.threat_reader.has_nearby_threat(state_machine.hero.global_position, distance)

@abstract
func start() -> void

@abstract
func process(delta: float) -> void

@abstract
func physics_process(delta: float) -> void
