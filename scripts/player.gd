extends CharacterBody3D

signal ammo_changed(current: int, reserve: int)
signal shot_fired(hit: bool)

const SPEED := 6.0
const JUMP_VELOCITY := 4.5
const LOOK_SENSITIVITY := 0.0025
const MAGAZINE_SIZE := 30
const MAX_RESERVE := 120
const FIRE_INTERVAL := 0.12
const RELOAD_TIME := 1.35
const DAMAGE := 34.0
const RANGE := 120.0

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_pivot: Node3D
var camera: Camera3D
var look_finger := -1
var move_finger := -1
var last_touch := Vector2.ZERO
var move_origin := Vector2.ZERO
var touch_move := Vector2.ZERO
var ammo := MAGAZINE_SIZE
var reserve_ammo := MAX_RESERVE
var fire_cooldown := 0.0
var reloading := false
var reload_left := 0.0
var recoil_recovery := 0.0
var weapon_model: Node3D
var weapon_base_position := Vector3(0.28, -0.25, -0.52)
var muzzle_light: OmniLight3D
var muzzle_timer := 0.0

func _ready() -> void:
    _make_collision()
    camera_pivot = Node3D.new()
    camera_pivot.position = Vector3(0, 0.55, 0)
    add_child(camera_pivot)
    camera = Camera3D.new()
    camera.current = true
    camera.fov = 78.0
    camera_pivot.add_child(camera)
    _build_weapon_viewmodel()
    ammo_changed.emit(ammo, reserve_ammo)
    if not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _make_collision() -> void:
    var shape_node := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.8
    shape_node.shape = capsule
    add_child(shape_node)

func _build_weapon_viewmodel() -> void:
    weapon_model = Node3D.new()
    weapon_model.position = weapon_base_position
    camera.add_child(weapon_model)
    var weapon := weapon_model
    var body_mesh := MeshInstance3D.new()
    var body := BoxMesh.new()
    body.size = Vector3(0.16, 0.17, 0.58)
    body_mesh.mesh = body
    body_mesh.position = Vector3(0, 0, -0.12)
    body_mesh.material_override = _mat(Color(0.075, 0.095, 0.105))
    weapon.add_child(body_mesh)
    var top_mesh := MeshInstance3D.new()
    var top := BoxMesh.new()
    top.size = Vector3(0.09, 0.055, 0.38)
    top_mesh.mesh = top
    top_mesh.position = Vector3(0, 0.105, -0.12)
    top_mesh.material_override = _mat(Color(0.18, 0.23, 0.22))
    weapon.add_child(top_mesh)
    var barrel_mesh := MeshInstance3D.new()
    var barrel := CylinderMesh.new()
    barrel.top_radius = 0.035
    barrel.bottom_radius = 0.035
    barrel.height = 0.32
    barrel_mesh.mesh = barrel
    barrel_mesh.rotation.x = PI / 2.0
    barrel_mesh.position = Vector3(0, 0.015, -0.48)
    barrel_mesh.material_override = _mat(Color(0.035, 0.04, 0.045))
    weapon.add_child(barrel_mesh)
    var grip_mesh := MeshInstance3D.new()
    var grip := BoxMesh.new()
    grip.size = Vector3(0.105, 0.22, 0.14)
    grip_mesh.mesh = grip
    grip_mesh.position = Vector3(0, -0.17, 0.02)
    grip_mesh.rotation.x = deg_to_rad(-12)
    grip_mesh.material_override = _mat(Color(0.045, 0.055, 0.06))
    weapon.add_child(grip_mesh)
    var magazine_mesh := MeshInstance3D.new()
    var magazine := BoxMesh.new()
    magazine.size = Vector3(0.105, 0.19, 0.16)
    magazine_mesh.mesh = magazine
    magazine_mesh.position = Vector3(0, -0.17, -0.18)
    magazine_mesh.material_override = _mat(Color(0.10, 0.13, 0.14))
    weapon.add_child(magazine_mesh)
    var sight_mesh := MeshInstance3D.new()
    var sight := BoxMesh.new()
    sight.size = Vector3(0.055, 0.045, 0.09)
    sight_mesh.mesh = sight
    sight_mesh.position = Vector3(0, 0.15, -0.10)
    sight_mesh.material_override = _mat(Color(0.24, 0.30, 0.28))
    weapon.add_child(sight_mesh)
    muzzle_light = OmniLight3D.new()
    muzzle_light.position = Vector3(0, 0.015, -0.68)
    muzzle_light.light_color = Color(1.0, 0.63, 0.22)
    muzzle_light.light_energy = 2.2
    muzzle_light.omni_range = 3.2
    muzzle_light.visible = false
    weapon.add_child(muzzle_light)

func _mat(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = 0.55
    material.roughness = 0.38
    return material

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _look(event.relative)
    elif event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_LEFT:
            if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
                Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
            else:
                shoot()
        elif event.button_index == MOUSE_BUTTON_RIGHT:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    elif event is InputEventKey and event.pressed and event.keycode == KEY_R:
        reload_weapon()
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

func shoot() -> void:
    if reloading or fire_cooldown > 0.0:
        return
    if ammo <= 0:
        reload_weapon()
        return
    ammo -= 1
    fire_cooldown = FIRE_INTERVAL
    muzzle_timer = 0.055
    muzzle_light.visible = true
    camera_pivot.rotate_x(-0.012)
    recoil_recovery = 0.012
    var origin := camera.global_position
    var end := origin + (-camera.global_transform.basis.z * RANGE)
    var query := PhysicsRayQueryParameters3D.create(origin, end)
    query.exclude = [self]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    var did_hit := false
    if not hit.is_empty():
        var collider: Object = hit.get("collider")
        if collider is Node and collider.is_in_group("training_targets"):
            collider.apply_damage(DAMAGE)
            did_hit = true
    ammo_changed.emit(ammo, reserve_ammo)
    shot_fired.emit(did_hit)

func jump() -> void:
    if is_on_floor():
        velocity.y = JUMP_VELOCITY

func reload_weapon() -> void:
    if reloading or ammo >= MAGAZINE_SIZE or reserve_ammo <= 0:
        return
    reloading = true
    reload_left = RELOAD_TIME

func _physics_process(delta: float) -> void:
    if muzzle_timer > 0.0:
        muzzle_timer -= delta
        if muzzle_timer <= 0.0:
            muzzle_light.visible = false
    var weapon_target := weapon_base_position + (Vector3(0, -0.10, 0.035) if reloading else Vector3.ZERO)
    weapon_model.position = weapon_model.position.lerp(weapon_target, minf(1.0, delta * 11.0))
    if recoil_recovery > 0.0:
        var recover := minf(recoil_recovery, delta * 0.045)
        camera_pivot.rotate_x(recover)
        recoil_recovery -= recover
    fire_cooldown = maxf(0.0, fire_cooldown - delta)
    if reloading:
        reload_left -= delta
        if reload_left <= 0.0:
            var needed := MAGAZINE_SIZE - ammo
            var loaded := mini(needed, reserve_ammo)
            ammo += loaded
            reserve_ammo -= loaded
            reloading = false
            ammo_changed.emit(ammo, reserve_ammo)
    if not is_on_floor():
        velocity.y -= gravity * delta
    if Input.is_action_just_pressed("jump"):
        jump()
    var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    if touch_move.length() > input_dir.length():
        input_dir = touch_move
    var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
    var move_speed := 8.4 if Input.is_key_pressed(KEY_SHIFT) else SPEED
    if direction:
        velocity.x = direction.x * move_speed
        velocity.z = direction.z * move_speed
    else:
        velocity.x = move_toward(velocity.x, 0.0, SPEED)
        velocity.z = move_toward(velocity.z, 0.0, SPEED)
    move_and_slide()
