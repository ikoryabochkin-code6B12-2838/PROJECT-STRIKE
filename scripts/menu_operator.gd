extends SubViewportContainer
class_name MenuOperatorPreview

var viewport: SubViewport
var rig: Node3D
var operator: Node3D
var dragging := false
var last_pointer := Vector2.ZERO
var idle_time := 0.0

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_PASS
    stretch = true
    viewport = SubViewport.new()
    viewport.size = Vector2i(640, 720)
    viewport.transparent_bg = true
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    add_child(viewport)
    rig = Node3D.new()
    viewport.add_child(rig)
    var camera := Camera3D.new()
    camera.position = Vector3(0, 1.02, 4.35)
    camera.fov = 32.0
    camera.current = true
    camera.look_at(Vector3(0, 0.96, 0), Vector3.UP)
    rig.add_child(camera)
    var key_light := DirectionalLight3D.new()
    key_light.rotation_degrees = Vector3(-28, -24, 0)
    key_light.light_energy = 1.65
    rig.add_child(key_light)
    var fill := OmniLight3D.new()
    fill.position = Vector3(-2.2, 2.4, 2.0)
    fill.light_color = Color(0.18, 0.72, 0.78)
    fill.light_energy = 2.0
    fill.omni_range = 6.0
    rig.add_child(fill)
    var rim := OmniLight3D.new()
    rim.position = Vector3(1.7, 2.3, -1.5)
    rim.light_color = Color(0.95, 0.58, 0.24)
    rim.light_energy = 2.4
    rim.omni_range = 5.0
    rig.add_child(rim)
    var model_scene := load("res://assets/infantry-soldier.glb") as PackedScene
    if model_scene == null:
        push_error("Menu operator model is missing: res://assets/infantry-soldier.glb")
        return
    operator = model_scene.instantiate() as Node3D
    if operator == null:
        push_error("Imported operator root is not Node3D")
        return
    operator.name = "InfantrySoldier"
    operator.position = Vector3(0, 0.0, 0)
    operator.scale = Vector3.ONE
    rig.add_child(operator)
    _play_idle_animation(operator)
    var floor := MeshInstance3D.new()
    var disc := CylinderMesh.new()
    disc.top_radius = 0.95
    disc.bottom_radius = 1.05
    disc.height = 0.07
    floor.mesh = disc
    floor.position.y = 0.035
    floor.material_override = _mat(Color(0.025, 0.075, 0.085), 0.35, 0.5)
    rig.add_child(floor)

func _play_idle_animation(root: Node) -> void:
    var player := _find_animation_player(root)
    if player == null:
        return
    for animation_name in player.get_animation_list():
        if String(animation_name).to_lower().contains("idle"):
            player.play(animation_name)
            return

func _find_animation_player(node: Node) -> AnimationPlayer:
    if node is AnimationPlayer:
        return node as AnimationPlayer
    for child in node.get_children():
        var found := _find_animation_player(child)
        if found != null:
            return found
    return null

func _mat(color: Color, roughness: float = 0.7, metallic: float = 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    m.metallic = metallic
    return m

func _part(parent: Node3D, mesh: Mesh, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.position = pos
    node.rotation_degrees = rot
    node.material_override = material
    parent.add_child(node)
    return node

func _box(parent: Node3D, pos: Vector3, size: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> void:
    var mesh := BoxMesh.new()
    mesh.size = size
    _part(parent, mesh, pos, material, rot)

func _capsule(parent: Node3D, pos: Vector3, radius: float, height: float, material: Material) -> void:
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    _part(parent, mesh, pos, material)

func _build_operator() -> void:
    var uniform := _mat(Color(0.105, 0.145, 0.135), 0.92)
    var dark := _mat(Color(0.035, 0.052, 0.055), 0.78)
    var armor := _mat(Color(0.16, 0.205, 0.19), 0.68)
    var trim := _mat(Color(0.055, 0.085, 0.08), 0.42, 0.35)
    var lens := _mat(Color(0.035, 0.23, 0.25), 0.16, 0.72)
    lens.emission_enabled = true
    lens.emission = Color(0.015, 0.09, 0.10)
    var skin := _mat(Color(0.57, 0.39, 0.29), 0.9)
    var boots := _mat(Color(0.025, 0.032, 0.03), 0.88)

    # Boots, trousers and articulated knee pads.
    _box(operator, Vector3(-0.17, 0.12, 0.015), Vector3(0.24, 0.22, 0.39), boots)
    _box(operator, Vector3(0.17, 0.12, 0.015), Vector3(0.24, 0.22, 0.39), boots)
    _capsule(operator, Vector3(-0.17, 0.56, 0), 0.145, 0.78, uniform)
    _capsule(operator, Vector3(0.17, 0.56, 0), 0.145, 0.78, uniform)
    _box(operator, Vector3(-0.17, 0.39, 0.135), Vector3(0.20, 0.18, 0.075), armor)
    _box(operator, Vector3(0.17, 0.39, 0.135), Vector3(0.20, 0.18, 0.075), armor)
    _box(operator, Vector3(-0.17, 0.78, 0), Vector3(0.28, 0.22, 0.31), uniform)
    _box(operator, Vector3(0.17, 0.78, 0), Vector3(0.28, 0.22, 0.31), uniform)

    # Torso, tactical vest and layered equipment.
    _capsule(operator, Vector3(0, 1.22, 0), 0.34, 0.78, uniform)
    _box(operator, Vector3(0, 1.25, 0.205), Vector3(0.63, 0.62, 0.22), armor)
    _box(operator, Vector3(0, 1.49, 0.325), Vector3(0.55, 0.12, 0.045), trim)
    for x in [-0.20, 0.0, 0.20]:
        _box(operator, Vector3(x, 1.22, 0.335), Vector3(0.15, 0.19, 0.10), dark)
        _box(operator, Vector3(x, 1.02, 0.32), Vector3(0.15, 0.16, 0.10), trim)
    _box(operator, Vector3(-0.37, 1.24, 0.02), Vector3(0.13, 0.52, 0.15), dark, Vector3(0, 0, -8))
    _box(operator, Vector3(0.37, 1.24, 0.02), Vector3(0.13, 0.52, 0.15), dark, Vector3(0, 0, 8))
    _capsule(operator, Vector3(-0.49, 0.96, 0.02), 0.105, 0.42, uniform)
    _capsule(operator, Vector3(0.49, 0.96, 0.02), 0.105, 0.42, uniform)
    _capsule(operator, Vector3(-0.50, 0.72, 0.035), 0.10, 0.18, boots)
    _capsule(operator, Vector3(0.50, 0.72, 0.035), 0.10, 0.18, boots)
    _box(operator, Vector3(0, 0.84, 0.02), Vector3(0.65, 0.12, 0.30), dark)
    _box(operator, Vector3(0, 0.84, 0.19), Vector3(0.16, 0.12, 0.055), trim)

    # Neck, head, helmet and clear tactical goggles.
    _capsule(operator, Vector3(0, 1.68, 0), 0.105, 0.18, skin)
    _capsule(operator, Vector3(0, 1.88, 0.015), 0.19, 0.42, skin)
    _capsule(operator, Vector3(0, 2.045, -0.015), 0.225, 0.25, dark)
    _box(operator, Vector3(0, 1.96, 0.195), Vector3(0.40, 0.12, 0.10), dark)
    _box(operator, Vector3(0, 1.91, 0.198), Vector3(0.43, 0.105, 0.075), lens)
    _box(operator, Vector3(0, 1.91, 0.242), Vector3(0.045, 0.11, 0.025), trim)
    _box(operator, Vector3(-0.245, 1.91, 0.02), Vector3(0.07, 0.22, 0.12), armor)
    _box(operator, Vector3(0.245, 1.91, 0.02), Vector3(0.07, 0.22, 0.12), armor)
    _box(operator, Vector3(0, 2.13, -0.015), Vector3(0.38, 0.08, 0.36), armor)
    _box(operator, Vector3(0, 2.085, 0.16), Vector3(0.29, 0.045, 0.08), trim)
    _box(operator, Vector3(0, 1.77, 0.19), Vector3(0.16, 0.13, 0.07), uniform)

    # Radio, shoulder patches, straps and small surface details.
    _box(operator, Vector3(-0.31, 1.46, 0.10), Vector3(0.13, 0.20, 0.12), dark)
    _box(operator, Vector3(-0.31, 1.57, 0.12), Vector3(0.07, 0.07, 0.04), trim)
    _box(operator, Vector3(0.33, 1.49, 0.12), Vector3(0.16, 0.12, 0.055), trim)
    _box(operator, Vector3(0.33, 1.49, 0.155), Vector3(0.10, 0.065, 0.02), _mat(Color(0.12, 0.34, 0.31)))
    _box(operator, Vector3(0, 1.28, 0.326), Vector3(0.055, 0.48, 0.025), trim)
    for y in [0.98, 1.08, 1.18, 1.38]:
        _box(operator, Vector3(-0.29, y, 0.19), Vector3(0.06, 0.045, 0.035), trim)
        _box(operator, Vector3(0.29, y, 0.19), Vector3(0.06, 0.045, 0.035), trim)

func _gui_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        dragging = event.pressed
        last_pointer = event.position
        accept_event()
    elif event is InputEventScreenDrag and dragging:
        operator.rotation.y += (event.position.x - last_pointer.x) * 0.012
        last_pointer = event.position
        accept_event()
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        dragging = event.pressed
        last_pointer = event.position
        accept_event()
    elif event is InputEventMouseMotion and dragging:
        operator.rotation.y += event.relative.x * 0.009
        accept_event()

func _process(delta: float) -> void:
    idle_time += delta
    if not dragging:
        operator.rotation.y += delta * 0.12
        operator.position.y = sin(idle_time * 1.25) * 0.018
