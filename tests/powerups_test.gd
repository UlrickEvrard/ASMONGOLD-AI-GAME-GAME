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


func tap(code: Key) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = code
    event.keycode = code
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


func panel_visible(panel: Label) -> bool:
    var rect := panel.get_global_rect()
    var viewport := root.get_visible_rect()
    return panel.is_visible_in_tree() and rect.has_area() and viewport.encloses(rect) \
        and is_equal_approx(viewport.end.x - rect.end.x, 24.0)


func look(gun, yaw: float, pitch: float) -> void:
    var motion := InputEventMouseMotion.new()
    motion.screen_relative = Vector2(gun.yaw - yaw, gun.pitch - pitch) / gun.sensitivity
    root.push_input(motion)
    await process_frame
    await process_frame


func drink_giga(side: int) -> void:
    var bar = current_scene.get_node("Drinks")
    var gun = current_scene.passenger
    var car = current_scene.car
    var camera := root.get_camera_3d()
    var ammo: int = gun.rounds
    var previous_reward: int = bar.effects.reward(100)
    # Start looking away from the throwing window. Opening the can must not reset either axis.
    await look(gun, side * 1.35, -0.2)
    var initial: Basis = gun.basis
    click(MOUSE_BUTTON_LEFT)
    var sequence = gun.get_node("DrinkSequence")
    check(root.get_camera_3d() == camera and not gun.weapon.visible and not bar.preview.visible
            and not gun.hands.visible, "drink keeps the seat camera and replaces previous grips")
    click(MOUSE_BUTTON_LEFT)
    tap(KEY_E)
    tap(KEY_4)
    tap(KEY_C)
    tap(KEY_G)
    for tick in 40:
        await physics_frame
    check(gun.basis.is_equal_approx(initial) and root.get_camera_3d() == camera and not gun.hands.current,
            "opening the can preserves the view and blocks seat changes and gestures")
    var heading := side * deg_to_rad(120.0) if gun.seat < 2 else -side * 1.5
    var elevation := 0.7 if gun.seat < 2 else -0.42
    await look(gun, heading, elevation)
    var expected := Basis(Vector3.UP, heading) * Basis(Vector3.RIGHT, gun.rest_pitch + elevation)
    check(gun.basis.is_equal_approx(expected), "mouse look works during the animation")
    var model = sequence.model
    check(model.find_child("Tab", true, false).rotation.x > 0.1, "original tab opens")
    for tick in 60:
        await physics_frame
    var sip = model.find_child("SipPoint", true, false)
    check(sip.global_position.distance_to(camera.global_position) < 0.10, "opening reaches mouth")
    check(bar.effects.reward(100) == previous_reward and not bar.choosing, "no early bonus or repeated consumption")
    var clears_face := true
    for tick in 55:
        await physics_frame
        if sequence.elapsed > 2.22:
            clears_face = clears_face and sequence.grip.position.length() > 0.12
        if not gun.basis.is_equal_approx(expected) or root.get_camera_3d() != camera:
            clears_face = false
    check(clears_face, "can swings clear of the face without moving the camera")
    var empty = model.get_parent()
    check(empty is RigidBody3D and empty.get_parent() == current_scene, "can enters world physics")
    check(car.to_local(empty.global_position).x * side > 1.0, "can clears the correct window")
    var relative: Vector3 = empty.linear_velocity - car.linear_velocity
    if not gun.armed:
        check(car.speed_kmh() > 25 and absf(relative.dot(car.global_basis.z)) < 3,
                "driver keeps accelerating and thrown can inherits vehicle speed")
    check(relative.dot(car.global_basis.x) * side > 3.0 and empty.angular_velocity.length() > 1,
            "can flies outward and spins")
    var stable := true
    for tick in 35:
        await physics_frame
        stable = stable and root.get_camera_3d() == camera and gun.basis.is_equal_approx(expected)
    check(stable, "throw and recovery never turn the view toward the window or the road")
    check(gun.rounds == ammo and gun.weapon.visible == gun.armed, "weapon restored without firing")
    check(not bar.drinking and bar.effects.remaining(GIGA.id) > 14.8, "full bonus starts after drinking")


func test_score_bonus() -> void:
    var gun = current_scene.passenger
    var bar = current_scene.get_node("Drinks")
    tap(KEY_F)
    click(MOUSE_BUTTON_LEFT)
    for tick in 125:
        await physics_frame
    check(gun.score == 100, "normal bullseye before drinking")
    tap(KEY_E)
    await drink_giga(1)
    await look(gun, 0.0, 0.0)
    check(gun.score == 100 and "Score   ×2" in bar.panel.text, "bonus leaves earned points intact")
    click(MOUSE_BUTTON_LEFT)
    for tick in 3:
        await physics_frame
    check(gun.score == 300 and gun.reward == 200, "boosted bullseye and hit feedback")
    for tick in 125:
        await physics_frame
    gun.yaw = -0.03
    click(MOUSE_BUTTON_LEFT)
    for tick in 3:
        await physics_frame
    check(gun.score == 400 and gun.reward == 100, "boosted outer hit")
    gun.yaw = 0.0
    for tick in 775:
        await physics_frame
    click(MOUSE_BUTTON_LEFT)
    for tick in 3:
        await physics_frame
    check(gun.score == 500 and gun.reward == 100 and "×2" not in bar.panel.text,
            "normal scoring after 15 seconds, previously earned bonus retained")
    tap(KEY_F)


func run() -> void:
    test_effects()
    change_scene_to_file("res://gameplay/solo_room/solo_room.tscn")
    await scene_changed
    var bar = current_scene.get_node("Drinks")
    var car = current_scene.get_node("Car")
    for tick in 50:
        await physics_frame
    tap(KEY_E)
    check(bar.preview.is_visible_in_tree() and bar.preview.texture != null and
            root.get_visible_rect().encloses(bar.preview.get_global_rect()), "Giga preview on menu open")
    check(bar.preview.size.y <= 96 and bar.panel.get_global_rect().encloses(bar.preview.get_global_rect()),
            "compact preview fits inside the drink panel")
    click(MOUSE_BUTTON_WHEEL_DOWN)
    check(not bar.preview.visible, "Turbo does not show Giga artwork")
    click(MOUSE_BUTTON_WHEEL_UP)
    click(MOUSE_BUTTON_RIGHT)
    check(not bar.preview.visible and not bar.drinking, "cancel dismisses image without drinking")
    await test_score_bonus()
    check(panel_visible(bar.panel) and "Energy drinks" in bar.panel.text, "drink hint is on screen")
    tap(KEY_E)
    click(MOUSE_BUTTON_WHEEL_DOWN)
    check(panel_visible(bar.panel) and "TURBO" in bar.panel.text, "selector displays Turbo")
    click(MOUSE_BUTTON_WHEEL_DOWN)
    check(panel_visible(bar.panel) and "GIGA STONK" in bar.panel.text, "wheel updates visible selection")
    var throttle := InputEventKey.new()
    throttle.physical_keycode = KEY_W
    throttle.pressed = true
    Input.parse_input_event(throttle)
    Input.flush_buffered_events()
    await drink_giga(-1)
    throttle.pressed = false
    Input.parse_input_event(throttle)
    Input.flush_buffered_events()
    check(bar.effects.reward(100) == 200 and not bar.choosing, "select and consume Giga Stonk")
    tap(KEY_E)
    click(MOUSE_BUTTON_WHEEL_UP)
    click(MOUSE_BUTTON_LEFT)
    check(car.driver_effects.speed_multiplier == 1.25 and bar.effects.reward(100) == 200, "Turbo plus Giga Stonk")
    check(panel_visible(bar.panel) and "TURBO" in bar.panel.text and "GIGA STONK" in bar.panel.text,
            "both timers fit on screen")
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
    check(not current_scene.has_node("EmptyCan"), "discarded can cleaned up")
    change_scene_to_file("res://gameplay/solo_room/solo_room.tscn")
    await scene_changed
    check(current_scene.get_node("Drinks").effects.reward(100) == 100, "new session has no stale effects")
    var gun = current_scene.passenger
    bar = current_scene.get_node("Drinks")
    tap(KEY_F)
    tap(KEY_C)
    tap(KEY_3)
    check(gun.active and gun.slot == 2 and not bar.choosing, "3 selects burst rifle")
    tap(KEY_2)
    var held := InputEventMouseButton.new()
    held.button_index = MOUSE_BUTTON_LEFT
    held.pressed = true
    root.push_input(held)
    for tick in 8:
        await physics_frame
    var ammo: int = gun.rounds
    tap(KEY_E)
    for tick in 12:
        await physics_frame
    check(ammo < 30 and gun.rounds == ammo and bar.choosing, "opening drinks stops held fire")
    check(panel_visible(bar.panel) and "LMB" in bar.panel.text, "passenger sees drink controls")
    held.pressed = false
    root.push_input(held)
    await drink_giga(-1)
    for tick in 5:
        await physics_frame
    check(bar.effects.reward(100) == 200 and gun.slot == 1 and gun.rounds == ammo,
            "passenger can select and drink without changing weapons or firing")
    tap(KEY_E)
    click(MOUSE_BUTTON_RIGHT)
    check(not bar.choosing and not gun.aiming, "cancel drink without aiming")
    click(MOUSE_BUTTON_WHEEL_DOWN)
    check(gun.slot == 2, "wheel returns to weapon selection")
    tap(KEY_C)
    var gesture := InputEventKey.new()
    gesture.physical_keycode = KEY_G
    gesture.pressed = true
    root.push_input(gesture)
    for tick in 20:
        await process_frame
    check(gun.seat == 3 and gun.hands.visible, "rear right passenger starts with a gesture")
    tap(KEY_E)
    await drink_giga(1)
    gesture.pressed = false
    root.push_input(gesture)
    check(not gun.hands.current and gun.weapon.visible, "drinking cancels a held gesture")
    tap(KEY_B)
    var chase := root.get_camera_3d()
    tap(KEY_E)
    click(MOUSE_BUTTON_LEFT)
    var stayed_outside := true
    for tick in 192:
        await physics_frame
        stayed_outside = stayed_outside and root.get_camera_3d() == chase
    check(stayed_outside and chase != gun and not bar.drinking and bar.effects.remaining(GIGA.id) > 14.8,
            "drinking in chase view keeps the outside camera")
    tap(KEY_ESCAPE)
    # Give the real-time audio mixer time to retire the automatic shots.
    var deadline := Time.get_ticks_msec() + 200
    while Time.get_ticks_msec() < deadline:
        OS.delay_msec(8)
        await process_frame
    quit(1 if failures else 0)
