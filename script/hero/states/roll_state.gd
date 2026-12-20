extends State

@export_range(0.0, 2000.0, 1.0, "or_greater") var roll_speed: float = 600.0
@export_range(0.01, 2.0, 0.01, "or_greater") var roll_duration: float = 0.25

var direction: Vector2 = Vector2.ZERO

@onready var timer: Timer = $Timer

func start() -> void:
	
	state_machine.roll_requested = false
	direction = state_machine.get_direction_vector(state_machine.facing_direction)
	timer.start(roll_duration)
	state_machine.roll_cooldown_timer.start()
	hero.velocity = direction * roll_speed

func process(_delta: float) -> void:
	pass

func physics_process(_delta: float) -> void:
	if timer.is_stopped():
		direction = Vector2.ZERO
		hero.velocity = Vector2.ZERO
		if state_machine.pending_move_direction == HeroStateMachine.MoveDirection.NONE:
			exit_requested.emit(StateId.IDLE)
		else:
			exit_requested.emit(StateId.MOVE)
		return
	hero.velocity = direction * roll_speed
