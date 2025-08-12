extends CharacterBody3D

# Movement speeds
@export var walk_speed: float = 7.0
@export var crouch_speed: float = 3.5
@export var jump_force: float = 15.0
@export var pounce_force: float = 18.0
@export var pounce_upward_force: float = 8.0
@export var fall_acceleration: float = 75.0

# Pounce settings
@export var pounce_cooldown: float = 1.5  # seconds before pounce can be used again
var last_pounce_time: float = -10.0

var target_velocity: Vector3 = Vector3.ZERO
var is_crouching: bool = false
var is_pouncing: bool = false

# Nodes
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var prey_detector: Area3D = $PreyDetector  # an Area3D node in front of the cat


func _physics_process(delta: float) -> void:
	var direction = Vector3.ZERO

	# --- Movement input ---
	if Input.is_action_pressed("move_right"):
		direction.x += 1
	if Input.is_action_pressed("move_left"):
		direction.x -= 1
	if Input.is_action_pressed("move_back"):
		direction.z += 1
	if Input.is_action_pressed("move_forward"):
		direction.z -= 1

	# --- Crouch state ---
	is_crouching = Input.is_action_pressed("crouch")

	# --- Jump ---
	if Input.is_action_just_pressed("jump") and is_on_floor():
		target_velocity.y = jump_force
		anim_player.play("jump")

	# --- Pounce ---
	if Input.is_action_just_pressed("pounce") and is_on_floor() and is_crouching and can_pounce():
		start_pounce()

	# --- Rotation ---
	if direction != Vector3.ZERO and not is_pouncing:
		direction = direction.normalized()
		$Pivot.basis = Basis.looking_at(direction)

	# --- Apply ground movement when not pouncing ---
	if not is_pouncing:
		var current_speed = crouch_speed if is_crouching else walk_speed
		target_velocity.x = direction.x * current_speed
		target_velocity.z = direction.z * current_speed

	# --- Gravity ---
	if not is_on_floor():
		target_velocity.y -= fall_acceleration * delta
	elif target_velocity.y < 0:
		# landed
		target_velocity.y = 0
		if is_pouncing:
			end_pounce()

	# --- Apply movement ---
	velocity = target_velocity
	move_and_slide()


func can_pounce() -> bool:
	return (Time.get_ticks_msec() - last_pounce_time) / 1000.0 >= pounce_cooldown


func start_pounce() -> void:
	is_pouncing = true
	last_pounce_time = Time.get_ticks_msec()

	var forward = -$Pivot.global_transform.basis.z.normalized()
	target_velocity = forward * pounce_force
	target_velocity.y = pounce_upward_force

	anim_player.play("pounce")


func end_pounce() -> void:
	is_pouncing = false
	check_prey_hit()
	anim_player.play("land")


func check_prey_hit() -> void:
	for body in prey_detector.get_overlapping_bodies():
		if body.is_in_group("prey"):  # make sure prey have this group in the editor
			print("Hit prey: ", body.name)
			# You can call a "caught" function on prey
			if body.has_method("on_caught"):
				body.on_caught()
