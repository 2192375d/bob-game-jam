extends Node

class_name ThreatReader

enum Movement { STATIONARY, STRAIGHT, HOMING }

@export var prediction_horizon: float = 1.2
@export var hero: Hero
@export var arena_boundary: CollisionShape2D

var snapshot_frame: int = -1
var threats: Array[Dictionary] = []

func get_threats() -> Array[Dictionary]:
	var frame: int = Engine.get_physics_frames()
	if snapshot_frame == frame:
		return threats
	snapshot_frame = frame
	threats = []
	for warning: Node in get_tree().get_nodes_in_group("warning"):
		if warning is not Area2D or warning.is_queued_for_deletion() or not "attack" in warning:
			continue
		var attack: Node = warning.attack
		if not is_instance_valid(attack) or attack.is_queued_for_deletion() or not attack.has_method("get_threat_data"):
			continue
		var data: Dictionary = attack.get_threat_data()
		if data.end > 0.0:
			threats.append(data)
	return threats

func has_nearby_threat(position: Vector2, distance: float) -> bool:
	for threat: Dictionary in get_threats():
		var origin: Vector2 = threat.transform.origin
		var duration: float = maxf(0.0, minf(prediction_horizon, threat.end) - threat.delay)
		var finish: Vector2 = origin + threat.velocity * duration
		var bounds: Rect2 = threat.transform * threat.shape.get_rect()
		var reach: float = distance + bounds.size.length() * 0.5
		if threat.movement == Movement.HOMING:
			reach += threat.speed * duration
			finish = origin
		var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(position, origin, finish)
		if position.distance_squared_to(nearest) <= reach * reach:
			return true
	return false

func shape_bounds(shape: CollisionShape2D, position: Vector2) -> Rect2:
	var transform: Transform2D = shape.global_transform
	transform.origin += position - hero.global_position
	return arena_boundary.global_transform.affine_inverse() * transform * shape.shape.get_rect()

func contains_shape(shape: CollisionShape2D, position: Vector2) -> bool:
	return boundary_overflow(shape, position) <= 0.0

func boundary_overflow(shape: CollisionShape2D, position: Vector2) -> float:
	if not is_instance_valid(arena_boundary):
		return 0.0
	var bounds: Rect2 = shape_bounds(shape, position)
	var arena: Rect2 = arena_boundary.shape.get_rect()
	return maxf(0.0, arena.position.x - bounds.position.x) + maxf(0.0, arena.position.y - bounds.position.y) + maxf(0.0, bounds.end.x - arena.end.x) + maxf(0.0, bounds.end.y - arena.end.y)

func boundary_clearance(shape: CollisionShape2D, position: Vector2) -> float:
	if not is_instance_valid(arena_boundary):
		return INF
	var bounds: Rect2 = shape_bounds(shape, position)
	var arena: Rect2 = arena_boundary.shape.get_rect()
	return maxf(0.0, minf(minf(bounds.position.x - arena.position.x, arena.end.x - bounds.end.x), minf(bounds.position.y - arena.position.y, arena.end.y - bounds.end.y)))
