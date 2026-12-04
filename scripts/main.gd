extends Node3D

const PLAYER_SCRIPT := preload("res://scripts/player.gd")
const TARGET_SCRIPT := preload("res://scripts/target.gd")
const SKIN_INVENTORY := preload("res://scripts/skin_inventory.gd")
const ROUND_LENGTH := 120.0

var energy_label: Label
var status_label: Label
var timer_label: Label
var player: CharacterBody3D
var score := 0
var targets_activated := 0
var pulses_sent := 0
var scan_streak := 0
var best_streak := 0
var crosshair_label: Label
var hitmarker_time := 0.0
var time_left := ROUND_LENGTH
var round_finished := false
var result_overlay: ColorRect

func _ready() -> void:
    _build_world()
    _spawn_targets()
    _spawn_player()
    _build_hud()
    var inventory := SKIN_INVENTORY.new()
    add_child(inventory)

func _process(delta: float) -> void:
    if hitmarker_time > 0.0:
        hitmarker_time -= delta
        if hitmarker_time <= 0.0 and is_instance_valid(crosshair_label):
            crosshair_label.add_theme_color_override("font_color", Color(0.8, 1.0, 0.82))
    if round_finished or get_tree().paused:
        return
    time_left = maxf(0.0, time_left - delta)
    timer_label.text = _format_time(time_left)
    if time_left <= 0.0:
        _finish_round()

func _format_time(value: float) -> String:
    var seconds := int(ceil(value))
    return "%02d:%02d" % [seconds / 60, seconds % 60]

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
    # Разнообразные укрытия и тренировочные сектора.
    _box(self, Vector3(-7, 0.8, -5), Vector3(5, 1.6, 2), Color(0.31, 0.34, 0.33))
    _box(self, Vector3(7, 0.8, -8), Vector3(3, 1.6, 5), Color(0.27, 0.31, 0.32))
    _box(self, Vector3(-3, 1.1, 7), Vector3(2.5, 2.2, 4), Color(0.34, 0.32, 0.28))
    _box(self, Vector3(9, 0.6, 6), Vector3(4, 1.2, 2), Color(0.28, 0.33, 0.3))
    _box(self, Vector3(0, 0.5, -14), Vector3(8, 1, 2), Color(0.22, 0.27, 0.29))
    _box(self, Vector3(-13, 1.0, 1), Vector3(2, 2, 7), Color(0.24, 0.29, 0.30))
    _box(self, Vector3(14, 1.0, -1), Vector3(2, 2, 7), Color(0.24, 0.29, 0.30))
    _box(self, Vector3(0, 1.4, 1), Vector3(2, 2.8, 2), Color(0.30, 0.32, 0.29))
    _box(self, Vector3(-12, 0.55, -15), Vector3(3, 1.1, 2), Color(0.34, 0.31, 0.25))
    _box(self, Vector3(12, 0.55, -15), Vector3(3, 1.1, 2), Color(0.34, 0.31, 0.25))
    _add_arena_details()

func _add_arena_details() -> void:
    var lane_mat := _material(Color(0.10, 0.42, 0.38), 0.45)
    lane_mat.emission_enabled = true
    lane_mat.emission = Color(0.04, 0.22, 0.18)
    for lane in range(5):
        var stripe := MeshInstance3D.new()
        var stripe_mesh := BoxMesh.new()
        stripe_mesh.size = Vector3(0.10, 0.025, 25.0)
        stripe.mesh = stripe_mesh
        stripe.position = Vector3(-16.0 + lane * 8.0, 0.015, -2.0)
        stripe.material_override = lane_mat
        add_child(stripe)
    var center_mark := MeshInstance3D.new()
    var ring := TorusMesh.new()
    ring.inner_radius = 2.0
    ring.outer_radius = 2.12
    center_mark.mesh = ring
    center_mark.position = Vector3(0, 0.035, 0)
    center_mark.material_override = lane_mat
    add_child(center_mark)
    for side in [-1.0, 1.0]:
        var beacon := MeshInstance3D.new()
        var beacon_mesh := BoxMesh.new()
        beacon_mesh.size = Vector3(0.18, 3.2, 0.18)
        beacon.mesh = beacon_mesh
        beacon.position = Vector3(side * 19.0, 1.6, -14.0)
        beacon.material_override = lane_mat
        add_child(beacon)
        var glow := OmniLight3D.new()
        glow.position = Vector3(side * 19.0, 2.0, -14.0)
        glow.light_color = Color(0.12, 0.9, 0.72)
        glow.light_energy = 1.1
        glow.omni_range = 7.0
        add_child(glow)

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
        target.activated.connect(_on_target_activated)
        add_child(target)

func _spawn_player() -> void:
    player = CharacterBody3D.new()
    player.set_script(PLAYER_SCRIPT)
    player.position = Vector3(0, 1.2, 13)
    add_child(player)

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    layer.name = "HUD"
    add_child(layer)
    var title := Label.new()
    title.text = "PROJECT STRIKE  •  SCAN ARENA"
    title.position = Vector2(22, 16)
    title.add_theme_font_size_override("font_size", 18)
    title.add_theme_color_override("font_color", Color(0.82, 0.94, 0.88))
    layer.add_child(title)
    status_label = Label.new()
    status_label.text = "МЕТКИ: 0   •   ЦЕЛИ: 0   •   WASD — движение   •   SHIFT — бег   •   SPACE — прыжок"
    status_label.position = Vector2(22, 46)
    status_label.add_theme_font_size_override("font_size", 13)
    status_label.add_theme_color_override("font_color", Color(0.72, 0.82, 0.8))
    layer.add_child(status_label)
    timer_label = Label.new()
    timer_label.text = _format_time(ROUND_LENGTH)
    timer_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    timer_label.position = Vector2(-125, 18)
    timer_label.add_theme_font_size_override("font_size", 25)
    timer_label.add_theme_color_override("font_color", Color(0.9, 1.0, 0.88))
    layer.add_child(timer_label)
    energy_label = Label.new()
    energy_label.text = "ЭНЕРГИЯ 30 / 120"
    energy_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    energy_label.position = Vector2(-175, -62)
    energy_label.add_theme_font_size_override("font_size", 25)
    energy_label.add_theme_color_override("font_color", Color(0.9, 1.0, 0.88))
    layer.add_child(energy_label)
    crosshair_label = Label.new()
    crosshair_label.text = "+"
    crosshair_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    crosshair_label.position = Vector2(-8, -17)
    crosshair_label.add_theme_font_size_override("font_size", 30)
    crosshair_label.add_theme_color_override("font_color", Color(0.8, 1.0, 0.82))
    layer.add_child(crosshair_label)
    var scan_button := Button.new()
    scan_button.text = "SCAN"
    scan_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    scan_button.position = Vector2(-115, -170)
    scan_button.size = Vector2(94, 76)
    scan_button.add_theme_font_size_override("font_size", 18)
    scan_button.pressed.connect(player.scan_pulse)
    layer.add_child(scan_button)
    var jump_button := Button.new()
    jump_button.text = "JUMP"
    jump_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
    jump_button.position = Vector2(24, -112)
    jump_button.size = Vector2(88, 64)
    jump_button.add_theme_font_size_override("font_size", 16)
    jump_button.pressed.connect(player.jump)
    layer.add_child(jump_button)
    var recharge_button := Button.new()
    recharge_button.text = "RECHARGE"
    recharge_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    recharge_button.position = Vector2(-220, -88)
    recharge_button.size = Vector2(92, 48)
    recharge_button.pressed.connect(player.recharge_scanner)
    layer.add_child(recharge_button)
    var pause_button := Button.new()
    pause_button.text = "Ⅱ"
    pause_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
    pause_button.position = Vector2(-58, 60)
    pause_button.size = Vector2(44, 42)
    pause_button.pressed.connect(_toggle_pause)
    layer.add_child(pause_button)
    player.battery_changed.connect(_on_battery_changed)
    player.pulse_sent.connect(_on_pulse_sent)

func _on_battery_changed(current: int, reserve: int) -> void:
    energy_label.text = "ЭНЕРГИЯ %02d / %03d" % [current, reserve]

func _on_pulse_sent(hit: bool) -> void:
    pulses_sent += 1
    if hit:
        score += 1
        scan_streak += 1
        best_streak = maxi(best_streak, scan_streak)
        hitmarker_time = 0.16
        crosshair_label.add_theme_color_override("font_color", Color(0.35, 1.0, 0.48))
    else:
        scan_streak = 0
    _update_match_stats()

func _on_target_activated() -> void:
    targets_activated += 1
    _update_match_stats()

func _update_match_stats() -> void:
    var accuracy := int(round(float(score) / maxf(1.0, float(pulses_sent)) * 100.0))
    status_label.text = "МЕТКИ: %d   •   ЦЕЛИ: %d   •   СЕРИЯ: x%d   •   ТОЧНОСТЬ: %d%%" % [score, targets_activated, scan_streak, accuracy]

func _toggle_pause() -> void:
    if round_finished:
        return
    get_tree().paused = not get_tree().paused
    if get_tree().paused:
        _show_overlay("ПАУЗА", "Игра приостановлена", "ПРОДОЛЖИТЬ", _resume_game)
    elif is_instance_valid(result_overlay):
        result_overlay.queue_free()

func _resume_game() -> void:
    get_tree().paused = false
    if is_instance_valid(result_overlay):
        result_overlay.queue_free()

func _finish_round() -> void:
    round_finished = true
    player.set_physics_process(false)
    player.set_process_unhandled_input(false)
    _show_overlay("ВРЕМЯ ВЫШЛО", "Метки: %d   •   целей: %d   •   точность: %d%%   •   лучшая серия: x%d" % [score, targets_activated, int(round(float(score) / maxf(1.0, float(pulses_sent)) * 100.0)), best_streak], "ИГРАТЬ СНОВА", _restart_round)

func _restart_round() -> void:
    get_tree().paused = false
    get_tree().reload_current_scene()

func _show_overlay(heading: String, message: String, button_text: String, action: Callable) -> void:
    if is_instance_valid(result_overlay):
        result_overlay.queue_free()
    result_overlay = ColorRect.new()
    result_overlay.color = Color(0.015, 0.025, 0.03, 0.88)
    result_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    result_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
    var panel := VBoxContainer.new()
    panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    panel.position = Vector2(-170, -90)
    panel.size = Vector2(340, 180)
    panel.add_theme_constant_override("separation", 18)
    result_overlay.add_child(panel)
    var title := Label.new()
    title.text = heading
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 30)
    panel.add_child(title)
    var details := Label.new()
    details.text = message
    details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    details.add_theme_font_size_override("font_size", 17)
    panel.add_child(details)
    var action_button := Button.new()
    action_button.text = button_text
    action_button.custom_minimum_size = Vector2(240, 52)
    action_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    action_button.pressed.connect(action)
    panel.add_child(action_button)
    var layer := get_node_or_null("HUD")
    if layer == null:
        layer = CanvasLayer.new()
        layer.name = "OverlayLayer"
        add_child(layer)
    layer.add_child(result_overlay)
