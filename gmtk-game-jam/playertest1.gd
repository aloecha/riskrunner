extends CharacterBody3D

# Movement parameters
@export_category("Movement Settings")
@export var walk_speed := 5.0
@export var run_speed := 8.0
@export var acceleration := 10.0
@export var air_acceleration := 2.0
@export var jump_force := 8.0
@export var gravity := 20.0

# Parkour abilities
@export_category("Parkour Abilities")
@export var dash_speed := 15.0
@export var dash_duration := 0.3
@export var dash_cooldown := 1.5  # Cooldown time in seconds
@export var wall_run_gravity := 8.0
@export var wall_jump_force := 10.0
@export var vault_height := 1.5

# Dash Behavior Settings
@export_category("Dash Behavior")
@export var dash_type: String = "directional"  # "directional", "movement", "hybrid"
@export var dash_verticality := 0.3  # 0.0 = completely horizontal, 1.0 = full vertical control
@export var dash_input_influence := 0.5  # How much movement input affects direction

# Risk system
@export_category("Risk System")
@export var max_risk_meter := 100.0
@export var risk_decay_rate := 10.0
@export var risk_near_hazard := 5.0
@export var risk_precise_landing := 15.0
@export var risk_difficult_move := 20.0

# Nodes
@onready var camera = $Camera3D

# Dash cooldown variables
var dash_cooldown_timer := 0.0
var is_dash_on_cooldown := false
var dash_ready := true

# Internal variables
var current_speed := 0.0
var is_running := false
var is_wall_running := false
var wall_run_normal := Vector3.ZERO
var is_dashing := false
var dash_direction := Vector3.ZERO
var dash_time := 0.0

var risk_meter := 0.0
var has_biscuit_boost := false
var biscuit_boost_time := 0.0
var biscuit_boost_duration := 5.0

# Input state
var move_input := Vector2.ZERO
var jump_input := false
var dash_input := false
var last_grounded_position := Vector3.ZERO

# Testing variables
var test_wall_run_available := false
var test_near_hazard := false
var test_small_platform := false

func _ready():
	current_speed = walk_speed
	add_to_group("player")
	
func _input(event):
	# Mouse look
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * 0.002)
		camera.rotate_x(-event.relative.y * 0.002)
		camera.rotation.x = clamp(camera.rotation.x, -PI/2, PI/2)
	
	# Toggle run
	if event.is_action_pressed("sprint"):
		is_running = true
		current_speed = run_speed
	if event.is_action_released("sprint"):
		is_running = false
		current_speed = walk_speed

func _process(delta):
	# Handle dash cooldown
	handle_dash_cooldown(delta)
	
	# Handle biscuit boost timer
	if has_biscuit_boost:
		biscuit_boost_time -= delta
		if biscuit_boost_time <= 0:
			has_biscuit_boost = false

func _physics_process(delta):
	# Get input
	get_input()
	
	# Handle gravity
	if not is_wall_running:
		velocity.y -= gravity * delta
	
	# Handle movement
	handle_movement(delta)
	
	# Handle jumping
	handle_jumping()
	
	# Handle dashing (with cooldown check)
	handle_dashing(delta)
	
	# Handle wall running (simulated)
	handle_wall_run(delta)
	
	# Handle vaulting (simulated)
	try_vault()
	
	# Apply movement
	move_and_slide()
	
	# Check for risk opportunities (simulated)
	check_risk_opportunities()
	
	# Update last grounded position
	if is_on_floor():
		last_grounded_position = global_position

func handle_dash_cooldown(delta):
	if is_dash_on_cooldown:
		dash_cooldown_timer -= delta
		if dash_cooldown_timer <= 0:
			is_dash_on_cooldown = false
			dash_ready = true

func get_input():
	move_input = Vector2.ZERO
	move_input.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	move_input.y = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	
	jump_input = Input.is_action_just_pressed("jump")
	dash_input = Input.is_action_just_pressed("dash")

func handle_movement(delta):
	# Calculate movement direction relative to camera
	var direction = Vector3.ZERO
	var cam_basis = camera.get_global_transform().basis
	direction = cam_basis.z * move_input.y + cam_basis.x * move_input.x
	direction.y = 0
	direction = direction.normalized()
	
	# Apply movement
	var target_velocity = direction * current_speed
	if has_biscuit_boost:
		target_velocity *= 1.5  # Speed boost during biscuit mode
	
	if is_on_floor():
		velocity.x = lerp(velocity.x, target_velocity.x, acceleration * delta)
		velocity.z = lerp(velocity.z, target_velocity.z, acceleration * delta)
	else:
		velocity.x = lerp(velocity.x, target_velocity.x, air_acceleration * delta)
		velocity.z = lerp(velocity.z, target_velocity.z, air_acceleration * delta)

func handle_jumping():
	if jump_input and is_on_floor():
		velocity.y = jump_force
	
	# Simulated wall jump
	elif jump_input and is_wall_running:
		velocity.y = wall_jump_force
		var wall_jump_dir = wall_run_normal * walk_speed
		velocity.x = wall_jump_dir.x
		velocity.z = wall_jump_dir.z
		is_wall_running = false
		# Add risk for successful wall jump
		add_risk(risk_difficult_move)

func handle_dashing(delta):
	# Only allow dash if not already dashing and cooldown is ready
	if dash_input and not is_dashing and dash_ready:
		# Start dash
		is_dashing = true
		dash_ready = false
		dash_time = 0
		
		var dash_dir = Vector3.ZERO
		
		match dash_type:
			"directional":
				# Dash where camera is looking
				var cam_basis = camera.get_global_transform().basis
				dash_dir = -cam_basis.z
				# Apply verticality control
				if Input.is_action_pressed("jump"):
					dash_dir.y += dash_verticality
				elif Input.is_action_pressed("move_back"):
					dash_dir.y -= dash_verticality
			
			"movement":
				# Dash in movement direction
				if move_input.length_squared() > 0.1:
					var cam_basis = camera.get_global_transform().basis
					dash_dir = cam_basis.z * move_input.y + cam_basis.x * move_input.x
				else:
					dash_dir = -transform.basis.z
			
			"hybrid":
				# Combine camera direction with input
				var cam_basis = camera.get_global_transform().basis
				var camera_forward = -cam_basis.z
				
				if move_input.length_squared() > 0.1:
					var input_dir = Vector3(move_input.x, 0, move_input.y)
					input_dir = cam_basis * input_dir
					dash_dir = camera_forward.lerp(input_dir, dash_input_influence)
				else:
					dash_dir = camera_forward
		
		dash_dir.y *= dash_verticality
		dash_dir = dash_dir.normalized()
		
		dash_direction = dash_dir
		velocity = dash_dir * dash_speed
		add_risk(risk_difficult_move)
	
	if is_dashing:
		dash_time += delta
		if dash_time >= dash_duration:
			is_dashing = false
			# Start cooldown timer
			is_dash_on_cooldown = true
			dash_cooldown_timer = dash_cooldown
			# Maintain some velocity after dash
			velocity = dash_direction * walk_speed * 0.8

func handle_wall_run(delta):
	# Simulated wall run
	if test_wall_run_available and not is_on_floor() and velocity.y < 0:
		is_wall_running = true
		velocity.y = -wall_run_gravity
		# Add risk for wall running
		add_risk(risk_near_hazard * delta)
	else:
		is_wall_running = false

func try_vault():
	# Simulated vault
	if is_on_floor() and move_input.length_squared() > 0.1 and Input.is_action_pressed("jump"):
		# Add risk for successful vault
		add_risk(risk_difficult_move)

func check_risk_opportunities():
	# Simulated hazard proximity
	if test_near_hazard:
		add_risk(risk_near_hazard * get_physics_process_delta_time())
	
	# Simulated precise landings
	if is_on_floor() and not is_wall_running and test_small_platform:
		add_risk(risk_precise_landing)
		test_small_platform = false

func add_risk(amount):
	risk_meter += amount
	risk_meter = min(risk_meter, max_risk_meter)
	
	# Check for biscuit boost
	if risk_meter >= max_risk_meter and not has_biscuit_boost:
		activate_biscuit_boost()

func activate_biscuit_boost():
	has_biscuit_boost = true
	biscuit_boost_time = biscuit_boost_duration
	risk_meter = 0
