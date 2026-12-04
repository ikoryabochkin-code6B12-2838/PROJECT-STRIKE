extends Node3D

const PLAYER_SCENE := preload("res://scripts/player.gd")
const SKIN_INVENTORY := preload("res://scripts/skin_inventory.gd")

func _ready() -> void:
    _build_world()
    _spawn_player()
    _build_hud()
    var inventory := SKIN_INVENTORY.new()
    add_child(inventory)

func _material(color: Color, roughness: float = 0.85) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    return mat

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.position = pos
    parent.add_child(body)

    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    mesh.material_override = _material(color)
    body.add_child(mesh)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    return body

func _build_world() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.sky.sky_material = ProceduralSkyMaterial.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.55, 0.62, 0.72)
    env.ambient_light_energy = 0.7
    world_env.environment = env
    add_child(world_env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.4
    add_child(sun)

    _box(self, Vector3(0, -0.5, 0), Vector3(44, 1, 44), Color(0.18, 0.22, 0.23))

    # Периметр арены
    for i in range(4):
        var wall := Vector3(44, 4, 0)
        var p := Vector3.ZERO
        if i == 0: p = Vector3(0, 1.5, -22)
        elif i == 1: p = Vector3(0, 1.5, 22)
        elif i == 2:
            wall = Vector3(0, 4, 44)
            p = Vector3(-22, 1.5, 0)
        else:
            wall = Vector3(0, 4, 44)
            p = Vector3(22, 1.5, 0)
        _box(self, p, wall, Color(0.12, 0.15, 0.17))

    # Укрытия и блоки для первого тестового уровня
    _box(self, Vector3(-7, 0.8, -5), Vector3(5, 1.6, 2), Color(0.31, 0.34, 0.33))
    _box(self, Vector3(7, 0.8, -8), Vector3(3, 1.6, 5), Color(0.27, 0.31, 0.32))
    _box(self, Vector3(-3, 1.1, 7), Vector3(2.5, 2.2, 4), Color(0.34, 0.32, 0.28))
    _box(self, Vector3(9, 0.6, 6), Vector3(4, 1.2, 2), Color(0.28, 0.33, 0.3))
    _box(self, Vector3(0, 0.5, -14), Vector3(8, 1, 2), Color(0.22, 0.27, 0.29))

func _spawn_player() -> void:
    var player := CharacterBody3D.new()
    player.set_script(PLAYER_SCENE)
    player.position = Vector3(0, 1.2, 13)
    add_child(player)

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)

    var label := Label.new()
    label.text = "PROJECT STRIKE   •   TRAINING"
    label.position = Vector2(24, 20)
    label.add_theme_font_size_override("font_size", 18)
    label.add_theme_color_override("font_color", Color(0.82, 0.94, 0.88))
    layer.add_child(label)

    var hint := Label.new()
    hint.text = "WASD — движение   •   SPACE — прыжок   •   мышь — обзор"
    hint.position = Vector2(24, 52)
    hint.add_theme_font_size_override("font_size", 13)
    hint.add_theme_color_override("font_color", Color(0.72, 0.78, 0.8))
    layer.add_child(hint)

    var crosshair := Label.new()
    crosshair.text = "+"
    crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    crosshair.position = Vector2(-8, -16)
    crosshair.add_theme_font_size_override("font_size", 28)
    crosshair.add_theme_color_override("font_color", Color(0.8, 1.0, 0.82))
    layer.add_child(crosshair)
