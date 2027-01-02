extends CanvasLayer

signal selector_opened
signal drink_started(scene: PackedScene)

const Powerups := preload("res://gameplay/powerups/powerups.gd")
const Drink := preload("res://gameplay/powerups/drink.gd")

# Unlimited test stock until the inventory and shop are available.
@export var drinks: Array[Drink] = [
    preload("res://gameplay/powerups/giga_stonk.tres"),
    preload("res://gameplay/powerups/turbo.tres"),
]
var effects := Powerups.new()
var selected := 0
var choosing := false
var drinking: Drink
var preview := TextureRect.new()
var panel := Label.new()
var _style := StyleBoxFlat.new()
var _refresh_in := 0.0


func _ready() -> void:
    add_child(effects)
    get_node("../Car").driver_effects = effects
    add_child(panel)
    panel.custom_minimum_size.x = 320
    # Keep the right edge inset as the label grows or the viewport resizes.
    panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
    panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_theme_font_size_override("font_size", 17)
    _style.bg_color = Color("101928ed")
    _style.set_content_margin_all(14)
    _style.set_corner_radius_all(8)
    panel.add_theme_stylebox_override("normal", _style)
    panel.add_child(preview)
    preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
    preview.size = Vector2(72, 96)
    _refresh()


func finish_drink() -> void:
    if drinking:
        effects.consume(drinking)
        drinking = null
        _refresh()


func _input(event: InputEvent) -> void:
    if drinks.is_empty() or drinking:
        return
    if event is InputEventKey and event.pressed and not event.echo:
        if event.physical_keycode == KEY_E:
            choosing = not choosing
            if choosing:
                selector_opened.emit()
        elif choosing and (event.physical_keycode in [KEY_F, KEY_C, KEY_V, KEY_B] or KEY_1 <= event.physical_keycode and event.physical_keycode <= KEY_9):
            choosing = false
            _refresh()
            return
        else:
            return
    elif choosing and event is InputEventMouseButton and event.pressed:
        match event.button_index:
            MOUSE_BUTTON_WHEEL_UP:
                selected = posmod(selected - 1, drinks.size())
            MOUSE_BUTTON_WHEEL_DOWN:
                selected = (selected + 1) % drinks.size()
            MOUSE_BUTTON_LEFT:
                var item := drinks[selected]
                if item.can_scene and item.is_valid() and item.effect == Drink.Effect.TIMED:
                    choosing = false
                    drinking = item
                    drink_started.emit(item.can_scene)
                elif effects.consume(item):
                    choosing = false
            MOUSE_BUTTON_RIGHT:
                choosing = false
            _:
                return
    else:
        return
    _refresh()
    get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
    _refresh_in -= delta
    if _refresh_in <= 0:
        _refresh_in = 0.1
        _refresh()


func _refresh() -> void:
    if drinks.is_empty():
        panel.hide()
        return
    var lines := PackedStringArray()
    var item := drinks[selected]
    var show_preview := choosing and item.preview != null
    if drinking:
        lines.append("Drinking   /   " + drinking.display_name)
    elif choosing:
        lines.append("%s    %d/%d" % [drinks[selected].display_name, selected + 1, drinks.size()])
        if item.earnings > 1:
            lines.append("Score ×%s    /    %ds" % [String.num(item.earnings, 1), item.duration])
        lines.append("Wheel   Select     LMB   Drink")
        lines.append("RMB or E   Cancel")
    else:
        lines.append("E   /   Energy drinks")
    for drink in drinks:
        var time := effects.remaining(drink.id)
        if time > 0:
            lines.append("%s    %ds" % [drink.display_name, ceili(time)])
    if effects.earnings_multiplier > 1:
        lines.append("Score   ×%s" % String.num(effects.earnings_multiplier, 1))
    var message := "\n".join(lines)
    if panel.text != message or preview.visible != show_preview:
        preview.visible = show_preview
        _style.content_margin_right = preview.size.x + 28 if show_preview else 14
        panel.custom_minimum_size.y = preview.size.y + 24 if show_preview else 0
        panel.text = message
        panel.reset_size()
    if preview.visible:
        preview.texture = item.preview
        preview.position = Vector2(panel.size.x - preview.size.x - 14, 14)
