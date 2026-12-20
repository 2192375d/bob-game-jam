@abstract
class_name Intent
extends Node

enum IntentId { NONE, WANDER }

signal exit_requested(next_intent: IntentId)

var intent_machine: HeroIntentMachine
var state_machine: HeroStateMachine

@abstract
func start() -> void

@abstract
func process(delta: float) -> void

@abstract
func physics_process(delta: float) -> void
