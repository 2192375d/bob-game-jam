extends Node

class_name ThreatReader

@export var prediction_horizon: float = 1.2
@export var hero: Hero
@export var arena_boundary: CollisionShape2D

func get_threats() -> Array[Dictionary]:
	var threats: Array[Dictionary] = []
	for warning: Node in get_tree().get_nodes_in_group("warning"):
		if warning is not Area2D or warning.is_queued_for_deletion():
			print("1")
			continue
		if not "attack" in warning:
			print("2")
			continue
		var attack: Node = warning.attack
		if not is_instance_valid(attack) or attack.is_queued_for_deletion() or not attack.has_method("get_threat_data"):
			continue
		var data: Dictionary = attack.get_threat_data()
		if data.end > 0.0:
			print("4")
			threats.append(data)
	return threats

func has_nearby_threat(position: Vector2, distance: float) -> bool:
	for threat: Dictionary in get_threats():
		var start: Vector2 = threat.transform.origin
		var finish: Vector2 = start + threat.velocity * maxf(0.0, minf(prediction_horizon, threat.end) - threat.delay)
		var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(position, start, finish)
		var bounds: Rect2 = threat.transform * threat.shape.get_rect()
		var reach: float = distance + bounds.size.length() * 0.5
		if position.distance_squared_to(nearest) <= reach * reach:
			return true
	return false

func contains_shape(shape: CollisionShape2D, position: Vector2) -> bool:
	if not is_instance_valid(arena_boundary):
		return true
	var transform: Transform2D = shape.global_transform
	transform.origin += position - hero.global_position
	var local_transform: Transform2D = arena_boundary.global_transform.affine_inverse() * transform
	return arena_boundary.shape.get_rect().encloses(local_transform * shape.shape.get_rect())
