extends CanvasLayer


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	$ProgressBar.max_value = 10
	$ProgressBar.value = Global.elexir


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func animation(object):
	if object.scale <= Vector2(1 , 1):
		var tween = create_tween()
		tween.set_trans(Tween.TRANS_BACK)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(object, "scale", Vector2(1.5, 1.5), 0.1)
		Global.get_node("selection").play()

func reverse_animation(object):
	if object.scale >= Vector2(1 , 1):
		var tween = create_tween()
		tween.set_trans(Tween.TRANS_BACK)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(object, "scale", Vector2(1, 1), 0.1)
