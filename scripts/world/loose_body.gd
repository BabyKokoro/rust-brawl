class_name LooseBody
extends RigidBody3D
## A light prop that can be knocked over. It sleeps until something touches it.


func _init(info: Dictionary, at: Transform3D) -> void:
	var rules: Dictionary = info["loose"]
	var box: Array = info["box"][0]
	set_meta(&"surface", info["surface"])
	transform = at
	mass = rules["mass"]
	collision_layer = 4
	collision_mask = 7
	linear_damp = 0.25
	angular_damp = 0.9
	var material := PhysicsMaterial.new()
	material.friction = 0.7
	material.bounce = rules["bounce"]
	physics_material_override = material
	var node := CollisionShape3D.new()
	if rules["round"]:
		var cylinder := CylinderShape3D.new()
		cylinder.radius = box[3] * 0.5
		cylinder.height = box[4]
		node.shape = cylinder
	else:
		var cube := BoxShape3D.new()
		cube.size = Vector3(box[3], box[4], box[5])
		node.shape = cube
	node.position = Vector3(box[0], box[1], box[2])
	add_child(node)
	sleeping = true
