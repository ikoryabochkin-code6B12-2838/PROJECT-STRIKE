extends CanvasLayer
## Бесплатная косметика для безопасной sci-fi арены.
## Все предметы открыты сразу; покупки, валюта и рынок отсутствуют.

const CATALOG := [
    {"name":"Arctic Pulse","category":"SUIT","rarity":"LEGENDARY","color":Color("#8cecff")},
    {"name":"Redline Circuit","category":"SUIT","rarity":"EPIC","color":Color("#ef4d5a")},
    {"name":"Jungle Static","category":"SUIT","rarity":"RARE","color":Color("#4f9b68")},
    {"name":"Solar Flare","category":"SUIT","rarity":"EPIC","color":Color("#ffb347")},
    {"name":"Carbon Grid","category":"SUIT","rarity":"COMMON","color":Color("#777f89")},
    {"name":"Neon Current","category":"SUIT","rarity":"LEGENDARY","color":Color("#d56cff")},
    {"name":"Deep Ocean","category":"SUIT","rarity":"RARE","color":Color("#2875bb")},
    {"name":"Sandstorm","category":"SUIT","rarity":"COMMON","color":Color("#b79b70")},
    {"name":"Frostbite","category":"VISOR","rarity":"LEGENDARY","color":Color("#a9e5ff")},
    {"name":"Night Scope","category":"VISOR","rarity":"EPIC","color":Color("#424b70")},
    {"name":"Toxic Bloom","category":"VISOR","rarity":"RARE","color":Color("#8bc34a")},
    {"name":"Copperhead","category":"VISOR","rarity":"COMMON","color":Color("#bd7549")},
    {"name":"Violet Storm","category":"VISOR","rarity":"EPIC","color":Color("#9364d8")},
    {"name":"Whiteout","category":"VISOR","rarity":"RARE","color":Color("#e5e9ed")},
    {"name":"Crimson Echo","category":"GLOVES","rarity":"EPIC","color":Color("#b8324b")},
    {"name":"Mint Condition","category":"GLOVES","rarity":"RARE","color":Color("#75d6ae")},
    {"name":"Midnight Alloy","category":"GLOVES","rarity":"COMMON","color":Color("#343c4a")},
    {"name":"Gold Circuit","category":"GLOVES","rarity":"LEGENDARY","color":Color("#e4bd52")},
    {"name":"Blue Voltage","category":"GLOVES","rarity":"RARE","color":Color("#4d9ce8")},
    {"name":"Ashen Steel","category":"GLOVES","rarity":"COMMON","color":Color("#858b91")},
    {"name":"Phantom Veil","category":"TRAIL","rarity":"EPIC","color":Color("#7e6bd1")},
    {"name":"Street Racer","category":"TRAIL","rarity":"RARE","color":Color("#e46d35")},
    {"name":"Polar Camo","category":"TRAIL","rarity":"COMMON","color":Color("#b7c8d6")},
    {"name":"Lime Shock","category":"TRAIL","rarity":"LEGENDARY","color":Color("#b7e34b")},
    {"name":"Rustwave","category":"EMBLEM","rarity":"RARE","color":Color("#a65d42")},
    {"name":"Blue Ember","category":"EMBLEM","rarity":"EPIC","color":Color("#477cbb")},
    {"name":"Concrete","category":"EMBLEM","rarity":"COMMON","color":Color("#8b8b83")},
    {"name":"Wildfire","category":"EMBLEM","rarity":"LEGENDARY","color":Color("#f07835")},
    {"name":"Emerald Bloom","category":"EMOTE","rarity":"LEGENDARY","color":Color("#36c58a")},
    {"name":"Obsidian Glow","category":"EMOTE","rarity":"EPIC","color":Color("#55546d")},
    {"name":"Aurora Glass","category":"EMOTE","rarity":"LEGENDARY","color":Color("#73cfe5")},
    {"name":"Crimson Shard","category":"EMOTE","rarity":"EPIC","color":Color("#d94c5b")},
    {"name":"Carbon Fiber","category":"EMBLEM","rarity":"RARE","color":Color("#777f89")},
    {"name":"Ivory Fade","category":"EMBLEM","rarity":"RARE","color":Color("#e4d8c1")},
    {"name":"Tactical Olive","category":"SUIT","rarity":"RARE","color":Color("#738653")},
    {"name":"Arctic Grip","category":"GLOVES","rarity":"EPIC","color":Color("#a9d8e8")},
    {"name":"Spectrum","category":"TRAIL","rarity":"LEGENDARY","color":Color("#b5ef55")},
    {"name":"Urban Camo","category":"SUIT","rarity":"COMMON","color":Color("#777d83")},
    {"name":"Desert Ops","category":"SUIT","rarity":"RARE","color":Color("#c5a77b")},
    {"name":"Night Unit","category":"SUIT","rarity":"EPIC","color":Color("#48536b")},
    {"name":"Rescue Team","category":"SUIT","rarity":"COMMON","color":Color("#d1d8d5")},
    {"name":"Spectral Guard","category":"VISOR","rarity":"LEGENDARY","color":Color("#7c79c9")}
]

var selected_filter := "ALL"
var selected_skin := ""
var panel: PanelContainer
var list_box: VBoxContainer
var status_label: Label

func _ready() -> void:
    _load_selection()
    _build_interface()

func _load_selection() -> void:
    var config := ConfigFile.new()
    if config.load("user://strike_inventory.cfg") == OK:
        selected_skin = str(config.get_value("inventory", "equipped", ""))

func _save_selection() -> void:
    var config := ConfigFile.new()
    config.set_value("inventory", "equipped", selected_skin)
    config.save("user://strike_inventory.cfg")

func _build_interface() -> void:
    var open_button := Button.new()
    open_button.text = "СТИЛЬ"
    open_button.position = Vector2(24, 92)
    open_button.custom_minimum_size = Vector2(118, 42)
    open_button.add_theme_font_size_override("font_size", 16)
    open_button.pressed.connect(_toggle_panel)
    add_child(open_button)

    panel = PanelContainer.new()
    panel.position = Vector2(24, 145)
    panel.size = Vector2(440, 500)
    panel.visible = false
    add_child(panel)

    var outer := VBoxContainer.new()
    outer.add_theme_constant_override("separation", 10)
    panel.add_child(outer)

    var heading := HBoxContainer.new()
    outer.add_child(heading)
    var title := Label.new()
    title.text = "СТИЛЬ • ВСЁ БЕСПЛАТНО"
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.add_theme_font_size_override("font_size", 18)
    heading.add_child(title)
    var close := Button.new()
    close.text = "✕"
    close.pressed.connect(_toggle_panel)
    heading.add_child(close)

    status_label = Label.new()
    outer.add_child(status_label)

    var filters := HBoxContainer.new()
    outer.add_child(filters)
    for filter_name in ["ALL", "SUIT", "VISOR", "GLOVES", "TRAIL", "EMBLEM", "EMOTE"]:
        var filter_button := Button.new()
        filter_button.text = filter_name
        filter_button.pressed.connect(_set_filter.bind(filter_name))
        filters.add_child(filter_button)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    outer.add_child(scroll)
    list_box = VBoxContainer.new()
    list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(list_box)
    _refresh_list()

func _toggle_panel() -> void:
    panel.visible = not panel.visible

func _set_filter(value: String) -> void:
    selected_filter = value
    _refresh_list()

func _refresh_list() -> void:
    for child in list_box.get_children():
        child.queue_free()
    for item in CATALOG:
        if selected_filter != "ALL" and item.category != selected_filter:
            continue
        var row := HBoxContainer.new()
        list_box.add_child(row)
        var swatch := ColorRect.new()
        swatch.color = item.color
        swatch.custom_minimum_size = Vector2(22, 22)
        row.add_child(swatch)
        var label := Label.new()
        label.text = "%s  •  %s  •  %s" % [item.name, item.category, item.rarity]
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        row.add_child(label)
        var equip := Button.new()
        equip.text = "ВЫБРАНО" if selected_skin == item.name else "ВЫБРАТЬ"
        equip.disabled = selected_skin == item.name
        equip.pressed.connect(_equip.bind(item.name))
        row.add_child(equip)
    status_label.text = "Открыто: %d / %d  •  Выбрано: %s" % [CATALOG.size(), CATALOG.size(), selected_skin if selected_skin != "" else "нет"]

func _equip(item_name: String) -> void:
    selected_skin = item_name
    _save_selection()
    _refresh_list()
