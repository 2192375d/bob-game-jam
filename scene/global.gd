extends Node2D
var elexir = 10

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func hoover(objet):
		var tween = create_tween()
		tween.set_trans(Tween.TRANS_BACK)
		tween.tween_property(objet , "scale" ,Vector2(1.3, 1.3) , 0.1)
		
func revers_hoover(objet):
		var tween = create_tween()
		tween.set_trans(Tween.TRANS_BACK)
		tween.tween_property(objet , "scale" ,Vector2(1, 1) , 0.1)

func click(objet):
	var tween = create_tween()
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(objet , "scale" ,Vector2(0.8, 0.8) , 0.2 )
	tween.tween_property(objet , "scale" ,Vector2(1.3, 1.3) , 0.2 )

func buy(price):
	if elexir >= price:
		elexir -= price
		return true
	else:
		return false

func hit(life , damage):
	life -= damage
