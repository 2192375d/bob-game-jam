extends Intent

@export_range(0.0, 1000.0, 1.0, "or_greater") var radius: float = 64.0
@export_range(0.0, 1000.0, 1.0, "or_greater") var threat_distance: float = 100.0
@export_range(0.01, 2.0, 0.01, "or_greater") var min_direction_duration: float = 0.1
@export_range(0.01, 2.0, 0.01, "or_greater") var max_direction_duration: float = 0.25

@export_range(0.0, 5.0, 0.05, "or_greater") var min_idle_duration: float = 0.25
@export_range(0.0, 5.0, 0.05, "or_greater") var max_idle_duration: float = 0.75

var center: Vector2 = Vector2.ZERO
var direction: HeroStateMachine.MoveDirection = HeroStateMachine.MoveDirection.NONE
var destination: Vector2 = Vector2.ZERO
var has_destination: bool = false

@export var idle_timer: Timer
@export var hurtbox: CollisionShape2D

func start() -> void:
	center = state_machine.hero.global_position
	direction = HeroStateMachine.MoveDirection.NONE
	destination = center
	has_destination = false
	idle_timer.stop()
	idle_timer.paused = false

func process(_delta: float) -> void:
	pass

func physics_process(delta: float) -> void:
	if has_nearby_threat(threat_distance):
		idle_timer.stop()
		state_machine.request_action(State.StateId.IDLE)
		exit_requested.emit(IntentId.DODGE)
		return
	idle_timer.paused = state_machine.current_state != State.StateId.IDLE and state_machine.current_state != State.StateId.MOVE
	if idle_timer.paused:
		return
	if not idle_timer.is_stopped():
		state_machine.request_action(State.StateId.IDLE)
		return

	var position: Vector2 = state_machine.hero.global_position
	var step: float = state_machine.get_move_speed() * delta
	if step <= 0.0:
		state_machine.request_action(State.StateId.IDLE)
		return
	
	if has_destination:
		if position.distance_to(destination) <= maxf(0.01, step):
			idle_at_destination()
			return
		var best_alignment: float = -INF
		for candidate: HeroStateMachine.MoveDirection in HeroStateMachine.MoveDirection.values():
			if candidate == HeroStateMachine.MoveDirection.NONE:
				continue
			var alignment: float = state_machine.get_direction_vector(candidate).dot(destination - position)
			if alignment > best_alignment:
				best_alignment = alignment
				direction = candidate
		if not can_move(position, direction, step):
			idle_at_destination()
			return
	else:
		var valid_directions: Array[HeroStateMachine.MoveDirection] = []
		for candidate: HeroStateMachine.MoveDirection in HeroStateMachine.MoveDirection.values():
			if candidate != HeroStateMachine.MoveDirection.NONE and can_move(position, candidate, step):
				valid_directions.append(candidate)
		if valid_directions.is_empty():
			state_machine.request_action(State.StateId.IDLE)
			return
		if valid_directions.size() > 1:
			valid_directions.erase(direction)
		direction = valid_directions.pick_random()
		var vector: Vector2 = state_machine.get_direction_vector(direction)
		var duration: float = randf_range(min_direction_duration, maxf(min_direction_duration, max_direction_duration))
		var distance: float = maxf(step, state_machine.get_move_speed() * duration)
		var offset: Vector2 = position - center
		if offset.length_squared() <= radius * radius:
			var projection: float = offset.dot(vector)
			var boundary_distance: float = -projection + sqrt(maxf(0.0, projection * projection + radius * radius - offset.length_squared()))
			distance = minf(distance, boundary_distance)
		else:
			distance = step
		destination = position + vector * distance
		has_destination = true
	state_machine.request_action(State.StateId.MOVE, direction)

func can_move(position: Vector2, candidate: HeroStateMachine.MoveDirection, step: float) -> bool:
	var distance_squared: float = position.distance_squared_to(center)
	var next_position: Vector2 = position + state_machine.get_direction_vector(candidate) * step
	if not state_machine.hero.threat_reader.contains_shape(hurtbox, next_position):
		return false
	var next_distance_squared: float = next_position.distance_squared_to(center)
	return next_distance_squared <= radius * radius or (distance_squared > radius * radius and next_distance_squared < distance_squared)

func idle_at_destination() -> void:
	has_destination = false
	var duration: float = randf_range(min_idle_duration, maxf(min_idle_duration, max_idle_duration))
	if duration > 0.0:
		idle_timer.start(duration)
	state_machine.request_action(State.StateId.IDLE)
