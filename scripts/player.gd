extends CharacterBody3D

const SPEED := 6.0
const JUMP_VELOCITY := 4.5
const LOOK_SENSITIVITY := 0.0025

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_pivot: Node3D
var camera: Camera3D
var look_finger := -1
var move_finger := -1
var last_touch := Vector2.ZERO
var move_origin := Vector2.ZERO
var touch_move := Vector2.ZERO

func _ready() -> void:
    _make_collision()
    camera_pivot = Node3D.new()
    camera_pivot.position = Vector3(0, 0.55, 0)
    add_child(camera_pivot)

    camera = Camera3D.new()
    camera.current = true
    camera.fov = 78.0
    camera_pivot.add_child(camera)

    if not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _make_collision() -> void:
    var shape_node := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.8
    shape_node.shape = capsule
    add_child(shape_node)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _look(event.relative)
    elif event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
            Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
        elif event.button_index == MOUSE_BUTTON_RIGHT:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    elif event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < get_viewport().size.x * 0.42 and move_finger == -1:
                move_finger = event.index
                move_origin = event.position
                touch_move = Vector2.ZERO
            elif event.position.x >= get_viewport().size.x * 0.42 and look_finger == -1:
                look_finger = event.index
                last_touch = event.position
        else:
            if event.index == look_finger:
                look_finger = -1
            if event.index == move_finger:
                move_finger = -1
                touch_move = Vector2.ZERO
    elif event is InputEventScreenDrag:
        if event.index == look_finger:
            var delta: Vector2 = event.position - last_touch
            last_touch = event.position
            _look(delta)
        elif event.index == move_finger:
            var offset: Vector2 = event.position - move_origin
            touch_move = (offset / 90.0).limit_length(1.0)

func _look(delta: Vector2) -> void:
    rotate_y(-delta.x * LOOK_SENSITIVITY)
    camera_pivot.rotate_x(-delta.y * LOOK_SENSITIVITY)
    camera_pivot.rotation.x = clamp(camera_pivot.rotation.x, deg_to_rad(-85), deg_to_rad(85))

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= gravity * delta

    if Input.is_action_just_pressed("jump") and is_on_floor():
        velocity.y = JUMP_VELOCITY

    var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    if touch_move.length() > input_dir.length():
        input_dir = touch_move
    var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

    if direction:
        velocity.x = direction.x * SPEED
        velocity.z = direction.z * SPEED
    else:
        velocity.x = move_toward(velocity.x, 0.0, SPEED)
        velocity.z = move_toward(velocity.z, 0.0, SPEED)

    move_and_slide()
