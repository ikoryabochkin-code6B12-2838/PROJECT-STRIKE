extends CanvasLayer
## Бесплатная косметическая система PROJECT STRIKE.
## Все предметы доступны сразу: без валюты, кейсов, доната и рынка.

const CATALOG := [
    {"name":"Arctic Pulse","weapon":"RIFLE","rarity":"LEGENDARY","color":Color("#8cecff")},
    {"name":"Redline Circuit","weapon":"RIFLE","rarity":"EPIC","color":Color("#ef4d5a")},
    {"name":"Jungle Static","weapon":"RIFLE","rarity":"RARE","color":Color("#4f9b68")},
    {"name":"Solar Flare","weapon":"RIFLE","rarity":"EPIC","color":Color("#ffb347")},
    {"name":"Carbon Grid","weapon":"RIFLE","rarity":"COMMON","color":Color("#777f89")},
    {"name":"Neon Current","weapon":"RIFLE","rarity":"LEGENDARY","color":Color("#d56cff")},
    {"name":"Deep Ocean","weapon":"RIFLE","rarity":"RARE","color":Color("#2875bb")},
    {"name":"Sandstorm","weapon":"RIFLE","rarity":"COMMON","color":Color("#b79b70")},
    {"name":"Frostbite","weapon":"SNIPER","rarity":"LEGENDARY","color":Color("#a9e5ff")},
    {"name":"Night Scope","weapon":"SNIPER","rarity":"EPIC","color":Color("#424b70")},
    {"name":"Toxic Bloom","weapon":"SNIPER","rarity":"RARE","color":Color("#8bc34a")},
    {"name":"Copperhead","weapon":"SNIPER","rarity":"COMMON","color":Color("#bd7549")},
    {"name":"Violet Storm","weapon":"SNIPER","rarity":"EPIC","color":Color("#9364d8")},
    {"name":"Whiteout","weapon":"SNIPER","rarity":"RARE","color":Color("#e5e9ed")},
    {"name":"Crimson Echo","weapon":"PISTOL","rarity":"EPIC","color":Color("#b8324b")},
    {"name":"Mint Condition","weapon":"PISTOL","rarity":"RARE","color":Color("#75d6ae")},
    {"name":"Midnight Alloy","weapon":"PISTOL","rarity":"COMMON","color":Color("#343c4a")},
    {"name":"Gold Circuit","weapon":"PISTOL","rarity":"LEGENDARY","color":Color("#e4bd52")},
    {"name":"Blue Voltage","weapon":"PISTOL","rarity":"RARE","color":Color("#4d9ce8")},
    {"name":"Ashen Steel","weapon":"PISTOL","rarity":"COMMON","color":Color("#858b91")},
    {"name":"Phantom Veil","weapon":"SMG","rarity":"EPIC","color":Color("#7e6bd1")},
    {"name":"Street Racer","weapon":"SMG","rarity":"RARE","color":Color("#e46d35")},
    {"name":"Polar Camo","weapon":"SMG","rarity":"COMMON","color":Color("#b7c8d6")},
    {"name":"Lime Shock","weapon":"SMG","rarity":"LEGENDARY","color":Color("#b7e34b")},
    {"name":"Rustwave","weapon":"SHOTGUN","rarity":"RARE","color":Color("#a65d42")},
    {"name":"Blue Ember","weapon":"SHOTGUN","rarity":"EPIC","color":Color("#477cbb")},
    {"name":"Concrete","weapon":"SHOTGUN","rarity":"COMMON","color":Color("#8b8b83")},
    {"name":"Wildfire","weapon":"SHOTGUN","rarity":"LEGENDARY","color":Color("#f07835")},
    {"name":"Emerald Fang","weapon":"KNIFE","rarity":"LEGENDARY","color":Color("#36c58a")},
    {"name":"Obsidian Edge","weapon":"KNIFE","rarity":"EPIC","color":Color("#55546d")},
    {"name":"Aurora Glass","weapon":"KNIFE","rarity":"LEGENDARY","color":Color("#73cfe5")},
    {"name":"Crimson Shard","weapon":"KNIFE","rarity":"EPIC","color":Color("#d94c5b")},
    {"name":"Carbon Fiber","weapon":"KNIFE","rarity":"RARE","color":Color("#777f89")},
    {"name":"Ivory Fade","weapon":"KNIFE","rarity":"RARE","color":Color("#e4d8c1")},
    {"name":"Tactical Olive","weapon":"GLOVES","rarity":"RARE","color":Color("#738653")},
    {"name":"Arctic Grip","weapon":"GLOVES","rarity":"EPIC","color":Color("#a9d8e8")},
    {"name":"Neon Circuit","weapon":"GLOVES","rarity":"LEGENDARY","color":Color("#b5ef55")},
    {"name":"Urban Camo","weapon":"GLOVES","rarity":"COMMON","color":Color("#777d83")},
    {"name":"Desert Ops","weapon":"AGENT","rarity":"RARE","color":Color("#c5a77b")},
    {"name":"Night Unit","weapon":"AGENT","rarity":"EPIC","color":Color("#48536b")},
    {"name":"Rescue Team","weapon":"AGENT","rarity":"COMMON","color":Color("#d1d8d5")},
    {"name":"Spectral Guard","weapon":"AGENT","rarity":"LEGENDARY","color":Color("#7c79c9")}
]

var selected_filter := "ALL"
var selected_skin := ""
var panel: PanelContainer
var list_box: VBoxContainer
var status_label: Label
var filter_box: HBoxContainer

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
    open_button.text = "СКИНЫ"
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
    title.text = "АРСЕНАЛ • ВСЁ БЕСПЛАТНО"
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.add_theme_font_size_override("font_size", 18)
    heading.add_child(title)
    var close := Button.new()
    close.text = "✕"
    close.pressed.connect(_toggle_panel)
    heading.add_child(close)

    status_label = Label.new()
    status_label.text = "Все предметы открыты. Никаких монет и кейсов."
    outer.add_child(status_label)

    filter_box = HBoxContainer.new()
    outer.add_child(filter_box)
    for filter_name in ["ALL", "RIFLE", "SNIPER", "PISTOL", "SMG", "KNIFE", "GLOVES", "AGENT"]:
        var filter_button := Button.new()
        filter_button.text = filter_name
        filter_button.pressed.connect(_set_filter.bind(filter_name))
        filter_box.add_child(filter_button)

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
        if selected_filter != "ALL" and item.weapon != selected_filter:
            continue
        var row := HBoxContainer.new()
        list_box.add_child(row)
        var swatch := ColorRect.new()
        swatch.color = item.color
        swatch.custom_minimum_size = Vector2(22, 22)
        row.add_child(swatch)
        var label := Label.new()
        label.text = "%s  •  %s  •  %s" % [item.name, item.weapon, item.rarity]
        label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(label)
        var equip := Button.new()
        equip.text = "НАДЕТО" if selected_skin == item.name else "НАДЕТЬ"
        equip.disabled = selected_skin == item.name
        equip.pressed.connect(_equip.bind(item.name))
        row.add_child(equip)
    status_label.text = "Открыто: %d / %d  •  Выбрано: %s" % [CATALOG.size(), CATALOG.size(), selected_skin if selected_skin != "" else "нет"]

func _equip(name: String) -> void:
    selected_skin = name
    _save_selection()
    _refresh_list()
