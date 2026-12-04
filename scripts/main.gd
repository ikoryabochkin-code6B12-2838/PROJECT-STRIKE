extends Node3D

const PLAYER_SCRIPT := preload("res://scripts/player.gd")
const TARGET_SCRIPT := preload("res://scripts/target.gd")
const SKIN_INVENTORY := preload("res://scripts/skin_inventory.gd")
const MENU_OPERATOR := preload("res://scripts/menu_operator.gd")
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
var front_menu: ColorRect
var match_started := false
var selected_team := "СИНИЙ ОТРЯД"
var selected_mode := "RUSH"
var mode_label: Label

func _ready() -> void:
    _build_world()
    _spawn_targets()
    _spawn_player()
    _build_hud()
    var inventory := SKIN_INVENTORY.new()
    add_child(inventory)
    player.set_physics_process(false)
    player.set_process_unhandled_input(false)
    _build_front_menu()

func _process(delta: float) -> void:
    if hitmarker_time > 0.0:
        hitmarker_time -= delta
        if hitmarker_time <= 0.0 and is_instance_valid(crosshair_label):
            crosshair_label.add_theme_color_override("font_color", Color(0.8, 1.0, 0.82))
    if not match_started or round_finished or get_tree().paused:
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
        target.configure_training_mode(selected_mode)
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
    title.text = "PROJECT STRIKE"
    title.position = Vector2(22, 16)
    title.add_theme_font_size_override("font_size", 18)
    title.add_theme_color_override("font_color", Color(0.82, 0.94, 0.88))
    layer.add_child(title)
    status_label = Label.new()
    status_label.text = "МЕТКИ: 0   •   ЦЕЛИ: 0   •   РЕЖИМ: RUSH"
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
    scan_button.text = "PULSE"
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

func _menu_button(parent: Control, text_value: String, size_value: Vector2) -> Button:
    var button := Button.new()
    button.text = text_value
    button.custom_minimum_size = size_value
    button.add_theme_font_size_override("font_size", 18)
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.10, 0.16, 0.19, 0.96)
    normal.border_color = Color(0.22, 0.72, 0.68, 0.9)
    normal.set_border_width_all(1)
    normal.set_corner_radius_all(8)
    normal.content_margin_left = 14
    normal.content_margin_right = 14
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color(0.13, 0.28, 0.29, 1.0)
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", hover)
    parent.add_child(button)
    return button

func _build_front_menu() -> void:
    var layer := get_node("HUD") as CanvasLayer
    var menu_background := TextureRect.new()
    menu_background.name = "MenuBackground"
    menu_background.texture = load("res://assets/menu_background.jpg")
    menu_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    menu_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    menu_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(menu_background)

    front_menu = ColorRect.new()
    front_menu.name = "FrontMenu"
    front_menu.color = Color(0.008, 0.016, 0.025, 0.12)
    front_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    front_menu.mouse_filter = Control.MOUSE_FILTER_STOP
    layer.add_child(front_menu)

    var preview := Control.new()
    preview.name = "OperatorPreview"
    preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    preview.mouse_filter = Control.MOUSE_FILTER_PASS
    front_menu.add_child(preview)
    var operator_view := MENU_OPERATOR.new()
    operator_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    preview.add_child(operator_view)

    var brand := Label.new()
    brand.text = "PROJECT STRIKE"
    brand.position = Vector2(30, 22)
    brand.add_theme_font_size_override("font_size", 28)
    brand.add_theme_color_override("font_color", Color(0.88, 0.96, 0.94))
    front_menu.add_child(brand)

    var tagline := Label.new()
    tagline.text = "TACTICAL OPERATIONS  /  SEASON 01"
    tagline.position = Vector2(32, 57)
    tagline.add_theme_font_size_override("font_size", 11)
    tagline.add_theme_color_override("font_color", Color(0.25, 0.76, 0.70))
    front_menu.add_child(tagline)

    var settings := _menu_button(front_menu, "⚙", Vector2(48, 44))
    settings.position = Vector2(24, 18)
    settings.add_theme_font_size_override("font_size", 22)
    settings.pressed.connect(func(): _show_menu_info("НАСТРОЙКИ", "Звук, графика, чувствительность и управление — раздел будет расширен."))

    # Главная навигация — одной полосой сверху.
    var nav := HBoxContainer.new()
    nav.anchor_left = 0.5
    nav.anchor_right = 0.5
    nav.anchor_top = 0.018
    nav.anchor_bottom = 0.018
    nav.offset_left = -365
    nav.offset_right = 365
    nav.offset_top = 0
    nav.offset_bottom = 48
    nav.add_theme_constant_override("separation", 10)
    front_menu.add_child(nav)

    var play := _menu_button(nav, "▶  ИГРАТЬ", Vector2(132, 48))
    play.add_theme_font_size_override("font_size", 15)
    play.pressed.connect(_open_mode_selection)

    var inventory := _menu_button(nav, "ИНВЕНТАРЬ", Vector2(132, 48))
    inventory.add_theme_font_size_override("font_size", 14)
    inventory.pressed.connect(func(): _show_menu_info("ИНВЕНТАРЬ", "Облики, карточки и предметы оператора."))

    var achievements := _menu_button(nav, "СНАРЯЖЕНИЕ", Vector2(142, 48))
    achievements.add_theme_font_size_override("font_size", 13)
    achievements.pressed.connect(func(): _show_menu_info("ДОСТИЖЕНИЯ", "Испытания, рекорды и награды за тренировки."))

    var news := _menu_button(nav, "CS360", Vector2(118, 48))
    news.add_theme_font_size_override("font_size", 14)
    news.pressed.connect(func(): _show_menu_info("НОВОСТИ", "Обновления проекта, события и заметки разработчиков."))

    var operators := _menu_button(nav, "НОВОСТИ", Vector2(132, 48))
    operators.add_theme_font_size_override("font_size", 14)
    operators.pressed.connect(func(): _show_menu_info("ОПЕРАТОРЫ", "Выбор внешнего вида и просмотр доступных операторов."))

    # Узкая вертикальная панель друзей — как в игровом лобби на референсе.
    var friends_panel := PanelContainer.new()
    friends_panel.name = "FriendsPanel"
    friends_panel.anchor_left = 1.0
    friends_panel.anchor_right = 1.0
    friends_panel.anchor_top = 0.075
    friends_panel.anchor_bottom = 0.94
    friends_panel.offset_left = -66
    friends_panel.offset_right = -8
    friends_panel.offset_top = 0
    friends_panel.offset_bottom = 0
    var friends_style := StyleBoxFlat.new()
    friends_style.bg_color = Color(0.025, 0.045, 0.05, 0.68)
    friends_style.border_color = Color(0.42, 0.75, 0.68, 0.28)
    friends_style.set_border_width_all(1)
    friends_style.set_corner_radius_all(7)
    friends_panel.add_theme_stylebox_override("panel", friends_style)
    front_menu.add_child(friends_panel)

    var friends_content := VBoxContainer.new()
    friends_content.add_theme_constant_override("separation", 9)
    friends_panel.add_child(friends_content)

    var friends_count := Label.new()
    friends_count.text = "● 20"
    friends_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    friends_count.add_theme_font_size_override("font_size", 12)
    friends_count.add_theme_color_override("font_color", Color(0.86, 0.96, 0.91))
    friends_content.add_child(friends_count)

    var friend_data := [
        ["NV", "NOVA_07", true],
        ["KR", "KRYPTON", true],
        ["GH", "GHOST_12", false],
        ["RX", "REX", true],
        ["SK", "SKYLINE", false],
        ["VT", "VORTEX", true],
        ["BL", "BLAZE", false],
        ["AX", "AXIOM", true]
    ]
    for friend in friend_data:
        var avatar := Button.new()
        avatar.text = friend[0]
        avatar.custom_minimum_size = Vector2(40, 40)
        avatar.tooltip_text = friend[1] + (" • В сети" if friend[2] else " • Не в сети")
        avatar.add_theme_font_size_override("font_size", 12)
        var avatar_style := StyleBoxFlat.new()
        avatar_style.bg_color = Color(0.13, 0.22, 0.23, 0.96) if friend[2] else Color(0.10, 0.13, 0.14, 0.94)
        avatar_style.border_color = Color(0.28, 0.85, 0.62, 0.95) if friend[2] else Color(0.35, 0.40, 0.40, 0.65)
        avatar_style.set_border_width_all(2 if friend[2] else 1)
        avatar_style.set_corner_radius_all(5)
        avatar.add_theme_stylebox_override("normal", avatar_style)
        avatar.pressed.connect(func(): _show_menu_info("ДРУЗЬЯ", "Профиль игрока: " + friend[1] + ". Сетевые приглашения подключим вместе с системой аккаунтов."))
        friends_content.add_child(avatar)

    var add_friend := Button.new()
    add_friend.text = "+"
    add_friend.custom_minimum_size = Vector2(40, 40)
    add_friend.tooltip_text = "Добавить друга"
    add_friend.add_theme_font_size_override("font_size", 22)
    add_friend.pressed.connect(func(): _show_menu_info("ДРУЗЬЯ", "Поиск игроков и добавление в друзья появятся после подключения сетевой системы."))
    friends_content.add_child(add_friend)

    var hint := Label.new()
    hint.text = "ПРОВЕДИ ПАЛЬЦЕМ ПО ОПЕРАТОРУ, ЧТОБЫ ПОВЕРНУТЬ МОДЕЛЬ"
    hint.anchor_left = 0.5
    hint.anchor_right = 0.5
    hint.anchor_top = 0.91
    hint.anchor_bottom = 0.91
    hint.offset_left = -250
    hint.offset_right = 250
    hint.offset_top = -12
    hint.offset_bottom = 12
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.add_theme_font_size_override("font_size", 11)
    hint.add_theme_color_override("font_color", Color(0.48, 0.67, 0.67))
    front_menu.add_child(hint)

    var asset_credit := Label.new()
    asset_credit.text = "OPERATOR MODEL: INFANTRY SOLDIER • VINISH.DEV • CC BY 4.0"
    asset_credit.anchor_left = 0.0
    asset_credit.anchor_right = 0.0
    asset_credit.anchor_top = 1.0
    asset_credit.anchor_bottom = 1.0
    asset_credit.offset_left = 22
    asset_credit.offset_right = 380
    asset_credit.offset_top = -28
    asset_credit.offset_bottom = -8
    asset_credit.add_theme_font_size_override("font_size", 9)
    asset_credit.add_theme_color_override("font_color", Color(0.9, 0.91, 0.85, 0.72))
    front_menu.add_child(asset_credit)

func _open_mode_selection() -> void:
    _show_menu_info("ВЫБОР РЕЖИМА", "Выбери режим тренировки ниже, затем нажми «НАЧАТЬ».")
    var info := front_menu.get_node_or_null("MenuInfo")
    if info:
        var panel := info.get_node_or_null("Panel")
        if panel:
            var modes := GridContainer.new()
            modes.columns = 2
            modes.add_theme_constant_override("h_separation", 8)
            modes.add_theme_constant_override("v_separation", 8)
            panel.add_child(modes)
            for mode_name in ["RUSH", "REACTION", "SPRAY", "PREFIRE"]:
                var mode_button := _menu_button(modes, mode_name, Vector2(132, 42))
                mode_button.pressed.connect(func(): _select_mode(mode_name); _refresh_menu_selection(); _start_match())

func _show_menu_info(heading_text: String, body_text: String) -> void:
    var previous := front_menu.get_node_or_null("MenuInfo")
    if previous:
        previous.queue_free()
    var overlay := ColorRect.new()
    overlay.name = "MenuInfo"
    overlay.color = Color(0.005, 0.012, 0.018, 0.82)
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    front_menu.add_child(overlay)
    var panel := PanelContainer.new()
    panel.name = "Panel"
    panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    panel.position = Vector2(-190, -105)
    panel.size = Vector2(380, 210)
    overlay.add_child(panel)
    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 14)
    panel.add_child(content)
    var title := Label.new()
    title.text = heading_text
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 24)
    content.add_child(title)
    var body := Label.new()
    body.text = body_text
    body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    body.add_theme_font_size_override("font_size", 14)
    content.add_child(body)
    var close := _menu_button(content, "ЗАКРЫТЬ", Vector2(170, 44))
    close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    close.pressed.connect(overlay.queue_free)


func _select_team(team: String, selected: Button, other: Button) -> void:
    selected_team = team
    selected.add_theme_color_override("font_color", Color(0.35, 1.0, 0.78))
    other.add_theme_color_override("font_color", Color(0.88, 0.92, 0.92))
    _refresh_menu_selection()

func _select_mode(mode_name: String) -> void:
    selected_mode = mode_name
    _refresh_menu_selection()

func _refresh_menu_selection() -> void:
    if is_instance_valid(mode_label):
        mode_label.text = "ВЫБРАНО: %s  •  %s" % [selected_team, selected_mode]

func _start_match() -> void:
    if is_instance_valid(front_menu):
        front_menu.queue_free()
    match_started = true
    match selected_mode:
        "REACTION":
            time_left = 75.0
        "SPRAY":
            time_left = 150.0
        "PREFIRE":
            time_left = 100.0
        _:
            time_left = ROUND_LENGTH
    timer_label.text = _format_time(time_left)
    player.configure_training_mode(selected_mode)
    player.position = Vector3(0, 1.2, 13 if selected_team == "СИНИЙ ОТРЯД" else -13)
    player.rotation.y = 0.0 if selected_team == "СИНИЙ ОТРЯД" else PI
    player.set_physics_process(true)
    player.set_process_unhandled_input(true)
    status_label.text = "МЕТКИ: 0   •   ЦЕЛИ: 0   •   РЕЖИМ: %s" % selected_mode
    if not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
