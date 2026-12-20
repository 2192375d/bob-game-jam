extends State

func start() -> void:
	hero.velocity = Vector2.ZERO
	
	animation.play("IDLE")

func process(_delta: float) -> void:
	pass

func physics_process(_delta: float) -> void:

	hero.velocity = Vector2.ZERO
	if state_machine.roll_requested:
		exit_requested.emit(StateId.ROLL)
		return
	if state_machine.pending_move_direction != HeroStateMachine.MoveDirection.NONE:
		exit_requested.emit(StateId.MOVE)
		return
