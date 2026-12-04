extends CharacterBody3D

signal battery_changed(current: int, reserve: int)
signal pulse_sent(hit: bool)

const SPEED := 6.0
const SPRINT_SPEED := 8.4
const JUMP_VELOCITY := 4.5
const LOOK_SENSITIVITY := 0.0025
const CELL_CAPACITY := 30
const MAX_SPARE_CELLS := 120
var pulse_interval := 0.18
const RECHARGE_TIME := 1.0
var scan_range := 120.0

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_pivot: Node3D
var camera: Camera3D
var camera_base_height := 0.55
var bob_time := 0.0
var scanner: Node3D
var scanner_base_position := Vector3(0.28, -0.25, -0.52)
var pulse_light: OmniLight3D
var pulse_timer := 0.0
var look_finger := -1
var move_finger := -1
var last_touch := Vector2.ZERO
var move_origin := Vector2.ZERO
var touch_move := Vector2.ZERO
var cells := CELL_CAPACITY
var spare_cells := MAX_SPARE_CELLS
var pulse_cooldown := 0.0
var recharging := false
var recharge_left := 0.0

func _ready() -> void:
    _make_collision()
    camera_pivot = Node3D.new()
    camera_pivot.position = Vector3(0, 0.55, 0)
    add_child(camera_pivot)
    camera = Camera3D.new()
    camera.current = true
    camera.fov = 78.0
    camera_pivot.add_child(camera)
    _build_scanner()
    battery_changed.emit(cells, spare_cells)
    if not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _make_collision() -> void:
    var shape_node := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.8
    shape_node.shape = capsule
    add_child(shape_node)

func _glow_material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.emission_enabled = true
    material.emission = color * 0.8
    material.metallic = 0.35
    material.roughness = 0.3
    return material

func _build_scanner() -> void:
    scanner = Node3D.new()
    scanner.position = scanner_base_position
    camera.add_child(scanner)

    var housing := MeshInstance3D.new()
    var housing_mesh := BoxMesh.new()
    housing_mesh.size = Vector3(0.19, 0.15, 0.34)
    housing.mesh = housing_mesh
    housing.position = Vector3(0, -0.015, -0.13)
    housing.material_override = _glow_material(Color(0.075, 0.12, 0.14))
    scanner.add_child(housing)

    var sensor := MeshInstance3D.new()
    var sensor_mesh := SphereMesh.new()
    sensor_mesh.radius = 0.075
    sensor_mesh.height = 0.15
    sensor.mesh = sensor_mesh
    sensor.position = Vector3(0, 0.015, -0.34)
    sensor.material_override = _glow_material(Color(0.16, 0.92, 0.82))
    scanner.add_child(sensor)

    var ring_node := MeshInstance3D.new()
    var ring_mesh := TorusMesh.new()
    ring_mesh.inner_radius = 0.09
    ring_mesh.outer_radius = 0.12
    ring_node.mesh = ring_mesh
    ring_node.rotation.x = PI / 2.0
    ring_node.position = Vector3(0, 0.015, -0.34)
    ring_node.material_override = _glow_material(Color(0.12, 0.68, 0.95))
    scanner.add_child(ring_node)

    var side_panel := MeshInstance3D.new()
    var side_mesh := BoxMesh.new()
    side_mesh.size = Vector3(0.035, 0.09, 0.22)
    side_panel.mesh = side_mesh
    side_panel.position = Vector3(0.105, -0.01, -0.12)
    side_panel.material_override = _glow_material(Color(0.12, 0.34, 0.38))
    scanner.add_child(side_panel)

    pulse_light = OmniLight3D.new()
    pulse_light.position = Vector3(0, 0.015, -0.42)
    pulse_light.light_color = Color(0.18, 0.9, 1.0)
    pulse_light.light_energy = 1.8
    pulse_light.omni_range = 3.5
    pulse_light.visible = false
    scanner.add_child(pulse_light)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _look(event.relative)
    elif event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_LEFT:
            if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
                Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
            else:
                scan_pulse()
        elif event.button_index == MOUSE_BUTTON_RIGHT:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    elif event is InputEventKey and event.pressed and event.keycode == KEY_R:
        recharge_scanner()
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

func scan_pulse() -> void:
    if recharging or pulse_cooldown > 0.0:
        return
    if cells <= 0:
        recharge_scanner()
        return
    cells -= 1
    pulse_cooldown = pulse_interval
    pulse_timer = 0.09
    pulse_light.visible = true
    var origin := camera.global_position
    var end := origin + (-camera.global_transform.basis.z * scan_range)
    var query := PhysicsRayQueryParameters3D.create(origin, end)
    query.exclude = [self]
    var result := get_world_3d().direct_space_state.intersect_ray(query)
    var did_tag := false
    if not result.is_empty():
        var collider: Object = result.get("collider")
        if collider is Node and collider.is_in_group("scan_targets"):
            collider.register_scan()
            did_tag = true
    battery_changed.emit(cells, spare_cells)
    pulse_sent.emit(did_tag)

func configure_training_mode(mode_name: String) -> void:
    match mode_name:
        "REACTION":
            pulse_interval = 0.28
            scan_range = 90.0
        "SPRAY":
            pulse_interval = 0.10
            scan_range = 120.0
        "PREFIRE":
            pulse_interval = 0.20
            scan_range = 150.0
        _:
            pulse_interval = 0.18
            scan_range = 120.0

func recharge_scanner() -> void:
    if recharging or cells >= CELL_CAPACITY or spare_cells <= 0:
        return
    recharging = true
    recharge_left = RECHARGE_TIME

func jump() -> void:
    if is_on_floor():
        velocity.y = JUMP_VELOCITY

func _physics_process(delta: float) -> void:
    if pulse_timer > 0.0:
        pulse_timer -= delta
        if pulse_timer <= 0.0:
            pulse_light.visible = false
    var scanner_target := scanner_base_position + (Vector3(0, -0.08, 0.025) if recharging else Vector3.ZERO)
    scanner.position = scanner.position.lerp(scanner_target, minf(1.0, delta * 10.0))
    pulse_cooldown = maxf(0.0, pulse_cooldown - delta)
    if recharging:
        recharge_left -= delta
        if recharge_left <= 0.0:
            var needed := CELL_CAPACITY - cells
            var loaded := mini(needed, spare_cells)
            cells += loaded
            spare_cells -= loaded
            recharging = false
            battery_changed.emit(cells, spare_cells)
    if not is_on_floor():
        velocity.y -= gravity * delta
    if Input.is_action_just_pressed("jump"):
        jump()
    var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    if touch_move.length() > input_dir.length():
        input_dir = touch_move
    var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
    var move_speed := SPRINT_SPEED if Input.is_key_pressed(KEY_SHIFT) else SPEED
    if direction:
        velocity.x = direction.x * move_speed
        velocity.z = direction.z * move_speed
    else:
        velocity.x = move_toward(velocity.x, 0.0, SPEED)
        velocity.z = move_toward(velocity.z, 0.0, SPEED)
    move_and_slide()
    var horizontal_speed := Vector2(velocity.x, velocity.z).length()
    if horizontal_speed > 0.2 and is_on_floor():
        bob_time += delta * (13.0 if horizontal_speed > SPEED else 9.0)
    var bob_offset := sin(bob_time) * 0.018 if horizontal_speed > 0.2 and is_on_floor() else 0.0
    camera_pivot.position.y = lerpf(camera_pivot.position.y, camera_base_height + bob_offset, minf(1.0, delta * 9.0))
