class_name HeroStateMachine
extends Node

enum MoveDirection { NONE, UP, DOWN, LEFT, RIGHT, UP_LEFT, UP_RIGHT, DOWN_LEFT, DOWN_RIGHT }

@export var starting_state: State.StateId = State.StateId.IDLE
@export var states: Dictionary[State.StateId, State] = {}

@export var hero: Hero
@export var roll_cooldown_timer: Timer

var current_state: State.StateId = State.StateId.NONE
var pending_state: State.StateId = State.StateId.NONE

var pending_move_direction: MoveDirection = MoveDirection.NONE
var facing_direction: MoveDirection = MoveDirection.DOWN

var roll_requested: bool = false

func start() -> void:
	if current_state != State.StateId.NONE:
		return
	for state_id: State.StateId in [State.StateId.IDLE, State.StateId.MOVE, State.StateId.ROLL]:
		if not states.has(state_id) or not is_instance_valid(states[state_id]):
			push_error("StateMachine requires Idle, Move, and Roll state nodes.")
			return
	for state: State in states.values():
		state.hero = hero
		state.state_machine = self
		
		var callback: Callable = exit.bind(state)
		state.exit_requested.connect(callback)
	
	current_state = starting_state
	states[current_state].start()

func request_action(next_state: State.StateId, direction: MoveDirection = MoveDirection.NONE) -> void:
	if next_state == State.StateId.NONE or not states.has(next_state):
		return
	match next_state:
		State.StateId.IDLE:
			pending_move_direction = MoveDirection.NONE
		State.StateId.MOVE:
			pending_move_direction = facing_direction if direction == MoveDirection.NONE else direction
			facing_direction = pending_move_direction
		State.StateId.ROLL:
			if current_state == State.StateId.ROLL or not roll_cooldown_timer.is_stopped():
				return
			if direction != MoveDirection.NONE:
				facing_direction = direction
			roll_requested = true

func process(delta: float) -> void:
	if current_state == State.StateId.NONE:
		return
	states[current_state].process(delta)
	change_state()

func physics_process(delta: float) -> void:
	if current_state == State.StateId.NONE:
		return
	states[current_state].physics_process(delta)
	change_state()

func exit(next_state: State.StateId, source: State) -> void:
	if current_state == State.StateId.NONE or source != states[current_state]:
		return
	if next_state == State.StateId.NONE or next_state == current_state:
		return
	if pending_state == State.StateId.NONE and states.has(next_state):
		pending_state = next_state

func change_state() -> void:
	if pending_state == State.StateId.NONE:
		return
	current_state = pending_state
	pending_state = State.StateId.NONE
	states[current_state].start()

func get_move_speed() -> float:
	return states[State.StateId.MOVE].speed

func get_direction_vector(direction: MoveDirection) -> Vector2:
	match direction:
		MoveDirection.UP:
			return Vector2.UP
		MoveDirection.DOWN:
			return Vector2.DOWN
		MoveDirection.LEFT:
			return Vector2.LEFT
		MoveDirection.RIGHT:
			return Vector2.RIGHT
		MoveDirection.UP_LEFT:
			return Vector2(-1.0, -1.0).normalized()
		MoveDirection.UP_RIGHT:
			return Vector2(1.0, -1.0).normalized()
		MoveDirection.DOWN_LEFT:
			return Vector2(-1.0, 1.0).normalized()
		MoveDirection.DOWN_RIGHT:
			return Vector2(1.0, 1.0).normalized()
	return Vector2.ZERO
