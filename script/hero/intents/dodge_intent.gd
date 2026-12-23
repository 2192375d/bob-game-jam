extends Intent

@export var hurtbox: CollisionShape2D

@export_range(0.01, 0.2, 0.01) var prediction_step: float = 0.05
@export_range(0.0, 10.0, 0.1) var roll_cost: float = 2.0
@export_range(0.0, 1.0, 0.01) var direction_change_cost: float = 0.1

var previous_direction: HeroStateMachine.MoveDirection = HeroStateMachine.MoveDirection.NONE

func start() -> void:
	previous_direction = HeroStateMachine.MoveDirection.NONE
	state_machine.request_action(State.StateId.IDLE)

func process(_delta: float) -> void:
	pass

func physics_process(_delta: float) -> void:
	if state_machine.current_state == State.StateId.ROLL:
		return
	var reader: ThreatReader = state_machine.hero.threat_reader
	if not has_nearby_threat(intent_machine.intents[IntentId.WANDER].threat_distance):
		state_machine.request_action(State.StateId.IDLE)
		exit_requested.emit(IntentId.WANDER)
		return
	var threats: Array[Dictionary] = reader.get_threats()
	var best_direction: HeroStateMachine.MoveDirection = HeroStateMachine.MoveDirection.NONE
	var best_action: State.StateId = State.StateId.IDLE
	var best_score: float = score_action(best_direction, false, threats)
	for direction: HeroStateMachine.MoveDirection in HeroStateMachine.MoveDirection.values():
		if direction == HeroStateMachine.MoveDirection.NONE:
			continue
		var score: float = score_action(direction, false, threats)
		if score < best_score:
			best_score = score
			best_direction = direction
			best_action = State.StateId.MOVE
		if state_machine.roll_cooldown_timer.is_stopped():
			score = score_action(direction, true, threats)
			if score < best_score:
				best_score = score
				best_direction = direction
				best_action = State.StateId.ROLL
	previous_direction = best_direction
	if best_action == State.StateId.ROLL:
		state_machine.request_action(State.StateId.IDLE)
	state_machine.request_action(best_action, best_direction)

func score_action(direction: HeroStateMachine.MoveDirection, rolling: bool, threats: Array[Dictionary]) -> float:
	var hero: Hero = state_machine.hero
	var reader: ThreatReader = hero.threat_reader
	var roll: Node = state_machine.states[State.StateId.ROLL]
	var horizon: float = maxf(reader.prediction_horizon, roll.roll_duration)
	var vector: Vector2 = state_machine.get_direction_vector(direction)
	var speed: float = roll.roll_speed if rolling else state_machine.get_move_speed()
	var duration: float = roll.roll_duration if rolling else horizon
	var origin: Vector2 = hero.global_position
	var hit_threats: Dictionary = {}
	var score: float = roll_cost if rolling else (0.0 if direction == HeroStateMachine.MoveDirection.NONE else 0.2)
	if direction != previous_direction:
		score += direction_change_cost
	var time: float = 0.0
	while time < horizon:
		var next_time: float = minf(horizon, time + maxf(0.01, prediction_step))
		if time < duration and next_time > duration:
			next_time = duration
		var start_position: Vector2 = origin + vector * speed * minf(time, duration)
		var finish: Vector2 = origin + vector * speed * minf(next_time, duration)
		if not reader.contains_shape(hurtbox, finish):
			return INF
		var body_transform: Transform2D = hero.global_transform
		body_transform.origin = start_position
		if start_position != finish and hero.test_move(body_transform, finish - start_position):
			return INF
		for index: int in range(threats.size()):
			if hit_threats.has(index):
				continue
			var threat: Dictionary = threats[index]
			var begin: float = maxf(time, threat.delay)
			var end: float = minf(next_time, threat.end)
			if begin >= end:
				continue
			var hero_transform: Transform2D = hurtbox.global_transform
			hero_transform.origin += vector * speed * minf(begin, duration)
			var hero_motion: Vector2 = vector * speed * (minf(end, duration) - minf(begin, duration))
			var attack_transform: Transform2D = threat.transform
			attack_transform.origin += threat.velocity * (begin - threat.delay)
			var attack_motion: Vector2 = threat.velocity * (end - begin)
			if hurtbox.shape.collide_with_motion(hero_transform, hero_motion, threat.shape, attack_transform, attack_motion):
				hit_threats[index] = true
				score += maxf(0.0, threat.damage) * 1000.0
		time = next_time
	return score
