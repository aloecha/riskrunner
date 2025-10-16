extends CharacterBody3D

@export var cam_sensetivity = 0.2 

@export var walk_speed = 5.5
@export var sprint_speed = 11.0
var current_speed = walk_speed




func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
func _unhandled_input(event):
	if event is InputEventMouseMotion:
		rotation_degrees.y -= event.relative.x * cam_sensetivity
		$Camera3D.rotation_degrees.x -= event.relative.y * cam_sensetivity
		$Camera3D.rotation_degrees.x = clamp(
			$Camera3D.rotation_degrees.x, -60.0, 60.0
		)
	elif event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _physics_process(delta):

	var input_direction_2D = Input.get_vector(
		"move_left", "move_right" , "move_forward", "move_back"
	)
	var input_direction_3D = Vector3(
		input_direction_2D.x, 0.0, input_direction_2D.y
	)
	
	var direction = transform.basis * input_direction_3D

	velocity.x = direction.x * current_speed
	velocity.z = direction.z * current_speed
	
	velocity.y -= 20.0 * delta
	if Input.is_action_just_pressed("Jump") and is_on_floor():
		velocity.y = 10.0
	elif Input.is_action_just_released("Jump") and velocity.y > 0.0:
		velocity.y = 0.0
		
	if Input.is_action_pressed("Sprint"):
		current_speed = sprint_speed
	else:
		current_speed = walk_speed
	
	move_and_slide()
	
