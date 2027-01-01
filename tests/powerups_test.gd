extends SceneTree

const Powerups := preload("res://gameplay/powerups/powerups.gd")
const Drink := preload("res://gameplay/powerups/drink.gd")
const TURBO := preload("res://gameplay/powerups/turbo.tres")
const GIGA := preload("res://gameplay/powerups/giga_stonk.tres")
const REVIVE := preload("res://gameplay/powerups/revive.tres")

var failures := 0
var ended: Array[StringName] = []


func _initialize() -> void:
    run.call_deferred()


func check(ok: bool, label: String) -> void:
    if ok:
        print("PASS ", label)
    else:
        push_error(label)
        failures += 1


func test_effects() -> void:
    var player := Powerups.new()
    var other := Powerups.new()
    player.expired.connect(func(id): ended.append(id))
    check(not player.consume(null) and not player.consume(Drink.new()), "invalid drinks rejected")
    check(player.consume(TURBO) and player.consume(GIGA), "two different drinks")
    check(player.reward(100) == 200 and player.reward(-10) == -10, "earnings only")
    check(other.reward(100) == 100 and other.speed_multiplier == 1, "per-player isolation")
    player._physics_process(3)
    player.consume(TURBO)
    check(player.remaining(TURBO.id) == 8 and player.speed_multiplier == 1.25, "refresh without stacking")
    var weak: Drink = TURBO.duplicate()
    weak.id = &"weak"
    weak.duration = 12
    weak.top_speed = 1.1
    player.consume(weak)
    check(player.speed_multiplier == 1.25, "strongest modifier wins")
    player._physics_process(8)
    check(player.speed_multiplier == 1.1 and player.reward(100) == 200, "fallback after expiry")
    player._physics_process(4)
    check(player.speed_multiplier == 1 and player.reward(100) == 100 and ended.size() == 3, "simultaneous expiry")
    check(not player.consume(REVIVE) and not player.consume(REVIVE, func(): return false), "no valid ally")
    check(player.consume(REVIVE, func(): return true) and player.remaining(REVIVE.id) == 0, "instant revive callback")
    player.consume(TURBO)
    player.clear()
    check(player.acceleration_multiplier == 1 and ended.size() == 4, "clear all")
    player.free()
    other.free()


func select_drink() -> void:
    var event := InputEventKey.new()
    event.physical_keycode = KEY_3
    event.pressed = true
    root.push_input(event)
    event.pressed = false
    root.push_input(event)


func click(button: MouseButton) -> void:
    var event := InputEventMouseButton.new()
    event.button_index = button
    event.pressed = true
    root.push_input(event)
    event.pressed = false
    root.push_input(event)


func run() -> void:
    test_effects()
    change_scene_to_file("res://gameplay/solo_room/solo_room.tscn")
    await scene_changed
    var bar = current_scene.get_node("Drinks")
    var car = current_scene.get_node("Car")
    for tick in 50:
        await physics_frame
    select_drink()
    click(MOUSE_BUTTON_WHEEL_DOWN)
    click(MOUSE_BUTTON_LEFT)
    check(bar.effects.reward(100) == 200 and not bar.choosing, "select and consume Giga Stonk")
    select_drink()
    click(MOUSE_BUTTON_WHEEL_UP)
    click(MOUSE_BUTTON_LEFT)
    check(car.driver_effects.speed_multiplier == 1.25 and bar.effects.reward(100) == 200, "Turbo plus Giga Stonk")
    var key := InputEventKey.new()
    key.physical_keycode = KEY_W
    key.pressed = true
    Input.parse_input_event(key)
    Input.flush_buffered_events()
    for tick in 390:
        await physics_frame
    print("Turbo km/h: ", car.speed_kmh())
    check(car.speed_kmh() > 185 and car.maximum_speed_kmh == 170, "boosted physics with unchanged base stats")
    key.pressed = false
    Input.parse_input_event(key)
    for tick in 100:
        await physics_frame
    check(car.driver_effects.speed_multiplier == 1 and car.driver_effects.acceleration_multiplier == 1, "timed car reset")
    change_scene_to_file("res://gameplay/solo_room/solo_room.tscn")
    await scene_changed
    check(current_scene.get_node("Drinks").effects.reward(100) == 100, "new session has no stale effects")
    quit(1 if failures else 0)
