extends StaticBody3D

signal activated

var scans_to_activate := 3
var movement_amount := 1.15
var movement_speed := 0.8

var scan_progress := 0
var respawn_time := 0.0
var mesh_node: MeshInstance3D
var ring_node: MeshInstance3D
var start_x := 0.0
var start_y := 0.0
var movement_phase := 0.0
var active := true

func _ready() -> void:
    start_x = position.x
    start_y = position.y
    movement_phase = randf_range(0.0, TAU)
    add_to_group("scan_targets")

    var shape_node := CollisionShape3D.new()
    var sphere_shape := SphereShape3D.new()
    sphere_shape.radius = 0.55
    shape_node.shape = sphere_shape
    shape_node.position.y = 0.85
    add_child(shape_node)

    mesh_node = MeshInstance3D.new()
    var sphere_mesh := SphereMesh.new()
    sphere_mesh.radius = 0.43
    sphere_mesh.height = 0.86
    mesh_node.mesh = sphere_mesh
    mesh_node.position.y = 0.85
    mesh_node.material_override = _target_material(Color(0.18, 0.72, 0.95))
    add_child(mesh_node)

    ring_node = MeshInstance3D.new()
    var ring_mesh := TorusMesh.new()
    ring_mesh.inner_radius = 0.48
    ring_mesh.outer_radius = 0.54
    ring_node.mesh = ring_mesh
    ring_node.position.y = 0.85
    ring_node.rotation.x = PI / 2.0
    ring_node.material_override = _target_material(Color(0.2, 0.95, 0.82))
    add_child(ring_node)

func _target_material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.emission_enabled = true
    material.emission = color * 0.7
    material.metallic = 0.15
    material.roughness = 0.3
    return material

func configure_training_mode(mode_name: String) -> void:
    match mode_name:
        "REACTION":
            scans_to_activate = 1
            movement_amount = 1.8
            movement_speed = 1.7
        "SPRAY":
            scans_to_activate = 5
            movement_amount = 0.65
            movement_speed = 0.55
        "PREFIRE":
            scans_to_activate = 2
            movement_amount = 0.35
            movement_speed = 0.35
        _:
            scans_to_activate = 3
            movement_amount = 1.15
            movement_speed = 0.8

func register_scan() -> void:
    if not active:
        return
    scan_progress += 1
    var blend := float(scan_progress) / float(SCANS_TO_ACTIVATE)
    var next_color := Color(0.18, 0.72, 0.95).lerp(Color(0.35, 1.0, 0.55), blend)
    mesh_node.material_override = _target_material(next_color)
    ring_node.material_override = _target_material(next_color)
    ring_node.scale = Vector3.ONE * (1.0 + blend * 0.12)
    if scan_progress >= scans_to_activate:
        active = false
        mesh_node.visible = false
        ring_node.visible = false
        for child in get_children():
            if child is CollisionShape3D:
                child.set_deferred("disabled", true)
        respawn_time = 2.5
        activated.emit()

func _process(delta: float) -> void:
    var phase := Time.get_ticks_msec() * 0.0008 * movement_speed + movement_phase
    position.x = start_x + sin(phase) * movement_amount
    position.y = start_y + sin(phase * 1.4) * 0.12
    ring_node.rotation.y += delta * 0.9
    if respawn_time > 0.0:
        respawn_time -= delta
        if respawn_time <= 0.0:
            scan_progress = 0
            active = true
            mesh_node.visible = true
            ring_node.visible = true
            ring_node.scale = Vector3.ONE
            mesh_node.material_override = _target_material(Color(0.18, 0.72, 0.95))
            ring_node.material_override = _target_material(Color(0.2, 0.95, 0.82))
            for child in get_children():
                if child is CollisionShape3D:
                    child.set_deferred("disabled", false)
