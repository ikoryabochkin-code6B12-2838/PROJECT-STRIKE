extends StaticBody3D

signal destroyed

var health := 100.0
var respawn_time := 0.0
var mesh_node: MeshInstance3D

func _ready() -> void:
    add_to_group("training_targets")
    var shape_node := CollisionShape3D.new()
    var capsule := CylinderShape3D.new()
    capsule.radius = 0.48
    capsule.height = 1.7
    shape_node.shape = capsule
    shape_node.position.y = 0.85
    add_child(shape_node)
    mesh_node = MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = 0.43
    mesh.bottom_radius = 0.43
    mesh.height = 1.6
    mesh_node.mesh = mesh
    mesh_node.position.y = 0.85
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.78, 0.22, 0.16)
    material.metallic = 0.25
    material.roughness = 0.55
    mesh_node.material_override = material
    add_child(mesh_node)
    var plate := MeshInstance3D.new()
    var plate_mesh := BoxMesh.new()
    plate_mesh.size = Vector3(0.58, 0.12, 0.12)
    plate.mesh = plate_mesh
    plate.position = Vector3(0, 1.35, -0.43)
    plate.material_override = _emissive_material()
    add_child(plate)

func _emissive_material() -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.95, 0.75, 0.18)
    mat.emission_enabled = true
    mat.emission = Color(0.95, 0.45, 0.08)
    return mat

func apply_damage(amount: float) -> void:
    if health <= 0.0:
        return
    health -= amount
    if health <= 0.0:
        health = 0.0
        mesh_node.visible = false
        for child in get_children():
            if child is CollisionShape3D:
                child.set_deferred("disabled", true)
        respawn_time = 2.5

func _process(delta: float) -> void:
    if respawn_time > 0.0:
        respawn_time -= delta
        if respawn_time <= 0.0:
            health = 100.0
            mesh_node.visible = true
            for child in get_children():
                if child is CollisionShape3D:
                    child.set_deferred("disabled", false)
