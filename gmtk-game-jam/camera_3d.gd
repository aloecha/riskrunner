extends Camera3D

# First-person camera controller for Godot 4
@export_category("First-Person Camera")
@export var mouse_sensitivity := 0.002
@export var vertical_clamp := PI/2 - 0.1

# Head bobbing variables
@export var bob_frequency := 2.0
@export var bob_amplitude := 0.08
var bob_time := 0.0

# FOV effects
@export var base_fov := 75.0
@export var fov_change := 5.0
@export var fov_transition_speed := 4.0

var player: CharacterBody3D

func _ready():
	player = get_parent()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	fov = base_fov
	# No need to manually create tween in Godot 4

func _input(event):
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		# Horizontal rotation (parent node)
		player.rotate_y(-event.relative.x * mouse_sensitivity)
		
		# Vertical rotation (camera only)
		rotate_x(-event.relative.y * mouse_sensitivity)
		rotation.x = clamp(rotation.x, -vertical_clamp, vertical_clamp)

func _process(delta):
	# Head bobbing effect when moving
	if player.is_on_floor() and player.velocity.length() > 1.0:
		bob_time += delta * player.velocity.length() * float(player.is_on_floor())
		var bob_offset = sin(bob_time * bob_frequency) * bob_amplitude
		position.y = bob_offset
	else:
		# Smoothly return to normal position
		position.y = lerp(position.y, 0.0, 10.0 * delta)
	
	# FOV effects based on speed - USING GODOT 4 TWEEN
	handle_fov_effects()

func handle_fov_effects():
	var target_fov = base_fov
	if player.is_dashing:
		target_fov += fov_change * 2
	elif player.is_running:
		target_fov += fov_change
	
	# Only create tween if FOV actually needs to change
	if abs(fov - target_fov) > 0.1:
		var tween = create_tween()
		tween.tween_property(self, "fov", target_fov, 0.3)\
			 .set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)

# Example of other tween effects for your game
func add_camera_shake(intensity: float, duration: float):
	var tween = create_tween()
	var original_rotation = rotation
	var shake_rotation = original_rotation + Vector3(
		randf_range(-intensity, intensity),
		randf_range(-intensity, intensity),
		randf_range(-intensity, intensity)
	)
	
	tween.tween_property(self, "rotation", shake_rotation, duration * 0.1)\
		 .set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "rotation", original_rotation, duration * 0.9)\
		 .set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)

func pulse_risk_meter(ui_node: Control):
	var tween = create_tween()
	tween.set_parallel(true)  # Animate multiple properties at once
	tween.tween_property(ui_node, "scale", Vector2(1.2, 1.2), 0.2)\
		 .set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(ui_node, "modulate", Color(1, 0.5, 0.5), 0.2)\
		 .set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	
	# Return to normal
	tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(ui_node, "scale", Vector2(1.0, 1.0), 0.2)\
		 .set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(ui_node, "modulate", Color(1, 1, 1), 0.2)\
		 .set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
