class_name HeroIntentMachine
extends Node

@export var state_machine: HeroStateMachine
@export var starting_intent: Intent.IntentId = Intent.IntentId.WANDER
@export var intents: Dictionary[Intent.IntentId, Intent] = {}

var current_intent: Intent.IntentId = Intent.IntentId.NONE
var pending_intent: Intent.IntentId = Intent.IntentId.NONE

func start() -> void:
	for intent: Intent in intents.values():
		intent.intent_machine = self
		intent.state_machine = state_machine
		intent.exit_requested.connect(exit.bind(intent))
	current_intent = starting_intent
	pending_intent = Intent.IntentId.NONE
	intents[current_intent].start()

func request_intent(next_intent: Intent.IntentId) -> void:
	if next_intent == Intent.IntentId.NONE or next_intent == current_intent:
		return
	if intents.has(next_intent) and is_instance_valid(intents[next_intent]):
		pending_intent = next_intent

func process(delta: float) -> void:
	if current_intent == Intent.IntentId.NONE:
		return
	change_intent()
	intents[current_intent].process(delta)
	change_intent()

func physics_process(delta: float) -> void:
	if current_intent == Intent.IntentId.NONE:
		return
	change_intent()
	intents[current_intent].physics_process(delta)
	change_intent()

func exit(next_intent: Intent.IntentId, source: Intent) -> void:
	if current_intent == Intent.IntentId.NONE or source != intents[current_intent]:
		return
	if pending_intent == Intent.IntentId.NONE:
		request_intent(next_intent)

func change_intent() -> void:
	if pending_intent == Intent.IntentId.NONE:
		return
	current_intent = pending_intent
	pending_intent = Intent.IntentId.NONE
	intents[current_intent].start()
