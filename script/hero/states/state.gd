@abstract
class_name State
extends Node

enum StateId { NONE, IDLE, MOVE, ROLL }

@export var animation: AnimatedSprite2D

signal exit_requested(next_state: StateId)

var hero: Hero
var state_machine: HeroStateMachine

@abstract
func start() -> void

@abstract
func process(delta: float) -> void

@abstract
func physics_process(delta: float) -> void
