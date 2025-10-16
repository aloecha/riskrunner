extends Area3D

func _ready():
	# Connect the signal to detect when bodies enter
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body):
	# Check if the entering body is the player
	if body.is_in_group("player"):
		print("Player entered the hazard zone!")
		
		# You can also get the player reference
		var player = body
		print("Player position: ", player.global_position)

func _on_body_exited(body):
	if body.is_in_group("player"):
		print("Player left the hazard zone!")
