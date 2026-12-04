extends Node3D

const PLAYER_SCRIPT := preload("res://scripts/player.gd")
const TARGET_SCRIPT := preload("res://scripts/target.gd")
const SKIN_INVENTORY := preload("res://scripts/skin_inventory.gd")

var ammo_label: Label
var status_label: Label
var player: CharacterBody3D
var score := 0

func _ready() -> void:
    _build_world()
    _spawn_targets()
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
    _box(self, Vector3(-7, 0.8, -5), Vector3(5, 1.6, 2), Color(0.31, 0.34, 0.33))
    _box(self, Vector3(7, 0.8, -8), Vector3(3, 1.6, 5), Color(0.27, 0.31, 0.32))
    _box(self, Vector3(-3, 1.1, 7), Vector3(2.5, 2.2, 4), Color(0.34, 0.32, 0.28))
    _box(self, Vector3(9, 0.6, 6), Vector3(4, 1.2, 2), Color(0.28, 0.33, 0.3))
    _box(self, Vector3(0, 0.5, -14), Vector3(8, 1, 2), Color(0.22, 0.27, 0.29))

func _spawn_targets() -> void:
    var positions := [
        Vector3(-9, 1.15, -12), Vector3(-3, 1.15, -17),
        Vector3(4, 1.15, -16), Vector3(11, 1.15, -11),
        Vector3(0, 1.15, -7)
    ]
    for pos in positions:
        var target := StaticBody3D.new()
        target.set_script(TARGET_SCRIPT)
        target.position = pos
        add_child(target)

func _spawn_player() -> void:
    player = CharacterBody3D.new()
    player.set_script(PLAYER_SCRIPT)
    player.position = Vector3(0, 1.2, 13)
    add_child(player)

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var title := Label.new()
    title.text = "PROJECT STRIKE  •  TRAINING"
    title.position = Vector2(22, 16)
    title.add_theme_font_size_override("font_size", 18)
    title.add_theme_color_override("font_color", Color(0.82, 0.94, 0.88))
    layer.add_child(title)
    status_label = Label.new()
    status_label.text = "МИШЕНИ: 0 / 5   •   WASD — движение   •   ЛКМ — огонь   •   R — перезарядка"
    status_label.position = Vector2(22, 46)
    status_label.add_theme_font_size_override("font_size", 13)
    status_label.add_theme_color_override("font_color", Color(0.72, 0.82, 0.8))
    layer.add_child(status_label)
    ammo_label = Label.new()
    ammo_label.text = "30 / 120"
    ammo_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    ammo_label.position = Vector2(-175, -62)
    ammo_label.add_theme_font_size_override("font_size", 25)
    ammo_label.add_theme_color_override("font_color", Color(0.9, 1.0, 0.88))
    layer.add_child(ammo_label)
    var crosshair := Label.new()
    crosshair.text = "+"
    crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    crosshair.position = Vector2(-8, -17)
    crosshair.add_theme_font_size_override("font_size", 30)
    crosshair.add_theme_color_override("font_color", Color(0.8, 1.0, 0.82))
    layer.add_child(crosshair)
    var fire_button := Button.new()
    fire_button.text = "FIRE"
    fire_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    fire_button.position = Vector2(-115, -170)
    fire_button.size = Vector2(94, 76)
    fire_button.add_theme_font_size_override("font_size", 18)
    fire_button.pressed.connect(player.shoot)
    layer.add_child(fire_button)
    var reload_button := Button.new()
    reload_button.text = "RELOAD"
    reload_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    reload_button.position = Vector2(-220, -88)
    reload_button.size = Vector2(92, 48)
    reload_button.pressed.connect(player.reload_weapon)
    layer.add_child(reload_button)
    player.ammo_changed.connect(_on_ammo_changed)
    player.shot_fired.connect(_on_shot_fired)

func _on_ammo_changed(current: int, reserve: int) -> void:
    ammo_label.text = "%02d / %03d" % [current, reserve]

func _on_shot_fired(hit: bool) -> void:
    if hit:
        score += 1
        status_label.text = "ПОПАДАНИЕ!   •   СЧЁТ: %d" % score
