class_name SkyStrike
extends AimedAbility
## TALON: marks a spot on the ground. A moment later an eagle of light dives on it.
## The whole circle is hit equally hard, and the wind of its wings throws every car around.

signal marked(eagle: DivingEagle)


func _begin() -> void:
	var eagle := DivingEagle.new(car, rules)
	car.get_parent().add_child(eagle)
	eagle.global_position = chosen_spot()
	marked.emit(eagle)
