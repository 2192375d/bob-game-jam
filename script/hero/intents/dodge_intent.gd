extends Intent

@export var hurtbox: CollisionShape2D
@export var exit_timer: Timer
@export var walk_durations: Array[float] = [0.15, 0.3]
@export var exit_distance_margin: float = 40.0
@export var threat_free_duration: float = 0.2
@export var threat_clearance: float = 64.0
@export var arena_clearance: float = 32.0
@export var replan_interval: float = 0.1
@export var ghost_safety_margin: float = 8.0
@export var improvement_threshold: float = 0.15
@export_range(0.01, 0.2, 0.01) var prediction_step: float = 0.1
@export_range(0.0, 10.0, 0.1) var roll_cost: float = 2.0
@export_range(0.0, 1.0, 0.01) var direction_change_cost: float = 0.1

var previous_direction: HeroStateMachine.MoveDirection = HeroStateMachine.MoveDirection.NONE
var selected_plan: Dictionary = {}
var elapsed: float = 0.0
var leaving: bool = false
var was_rolling: bool = false
var search_elapsed: float = 0.0
var horizon: float = 1.2
var move_speed: float = 0.0
var roll_speed: float = 0.0
var roll_duration: float = 0.0
var origin: Vector2
var hero_transform: Transform2D
var body_transform: Transform2D
var hero_bounds: Rect2
var arena_rect: Rect2
var arena_inverse: Transform2D
var has_arena: bool = false
var ghost_shape: RectangleShape2D = RectangleShape2D.new()
var vectors: Array[Vector2] = []
var prepared: Array[Dictionary] = []

func start() -> void:
	previous_direction = HeroStateMachine.MoveDirection.NONE
	selected_plan = {}
	elapsed = 0.0
	leaving = false
	was_rolling = false
	search_elapsed = 0.0
	exit_timer.stop()
	state_machine.request_action(State.StateId.IDLE)

func process(_delta: float) -> void:
	pass

func make_plan(direction: HeroStateMachine.MoveDirection, duration: float, rolling: bool = false, follow: HeroStateMachine.MoveDirection = HeroStateMachine.MoveDirection.NONE) -> Dictionary:
	return {"direction": direction, "duration": duration, "rolling": rolling, "follow": follow}

func physics_process(delta: float) -> void:
	var reader: ThreatReader = state_machine.hero.threat_reader
	var near: bool = has_nearby_threat(intent_machine.intents[IntentId.WANDER].threat_distance + exit_distance_margin)
	if near:
		leaving = false
		exit_timer.stop()
	elif not leaving:
		leaving = true
		exit_timer.start(maxf(0.001, threat_free_duration))
	if state_machine.current_state == State.StateId.ROLL:
		was_rolling = true
		return
	if leaving and exit_timer.is_stopped():
		state_machine.request_action(State.StateId.IDLE)
		selected_plan = {}
		exit_requested.emit(IntentId.WANDER)
		return
	search_elapsed += delta
	if was_rolling:
		selected_plan = make_plan(selected_plan.get("follow", HeroStateMachine.MoveDirection.NONE), reader.prediction_horizon)
		elapsed = 0.0
		was_rolling = false
		search_elapsed = replan_interval
	elif not selected_plan.is_empty():
		elapsed += delta
		if elapsed >= selected_plan.duration:
			selected_plan = {}
			state_machine.request_action(State.StateId.IDLE)
	prepare_search(reader.get_threats())
	if prepared.is_empty():
		selected_plan = {}
		state_machine.request_action(State.StateId.IDLE)
		return
	var current_score: Vector2 = Vector2(INF, INF)
	var remaining: Dictionary = {}
	if not selected_plan.is_empty() and not selected_plan.rolling:
		remaining = selected_plan.duplicate()
		remaining.duration = maxf(0.0, selected_plan.duration - elapsed)
		current_score = evaluate_plan(remaining)
		if current_score.x == 0.0 and search_elapsed < replan_interval:
			issue_plan(selected_plan)
			return
	search_elapsed = 0.0
	var best: Dictionary = make_plan(HeroStateMachine.MoveDirection.NONE, horizon)
	var best_score: Vector2 = evaluate_plan(best)
	if better(current_score, best_score, 0.0):
		best = remaining
		best_score = current_score
	for direction: HeroStateMachine.MoveDirection in HeroStateMachine.MoveDirection.values():
		if direction == HeroStateMachine.MoveDirection.NONE:
			continue
		var candidate: Dictionary = make_plan(direction, horizon)
		var score: Vector2 = evaluate_plan(candidate, best_score.x)
		if better(score, best_score, 0.0):
			best = candidate
			best_score = score
	if best_score.x > 0.0:
		for direction: HeroStateMachine.MoveDirection in HeroStateMachine.MoveDirection.values():
			if direction == HeroStateMachine.MoveDirection.NONE:
				continue
			for duration: float in walk_durations:
				var candidate: Dictionary = make_plan(direction, maxf(0.01, duration))
				var score: Vector2 = evaluate_plan(candidate, best_score.x)
				if better(score, best_score, 0.0):
					best = candidate
					best_score = score
	if best_score.x > 0.0 and state_machine.roll_cooldown_timer.is_stopped():
		for direction: HeroStateMachine.MoveDirection in HeroStateMachine.MoveDirection.values():
			if direction == HeroStateMachine.MoveDirection.NONE:
				continue
			var velocity: Vector2 = vectors[direction] * roll_speed
			var prefix: Dictionary = simulate_segment(Vector2.ZERO, velocity, 0.0, roll_duration, initial_simulation(), best_score.x)
			if prefix.damage > best_score.x or not is_finite(prefix.damage):
				continue
			for follow: HeroStateMachine.MoveDirection in HeroStateMachine.MoveDirection.values():
				var candidate: Dictionary = make_plan(direction, roll_duration, true, follow)
				var branch: Dictionary = copy_simulation(prefix)
				branch = simulate_segment(velocity * roll_duration, vectors[follow] * move_speed, roll_duration, horizon, branch, best_score.x)
				var score: Vector2 = finish_score(candidate, branch)
				if better(score, best_score, 0.0):
					best = candidate
					best_score = score
	if is_finite(current_score.x) and not better(best_score, current_score, improvement_threshold):
		issue_plan(selected_plan)
		return
	if not is_finite(best_score.x):
		recover_boundary(delta)
		selected_plan = {}
		return
	selected_plan = best
	elapsed = 0.0
	issue_plan(best)

func better(candidate: Vector2, current: Vector2, threshold: float) -> bool:
	return candidate.x < current.x or (candidate.x == current.x and candidate.y < current.y - threshold)

func issue_plan(plan: Dictionary) -> void:
	previous_direction = plan.direction
	if plan.rolling:
		state_machine.request_action(State.StateId.IDLE)
		state_machine.request_action(State.StateId.ROLL, plan.direction)
	elif plan.direction == HeroStateMachine.MoveDirection.NONE:
		state_machine.request_action(State.StateId.IDLE)
	else:
		state_machine.request_action(State.StateId.MOVE, plan.direction)

func prepare_search(threats: Array[Dictionary]) -> void:
	var hero: Hero = state_machine.hero
	var reader: ThreatReader = hero.threat_reader
	var roll: State = state_machine.states[State.StateId.ROLL]
	horizon = maxf(reader.prediction_horizon, roll.roll_duration)
	move_speed = state_machine.get_move_speed()
	roll_speed = roll.roll_speed
	roll_duration = roll.roll_duration
	origin = hero.global_position
	hero_transform = hurtbox.global_transform
	body_transform = hero.global_transform
	hero_bounds = hero_transform * hurtbox.shape.get_rect()
	ghost_shape.size = hurtbox.shape.get_rect().size + Vector2.ONE * ghost_safety_margin * 2.0
	vectors.clear()
	for direction: HeroStateMachine.MoveDirection in HeroStateMachine.MoveDirection.values():
		vectors.append(state_machine.get_direction_vector(direction))
	has_arena = is_instance_valid(reader.arena_boundary)
	if has_arena:
		arena_rect = reader.arena_boundary.shape.get_rect()
		arena_inverse = reader.arena_boundary.global_transform.affine_inverse()
	var reach: float = maxf(move_speed * horizon, roll_speed * roll_duration + move_speed * maxf(0.0, horizon - roll_duration))
	var reachable: Rect2 = hero_bounds.grow(reach + threat_clearance + ghost_safety_margin * maxf(hero_transform.x.length(), hero_transform.y.length()))
	prepared.clear()
	for threat: Dictionary in threats:
		var duration: float = minf(horizon, threat.end) - threat.delay
		if duration <= 0.0:
			continue
		var bounds: Rect2 = threat.transform * threat.shape.get_rect()
		var swept: Rect2 = bounds
		if threat.movement == ThreatReader.Movement.HOMING:
			swept = bounds.grow(threat.speed * duration)
		else:
			swept = bounds.merge(Rect2(bounds.position + threat.velocity * duration, bounds.size))
		if reachable.intersects(swept, true):
			var data: Dictionary = threat.duplicate()
			data.bounds = bounds
			prepared.append(data)

func initial_simulation() -> Dictionary:
	var positions: PackedVector2Array = PackedVector2Array()
	var pursuing: PackedByteArray = PackedByteArray()
	var hits: PackedByteArray = PackedByteArray()
	for threat: Dictionary in prepared:
		positions.append(threat.transform.origin)
		pursuing.append(1 if threat.get("pursuing", false) else 0)
		hits.append(0)
	return {"positions": positions, "pursuing": pursuing, "hits": hits, "damage": 0.0, "clearance": threat_clearance, "finish": Vector2.ZERO}

func copy_simulation(source: Dictionary) -> Dictionary:
	return {"positions": source.positions.duplicate(), "pursuing": source.pursuing.duplicate(), "hits": source.hits.duplicate(), "damage": source.damage, "clearance": source.clearance, "finish": source.finish}

func score_plan(plan: Dictionary, threats: Array[Dictionary]) -> Vector2:
	prepare_search(threats)
	return evaluate_plan(plan)

func evaluate_plan(plan: Dictionary, damage_limit: float = INF) -> Vector2:
	var velocity: Vector2 = vectors[plan.direction] * (roll_speed if plan.rolling else move_speed)
	var split: float = clampf(plan.duration, 0.0, horizon)
	var simulation: Dictionary = simulate_segment(Vector2.ZERO, velocity, 0.0, split, initial_simulation(), damage_limit)
	if simulation.damage <= damage_limit and is_finite(simulation.damage) and split < horizon:
		var follow_velocity: Vector2 = vectors[plan.follow] * move_speed if plan.rolling else Vector2.ZERO
		simulation = simulate_segment(velocity * split, follow_velocity, split, horizon, simulation, damage_limit)
	return finish_score(plan, simulation)

func finish_score(plan: Dictionary, simulation: Dictionary) -> Vector2:
	if not is_finite(simulation.damage):
		return Vector2(INF, INF)
	var cost: float = roll_cost if plan.rolling else (0.0 if plan.direction == HeroStateMachine.MoveDirection.NONE else 0.2)
	if plan.direction != previous_direction:
		cost += direction_change_cost
	cost -= clampf(simulation.clearance / maxf(0.001, threat_clearance), 0.0, 1.0)
	cost -= clampf(state_machine.hero.threat_reader.boundary_clearance(hurtbox, origin + simulation.finish) / maxf(0.001, arena_clearance), 0.0, 1.0)
	return Vector2(simulation.damage, cost)

func segment_valid(offset: Vector2, motion: Vector2) -> bool:
	if has_arena:
		var transform: Transform2D = hero_transform
		transform.origin += offset
		if not arena_rect.encloses(arena_inverse * transform * hurtbox.shape.get_rect()):
			return false
		transform.origin += motion
		if not arena_rect.encloses(arena_inverse * transform * hurtbox.shape.get_rect()):
			return false
	var transform: Transform2D = body_transform
	transform.origin += offset
	return motion == Vector2.ZERO or not state_machine.hero.test_move(transform, motion)

func simulate_segment(offset: Vector2, velocity: Vector2, begin: float, end: float, simulation: Dictionary, damage_limit: float) -> Dictionary:
	var motion: Vector2 = velocity * (end - begin)
	simulation.finish = offset + motion
	if not segment_valid(offset, motion):
		simulation.damage = INF
		return simulation
	for index: int in range(prepared.size()):
		if simulation.hits[index]:
			continue
		var threat: Dictionary = prepared[index]
		var active_begin: float = maxf(begin, threat.delay)
		var active_end: float = minf(end, threat.end)
		if active_begin >= active_end:
			continue
		var time: float = active_begin
		while time < active_end:
			var homing: bool = threat.movement == ThreatReader.Movement.HOMING
			var next_time: float = minf(active_end, time + maxf(0.01, prediction_step)) if homing else active_end
			var attack_transform: Transform2D = threat.transform
			var hero_offset: Vector2 = offset + velocity * (time - begin)
			var hero_motion: Vector2 = velocity * (next_time - time)
			var attack_motion: Vector2
			if homing:
				attack_transform.origin = simulation.positions[index]
				var target: Vector2 = origin + hero_offset
				var distance: float = attack_transform.origin.distance_to(target)
				if distance <= threat.detection_radius:
					simulation.pursuing[index] = 1
				attack_motion = Vector2.ZERO
				if simulation.pursuing[index]:
					attack_motion = attack_transform.origin.direction_to(target) * minf(threat.speed * (next_time - time), distance)
				simulation.positions[index] = attack_transform.origin + attack_motion
			else:
				attack_transform.origin += threat.velocity * (time - threat.delay)
				attack_motion = threat.velocity * (next_time - time)
			var transform: Transform2D = hero_transform
			transform.origin += hero_offset
			var shape: Shape2D = ghost_shape if homing else hurtbox.shape
			if not simulation.hits[index] and shape.collide_with_motion(transform, hero_motion - attack_motion, threat.shape, attack_transform, Vector2.ZERO):
				simulation.hits[index] = 1
				simulation.damage += maxf(0.0, threat.damage)
				simulation.clearance = 0.0
				if simulation.damage > damage_limit:
					return simulation
				break
			var relative: Vector2 = hero_bounds.get_center() + hero_offset - (threat.bounds.get_center() + attack_transform.origin - threat.transform.origin)
			var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2.ZERO, relative, relative + hero_motion - attack_motion)
			var gap: Vector2 = nearest.abs() - (hero_bounds.size + threat.bounds.size) * 0.5
			simulation.clearance = minf(simulation.clearance, Vector2(maxf(0.0, gap.x), maxf(0.0, gap.y)).length())
			time = next_time
	return simulation

func recover_boundary(delta: float) -> void:
	var hero: Hero = state_machine.hero
	var reader: ThreatReader = hero.threat_reader
	var best_overflow: float = reader.boundary_overflow(hurtbox, hero.global_position)
	var direction: HeroStateMachine.MoveDirection = HeroStateMachine.MoveDirection.NONE
	for candidate: HeroStateMachine.MoveDirection in HeroStateMachine.MoveDirection.values():
		var motion: Vector2 = state_machine.get_direction_vector(candidate) * state_machine.get_move_speed() * delta
		var overflow: float = reader.boundary_overflow(hurtbox, hero.global_position + motion)
		if overflow < best_overflow and not hero.test_move(hero.global_transform, motion):
			best_overflow = overflow
			direction = candidate
	issue_plan(make_plan(direction, delta))
