extends CharacterBody3D

var velocidad:int = 100
var direccion:Vector3

var sens:float = 0.008


	
func _physics_process(delta):
	caminar(delta)
	move_and_slide()
	
func _input(event):
	rotarcamara(event)


func caminar(delta):
	direccion = transform.basis * Vector3(Input.get_axis("izquierda","derecha"),0,Input.get_axis("adelante","atras")).normalized()
	velocity.x = velocidad * direccion.x * delta
	velocity.z = velocidad * direccion.z * delta

func rotarcamara(event):
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		rotate_y(-event.relative.x * sens)
		rotate_x(-event.relative.y * sens)
		rotation.x = clamp(rotation.x,deg_to_rad(-90),deg_to_rad(90))
