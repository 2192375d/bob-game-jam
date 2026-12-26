extends Node2D

var grid_size = Vector2(64 , 64)
var arena_size = Vector2(749, 311)
@export var thunder_scene: PackedScene
@export var saw_scene: PackedScene
@export var ghost_scene: PackedScene
@export var arena_boundary: CollisionShape2D
@export var hero: Hero
@onready var traps = [thunder_scene , saw_scene , ghost_scene]
@onready var selected_traps = traps[0]
var selected_price: int = 0
var score = 1

func on_hero_dead():
	hero = $hero_spawner.spawn()
	hero.threat_reader.arena_boundary = arena_boundary
	hero.dead.connect(on_hero_dead)
	$dead.play()
	score += 1
	$score.text = "HERO N°"  + str(score)

func _ready() -> void:
	$score.text = "HERO N°"  + str(score)
	hero = $hero_spawner.spawn()
	$end_timer.start()
	$Label.text = str(int($end_timer.time_left))
	hero.dead.connect(on_hero_dead)
	hero.threat_reader.arena_boundary = arena_boundary
	update_preview()
	$spells_ui.animation($spells_ui/BoxContainer/first)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	$Label.text = str(int($end_timer.time_left))
	$spell.global_position = get_global_mouse_position()
	if can_buy(selected_price):
		$spell.modulate = Color(0, 1, 0, 1)
	else :
		$spell.modulate = Color(1.0, 0.0, 0.0, 0.502)
func get_grid_position(pos):
	return (pos / grid_size).floor() * grid_size

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("first_slot") and selected_traps != traps[0]:
		selected_traps = traps[0]
		update_preview()
		for spells in $spells_ui/BoxContainer.get_children():
			$spells_ui.reverse_animation(spells)
		$spells_ui.animation($spells_ui/BoxContainer/first)
	elif event.is_action_pressed("second_slot") and selected_traps != traps[1]:
		selected_traps = traps[1]
		update_preview()
		for spells in $spells_ui/BoxContainer.get_children():
			$spells_ui.reverse_animation(spells)
		$spells_ui.animation($spells_ui/BoxContainer/second)
	elif event.is_action_pressed("third_slot") and selected_traps != traps[2]:
		selected_traps = traps[2]
		update_preview()
		for spells in $spells_ui/BoxContainer.get_children():
			$spells_ui.reverse_animation(spells)
		$spells_ui.animation($spells_ui/BoxContainer/third)
	if event is InputEventMouseButton:
		var verifie = selected_traps.instantiate()
		if event.pressed and event.button_index ==  MOUSE_BUTTON_LEFT and buy(verifie.price):
			spawn_trap()
		verifie.queue_free()
func spawn_trap():
	var pos = get_global_mouse_position()
	var trap = selected_traps.instantiate()
	add_child(trap)
	trap.global_position = pos

func _on_elexir_timer_timeout() -> void:
	if Global.elexir < 10:
		Global.elexir += 1
		$spells_ui/Label.text = str(Global.elexir)
		$spells_ui/ProgressBar.value = Global.elexir
func buy(price):
	if Global.elexir >= price:
		Global.elexir -= price
		$spells_ui/Label.text = str(Global.elexir)
		$spells_ui/ProgressBar.value = Global.elexir
		return true
	else:
		return false

func can_buy(price):
	if Global.elexir >= price:
		return true
	else:
		return false
func _on_hero_hit() -> void:
	var cam = $Camera2D.position
	var tween = create_tween()
	tween.tween_property($Camera2D, "position", cam + Vector2(8, -5), 0.04)
	tween.tween_property($Camera2D, "position", cam + Vector2(-7, 4), 0.04)
	tween.tween_property($Camera2D, "position", cam + Vector2(4, 2), 0.04)
	tween.tween_property($Camera2D, "position", cam, 0.04)

func update_preview():
	var trap = selected_traps.instantiate()
	var sprite = trap.get_node("texture") as Sprite2D
	print(sprite.texture)

	$spell.texture = sprite.texture
	$spell.scale = sprite.scale
	$spell.rotation = sprite.rotation
	selected_price = trap.price

	trap.free()


func _on_end_timer_timeout() -> void:
	$game_over.play()
	await get_tree().create_timer(0.5).timeout
	get_tree().change_scene_to_file("res://scene/game_over.tscn")
