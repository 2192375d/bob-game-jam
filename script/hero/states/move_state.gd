extends State

@export_range(0.0, 2000.0, 1.0, "or_greater") var speed: float = 300.0

func start() -> void:
	update_velocity()
	animation.play("MOVE")

func process(_delta: float) -> void:
	pass

func physics_process(_delta: float) -> void:

	if state_machine.roll_requested:
		exit_requested.emit(StateId.ROLL)
		return
	if state_machine.pending_move_direction == HeroStateMachine.MoveDirection.NONE:
		hero.velocity = Vector2.ZERO
		exit_requested.emit(StateId.IDLE)
		return
	update_velocity()

func update_velocity() -> void:
	hero.velocity = state_machine.get_direction_vector(state_machine.pending_move_direction) * speed
	match state_machine.pending_move_direction:
		HeroStateMachine.MoveDirection.LEFT, HeroStateMachine.MoveDirection.UP_LEFT, HeroStateMachine.MoveDirection.DOWN_LEFT:
			animation.flip_h = true
		HeroStateMachine.MoveDirection.RIGHT, HeroStateMachine.MoveDirection.UP_RIGHT, HeroStateMachine.MoveDirection.DOWN_RIGHT:
			animation.flip_h = false
